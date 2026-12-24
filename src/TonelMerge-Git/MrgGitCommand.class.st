"
I am what the script `bin/tonel-merge` asks of the image. The script does everything that is about Git; I read files, I merge, and I write files.

My directory is a new one that the script made for me. It has a file `options` with a line `name=value` for each of these:

- `style`, `size`, `base-label`, `ours-label`, `theirs-label`: how to write the markers;
- what my subclasses say.

I write in the directory, and nowhere else. `run` answers the exit status of the image. My messages are for the person who runs Git.

A command can do more after its work is complete, such as looking for warnings. Then it sets its `status` before: when there is no time for the rest, the work still counts.

```smalltalk
(MrgGitCommand named: 'driver') name
	"">>> #MrgDriverCommand""
```
"
Class {
	#name : 'MrgGitCommand',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'options',
		'messages',
		'status'
	],
	#category : 'TonelMerge-Git',
	#package : 'TonelMerge-Git'
}

{ #category : 'accessing' }
MrgGitCommand class >> commandName [

	self subclassResponsibility
]

{ #category : 'testing' }
MrgGitCommand class >> isAbstract [

	^ self == MrgGitCommand
]

{ #category : 'instance creation' }
MrgGitCommand class >> named: aString [
	"The class of the command that the script calls so, or nil."

	^ self allSubclasses detect: [ :each | each commandName = aString ] ifNone: [ nil ]
]

{ #category : 'instance creation' }
MrgGitCommand class >> on: aFileReference [

	^ self new setDirectory: aFileReference
]

{ #category : 'accessing' }
MrgGitCommand class >> optionsIn: aFileReference [
	"The options that the script wrote in this directory. A value holds bytes, with one character for each."

	| options text |
	options := Dictionary new.
	text := aFileReference / 'options' binaryReadStreamDo: [ :stream | stream upToEnd asString ].
	text linesDo: [ :line |
			| end |
			end := line indexOf: $=.
			end = 0 ifFalse: [ options at: (line first: end - 1) put: (line allButFirst: end) ] ].
	^ options
]

{ #category : 'private' }
MrgGitCommand >> bytesOf: aFileReference [

	^ aFileReference binaryReadStreamDo: [ :stream | stream upToEnd asString ]
]

{ #category : 'private' }
MrgGitCommand >> fileAt: aString [
	"The value is a path. It starts from my directory when it is not a full path."

	^ directory resolve: (self optionAt: aString) asByteArray utf8Decoded
]

{ #category : 'private' }
MrgGitCommand >> markers [

	| markers |
	markers := MrgConflictMarkers new.
	(self optionAt: 'style') ifNotNil: [ :style | markers style: style asSymbol ].
	(self optionAt: 'size') ifNotNil: [ :size | markers size: size asInteger ].
	markers
		baseLabel: (self optionAt: 'base-label');
		oursLabel: (self optionAt: 'ours-label');
		theirsLabel: (self optionAt: 'theirs-label').
	^ markers
]

{ #category : 'accessing' }
MrgGitCommand >> messages [

	^ messages
]

{ #category : 'private' }
MrgGitCommand >> optionAt: aString [
	"The value holds bytes, with one character for each. It is nil when the script did not give it."

	^ options at: aString ifAbsent: [ nil ]
]

{ #category : 'private' }
MrgGitCommand >> readMerge [
	"The files that a side changed are in three directories. The script lists all the Tonel files of the merge in `there`, and those that no side changed are in the root."

	| versions list changed |
	versions := MrgTriple
		            base: (MrgPackageFiles inDirectory: directory / 'base')
		            ours: (MrgPackageFiles inDirectory: directory / 'ours')
		            theirs: (MrgPackageFiles inDirectory: directory / 'theirs').
	changed := versions versions flatCollect: [ :texts | texts keys ] as: Set.
	list := directory / 'there'.
	list := list exists
		        ifTrue: [ (self bytesOf: list) lines collect: [ :path | path asByteArray utf8Decoded ] ]
		        ifFalse: [ #(  ) ].
	^ MrgPackageMerge
		  versions: versions
		  unchanged: (MrgUnchangedFiles paths: (list reject: [ :path | changed includes: path ]) read: [ :path | self textAt: path ])
]

{ #category : 'running' }
MrgGitCommand >> run [
	"Do the work, and answer the exit status of the image."

	self subclassResponsibility
]

{ #category : 'private' }
MrgGitCommand >> say: aString [
	"The string holds bytes, as the names of files do."

	messages add: aString
]

{ #category : 'private' }
MrgGitCommand >> sayWarnings: warnings [

	warnings do: [ :warning | self say: 'WARNING ' , warning textInBytes ]
]

{ #category : 'initialization' }
MrgGitCommand >> setDirectory: aFileReference [

	directory := aFileReference.
	messages := OrderedCollection new.
	options := self class optionsIn: aFileReference
]

{ #category : 'accessing' }
MrgGitCommand >> status [
	"The exit status as soon as the work is complete, and nil before. After this, `run` can still look for something to say."

	^ status
]

{ #category : 'private' }
MrgGitCommand >> textAt: aPath [
	"What the root has, or nil."

	| file |
	file := (self fileAt: 'root') resolve: aPath.
	^ file isFile ifTrue: [ self bytesOf: file ]
]

{ #category : 'private' }
MrgGitCommand >> write: aString in: aFileReference [
	"Writing over a file would leave the end of a longer one."

	aFileReference parent ensureCreateDirectory.
	aFileReference ensureDelete.
	aFileReference binaryWriteStreamDo: [ :stream | stream nextPutAll: aString asByteArray ]
]
