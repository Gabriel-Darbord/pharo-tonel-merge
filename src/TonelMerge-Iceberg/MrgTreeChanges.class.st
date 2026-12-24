"
I compare the trees of three commits. I know the files that are not the same in the three, each path with a `MrgTriple` of its `MrgGitEntry`. A directory that is the same in the three has the same id, so I do not look into it, but for the paths of its files.

I also make a new tree from the one of a side: `treeFrom:with:` takes what is there after the merge at each path, or nil when there is nothing.

```smalltalk
| changes |
changes := MrgTreeChanges objects: (MrgGitObjects on: anIceRepository) trees: aTripleOfIds.
changes paths.
changes at: 'src/Foo/Foo.class.st'
```
"
Class {
	#name : 'MrgTreeChanges',
	#superclass : 'Object',
	#instVars : [
		'objects',
		'changes',
		'unchangedPaths'
	],
	#category : 'TonelMerge-Iceberg',
	#package : 'TonelMerge-Iceberg'
}

{ #category : 'instance creation' }
MrgTreeChanges class >> objects: aMrgGitObjects trees: aTriple [

	^ self new setObjects: aMrgGitObjects trees: aTriple
]

{ #category : 'accessing' }
MrgTreeChanges >> at: aPath [

	^ changes at: aPath
]

{ #category : 'comparing' }
MrgTreeChanges >> compare: entries at: aPath [
	"One name can be a file for one side and a directory for the other."

	| files directories |
	entries outcome = #unchanged ifTrue: [ ^ self noteUnchanged: entries ours at: aPath ].
	files := entries collect: [ :entry | entry isDirectory ifFalse: [ entry ] ].
	(files versions allSatisfy: [ :each | each isNil ]) ifFalse: [ changes at: aPath put: files ].
	directories := entries collect: [ :entry | entry isDirectory ifTrue: [ objects entriesOf: entry id ] ].
	(directories versions flatCollect: [ :names | names ifNil: [ #(  ) ] ifNotNil: [ names keys ] ] as: Set) do: [ :name |
		self compare: (directories collect: [ :names | names at: name ifAbsent: [ nil ] ]) at: (self path: name in: aPath) ]
]

{ #category : 'comparing' }
MrgTreeChanges >> noteUnchanged: anEntry at: aPath [

	anEntry isDirectory ifFalse: [
			unchangedPaths add: aPath.
			^ self ].
	(objects entriesOf: anEntry id) keysAndValuesDo: [ :name :entry | self noteUnchanged: entry at: (self path: name in: aPath) ]
]

{ #category : 'private' }
MrgTreeChanges >> path: aName in: aDirectory [

	^ aDirectory isEmpty
		  ifTrue: [ aName ]
		  ifFalse: [
				  String streamContents: [ :stream |
						  stream
							  << aDirectory;
							  << '/';
							  << aName ] ]
]

{ #category : 'accessing' }
MrgTreeChanges >> paths [

	^ changes keys
]

{ #category : 'writing' }
MrgTreeChanges >> put: anEntry at: aName in: names [
	"A directory with this name can only stay when no file takes its place."

	anEntry ifNotNil: [ ^ names at: aName put: anEntry ].
	names at: aName ifPresent: [ :entry | entry isDirectory ifFalse: [ names removeKey: aName ] ]
]

{ #category : 'writing' }
MrgTreeChanges >> putFiles: files at: aName in: names [

	| directory tree |
	directory := names at: aName ifAbsent: [ nil ].
	(directory isNotNil and: [ directory isDirectory not ]) ifTrue: [
			(files allSatisfy: [ :each | each isNil ]) ifTrue: [ ^ self ].
			MrgCommitError signal: ('<1s> is a file and a directory after the merge' expandMacrosWith: aName) ].
	tree := self treeFrom: (directory ifNotNil: [ directory id ]) with: files.
	tree ifNil: [ ^ names removeKey: aName ifAbsent: [ ] ].
	names at: aName put: (MrgGitEntry directory: tree)
]

{ #category : 'initialization' }
MrgTreeChanges >> setObjects: aMrgGitObjects trees: aTriple [

	objects := aMrgGitObjects.
	changes := Dictionary new.
	unchangedPaths := OrderedCollection new.
	self compare: (aTriple collect: [ :id | MrgGitEntry directory: id ]) at: ''
]

{ #category : 'writing' }
MrgTreeChanges >> treeFrom: aTreeId with: entries [
	"The entries go from the path of a file to what is there now, or nil. Answer the id of a tree like this one, with these files. It is nil when no file is left."

	| names below |
	names := aTreeId ifNil: [ Dictionary new ] ifNotNil: [ objects entriesOf: aTreeId ].
	below := Dictionary new.
	entries keysAndValuesDo: [ :path :entry |
			(path includes: $/)
				ifTrue: [ (below at: (path copyUpTo: $/) ifAbsentPut: [ Dictionary new ]) at: (path copyAfter: $/) put: entry ]
				ifFalse: [ self put: entry at: path in: names ] ].
	below keysAndValuesDo: [ :name :files | self putFiles: files at: name in: names ].
	^ names ifNotEmpty: [ objects writeTree: names ] ifEmpty: [ nil ]
]

{ #category : 'accessing' }
MrgTreeChanges >> unchangedPaths [
	"The files that are the same in the three trees."

	^ unchangedPaths
]
