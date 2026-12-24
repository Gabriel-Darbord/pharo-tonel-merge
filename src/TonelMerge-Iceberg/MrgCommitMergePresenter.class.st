"
I am the window for a `MrgCommitMerge`: its conflicts in a `MrgConflictsPresenter`, its warnings, the message of the commit, and a button that commits. The button works when somebody has chosen for each conflict. After the commit, the image has the merged code, and the branch has the new commit.

Nothing changes before that: to stop the merge, close the window.

```smalltalk
| repository branch |
repository := IceRepository registry detect: [ :each | each name = 'my-project' ].
branch := repository branchNamed: 'other'.
(MrgCommitMergePresenter on: (MrgCommitMerge of: branch into: repository)) open
```

`MrgIcebergMergeCommand` opens me from the window of Iceberg.
"
Class {
	#name : 'MrgCommitMergePresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'merge',
		'conflicts',
		'warnings',
		'message',
		'status',
		'commitButton'
	],
	#category : 'TonelMerge-Iceberg',
	#package : 'TonelMerge-Iceberg'
}

{ #category : 'committing' }
MrgCommitMergePresenter >> commit [

	| commit |
	commit := [ merge commitWithMessage: message text asString ]
		          on: MrgCommitError , IceError
		          do: [ :error | ^ status label: 'Not committed: ' , error messageText ].
	commitButton disable.
	status label: 'Committed: ' , commit shortId
]

{ #category : 'accessing' }
MrgCommitMergePresenter >> commitButton [

	^ commitButton
]

{ #category : 'accessing' }
MrgCommitMergePresenter >> conflicts [

	^ conflicts
]

{ #category : 'initialization' }
MrgCommitMergePresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 5;
		  add: conflicts;
		  add: 'Warnings: what the merge breaks without a conflict' expand: false;
		  add: warnings height: 80;
		  add: 'Message' expand: false;
		  add: message height: 60;
		  add: (SpBoxLayout newLeftToRight
				   add: status;
				   add: commitButton expand: false;
				   yourself)
		  expand: false;
		  yourself
]

{ #category : 'initialization' }
MrgCommitMergePresenter >> initializePresenters [

	conflicts := self instantiate: MrgConflictsPresenter on: merge.
	conflicts whenChosenDo: [ self refresh ].
	warnings := self newList.
	message := self newText.
	message text: merge message.
	status := self newLabel.
	commitButton := self newButton.
	commitButton
		label: 'Commit';
		iconName: #smallOk;
		action: [ self commit ]
]

{ #category : 'initialization' }
MrgCommitMergePresenter >> initializeWindow: aWindowPresenter [

	aWindowPresenter
		title: merge message;
		initialExtent: 900 @ 750
]

{ #category : 'accessing' }
MrgCommitMergePresenter >> message [

	^ message
]

{ #category : 'private' }
MrgCommitMergePresenter >> refresh [
	"A piece in conflict gives no warning, so the last choice can bring new ones."

	| left |
	left := merge conflicts size.
	commitButton enabled: left = 0.
	left = 0 ifFalse: [ ^ status label: 'Conflicts left: ' , left printString ].
	status label: 'No conflict is left.'.
	self refreshWarnings
]

{ #category : 'private' }
MrgCommitMergePresenter >> refreshWarnings [

	warnings items: (merge warnings collect: [ :each | each text ] as: Array)
]

{ #category : 'initialization' }
MrgCommitMergePresenter >> setModelBeforeInitialization: aCommitMerge [

	merge := aCommitMerge
]

{ #category : 'accessing' }
MrgCommitMergePresenter >> statusText [

	^ status label
]

{ #category : 'initialization' }
MrgCommitMergePresenter >> updatePresenter [

	self refresh.
	merge hasConflicts ifTrue: [ self refreshWarnings ]
]

{ #category : 'accessing' }
MrgCommitMergePresenter >> warningTexts [

	^ warnings items
]
