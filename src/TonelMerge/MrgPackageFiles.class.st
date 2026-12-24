"
I make a version for `MrgPackageMerge`: a dictionary, from the path of each Tonel file to its text. The texts hold bytes, with one character for each, as they are on the disk.

```smalltalk
(MrgPackageFiles ofPackageNamed: 'TonelMerge') includesKey: 'TonelMerge/MrgPackageFiles.class.st'
	"">>> true""
```
"
Class {
	#name : 'MrgPackageFiles',
	#superclass : 'Object',
	#category : 'TonelMerge-Files',
	#package : 'TonelMerge',
	#tag : 'Files'
}

{ #category : 'reading' }
MrgPackageFiles class >> inDirectory: aFileReference [
	"All the Tonel files under the directory, by their path in it."

	| texts |
	texts := Dictionary new.
	aFileReference exists ifFalse: [ ^ texts ].
	aFileReference allFiles select: [ :file | file extension = 'st' ] thenDo: [ :file |
			texts
				at: ('/' join: (file relativeTo: aFileReference) segments)
				put: (file binaryReadStreamDo: [ :stream | stream upToEnd asString ]) ].
	^ texts
]

{ #category : 'reading' }
MrgPackageFiles class >> ofPackageNamed: aString [
	"The files of a package as it is in this image."

	^ self ofSnapshot: (MCPackage named: aString) snapshot
]

{ #category : 'reading' }
MrgPackageFiles class >> ofSnapshot: aSnapshot [
	"The files that Tonel writes for a Monticello snapshot."

	| directory |
	directory := FileSystem memory root.
	(TonelWriter on: directory) writeSnapshot: aSnapshot.
	^ self inDirectory: directory
]
