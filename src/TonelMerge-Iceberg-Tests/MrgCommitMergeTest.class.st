"
I test the merge of a commit in the image: what the new commit has, what the branch and the work tree have after it, and when it is refused.
"
Class {
	#name : 'MrgCommitMergeTest',
	#superclass : 'MrgRepositoryTestCase',
	#category : 'TonelMerge-Iceberg-Tests',
	#package : 'TonelMerge-Iceberg-Tests'
}

{ #category : 'accessing' }
MrgCommitMergeTest >> foo [

	^ (self class environment classNamed: #MrgPlayFoo) new
]

{ #category : 'tests' }
MrgCommitMergeTest >> methodBodies: aCollection [
	"The change of a side: a class with the methods a, b and c, and a body for each."

	^ { ('src/MrgPlay/MrgPlayFoo.class.st'
	   ->
	   (self classNamed: 'MrgPlayFoo' methods: (#( 'a' 'b' 'c' ) with: aCollection collect: [ :selector :body | selector -> body ]))) }
]

{ #category : 'asserting' }
MrgCommitMergeTest >> shouldRefuse: aBlock because: aString [

	| head |
	head := repository headCommit id.
	self
		should: aBlock
		raise: MrgCommitError
		whoseDescriptionIncludes: aString
		description: aString.
	self assert: repository headCommit id equals: head
]

{ #category : 'tests' }
MrgCommitMergeTest >> testClassesOfTheOtherSide [
	"The image gets their new class, and the one that they removed goes."

	self
		base: { ('src/MrgPlay/MrgPlayOld.class.st' -> (self classNamed: 'MrgPlayOld' methods: #(  ))) }
		ours: (self methodBodies: #( '^ 1' '^ 1' '^ 1' ))
		theirs: {
				('src/MrgPlay/MrgPlayOld.class.st' -> nil).
				('src/MrgPlay/MrgPlayNew.class.st' -> (self classNamed: 'MrgPlayNew' methods: #(  ))) }.
	self assert: (self class environment includesKey: #MrgPlayOld).
	self merge commitWithMessage: 'Merge'.
	self deny: (self class environment includesKey: #MrgPlayOld).
	self assert: (self class environment includesKey: #MrgPlayNew).
	self assert: self foo a equals: 1
]

{ #category : 'tests' }
MrgCommitMergeTest >> testCommitWithAConflict [

	| merge commit |
	self
		base: (self methodBodies: #( '^ 1' '^ 1' '^ 1' ))
		ours: (self methodBodies: #( '^ 2' '^ 2' '^ 1' ))
		theirs: (self methodBodies: #( '^ 3' '^ 1' '^ 3' )).
	merge := self merge.
	self assert: (merge conflicts collect: [ :each | each label ] as: Array) equals: #( 'MrgPlayFoo>>#a' ).
	self shouldRefuse: [ merge commitWithMessage: 'Too early' ] because: 'conflicts'.
	merge conflicts first choose: #theirs.
	commit := merge commitWithMessage: merge message.
	self assert: commit ancestorIds asArray equals: {
			ours.
			theirs }.
	self assert: commit comment trimBoth equals: 'Merge other into mine'.
	self assert: repository headCommit equals: commit.
	self assert: repository head name equals: 'mine'.
	self assert: (self file: 'src/MrgPlay/MrgPlayFoo.class.st') equals: (self methodBodies: #( '^ 3' '^ 2' '^ 3' )) first value.
	self assert: (#( a b c ) collect: [ :each | self foo perform: each ]) equals: #( 3 2 3 ).
	self deny: repository isModified.
	self deny: merge hasChangedFiles.
	self assert: repository workingCopy referenceCommit equals: commit
]

{ #category : 'tests' }
MrgCommitMergeTest >> testOtherFiles [
	"What one side changed is taken as it is, whatever it is."

	| name bytes entries |
	name := String streamContents: [ :stream | stream << 'docs/' << 233 asCharacter << 't' << 233 asCharacter << '.md' ].
	bytes := ByteArray streamContents: [ :stream | 0 to: 255 do: [ :each | stream nextPut: each ] ].
	self
		base: {
				('README.md' -> 'one<l>two<l>three<l>four<l>five<l>' expandMacros).
				('old/deep/gone.txt' -> 'gone').
				('run.sh' -> 'one') }
		ours: { ('README.md' -> 'ONE<l>two<l>three<l>four<l>five<l>' expandMacros) }
		theirs: {
				('README.md' -> 'one<l>two<l>three<l>four<l>FIVE<l>' expandMacros).
				('old/deep/gone.txt' -> nil).
				('run.sh' -> (self entry: 'two' mode: 8r100755)).
				('new/picture.png' -> bytes asString).
				(name -> 'summer') }.
	self merge commitWithMessage: 'Merge'.
	self assert: (self file: 'README.md') equals: 'ONE<l>two<l>three<l>four<l>FIVE<l>' expandMacros.
	self deny: (directory / 'old' / 'deep' / 'gone.txt') exists.
	self assert: (self file: 'run.sh') equals: 'two'.
	self assert: (self file: 'new/picture.png') asByteArray equals: bytes.
	self assert: (self file: name) equals: 'summer'.
	entries := objects entriesOf: (objects treeOf: repository headCommit id).
	self deny: (entries includesKey: 'old').
	self assert: (entries at: 'run.sh') mode equals: 8r100755
]

{ #category : 'tests' }
MrgCommitMergeTest >> testRefusesAChangedImage [

	self
		base: (self methodBodies: #( '^ 1' '^ 1' '^ 1' ))
		ours: (self methodBodies: #( '^ 2' '^ 1' '^ 1' ))
		theirs: (self methodBodies: #( '^ 1' '^ 1' '^ 3' )).
	self foo class compile: 'b ^ 5' classified: 'playing'.
	self shouldRefuse: [ self merge ] because: 'the image has changes'.
	self assert: self foo b equals: 5
]

{ #category : 'tests' }
MrgCommitMergeTest >> testRefusesChangedFiles [

	| merge |
	self base: { ('README.md' -> 'one') } ours: { ('ours.txt' -> 'two') } theirs: { ('theirs.txt' -> 'three') }.
	merge := self merge.
	directory / 'README.md' writeStreamDo: [ :stream |
			stream truncate.
			stream << 'mine' ].
	self shouldRefuse: [ self merge ] because: 'some files have changes'.
	self shouldRefuse: [ merge commitWithMessage: 'Merge' ] because: 'some files have changes'.
	self assert: (self file: 'README.md') equals: 'mine'
]

{ #category : 'tests' }
MrgCommitMergeTest >> testRefusesToWriteOverAFile [

	| merge |
	self base: { ('README.md' -> 'one') } ours: { ('ours.txt' -> 'two') } theirs: { ('theirs.txt' -> 'three') }.
	directory / 'notes.txt' writeStreamDo: [ :stream | stream << 'mine' ].
	directory / 'theirs.txt' writeStreamDo: [ :stream | stream << 'mine' ].
	merge := self merge.
	self shouldRefuse: [ merge commitWithMessage: 'Merge' ] because: 'theirs.txt'.
	self assert: (self file: 'theirs.txt') equals: 'mine'.
	(directory / 'theirs.txt') delete.
	merge commitWithMessage: 'Merge'.
	self assert: (self file: 'theirs.txt') equals: 'three'.
	self assert: (self file: 'notes.txt') equals: 'mine'
]

{ #category : 'tests' }
MrgCommitMergeTest >> testRefusesWhatIsNotText [

	#( 'picture.png' 'src/data.st' ) do: [ :path |
			self
				base: { (path -> (String with: Character null)) }
				ours: { (path -> (String with: Character null with: $a)) }
				theirs: { (path -> (String with: Character null with: $b)) }.
			self shouldRefuse: [ self merge ] because: path , ', which is not text'.
			self
				tearDown;
				setUp ]
]

{ #category : 'tests' }
MrgCommitMergeTest >> testRefusesWhenTheBranchMoved [

	| merge |
	self base: { ('README.md' -> 'one') } ours: { ('ours.txt' -> 'two') } theirs: { ('theirs.txt' -> 'three') }.
	merge := self merge.
	self merge commitWithMessage: 'Merge'.
	self shouldRefuse: [ merge commitWithMessage: 'Merge again' ] because: 'another commit'
]

{ #category : 'tests' }
MrgCommitMergeTest >> testRefusesWhenThereIsNothingToMerge [

	self base: { ('README.md' -> 'one') } ours: { ('README.md' -> 'two') } theirs: { ('README.md' -> 'three') }.
	self branch: 'before' at: base.
	self shouldRefuse: [ MrgCommitMerge of: (repository branchNamed: 'before') into: repository ] because: 'already'.
	self branch: 'after' at: (self commit: { ('README.md' -> 'four') } asDictionary after: ours).
	self shouldRefuse: [ MrgCommitMerge of: (repository branchNamed: 'after') into: repository ] because: 'no commit of its own'
]

{ #category : 'tests' }
MrgCommitMergeTest >> testTonelFileThatIsNotText [
	"Only one side changed it, so there is nothing to merge in it."

	| data |
	data := [ :character | 'src/data.st' -> (String with: Character null with: character) ].
	self
		base: { (data value: $a) } , (self methodBodies: #( '^ 1' '^ 1' '^ 1' ))
		ours: (self methodBodies: #( '^ 2' '^ 1' '^ 1' ))
		theirs: { (data value: $b) } , (self methodBodies: #( '^ 1' '^ 1' '^ 3' )).
	self merge commitWithMessage: 'Merge'.
	self assert: (self file: 'src/data.st') equals: (data value: $b) value.
	self assert: (#( a b c ) collect: [ :each | self foo perform: each ]) equals: #( 2 1 3 )
]

{ #category : 'tests' }
MrgCommitMergeTest >> testWarnings [

	self
		base: (self methodBodies: #( '^ 1' '^ 1' '^ 1' ))
		ours: { ('src/MrgPlay/MrgPlayFoo.class.st' -> (self classNamed: 'MrgPlayFoo' methods: {
					  ('a' -> '^ 1').
					  ('b' -> '^ 1') })) }
		theirs: (self methodBodies: #( '^ self c' '^ 1' '^ 1' )).
	self
		assert: (self merge warnings collect: [ :each | each text ] as: Array)
		equals:
		#( 'src/MrgPlay/MrgPlayFoo.class.st:11: MrgPlayFoo>>#a calls #c, and we removed MrgPlayFoo>>#c from src/MrgPlay/MrgPlayFoo.class.st' )
]
