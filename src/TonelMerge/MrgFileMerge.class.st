"
I merge three versions of one file, whatever it holds. A Tonel file is merged by `MrgTonelMerge`, and anything else by `MrgWholeFileMerge`. So I always have an answer: a Tonel file that is not understood is merged as text, and my `refusal` says why.

A version is nil on the side that does not have the file. My contents are nil when the merge removes it. My three versions can have three paths, when a side gave the class a new name or moved it to another package.

```smalltalk
| texts merge |
texts := #( 'bar' 'bar' 'zork' ) collect: [ :each | 'Hello <1s><l>' expandMacrosWith: each ].
merge := MrgFileMerge path: 'Foo.class.st' texts: (MrgTriple base: texts first ours: texts second theirs: texts third).
{ merge refusal. merge contents trimRight }
	"">>> #('Line 1: expected Class, Trait, Extension or Package' 'Hello zork')""
```
"
Class {
	#name : 'MrgFileMerge',
	#superclass : 'Object',
	#instVars : [
		'paths',
		'texts',
		'tonel',
		'whole',
		'refusal',
		'markers'
	],
	#category : 'TonelMerge-Files',
	#package : 'TonelMerge',
	#tag : 'Files'
}

{ #category : 'instance creation' }
MrgFileMerge class >> path: aString texts: aTriple [

	^ self paths: (aTriple collect: [ :text | aString ]) texts: aTriple
]

{ #category : 'instance creation' }
MrgFileMerge class >> paths: pathTriple texts: textTriple [

	^ self new setPaths: pathTriple texts: textTriple
]

{ #category : 'merging' }
MrgFileMerge >> becomeConflict: aString [
	"Somebody who sees the other files found that this one cannot be merged alone."

	self mergeWhole.
	whole becomeConflict: aString
]

{ #category : 'checking' }
MrgFileMerge >> checkRemovedNames: names by: aSide [
	"The side removed these variables, from my class or from one above it. When only the other side has the file, it is merged as a whole, and one method that uses such a variable makes it a conflict."

	tonel ifNotNil: [ ^ tonel checkRemovedNames: names by: aSide ].
	(self hasConflicts or: [ (texts side: aSide) isNotNil ]) ifTrue: [ ^ self ].
	(self methodsOf: whole result) do: [ :method |
			| used |
			used := method freeNamesIn: names.
			used ifNotEmpty: [
					^ self becomeConflict:
						  ('<1s> uses the variable <2s>, which the other side removed' expandMacrosWith: method label with: used anyOne) ] ]
]

{ #category : 'choosing' }
MrgFileMerge >> chooseAll: aSide [

	self conflicts do: [ :piece | piece choose: aSide ]
]

{ #category : 'accessing' }
MrgFileMerge >> conflictCount [
	"How many conflicts Git should say there are."

	^ self pieces sumNumbers: [ :piece | piece conflictCountWith: markers ]
]

{ #category : 'accessing' }
MrgFileMerge >> conflicts [

	^ self pieces select: [ :piece | piece isConflict ]
]

{ #category : 'accessing' }
MrgFileMerge >> contents [
	"The merged file, or nil when there is none."

	tonel ifNil: [ ^ whole contentsWith: markers lineEnd: nil ].
	^ self isEmptyNow ifFalse: [ tonel contents ]
]

{ #category : 'accessing' }
MrgFileMerge >> definition [
	"The definition in the merged file. In a conflict it is the one of a side. It is nil when there is none."

	self isRemoved ifTrue: [ ^ nil ].
	tonel ifNotNil: [ :merge | merge definition result ifNotNil: [ :definition | ^ definition ] ].
	^ (self definitionOf: #ours) ifNil: [ self definitionOf: #theirs ]
]

{ #category : 'accessing' }
MrgFileMerge >> definitionOf: aSide [
	"The definition that a side has in this file, or nil when there is none that I can read."

	^ (texts side: aSide) ifNotNil: [ :text |
			  [ (MrgTonelFile readFrom: text) definition ]
				  on: MrgTonelError
				  do: [ :error | nil ] ]
]

{ #category : 'private' }
MrgFileMerge >> emptyExtension [
	"The text of an extension of my class without a method, or nil when I am another kind of file."

	| file |
	file := MrgTonelFile readFrom: (texts versions detect: #isNotNil).
	^ file definition kind = 'Extension' ifTrue: [ file definition contents ]
]

{ #category : 'testing' }
MrgFileMerge >> hasConflicts [

	^ self pieces anySatisfy: [ :piece | piece isConflict ]
]

{ #category : 'initialization' }
MrgFileMerge >> initialize [

	super initialize.
	markers := MrgConflictMarkers new
]

{ #category : 'testing' }
MrgFileMerge >> isEmptyNow [
	"A side has no such file, so these are extensions, and no method is left in them."

	^ texts hasBothSides not and: [ tonel methods allSatisfy: [ :method | method isConflict not and: [ method result isNil ] ] ]
]

{ #category : 'testing' }
MrgFileMerge >> isRemoved [

	^ self contents isNil
]

{ #category : 'private' }
MrgFileMerge >> isTonelPath [

	^ paths versions allSatisfy: [ :path | path isNil or: [ path endsWith: '.st' ] ]
]

{ #category : 'accessing' }
MrgFileMerge >> markers: aConflictMarkers [

	markers := aConflictMarkers.
	tonel ifNotNil: [ tonel markers: aConflictMarkers ]
]

{ #category : 'private' }
MrgFileMerge >> mergePieces [

	| versions |
	[
		versions := self textsToMerge.
		versions hasBothSides ifTrue: [ tonel := MrgTonelMerge base: versions base ours: versions ours theirs: versions theirs ] ]
		on: MrgTonelError
		do: [ :error | refusal := error messageText ]
]

{ #category : 'private' }
MrgFileMerge >> mergeWhole [

	tonel := nil.
	whole := MrgWholeFileMerge versions: texts
]

{ #category : 'private' }
MrgFileMerge >> methodsOf: aText [
	"None when I cannot read it, or when it is nil."

	aText ifNil: [ ^ #(  ) ].
	^ [ (MrgTonelFile readFrom: aText) methods ]
		  on: MrgTonelError
		  do: [ :error | #(  ) ]
]

{ #category : 'accessing' }
MrgFileMerge >> path [
	"Where the merged file goes."

	^ paths isComplete
		  ifTrue: [ paths chosen ]
		  ifFalse: [ paths ours ifNil: [ paths theirs ifNil: [ paths base ] ] ]
]

{ #category : 'accessing' }
MrgFileMerge >> paths [

	^ paths
]

{ #category : 'accessing' }
MrgFileMerge >> pieces [
	"Each a `MrgMergeItem`."

	^ tonel ifNil: [ { whole } ] ifNotNil: [ tonel pieces ]
]

{ #category : 'printing' }
MrgFileMerge >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: self path;
		nextPut: $)
]

{ #category : 'accessing' }
MrgFileMerge >> refusal [
	"Why a file that should be in the Tonel format is merged as text, or nil."

	^ refusal
]

{ #category : 'initialization' }
MrgFileMerge >> setPaths: pathTriple texts: textTriple [

	paths := pathTriple.
	texts := textTriple.
	self isTonelPath ifTrue: [ self mergePieces ].
	tonel ifNil: [ self mergeWhole ]
]

{ #category : 'accessing' }
MrgFileMerge >> texts [
	"The three versions of the file."

	^ texts
]

{ #category : 'private' }
MrgFileMerge >> textsToMerge [
	"No file of extensions is the same as a file with no method: so its methods can be merged one by one when a side has no such file."

	| empty |
	texts isComplete ifTrue: [ ^ texts ].
	empty := self emptyExtension ifNil: [ ^ texts ].
	^ MrgTriple base: (texts base ifNil: [ empty ]) ours: (texts ours ifNil: [ empty ]) theirs: (texts theirs ifNil: [ empty ])
]

{ #category : 'accessing' }
MrgFileMerge >> tonel [
	"The merge by pieces, or nil when the file is merged as a whole."

	^ tonel
]
