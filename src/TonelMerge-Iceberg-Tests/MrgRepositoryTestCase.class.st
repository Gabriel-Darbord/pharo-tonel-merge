"
I make a Git repository in a temporary directory, with a branch for each side, and I load its package in the image. My subclasses say what the sides change. After a test, the directory and the package are gone.

The branch `mine` is checked out, and the branch `other` has the commit to merge. A side is a dictionary from paths to texts, or nil for a file that the side deletes.
"
Class {
	#name : 'MrgRepositoryTestCase',
	#superclass : 'TestCase',
	#instVars : [
		'directory',
		'repository',
		'objects',
		'base',
		'ours',
		'theirs'
	],
	#category : 'TonelMerge-Iceberg-Tests',
	#package : 'TonelMerge-Iceberg-Tests'
}

{ #category : 'testing' }
MrgRepositoryTestCase class >> isAbstract [

	^ self == MrgRepositoryTestCase
]

{ #category : 'running' }
MrgRepositoryTestCase >> base: baseFiles ours: ourFiles theirs: theirFiles [
	"Each side is what it changes."

	| project handle |
	project := {
		           ('.project' -> '{ ''srcDirectory'' : ''src'' }').
		           ('src/.properties' -> '{ #format : #tonel }').
		           ('src/MrgPlay/package.st' -> 'Package { #name : #MrgPlay }') } asDictionary.
	base := self commit: project , baseFiles asDictionary after: nil.
	ours := self commit: ourFiles asDictionary after: base.
	theirs := self commit: theirFiles asDictionary after: base.
	self
		branch: 'other' at: theirs;
		branch: 'mine' at: ours.
	handle := repository repositoryHandle.
	handle
		setHead: (handle lookupLocalBranch: 'mine');
		resetHardTo: (LGitCommit of: handle fromHexString: ours).
	repository := IceRepositoryCreator new
		              location: directory;
		              createRepository.
	repository register.
	repository workingCopy loadAllPackages
]

{ #category : 'running' }
MrgRepositoryTestCase >> branch: aName at: aCommitId [

	repository repositoryHandle createBranch: aName targetId: (LGitId fromHexString: aCommitId) force: true
]

{ #category : 'accessing' }
MrgRepositoryTestCase >> classNamed: aName methods: aCollection [
	"A Tonel file, with a method for each source: a selector and a body."

	^ String streamContents: [ :stream |
			  stream
			  <<
				  ('Class {<l><t>#name : ''<1s>'',<l><t>#superclass : ''Object'',<l><t>#category : ''MrgPlay'',<l><t>#package : ''MrgPlay''<l>}<l>'
					   expandMacrosWith: aName).
			  aCollection do: [ :each |
					  stream
					  <<
					  ('<l>{ #category : ''playing'' }<l><1s> %>%> <2s> [<l><l><t><3s><l>]<l>'
						   expandMacrosWith: aName
						   with: each key
						   with: each value) ] ]
]

{ #category : 'running' }
MrgRepositoryTestCase >> commit: files after: aCommitId [
	"Answer the id of a commit with these files, and the other ones of the commit before."

	| entries tree |
	entries := files collect: [ :text |
			           text ifNotNil: [
					           text isString
						           ifTrue: [ self entry: text mode: 8r100644 ]
						           ifFalse: [ text ] ] ].
	tree := aCommitId ifNil: [ objects writeTree: Dictionary new ] ifNotNil: [ objects treeOf: aCommitId ].
	^ objects
		  writeCommitOf:
		  ((MrgTreeChanges objects: objects trees: (MrgTriple base: tree ours: tree theirs: tree)) treeFrom: tree with: entries)
		  parents: (aCommitId ifNil: [ #(  ) ] ifNotNil: [ { aCommitId } ])
		  message: 'Some change'
]

{ #category : 'running' }
MrgRepositoryTestCase >> entry: aString mode: anInteger [

	^ MrgGitEntry id: (objects writeText: aString) mode: anInteger
]

{ #category : 'accessing' }
MrgRepositoryTestCase >> file: aPath [
	"The bytes on the disk."

	^ (directory resolveString: aPath) binaryReadStreamDo: [ :stream | stream upToEnd asString ]
]

{ #category : 'accessing' }
MrgRepositoryTestCase >> merge [

	^ MrgCommitMerge of: (repository branchNamed: 'other') into: repository
]

{ #category : 'running' }
MrgRepositoryTestCase >> setUp [

	super setUp.
	directory := FileReference newTempFilePrefix: 'tonel-merge' suffix: ''.
	directory ensureCreateDirectory.
	(LGitRepository on: directory)
		init;
		free.
	self writeAuthor.
	repository := IceLibgitRepository new
		              location: directory;
		              yourself.
	objects := MrgGitObjects on: repository
]

{ #category : 'running' }
MrgRepositoryTestCase >> tearDown [

	repository ifNotNil: [
			repository
				forget;
				free ].
	self packageOrganizer packageNamed: 'MrgPlay' ifPresent: [ :package | package removeFromSystem ].
	directory ifNotNil: [ directory ensureDeleteAll ].
	super tearDown
]

{ #category : 'running' }
MrgRepositoryTestCase >> writeAuthor [
	"I write the file myself: Pharo 13 frees a configuration of libgit with the function for another kind of object, and that breaks the memory of the process. Git for Windows changes line ends, if nobody says no."

	directory / '.git' / 'config' writeStreamDo: [ :stream |
			stream
				setToEnd;
				nextPutAll: (String lf join: #( '[user]' '	name = Somebody' '	email = somebody@example.org' '[core]' '	autocrlf = false'
						    '' )) ]
]
