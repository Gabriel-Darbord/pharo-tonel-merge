"
I am one file of a merge that was done in the past: its three versions, what Git makes of them, what people committed, and what `MrgTonelMerge` makes of them.

My verdict is a pair: what Git says, `#clean` or `#conflict`, and what the merge by methods says:

- `#same`: no conflict, with the bytes of Git, or of the people when Git had a conflict;
- `#different`: no conflict, with other bytes;
- `#conflict`;
- `#refused`: a version is no Tonel file that can be read.

```smalltalk
| record |
record := MrgHistoryRecord new.
record setVersions: (MrgTriple base: 'Class { #name : #A }' ours: 'Class { #name : #A }' theirs: 'Class { #name : #B }') git: 'Class { #name : #B }' conflicts: 0.
record verdict
	"">>> #(#clean #same)""
```
"
Class {
	#name : 'MrgHistoryRecord',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'versions',
		'git',
		'people',
		'path',
		'gitConflicts',
		'merge',
		'refusal'
	],
	#category : 'TonelMerge-Tests-Support',
	#package : 'TonelMerge-Tests',
	#tag : 'Support'
}

{ #category : 'instance creation' }
MrgHistoryRecord class >> readFrom: aFileReference [

	^ self new
		  readFrom: aFileReference;
		  yourself
]

{ #category : 'private' }
MrgHistoryRecord >> bytesOf: aString [

	| file |
	file := directory / aString.
	file exists ifFalse: [ ^ nil ].
	^ file binaryReadStreamDo: [ :stream | stream contents asString ]
]

{ #category : 'reporting' }
MrgHistoryRecord >> difference [
	"The patch from what is expected to my result."

	^ (MrgPatch from: { (path -> (self expected ifNil: [ '' ])) } asDictionary to: { (path -> self merge contents) } asDictionary)
		  contents
]

{ #category : 'accessing' }
MrgHistoryRecord >> directory [

	^ directory
]

{ #category : 'reporting' }
MrgHistoryRecord >> expected [
	"What my result is compared with: the merge of Git, or what people committed when Git had a conflict."

	^ gitConflicts = 0
		  ifTrue: [ git ]
		  ifFalse: [ people ]
]

{ #category : 'reporting' }
MrgHistoryRecord >> faults [
	"What is wrong in my result, whatever people committed. A conflict is no fault, but where Git has none."

	| faults check |
	faults := OrderedCollection new.
	(gitConflicts = 0 and: [ self ownVerdict ~= #same ]) ifTrue: [ faults add: 'not as Git' ].
	(self merge isNil or: [ merge hasConflicts ]) ifTrue: [ ^ faults ].
	check := MrgMergeCheck on: merge.
	^ faults
		  addAll: check faults;
		  addAll: check methodsThatDoNotCompile;
		  yourself
]

{ #category : 'accessing' }
MrgHistoryRecord >> git [

	^ git
]

{ #category : 'accessing' }
MrgHistoryRecord >> gitConflicts [

	^ gitConflicts
]

{ #category : 'testing' }
MrgHistoryRecord >> isTonel [
	"The .st files of FileTree hold one method each."

	^ (path endsWith: '.st') and: [ (path includesSubstring: '.package/') not ]
]

{ #category : 'accessing' }
MrgHistoryRecord >> merge [
	"The merge by methods, or nil when a version is refused."

	(merge isNil and: [ refusal isNil ]) ifTrue: [
			[ merge := MrgTonelMerge base: versions base ours: versions ours theirs: versions theirs ]
				on: MrgTonelError
				do: [ :error | refusal := error messageText ] ].
	^ merge
]

{ #category : 'reporting' }
MrgHistoryRecord >> name [
	"The start of the merge commit, and the number of the file in it."

	^ (directory parent basename first: 10) , '-' , directory basename
]

{ #category : 'private' }
MrgHistoryRecord >> ownVerdict [

	self merge ifNil: [ ^ #refused ].
	merge hasConflicts ifTrue: [ ^ #conflict ].
	^ merge contents = self expected
		  ifTrue: [ #same ]
		  ifFalse: [ #different ]
]

{ #category : 'accessing' }
MrgHistoryRecord >> path [

	^ path
]

{ #category : 'accessing' }
MrgHistoryRecord >> people [

	^ people
]

{ #category : 'printing' }
MrgHistoryRecord >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: path asString;
		nextPut: $)
]

{ #category : 'initialization' }
MrgHistoryRecord >> readFrom: aFileReference [

	directory := aFileReference.
	path := (directory / 'path') contents.
	people := self bytesOf: 'people'.
	self
		setVersions: (MrgTriple base: (self bytesOf: 'base') ours: (self bytesOf: 'ours') theirs: (self bytesOf: 'theirs'))
		git: (self bytesOf: 'git')
		conflicts: (directory / 'status') contents trimBoth asInteger
]

{ #category : 'accessing' }
MrgHistoryRecord >> refusal [

	^ refusal
]

{ #category : 'reporting' }
MrgHistoryRecord >> report [
	"What is in conflict or refused, what was merged inside, and the difference with what was expected."

	^ String streamContents: [ :stream |
			  stream
				  nextPutAll: '# ';
				  nextPutAll: path;
				  lf.
			  self merge
				  ifNil: [
						  stream
							  nextPutAll: '# refused: ';
							  nextPutAll: refusal;
							  lf ]
				  ifNotNil: [
						  self reportPiecesOn: stream.
						  self expected
							  ifNil: [
									  stream
										  nextPutAll: '# the people committed no such file';
										  lf ]
							  ifNotNil: [ stream nextPutAll: self difference ] ] ]
]

{ #category : 'reporting' }
MrgHistoryRecord >> reportPiecesOn: aStream [

	merge pieces select: [ :piece | piece isConflict or: [ piece isMerged ] ] thenDo: [ :piece |
			aStream
				nextPutAll: '# ';
				nextPutAll: piece outcome;
				space;
				nextPutAll: piece label.
			piece reason ifNotNil: [ :reason |
					aStream
						nextPutAll: ': ';
						nextPutAll: reason ].
			aStream lf ]
]

{ #category : 'initialization' }
MrgHistoryRecord >> setVersions: aTriple git: aString conflicts: anInteger [

	versions := aTriple.
	git := aString.
	gitConflicts := anInteger
]

{ #category : 'accessing' }
MrgHistoryRecord >> verdict [

	^ {
		  (gitConflicts = 0
			   ifTrue: [ #clean ]
			   ifFalse: [ #conflict ]).
		  self ownVerdict }
]

{ #category : 'accessing' }
MrgHistoryRecord >> versions [

	^ versions
]
