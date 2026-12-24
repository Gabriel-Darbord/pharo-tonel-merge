"
I am a patch in the format of Git: what changed in some files. I can be made from two versions of the files, read from a text that `git diff` wrote, written for `git apply`, and applied.

Files are a dictionary from a path to a text. A text has one character for each byte, as `ByteArray>>#asString` answers it.

```smalltalk
| old new patch |
old := { 'a.txt' -> 'one' } asDictionary.
new := { 'a.txt' -> 'two'. 'b.txt' -> 'three' } asDictionary.
patch := MrgPatch from: old to: new.
{ (patch applyTo: old) = new. (MrgPatch readFrom: patch contents) contents = patch contents }
	"">>> #(true true)""
```

What was read is written again with the same bytes, but for the text before the first file, such as the message of a mail.

I do not know binary patches, nor the combined ones Git shows for a merge.
"
Class {
	#name : 'MrgPatch',
	#superclass : 'Object',
	#instVars : [
		'filePatches'
	],
	#category : 'TextMerge-Patch',
	#package : 'TextMerge',
	#tag : 'Patch'
}

{ #category : 'instance creation' }
MrgPatch class >> filePatches: aCollection [

	^ self new setFilePatches: aCollection
]

{ #category : 'instance creation' }
MrgPatch class >> from: oldFiles to: newFiles [
	"The files are dictionaries from a path to a text."

	| paths |
	paths := (oldFiles keys asSet
		          addAll: newFiles keys;
		          yourself) sorted.
	^ self filePatches: (paths
			   select: [ :path | (oldFiles at: path ifAbsent: [ nil ]) ~= (newFiles at: path ifAbsent: [ nil ]) ]
			   thenCollect: [ :path |
			   MrgFilePatch path: path from: (oldFiles at: path ifAbsent: [ nil ]) to: (newFiles at: path ifAbsent: [ nil ]) ])
]

{ #category : 'instance creation' }
MrgPatch class >> readFrom: aString [

	^ (MrgPatchReader on: aString) read
]

{ #category : 'applying' }
MrgPatch >> applyTo: files [
	"Answer a new dictionary from paths to texts, and leave the one given as it is."

	| result |
	result := files copy.
	filePatches do: [ :each |
			| text |
			text := each oldPath
				        ifNil: [ '' ]
				        ifNotNil: [ :path | files at: path ifAbsent: [ MrgPatchError signal: 'No such file: ' , path ] ].
			(each oldPath isNil and: [ files includesKey: each newPath ]) ifTrue: [
				MrgPatchError signal: 'The file is already there: ' , each newPath ].
			(each oldPath isNotNil and: [ each isCopy not ]) ifTrue: [ result removeKey: each oldPath ifAbsent: [ ] ].
			text := each applyTo: text.
			each newPath ifNotNil: [ :path | result at: path put: text ] ].
	^ result
]

{ #category : 'accessing' }
MrgPatch >> contents [

	^ String streamContents: [ :stream | filePatches do: [ :each | each writeOn: stream ] ]
]

{ #category : 'accessing' }
MrgPatch >> filePatches [

	^ filePatches
]

{ #category : 'testing' }
MrgPatch >> isEmpty [

	^ filePatches isEmpty
]

{ #category : 'initialization' }
MrgPatch >> setFilePatches: aCollection [

	filePatches := aCollection asOrderedCollection
]
