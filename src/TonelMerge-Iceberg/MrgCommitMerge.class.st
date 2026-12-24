"
I merge a commit or a branch into the current branch of an Iceberg repository. The Tonel files are merged by `MrgPackageMerge`, and so are the other files that both sides changed. A file that one side changed is taken as it is.

```smalltalk
| merge |
merge := MrgCommitMerge of: (anIceRepository branchNamed: 'topic') into: anIceRepository.
merge openWithSpec. ""choose for each conflict, and push the button""
```

Without a window:

```smalltalk
merge conflicts do: [ :each | each choose: #ours ].
merge warnings. ""what is wrong without being a conflict""
merge commitWithMessage: 'Merge topic'
```

`commitWithMessage:` writes a commit with both parents. Then Iceberg moves the branch to it, as it does for a commit that it pulls: it writes the files and loads the packages that the image has. Before this, nothing changes in the repository nor in the image.

I signal a `MrgCommitError` when I cannot do it: the image or the files have changes that are not committed, there is nothing to merge, or both sides changed something that is not text.
"
Class {
	#name : 'MrgCommitMerge',
	#superclass : 'Object',
	#instVars : [
		'repository',
		'ours',
		'theirs',
		'base',
		'objects',
		'changes',
		'packageMerge',
		'name',
		'merged'
	],
	#category : 'TonelMerge-Iceberg',
	#package : 'TonelMerge-Iceberg'
}

