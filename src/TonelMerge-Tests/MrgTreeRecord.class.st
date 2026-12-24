"
I am a merge of a real repository, with all the Tonel files that its two sides changed. `scripts/record-trees.sh` makes my directory. I do the merge again with `MrgPackageMerge`, and I compare the result with the one of Git and with what people committed.

```smalltalk
(MrgTreeRecord recordsIn: FileSystem memory root) isEmpty
	"">>> true""
```

On a real one, the merges where Git and I do not say the same:

```smalltalk
(MrgTreeRecord recordsIn: '/some/output' asFileReference) select: [ :record | record isCleanForGit and: [ record differencesWithGit notEmpty ] ]
```
"
Class {
	#name : 'MrgTreeRecord',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'merge',
		'status'
	],
	#category : 'TonelMerge-Tests-Support',
	#package : 'TonelMerge-Tests',
	#tag : 'Support'
}

{ #category : 'instance creation' }
MrgTreeRecord class >> on: aFileReference [

	^ self new setDirectory: aFileReference
]

{ #category : 'instance creation' }
MrgTreeRecord class >> recordsIn: aFileReference [

	^ aFileReference directories select: [ :each | (each / 'status') exists ] thenCollect: [ :each | self on: each ]
]

{ #category : 'comparing' }
MrgTreeRecord >> differencesWithGit [
	"The paths of the files that are not the same."

	^ self pathsNotIn: self git
]

{ #category : 'comparing' }
MrgTreeRecord >> differencesWithPeople [

	^ self pathsNotIn: self people
]

{ #category : 'reporting' }
MrgTreeRecord >> faults [
	"What is not the same where Git has no conflict: my conflicts, and the paths of the other files."

	self isCleanForGit ifFalse: [ ^ #(  ) ].
	^ (self merge conflicts collect: [ :conflict | conflict label ] as: Array) , self differencesWithGit
]

{ #category : 'accessing' }
MrgTreeRecord >> git [

	^ MrgPackageFiles inDirectory: directory / 'git'
]

{ #category : 'testing' }
MrgTreeRecord >> isCleanForGit [

	^ status = 0
]

{ #category : 'accessing' }
MrgTreeRecord >> merge [

	^ merge ifNil: [
		  merge := MrgPackageMerge fromDirectories: directory / 'base' ours: directory / 'ours' theirs: directory / 'theirs' ]
]

{ #category : 'accessing' }
MrgTreeRecord >> moved [
	"The files that have not the same path on each side."

	^ self merge files select: [ :file | (file paths versions copyWithout: nil) asSet size > 1 ]
]

{ #category : 'accessing' }
MrgTreeRecord >> name [

	^ directory basename first: 10
]

{ #category : 'private' }
MrgTreeRecord >> pathsNotIn: expected [

	| contents |
	contents := self merge contents.
	^ (contents keys , expected keys) asSet asArray sorted select: [ :path |
		  (contents at: path ifAbsent: [ nil ]) ~= (expected at: path ifAbsent: [ nil ]) ]
]

{ #category : 'accessing' }
MrgTreeRecord >> people [

	^ MrgPackageFiles inDirectory: directory / 'people'
]

{ #category : 'printing' }
MrgTreeRecord >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self name;
		nextPut: $)
]

{ #category : 'initialization' }
MrgTreeRecord >> setDirectory: aFileReference [

	directory := aFileReference.
	status := (directory / 'status') contents trimBoth asInteger
]
