"
I am *Merge by methods* in the menu of a repository, in the window of Iceberg. I ask for a branch, and open a `MrgCommitMergePresenter` for the merge of this branch into the one of the repository.

Iceberg finds me with the pragma `extensionCommands`: see `tonelMergeCommandsWith:forRootGroup:` of the class side of `IceTipRepositoriesBrowser`. Its own command, *Merge to current*, is still there.

```smalltalk
MrgIcebergMergeCommand defaultName
	"">>> 'Merge by methods'""
```
"
Class {
	#name : 'MrgIcebergMergeCommand',
	#superclass : 'IceTipRepositoryCommand',
	#category : 'TonelMerge-Iceberg',
	#package : 'TonelMerge-Iceberg'
}

{ #category : 'default' }
MrgIcebergMergeCommand class >> defaultDescription [

	^ 'Merge a branch into your current branch, method by method, and choose for each conflict.'
]

{ #category : 'default' }
MrgIcebergMergeCommand class >> defaultName [

	^ 'Merge by methods'
]

{ #category : 'executing' }
MrgIcebergMergeCommand >> branches [
	"The ones to choose from, also of the remotes."

	^ (self repository allBranches reject: [ :each | each isHead ]) sorted: #name ascending
]

{ #category : 'testing' }
MrgIcebergMergeCommand >> canBeExecuted [

	^ self isRepositoryOperational
]

{ #category : 'executing' }
MrgIcebergMergeCommand >> execute [

	| branch |
	branch := self application newSelect
		          title: 'Merge into ' , self repository head name;
		          items: self branches;
		          display: [ :each | each name ];
		          openModal.
	branch ifNotNil: [ self merge: branch ]
]

{ #category : 'accessing' }
MrgIcebergMergeCommand >> iconName [

	^ #merge
]

{ #category : 'executing' }
MrgIcebergMergeCommand >> merge: aBranch [
	"Answer the presenter of the window, or nil when this merge is refused."

	self withErrorHandlingDo: [
			| merge |
			merge := [ MrgCommitMerge of: aBranch into: self repository ]
				         on: MrgCommitError
				         do: [ :error |
						         self context alert: error messageText.
						         ^ nil ].
			^ (MrgCommitMergePresenter newApplication: self application model: merge)
				  open;
				  yourself ]
]