{ #category : 'instance creation' }
MrgCommitMerge class >> of: aCommitish into: anIceRepository [
	"The commitish is a commit, a branch or a tag of Iceberg."

	^ self new setCommitish: aCommitish repository: anIceRepository
]

{ #category : 'checking' }
MrgCommitMerge >> checkNewFiles: entries [
	"Git does not know a file that somebody wrote and did not add. Iceberg would write over it."

	entries keysAndValuesDo: [ :path :entry |
			(entry isNil or: [ (changes paths includes: path) and: [ (changes at: path) ours isNotNil ] ]) ifFalse: [
					(repository location resolveString: path) exists ifTrue: [
						self refuse: ('the merge adds <1s>, and there is a file with this name that Git does not know' expandMacrosWith: path) ] ] ]
]

{ #category : 'checking' }
MrgCommitMerge >> checkRepository [
	"Iceberg writes the files of the new commit over the ones of the work tree, and loads them in the image."

	repository head isDetached ifTrue: [ self refuse: 'no branch is checked out' ].
	repository workingCopy referenceCommit = repository headCommit ifFalse: [
		self refuse: 'the image does not have the commit of the branch: see Repair in Iceberg' ].
	repository isModified ifTrue: [ self refuse: 'the image has changes that are not committed' ].
	self hasChangedFiles ifTrue: [ self refuse: 'some files have changes that are not committed' ]
]

{ #category : 'committing' }
MrgCommitMerge >> commitWithMessage: aString [
	"For Iceberg, the new commit is one that comes after the branch, like a commit that it pulls. So it only moves the branch, writes the files and loads the packages. Answer the commit."

	| commit |
	self checkRepository.
	repository headCommit = ours ifFalse: [ self refuse: 'the branch has another commit since the merge began' ].
	commit := repository lookupCommit: (self writeCommitWithMessage: aString).
	IceMerge new
		repository: repository;
		mergeCommit: commit;
		execute.
	^ commit
]

{ #category : 'accessing' }
MrgCommitMerge >> conflicts [

	^ packageMerge conflicts
]

{ #category : 'accessing' }
MrgCommitMerge >> conflictsWithPlaces [

	^ packageMerge conflictsWithPlaces
]

{ #category : 'checking' }
MrgCommitMerge >> findBase [

	base := ours commonAncestorWith: theirs.
	(base isNil or: [ base isNoCommit ]) ifTrue: [ self refuse: 'the two commits have no common ancestor' ].
	base = theirs ifTrue: [ self refuse: 'the branch has this commit already' ].
	base = ours ifTrue: [
		self refuse: 'the branch has no commit of its own, so there is nothing to merge: Iceberg can move it to this commit' ]
]

{ #category : 'checking' }
MrgCommitMerge >> hasChangedFiles [
	"Files that Git does not know do not count."

	| new |
	new := LGitStatusTypeEnum git_status_wt_new value | LGitStatusTypeEnum git_status_ignored value.
	repository handleLibgitError: [
			| changed |
			changed := false.
			repository repositoryHandle index allFilesStatusDo: [ :path :status :payload |
					(status bitClear: new) = 0 ifFalse: [ changed := true ].
					0 ].
			^ changed ]
]

{ #category : 'accessing' }
MrgCommitMerge >> hasConflicts [

	^ packageMerge hasConflicts
]

{ #category : 'initialization' }
MrgCommitMerge >> initialize [

	super initialize.
	merged := Set new
]

{ #category : 'testing' }
MrgCommitMerge >> isMerged: aPath [
	"Answer whether the versions of this file go through the merge. If not, the side that changed it has the result."

	^ merged includes: aPath
]

{ #category : 'merging' }
MrgCommitMerge >> mergeFiles [

	| versions |
	versions := MrgTriple base: Dictionary new ours: Dictionary new theirs: Dictionary new.
	changes paths select: [ :path | self needsMerge: path ] thenDo: [ :path |
			(self textsAt: path) ifNotNil: [ :texts |
					merged add: path.
					#( base ours theirs ) do: [ :side | (texts side: side) ifNotNil: [ :text | (versions side: side) at: path put: text ] ] ] ].
	packageMerge := MrgPackageMerge versions: versions unchanged: self unchangedFiles
]

{ #category : 'accessing' }
MrgCommitMerge >> message [
	"The one that Git writes."

	^ 'Merge <1s> into <2s>' expandMacrosWith: name with: repository head name
]

{ #category : 'committing' }
MrgCommitMerge >> modeAt: aPath [
	"The mode of a side that changed it. A class can have a file that nobody had."

	| modes |
	(changes paths includes: aPath) ifFalse: [ ^ 8r100644 ].
	modes := (changes at: aPath) collect: [ :entry | entry mode ].
	^ modes chosen ifNil: [ modes versions detect: [ :mode | mode isNotNil ] ]
]

{ #category : 'merging' }
MrgCommitMerge >> needsMerge: aPath [
	"A class can go from one Tonel file to another, so all of them go through the merge. For the other files, one side can be enough."

	| entries |
	entries := changes at: aPath.
	(entries versions allSatisfy: [ :entry | entry isNil or: [ entry isFile ] ]) ifTrue: [
		^ (aPath endsWith: '.st') or: [ entries outcome = #conflict ] ].
	entries outcome = #conflict ifTrue: [ self refuse: ('both sides changed <1s>, which is not a file' expandMacrosWith: aPath) ].
	^ false
]

{ #category : 'opening' }
MrgCommitMerge >> openWithSpec [

	^ (MrgCommitMergePresenter on: self) open
]

{ #category : 'accessing' }
MrgCommitMerge >> packageMerge [

	^ packageMerge
]

{ #category : 'printing' }
MrgCommitMerge >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self message;
		nextPut: $)
]

{ #category : 'checking' }
MrgCommitMerge >> refuse: aString [

	MrgCommitError signal: aString
]

{ #category : 'accessing' }
MrgCommitMerge >> repository [

	^ repository
]

{ #category : 'committing' }
MrgCommitMerge >> result [
	"What there is at each path that is not the same in the three versions: an entry, or nil."

	| entries |
	entries := Dictionary new.
	changes paths do: [ :path | entries at: path put: ((self isMerged: path) ifFalse: [ (changes at: path) chosen ]) ].
	packageMerge contents keysAndValuesDo: [ :path :text |
		entries at: path put: (MrgGitEntry id: (objects writeText: text) mode: (self modeAt: path)) ].
	^ entries
]

{ #category : 'initialization' }
MrgCommitMerge >> setCommitish: aCommitish repository: anIceRepository [

	repository := anIceRepository.
	ours := repository headCommit.
	theirs := aCommitish commit.
	name := aCommitish name.
	self
		checkRepository;
		findBase.
	objects := MrgGitObjects on: repository.
	changes := MrgTreeChanges
		           objects: objects
		           trees: ((MrgTriple base: base ours: ours theirs: theirs) collect: [ :commit | objects treeOf: commit id ]).
	self mergeFiles
]

{ #category : 'merging' }
MrgCommitMerge >> textsAt: aPath [
	"The versions of a file, or nil when it is not text and one side has the result. Git takes a file with a null byte for one that is no text. To merge its lines would destroy it."

	| entries texts |
	entries := changes at: aPath.
	texts := entries collect: [ :entry | objects textOf: entry id ].
	(texts versions noneSatisfy: [ :text | text isNotNil and: [ text includes: Character null ] ]) ifTrue: [ ^ texts ].
	entries outcome = #conflict ifTrue: [ self refuse: ('both sides changed <1s>, which is not text' expandMacrosWith: aPath) ].
	^ nil
]

{ #category : 'merging' }
MrgCommitMerge >> unchangedFiles [

	| tree |
	tree := ours fileSystem.
	^ MrgUnchangedFiles
		  paths: (changes unchangedPaths select: [ :path | path endsWith: '.st' ])
		  read: [ :path | (tree resolve: path) binaryReadStreamDo: [ :stream | stream upToEnd asString ] ]
]

{ #category : 'accessing' }
MrgCommitMerge >> warnings [

	^ packageMerge warnings
]

{ #category : 'committing' }
MrgCommitMerge >> writeCommitWithMessage: aString [
	"Answer the id of the commit. No branch has it yet."

	| entries tree |
	self hasConflicts ifTrue: [ self refuse: 'there are conflicts still' ].
	entries := self result.
	self checkNewFiles: entries.
	tree := changes treeFrom: (objects treeOf: ours id) with: entries.
	^ objects
		  writeCommitOf: (tree ifNil: [ objects writeTree: Dictionary new ])
		  parents: {
				  ours id.
				  theirs id }
		  message: aString
]
