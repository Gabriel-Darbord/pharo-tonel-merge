"
I merge three versions of one piece of a Tonel file: its comment, its definition or a method. A version is nil on the side that does not have the piece.

My outcome is one of `MrgTriple`, or `#merged` when I put together what both sides changed. My result is the merged piece, or nil when it is removed.

In a conflict there is no result until somebody chooses: send `choose:` with `#ours`, `#theirs` or `#base`, or `chooseText:` with the text of a piece. `undoChoice` takes the choice back.

```smalltalk
| texts merge |
texts := #( '1' '2' '3' ) collect: [ :each | 'Class { #name : #Foo }<l>Foo %>%> bar [<l><t>^ <1s><l>]' expandMacrosWith: each ].
merge := (MrgTonelMerge base: texts first ours: texts second theirs: texts third) conflicts first.
merge choose: #theirs.
{ merge label. merge reason. merge result source lines last }
	"">>> #('Foo>>#bar' 'changed on both sides' '	^ 3')""
```
"
Class {
	#name : 'MrgPieceMerge',
	#superclass : 'Object',
	#instVars : [
		'versions',
		'outcome',
		'result',
		'reason',
		'choice'
	],
	#category : 'TonelMerge-Merging',
	#package : 'TonelMerge',
	#tag : 'Merging'
}

