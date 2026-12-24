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
	#superclass : 'MrgMergeItem',
	#category : 'TonelMerge-Merging',
	#package : 'TonelMerge',
	#tag : 'Merging'
}

{ #category : 'initialization' }
MrgPieceMerge >> bothWrote [
	"Answer whether each side wrote the piece in another way than the base."

	| texts |
	texts := versions collect: [ :piece | piece contents ].
	^ texts ours ~= texts base and: [ texts theirs ~= texts base ]
]

{ #category : 'choosing' }
MrgPieceMerge >> chooseText: aString [
	"The string is the text of the piece, as it is in the file. An empty text removes the piece."

	self checkIsConflict.
	result := aString trimBoth ifEmpty: [ nil ] ifNotEmpty: [ self readPiece: aString ].
	choice := #text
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
MrgPieceMerge >> isSame: aPiece as: anotherPiece [

	^ aPiece sameAs: anotherPiece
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

{ #category : 'private' }
MrgPieceMerge >> readPiece: aString [

	self subclassResponsibility
]

{ #category : 'initialization' }
MrgPieceMerge >> setVersions: aTriple [

	super setVersions: aTriple.
	(result isNotNil and: [ versions isComplete ]) ifTrue: [ self mergeForm ]
]

{ #category : 'accessing' }
MrgPieceMerge >> textOf: aSide [
	"What the side has, as it is shown in a conflict."

	^ (self pieceOf: aSide) ifNil: [ '' ] ifNotNil: [ :piece | piece lines ]
]

{ #category : 'merging' }
MrgPieceMerge >> versionToKeep [

	^ versions chosenFor: outcome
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
