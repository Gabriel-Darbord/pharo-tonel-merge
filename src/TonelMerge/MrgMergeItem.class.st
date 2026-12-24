"
I am one thing that is merged as a whole: a piece of a class, or a file that is not read as pieces. I have the thing in its three versions, and I say what became of it.

My outcome is the one of `MrgTriple`, or `#merged` when my result comes from both sides. When it is `#conflict`, I have no result until somebody chooses: `choose:` takes a side, `chooseText:` takes a text, and `undoChoice` goes back. My reason says why, for a person.

`textOf:` gives what a side has, as text, so that a tool can show the three sides of any conflict in the same way.

```smalltalk
| merge |
merge := MrgWholeFileMerge versions: (MrgTriple base: 'one' ours: 'two' theirs: 'three').
{ merge isConflict. merge textOf: #ours. (merge choose: #theirs; isConflict). merge result }
	"">>> #(true 'two' false 'three')""
```
"
Class {
	#name : 'MrgMergeItem',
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
MrgMergeItem class >> versions: aTriple [

	^ self new setVersions: aTriple
]

{ #category : 'initialization' }
MrgMergeItem >> becomeConflict: aString [
	"Somebody who sees more than me found that my result is wrong."

	outcome := #conflict.
	reason := aString.
	result := nil
]

{ #category : 'merging' }
MrgMergeItem >> becomeMerged: aString [
	"Somebody who sees more than me knows that my result comes from both sides. A conflict has no result: to write it as merged would remove the piece."

	outcome = #conflict ifTrue: [ Error signal: self label , ' is a conflict' ].
	outcome := #merged.
	reason := aString
]

{ #category : 'private' }
MrgMergeItem >> checkIsConflict [

	outcome = #conflict ifFalse: [ Error signal: self label , ' is not a conflict' ]
]

{ #category : 'accessing' }
MrgMergeItem >> choice [
	"What was chosen for the conflict: a side, #text, or nil."

	^ choice
]

{ #category : 'choosing' }
MrgMergeItem >> choose: aSide [

	self checkIsConflict.
	result := self pieceOf: aSide.
	choice := aSide
]

{ #category : 'choosing' }
MrgMergeItem >> chooseText: aString [

	self subclassResponsibility
]

{ #category : 'accessing' }
MrgMergeItem >> conflictCountWith: markers [
	"How many times I write the markers."

	^ self isConflict
		  ifTrue: [ 1 ]
		  ifFalse: [ 0 ]
]

{ #category : 'writing' }
MrgMergeItem >> contentsWith: markers lineEnd: lineEnd [
	"My text in the merged file, with markers when I am in conflict."

	self subclassResponsibility
]

{ #category : 'testing' }
MrgMergeItem >> isConflict [
	"Answer whether somebody must still choose."

	^ outcome = #conflict and: [ choice isNil ]
]

{ #category : 'testing' }
MrgMergeItem >> isDefinition [

	^ false
]

{ #category : 'testing' }
MrgMergeItem >> isMerged [
	"Answer whether my result comes from both sides."

	^ outcome = #merged
]

{ #category : 'testing' }
MrgMergeItem >> isMethod [

	^ false
]

{ #category : 'testing' }
MrgMergeItem >> isSame: aVersion as: anotherVersion [

	^ aVersion = anotherVersion
]

{ #category : 'accessing' }
MrgMergeItem >> label [
	"What I merge, for a person."

	self subclassResponsibility
]

{ #category : 'initialization' }
MrgMergeItem >> mergeInside [
	"Both sides changed the piece. Send mergedInto: when that is no conflict."

	self subclassResponsibility
]

{ #category : 'initialization' }
MrgMergeItem >> mergedInto: aPiece [

	outcome := #merged.
	reason := nil.
	result := aPiece
]

{ #category : 'accessing' }
MrgMergeItem >> outcome [

	^ outcome
]

{ #category : 'accessing' }
MrgMergeItem >> pieceOf: aSide [
	"The piece to keep when this side is chosen. It has what could be merged, too."

	^ versions side: aSide
]

{ #category : 'printing' }
MrgMergeItem >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self label;
		space;
		nextPutAll: outcome;
		nextPut: $)
]

{ #category : 'accessing' }
MrgMergeItem >> reason [
	"Why this is a conflict, or what else than lines was merged, for a person. It can be nil."

	^ reason
]

{ #category : 'accessing' }
MrgMergeItem >> result [
	"The merged piece. It is nil when the piece is removed, and in a conflict nobody has chosen for."

	^ result
]

{ #category : 'initialization' }
MrgMergeItem >> setVersions: aTriple [

	versions := aTriple.
	outcome := versions outcomeWith: [ :one :other | self isSame: one as: other ].
	outcome = #conflict
		ifTrue: [
				reason := self usualReason.
				self mergeInside ]
		ifFalse: [ result := self versionToKeep ]
]

{ #category : 'accessing' }
MrgMergeItem >> textOf: aSide [
	"What the side has, as text. It is empty when the side has nothing."

	self subclassResponsibility
]

{ #category : 'choosing' }
MrgMergeItem >> undoChoice [

	self checkIsConflict.
	result := nil.
	choice := nil
]

{ #category : 'private' }
MrgMergeItem >> usualReason [

	versions base ifNil: [ ^ 'added on both sides' ].
	versions ours ifNil: [ ^ 'removed by us, changed by them' ].
	versions theirs ifNil: [ ^ 'changed by us, removed by them' ].
	^ 'changed on both sides'
]

{ #category : 'merging' }
MrgMergeItem >> versionToKeep [
	"The version of the side that changed it."

	^ versions side: (outcome = #theirs
			   ifTrue: [ #theirs ]
			   ifFalse: [ #ours ])
]

{ #category : 'accessing' }
MrgMergeItem >> versions [

	^ versions
]
