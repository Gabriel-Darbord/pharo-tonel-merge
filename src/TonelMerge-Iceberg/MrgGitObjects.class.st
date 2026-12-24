"
I read and write the objects of a Git repository, with the library that Iceberg has. I know them by their id, a string. To write an object changes no branch, no index and no file of the work tree: a commit that I write is there only for who knows its id.

```smalltalk
| objects tree readme |
objects := MrgGitObjects on: anIceRepository.
tree := objects treeOf: anIceRepository headCommit id.
readme := (objects entriesOf: tree) at: 'README.md'.
objects textOf: readme id
```

A text has one character for each byte.
"
Class {
	#name : 'MrgGitObjects',
	#superclass : 'Object',
	#instVars : [
		'repository'
	],
	#category : 'TonelMerge-Iceberg',
	#package : 'TonelMerge-Iceberg'
}

{ #category : 'instance creation' }
MrgGitObjects class >> on: anIceRepository [

	^ self new setRepository: anIceRepository
]

{ #category : 'reading' }
MrgGitObjects >> entriesOf: aTreeId [
	"From the names in this directory to their entries."

	| entries |
	entries := Dictionary new.
	repository handleLibgitError: [
			(LGitTree of: self handle fromId: (self idOf: aTreeId)) entries do: [ :each |
				entries at: each filename put: (MrgGitEntry id: each objectId hexString mode: each fileMode value) ] ].
	^ entries
]

{ #category : 'private' }
MrgGitObjects >> handle [

	^ repository repositoryHandle
]

{ #category : 'private' }
MrgGitObjects >> idOf: aString [

	^ LGitId fromHexString: aString
]

{ #category : 'initialization' }
MrgGitObjects >> setRepository: anIceRepository [

	repository := anIceRepository
]

{ #category : 'writing' }
MrgGitObjects >> signature [

	^ [ self handle defaultSignature ]
		  on: LGit_GIT_ENOTFOUND , LGit_GIT_ERROR
		  do: [ :error | IceGitUsernameOrEmailNotFound guessKind: error ifNot: [ error pass ] ]
]

{ #category : 'reading' }
MrgGitObjects >> textOf: aBlobId [

	repository handleLibgitError: [ ^ (LGitBlob of: self handle fromId: (self idOf: aBlobId)) binaryContents asString ]
]

{ #category : 'reading' }
MrgGitObjects >> treeOf: aCommitId [
	"The id of the tree of a commit."

	repository handleLibgitError: [ ^ (LGitCommit of: self handle fromHexString: aCommitId) tree id hexString ]
]

{ #category : 'writing' }
MrgGitObjects >> writeCommitOf: aTreeId parents: commitIds message: aString [
	"Answer the id of the commit. The author is the one that Git knows for this repository."

	repository handleLibgitError: [
			| builder signature |
			signature := self signature.
			builder := (LGitCommitBuilder of: self handle)
				           tree: (LGitTree of: self handle fromId: (self idOf: aTreeId));
				           parents: (commitIds collect: [ :each | LGitCommit of: self handle fromId: (self idOf: each) ] as: Array);
				           message: aString withUnixLineEndings;
				           author: signature;
				           committer: signature;
				           yourself.
			builder writeCommit.
			^ builder commitId hexString ]
]

{ #category : 'writing' }
MrgGitObjects >> writeText: aString [
	"Answer the id of the text."

	repository handleLibgitError: [ ^ (LGitBlob of: self handle fromExternalCollection: aString asByteArray) id hexString ]
]

{ #category : 'writing' }
MrgGitObjects >> writeTree: aDictionary [
	"From names to entries. Answer the id of the tree."

	repository handleLibgitError: [
			| builder |
			builder := (LGitTreeBuilder of: self handle)
				           createNew;
				           yourself.
			^ [
				  aDictionary keysAndValuesDo: [ :name :entry |
					  builder addEntryWithId: (self idOf: entry id) filename: name filemode: (LGitFilemodeEnum fromInteger: entry mode) ].
				  builder write hexString ] ensure: [ builder free ] ]
]
