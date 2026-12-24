"
I am what a directory of a commit has under one name: the id of a Git object, and its mode. The mode says whether it is a file, a program, a link, a directory or another repository.

```smalltalk
| file program |
file := MrgGitEntry id: '2af553dce4793b2658a73be2091372b631823961' mode: 8r100644.
program := MrgGitEntry id: '2af553dce4793b2658a73be2091372b631823961' mode: 8r100755.
{ file isFile. program isFile. file isDirectory. file = program }
	"">>> #(true true false false)""
```
"
Class {
	#name : 'MrgGitEntry',
	#superclass : 'Object',
	#instVars : [
		'id',
		'mode'
	],
	#category : 'TonelMerge-Iceberg',
	#package : 'TonelMerge-Iceberg'
}

{ #category : 'instance creation' }
MrgGitEntry class >> directory: anId [

	^ self id: anId mode: 8r040000
]

{ #category : 'instance creation' }
MrgGitEntry class >> id: aString mode: anInteger [

	^ self new setId: aString mode: anInteger
]

{ #category : 'comparing' }
MrgGitEntry >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	^ self class = anObject class and: [ id = anObject id and: [ mode = anObject mode ] ]
]

{ #category : 'comparing' }
MrgGitEntry >> hash [

	^ id hash bitXor: mode hash
]

{ #category : 'accessing' }
MrgGitEntry >> id [

	^ id
]

{ #category : 'testing' }
MrgGitEntry >> isDirectory [

	^ mode = 8r040000
]

{ #category : 'testing' }
MrgGitEntry >> isFile [
	"Not a link, and not another repository."

	^ mode >> 12 = 8r10
]

{ #category : 'accessing' }
MrgGitEntry >> mode [

	^ mode
]

{ #category : 'printing' }
MrgGitEntry >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: (mode printStringRadix: 8);
		space;
		nextPutAll: id;
		nextPut: $)
]

{ #category : 'initialization' }
MrgGitEntry >> setId: aString mode: anInteger [

	id := aString.
	mode := anInteger
]