{ #category : 'instance creation' }
MrgPieceMerge class >> versions: aTriple [

	^ self new setVersions: aTriple
]

{ #category : 'initialization' }
MrgPieceMerge >> becomeConflict: aString [
	"Somebody who sees more than me found that my result is wrong."

	outcome := #conflict.
	reason := aString.
	result := nil
]

{ #category : 'merging' }
MrgPieceMerge >> becomeMerged: aString [
	"Somebody who sees more than me knows that my result comes from both sides."

	outcome := #merged.
	reason := aString
]

{ #category : 'initialization' }
MrgPieceMerge >> bothWrote [
	"Answer whether each side wrote the piece in another way than the base."

	| texts |
	texts := versions collect: [ :piece | piece contents ].
	^ texts ours ~= texts base and: [ texts theirs ~= texts base ]
]

{ #category : 'private' }
MrgPieceMerge >> checkIsConflict [

	outcome = #conflict ifFalse: [ Error signal: self label , ' is not a conflict' ]
]

{ #category : 'accessing' }
MrgPieceMerge >> choice [
	"What was chosen for the conflict: a side, #text, or nil."

	^ choice
]

{ #category : 'choosing' }
MrgPieceMerge >> choose: aSide [

	self checkIsConflict.
	result := self pieceOf: aSide.
	choice := aSide
]

{ #category : 'choosing' }
MrgPieceMerge >> chooseText: aString [
	"The string is the text of the piece, as it is in the file. An empty text removes the piece."

	self checkIsConflict.
	result := aString trimBoth ifEmpty: [ nil ] ifNotEmpty: [ self readPiece: aString ].
	choice := #text
]

{ #category : 'accessing' }
MrgPieceMerge >> conflictCountWith: markers [
	"How many times I write the markers."

	^ self isConflict
		  ifTrue: [ 1 ]
		  ifFalse: [ 0 ]
]

{ #category : 'private' }
MrgPieceMerge >> conflictLead [

	^ (versions ours ifNil: [ versions theirs ]) lead
]

{ #category : 'writing' }
MrgPieceMerge >> contentsWith: markers lineEnd: lineEnd [

	self isConflict ifFalse: [ ^ result ifNil: [ '' ] ifNotNil: [ :piece | piece contents ] ].
	^ String streamContents: [ :stream |
			  stream nextPutAll: self conflictLead.
			  self writeConflictWith: markers lineEnd: lineEnd on: stream ]
]

{ #category : 'testing' }
MrgPieceMerge >> isConflict [
	"Answer whether somebody must still choose."

	^ outcome = #conflict and: [ choice isNil ]
]

{ #category : 'testing' }
MrgPieceMerge >> isDefinition [

	^ false
]

{ #category : 'testing' }
MrgPieceMerge >> isMerged [
	"Answer whether my result comes from both sides."

	^ outcome = #merged
]

{ #category : 'testing' }
MrgPieceMerge >> isMethod [

	^ false
]

{ #category : 'accessing' }
MrgPieceMerge >> label [
	"What I merge, for a person."

	self subclassResponsibility
]

{ #category : 'initialization' }
MrgPieceMerge >> mergeForm [
	"What changes nothing for Pharo is merged apart from the rest: the empty lines before a piece, the end of its last line. One side can change them while the other changes the piece."

	| lead trail |
	lead := (versions collect: [ :piece | piece lead ]) chosen.
	trail := (versions collect: [ :piece | piece trail ]) chosen.
	(lead = result lead and: [ trail = result trail ]) ifTrue: [ ^ self ].
	result := result copy
		          lead: lead;
		          trail: trail;
		          yourself
]

{ #category : 'initialization' }
MrgPieceMerge >> mergeInside [
	"Both sides changed the piece. Send mergedInto: when that is no conflict."

	self subclassResponsibility
]

{ #category : 'initialization' }
MrgPieceMerge >> mergedInto: aPiece [

	outcome := #merged.
	reason := nil.
	result := aPiece
]

{ #category : 'accessing' }
MrgPieceMerge >> outcome [

	^ outcome
]

{ #category : 'accessing' }
MrgPieceMerge >> pieceOf: aSide [
	"The piece to keep when this side is chosen. It has what could be merged, too."

	^ versions side: aSide
]

{ #category : 'printing' }
MrgPieceMerge >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self label;
		space;
		nextPutAll: outcome;
		nextPut: $)
]

{ #category : 'private' }
MrgPieceMerge >> readPiece: aString [

	self subclassResponsibility
]

{ #category : 'accessing' }
MrgPieceMerge >> reason [
	"Why this is a conflict, or what else than lines was merged, for a person. It can be nil."

	^ reason
]

{ #category : 'accessing' }
MrgPieceMerge >> result [
	"The merged piece. It is nil when the piece is removed, and in a conflict nobody has chosen for."

	^ result
]

{ #category : 'initialization' }
MrgPieceMerge >> setVersions: aTriple [

	versions := aTriple.
	outcome := versions outcomeWith: [ :one :other | one sameAs: other ].
	outcome = #conflict
		ifTrue: [
				reason := self usualReason.
				self mergeInside ]
		ifFalse: [ result := versions chosenFor: outcome ].
	(result isNotNil and: [ versions isComplete ]) ifTrue: [ self mergeForm ]
]

{ #category : 'accessing' }
MrgPieceMerge >> textOf: aSide [
	"What the side has, as it is shown in a conflict."

	^ (self pieceOf: aSide) ifNil: [ '' ] ifNotNil: [ :piece | piece lines ]
]

{ #category : 'choosing' }
MrgPieceMerge >> undoChoice [

	self checkIsConflict.
	result := nil.
	choice := nil
]

{ #category : 'private' }
MrgPieceMerge >> usualReason [

	versions base ifNil: [ ^ 'added on both sides' ].
	versions ours ifNil: [ ^ 'removed by us, changed by them' ].
	versions theirs ifNil: [ ^ 'changed by us, removed by them' ].
	^ 'changed on both sides'
]

{ #category : 'accessing' }
MrgPieceMerge >> versions [

	^ versions
]

{ #category : 'writing' }
MrgPieceMerge >> writeConflictWith: markers lineEnd: lineEnd on: aStream [

	markers
		writeOurs: (self textOf: #ours)
		base: (self textOf: #base)
		theirs: (self textOf: #theirs)
		lineEnd: lineEnd
		on: aStream
]
