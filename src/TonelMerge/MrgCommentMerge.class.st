"
I merge three versions of the comment of a class, as texts. A conflict is only around the lines that are in conflict, so its markers are inside the comment.

```smalltalk
| texts merge |
texts := #( 'a<l>b<l>c' 'A<l>b<l>c' 'a<l>b<l>C' ) collect: [ :each | '""<l><1s><l>""<l>Class { #name : #Foo }' expandMacrosWith: each expandMacros ].
merge := MrgTonelMerge base: texts first ours: texts second theirs: texts third.
{ merge hasConflicts. merge contents lines copyFrom: 2 to: 4 }
	"">>> #(false #('A' 'b' 'C'))""
```
"
Class {
	#name : 'MrgCommentMerge',
	#superclass : 'MrgPieceMerge',
	#instVars : [
		'text'
	],
	#category : 'TonelMerge-Merging',
	#package : 'TonelMerge',
	#tag : 'Merging'
}

{ #category : 'private' }
MrgCommentMerge >> commentIn: aString [
	"The comment that is all of the text, or nil."

	^ [ (self readPiece: aString) lead: self conflictLead ]
		  on: MrgTonelError
		  do: [ :error | nil ]
]

{ #category : 'accessing' }
MrgCommentMerge >> conflictCountWith: markers [

	self isConflict ifFalse: [ ^ 0 ].
	text ifNil: [ ^ 1 ].
	text markers: markers.
	^ text conflictCount
]

{ #category : 'accessing' }
MrgCommentMerge >> label [

	^ 'class comment'
]

{ #category : 'initialization' }
MrgCommentMerge >> mergeInside [

	text := self textMerge.
	text hasConflicts ifTrue: [ ^ self ].
	(self commentIn: text contents)
		ifNil: [
				text := nil.
				reason := 'changed on both sides, and the lines put together are not a comment' ]
		ifNotNil: [ :comment | self mergedInto: comment ]
]

{ #category : 'accessing' }
MrgCommentMerge >> pieceOf: aSide [
	"The lines that are in no conflict are merged, whatever the side."

	(text isNil or: [ aSide = #base or: [ versions isComplete not ] ]) ifTrue: [ ^ super pieceOf: aSide ].
	^ (self commentIn: (self textMerge favor: aSide) contents) ifNil: [ super pieceOf: aSide ]
]

{ #category : 'private' }
MrgCommentMerge >> readPiece: aString [

	^ (MrgTonelReader on: aString) readOnlyComment
]

{ #category : 'private' }
MrgCommentMerge >> textMerge [

	| texts |
	texts := versions collect: [ :comment | comment lines ].
	^ MrgTextMerge base: (texts base ifNil: [ '' ]) ours: (texts ours ifNil: [ '' ]) theirs: (texts theirs ifNil: [ '' ])
]

{ #category : 'writing' }
MrgCommentMerge >> writeConflictWith: markers lineEnd: lineEnd on: aStream [

	text ifNil: [ ^ super writeConflictWith: markers lineEnd: lineEnd on: aStream ].
	text markers: markers.
	text writeOn: aStream
]
