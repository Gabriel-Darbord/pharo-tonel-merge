"
I merge three versions of a method. Its metadata, where the protocol is, and its source are merged apart: one side can move the method to another protocol and the other can change its source.

When both sides changed the source, the lines are merged as text, and the result is kept only when `MrgMethodCode` finds it safe.

It is a conflict when the source or the protocol stays in conflict, when one side removed what the other changed, and when both sides added a method with this selector in two ways.

```smalltalk
| texts |
texts := {
	         'Class { #name : #Foo }<l>{ #category : #a }<l>Foo %>%> bar [<l><t>^ 1<l>]' expandMacros.
	         'Class { #name : #Foo }<l>{ #category : #b }<l>Foo %>%> bar [<l><t>^ 1<l>]' expandMacros.
	         'Class { #name : #Foo }<l>{ #category : #a }<l>Foo %>%> bar [<l><t>^ 2<l>]' expandMacros }.
(MrgTonelMerge base: texts first ours: texts second theirs: texts third) contents lines allButFirst
	"">>> #('{ #category : #b }' 'Foo >> bar [' '	^ 2' ']')""
```
"
Class {
	#name : 'MrgMethodMerge',
	#superclass : 'MrgPieceMerge',
	#instVars : [
		'metadata',
		'newSelector'
	],
	#category : 'TonelMerge-Merging',
	#package : 'TonelMerge',
	#tag : 'Merging'
}

{ #category : 'merging' }
MrgMethodMerge >> becomeRenamedTo: aMethod [

	newSelector := aMethod selector.
	self
		mergedInto: nil;
		becomeMerged: 'its change is in ' , aMethod label , ', the new name of the method'
]

{ #category : 'checking' }
MrgMethodMerge >> checkRemovedNames: names by: aSide [
	"The side removed these variables of the class. When the other side made the method use one, the method is a conflict."

	| used |
	result ifNil: [ ^ self ].
	used := result freeNamesIn: names.
	(versions side: aSide) ifNotNil: [ :method | used := used difference: (method freeNamesIn: names) ].
	used ifNotEmpty: [ self becomeConflict: 'uses the variable ' , used anyOne , ', which the other side removed' ]
]

{ #category : 'testing' }
MrgMethodMerge >> hasOtherDeclaration [
	"Answer whether a side changed the line with the selector and the arguments."

	^ versions versions allButFirst anySatisfy: [ :method | method isNotNil and: [ method declaration ~= versions base declaration ] ]
]

{ #category : 'testing' }
MrgMethodMerge >> isMethod [

	^ true
]

{ #category : 'private' }
MrgMethodMerge >> isSafe: aMethod [

	^ (MrgMethodCode on: aMethod source)
		  isSafeMergeOf: (MrgMethodCode on: versions ours source)
		  with: (MrgMethodCode on: versions theirs source)
]

{ #category : 'accessing' }
MrgMethodMerge >> key [

	^ (versions versions detect: #isNotNil) key
]

{ #category : 'accessing' }
MrgMethodMerge >> label [

	^ (versions versions detect: #isNotNil) label
]

{ #category : 'initialization' }
MrgMethodMerge >> mergeForm [
	"Two versions of Tonel write the metadata and the side of the class in two ways."

	super mergeForm.
	self bothWrote ifFalse: [ ^ self ].
	result := (result withMetadataOf: self methodWithMergedMetadata) withSideText:
		          (versions collect: [ :method | method sideText ]) chosen
]

{ #category : 'initialization' }
MrgMethodMerge >> mergeInside [

	| code |
	versions isComplete ifFalse: [ ^ self ].
	metadata := self methodWithMergedMetadata.
	code := self methodWithMergedCode.
	metadata ifNil: [ reason := 'put in two protocols' ].
	(metadata isNil or: [ code isNil ]) ifFalse: [ self mergedInto: (code withMetadataOf: metadata) ]
]

{ #category : 'private' }
MrgMethodMerge >> methodWithMergedCode [
	"A method that has the merged source, or nil in a conflict."

	| outcomeOfCodes |
	outcomeOfCodes := versions outcomeWith: [ :one :other | one hasSameCodeAs: other ].
	^ outcomeOfCodes = #conflict
		  ifTrue: [ self methodWithMergedLines ]
		  ifFalse: [
				  versions side: (outcomeOfCodes = #theirs
						   ifTrue: [ #theirs ]
						   ifFalse: [ #ours ]) ]
]

{ #category : 'private' }
MrgMethodMerge >> methodWithMergedLines [

	| merge method |
	merge := MrgTextMerge base: versions base codeText ours: versions ours codeText theirs: versions theirs codeText.
	merge hasConflicts ifTrue: [ ^ nil ].
	method := [ versions ours withCode: merge contents ]
		          on: MrgTonelError
		          do: [ :error | nil ].
	(method isNotNil and: [ self isSafe: method ]) ifTrue: [ ^ method ].
	reason := 'changed on both sides, and the lines put together would not be a sound method'.
	^ nil
]

{ #category : 'private' }
MrgMethodMerge >> methodWithMergedMetadata [
	"A method that has the merged metadata, or nil in a conflict."

	| mappings outcomeOfMappings merge |
	mappings := versions collect: [ :method | method metadata ].
	outcomeOfMappings := mappings outcomeWith: [ :one :other | one sameAs: other ].
	outcomeOfMappings = #conflict ifFalse: [
			| chosen |
			chosen := mappings chosenFor: outcomeOfMappings.
			^ versions versions detect: [ :method | method metadata == chosen ] ].
	mappings isComplete ifFalse: [ ^ nil ].
	merge := MrgMappingMerge versions: mappings.
	^ merge isConflict ifFalse: [ versions ours withMetadata: (merge resultFor: #ours) ]
]

{ #category : 'accessing' }
MrgMethodMerge >> newSelector [
	"The name that one side gave the method, when the change of the other side went there. Otherwise nil."

	^ newSelector
]

{ #category : 'accessing' }
MrgMethodMerge >> pieceOf: aSide [

	| piece |
	piece := versions side: aSide.
	^ (piece isNil or: [ metadata isNil or: [ aSide = #base ] ])
		  ifTrue: [ piece ]
		  ifFalse: [ piece withMetadataOf: metadata ]
]

{ #category : 'private' }
MrgMethodMerge >> readPiece: aString [

	| present reader method |
	present := versions versions detect: #isNotNil.
	reader := MrgTonelReader on: aString.
	method := reader readOnlyMethodOf: present className.
	method key = self key ifFalse: [ MrgTonelError signal: method label , ' is not ' , self label ].
	^ method
]

{ #category : 'merging' }
MrgMethodMerge >> renamedTo: aMethod by: aSide [
	"The merge under the new selector, when this side gave the method another one. The other side can have the method no more."

	| renamed |
	renamed := versions collect: [ :method | method withDeclarationOf: aMethod ].
	^ self class versions: (MrgTriple
			   base: renamed base
			   ours: (aSide = #ours
					    ifTrue: [ aMethod ]
					    ifFalse: [ renamed ours ])
			   theirs: (aSide = #theirs
					    ifTrue: [ aMethod ]
					    ifFalse: [ renamed theirs ]))
]
