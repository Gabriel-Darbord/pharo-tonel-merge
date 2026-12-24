"
I merge three versions of a file that is not read as pieces: it is no Tonel file, or it is not understood, or a side does not have it. My versions are strings, or nil where there is no file. My result is a string, or nil when the file is removed.

When both sides have the file I try the merge of text, as Git does.

```smalltalk
| merge |
merge := MrgWholeFileMerge versions: (MrgTriple base: 'a<l>b<l>c<l>' expandMacros ours: 'A<l>b<l>c<l>' expandMacros theirs: 'a<l>b<l>C<l>' expandMacros).
{ merge outcome. merge result lines }
	"">>> #(#merged #('A' 'b' 'C'))""
```
"
Class {
	#name : 'MrgWholeFileMerge',
	#superclass : 'MrgMergeItem',
	#instVars : [
		'text'
	],
	#category : 'TonelMerge-Files',
	#package : 'TonelMerge',
	#tag : 'Files'
}

{ #category : 'choosing' }
MrgWholeFileMerge >> chooseText: aString [
	"The string is the whole file."

	self checkIsConflict.
	result := aString.
	choice := #text
]

{ #category : 'accessing' }
MrgWholeFileMerge >> conflictCountWith: markers [

	^ (self isConflict and: [ text isNotNil ])
		  ifTrue: [ text conflictCount max: 1 ]
		  ifFalse: [ super conflictCountWith: markers ]
]

{ #category : 'writing' }
MrgWholeFileMerge >> contentsWith: markers lineEnd: lineEnd [
	"A file that one side removed and the other changed stays as it was changed: this is what Git leaves too."

	self isConflict ifFalse: [ ^ result ].
	text ifNil: [ ^ versions ours ifNil: [ versions theirs ] ].
	text markers: markers.
	^ text contents
]

{ #category : 'accessing' }
MrgWholeFileMerge >> label [

	^ 'whole file'
]

{ #category : 'merging' }
MrgWholeFileMerge >> mergeInside [

	versions hasBothSides ifFalse: [ ^ self ].
	text := self textMerge.
	text hasConflicts ifFalse: [ self mergedInto: text contents ]
]

{ #category : 'private' }
MrgWholeFileMerge >> pieceOf: aSide [
	"The lines that are in no conflict are merged, whatever the side."

	^ (text isNil or: [ aSide = #base ])
		  ifTrue: [ super pieceOf: aSide ]
		  ifFalse: [ (self textMerge favor: aSide) contents ]
]

{ #category : 'merging' }
MrgWholeFileMerge >> textMerge [

	^ MrgTextMerge base: (versions base ifNil: [ '' ]) ours: versions ours theirs: versions theirs
]

{ #category : 'accessing' }
MrgWholeFileMerge >> textOf: aSide [

	^ (versions side: aSide) ifNil: [ '' ]
]
