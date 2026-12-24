"
I test the window for the merge of a commit, and its command in the menu of Iceberg. No window is open but in one test.
"
Class {
	#name : 'MrgCommitMergePresenterTest',
	#superclass : 'MrgRepositoryTestCase',
	#category : 'TonelMerge-Iceberg-Tests',
	#package : 'TonelMerge-Iceberg-Tests'
}

{ #category : 'accessing' }
MrgCommitMergePresenterTest >> repositories [
	"The window of Iceberg asks for the repositories to show. It still listens for some time after it is closed, when this test has no repository any more."

	^ repository ifNil: [ #(  ) ] ifNotNil: [ { repository } ]
]

{ #category : 'running' }
MrgCommitMergePresenterTest >> setUp [
	"A conflict in a, and a call to c that they add and we break."

	| version |
	super setUp.
	version := [ :methods | { ('src/MrgPlay/MrgPlayFoo.class.st' -> (self classNamed: 'MrgPlayFoo' methods: methods)) } ].
	self
		base: (version value: {
					 ('a' -> '^ 1').
					 ('b' -> '^ 1').
					 ('c' -> '^ 1') })
		ours: (version value: {
					 ('a' -> '^ 2').
					 ('b' -> '^ 1') })
		theirs: (version value: {
					 ('a' -> '^ self c').
					 ('b' -> '^ 1').
					 ('c' -> '^ 1') })
]

{ #category : 'tests' }
MrgCommitMergePresenterTest >> testChooseAndCommit [

	| presenter |
	presenter := MrgCommitMergePresenter on: self merge.
	self deny: presenter commitButton isEnabled.
	self assert: presenter statusText equals: 'Conflicts left: 1'.
	self assertEmpty: presenter warningTexts.
	presenter conflicts detail choose: #theirs.
	self assert: presenter commitButton isEnabled.
	self assert: presenter warningTexts size equals: 1.
	presenter conflicts detail undoChoice.
	self deny: presenter commitButton isEnabled.
	presenter conflicts detail choose: #ours.
	self assertEmpty: presenter warningTexts.
	self assert: presenter message text equals: 'Merge other into mine'.
	presenter message text: 'My own words'.
	presenter commitButton performAction.
	self assert: presenter statusText equals: 'Committed: ' , repository headCommit shortId.
	self deny: presenter commitButton isEnabled.
	self assert: repository headCommit comment trimBoth equals: 'My own words'.
	self assert: repository headCommit ancestorIds asArray equals: {
			ours.
			theirs }
]

{ #category : 'tests' }
MrgCommitMergePresenterTest >> testCommandOfIceberg [

	| browser command window |
	browser := IceTipRepositoriesBrowser newOnRepositoryProvider: self.
	browser open.
	[
		browser projectsPanelRepositoryList selectIndex: 1.
		command := (browser rootCommandsGroup / browser class selectionCommandGroupName commandOrGroupNamed:
			            MrgIcebergMergeCommand defaultName) decoratedCommand.
		self assert: command canBeExecuted.
		self assert: (command branches collect: [ :each | each name ] as: Array) equals: #( 'other' ).
		window := (command merge: (repository branchNamed: 'other')) window.
		self assert: window title equals: 'Merge other into mine' ] ensure: [
			window ifNotNil: [ window close ].
			browser window close ]
]

{ #category : 'tests' }
MrgCommitMergePresenterTest >> testSaysWhyItDoesNotCommit [

	| presenter |
	presenter := MrgCommitMergePresenter on: self merge.
	presenter conflicts detail choose: #ours.
	directory / '.project' writeStreamDo: [ :stream | stream << ' ' ].
	presenter commitButton performAction.
	self assert: presenter statusText equals: 'Not committed: some files have changes that are not committed'.
	self assert: repository headCommit id equals: ours
]
