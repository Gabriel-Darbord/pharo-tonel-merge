"
I am the pane of the inspector for a merge: the list of its conflicts, also the ones that somebody chose for, and the selected one in a `MrgConflictPresenter`. Inspect a `MrgPackageMerge`, a `MrgFileMerge` or a `MrgTonelMerge` to see me.

```smalltalk
| merge |
merge := MrgPackageMerge
	         base: { ('A/Foo.txt' -> 'one') } asDictionary
	         ours: { ('A/Foo.txt' -> 'two') } asDictionary
	         theirs: { ('A/Foo.txt' -> 'three') } asDictionary.
(MrgConflictsPresenter on: merge) rowsText
	"">>> #('A/Foo.txt: whole file, changed on both sides')""
```
"
Class {
	#name : 'MrgConflictsPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'conflicts',
		'table',
		'detail',
		'whenChosen'
	],
	#category : 'TonelMerge-UI',
	#package : 'TonelMerge-UI'
}

{ #category : 'initialization' }
MrgConflictsPresenter >> defaultLayout [

	^ SpPanedLayout newTopToBottom
		  positionOfSlider: 0.3;
		  add: table;
		  add: detail;
		  yourself
]

{ #category : 'accessing' }
MrgConflictsPresenter >> detail [

	^ detail
]

{ #category : 'initialization' }
MrgConflictsPresenter >> initialize [

	whenChosen := [ ].
	super initialize
]

{ #category : 'initialization' }
MrgConflictsPresenter >> initializePresenters [

	table := self newTable.
	table
		addColumn: (SpStringTableColumn title: 'File' evaluated: [ :each | each key ]);
		addColumn: (SpStringTableColumn title: 'What' evaluated: [ :each | each value label ]);
		addColumn: (SpStringTableColumn title: 'Conflict' evaluated: [ :each | each value reason ]);
		addColumn: (SpStringTableColumn title: 'Chosen' evaluated: [ :each | each value choice ifNil: [ '' ] ]);
		beResizable;
		items: conflicts;
		whenSelectionChangedDo: [ :selection | detail item: (selection selectedItem ifNotNil: [ :each | each value ]) ].
	detail := self instantiate: MrgConflictPresenter.
	detail whenChosenDo: [
			table refresh.
			whenChosen value ]
]

{ #category : 'accessing' }
MrgConflictsPresenter >> rowsText [
	"What the list says, a string for each conflict."

	^ conflicts
		  collect: [ :each | '<1s>: <2s>, <3s>' expandMacrosWith: each key with: each value label with: each value reason ]
		  as: Array
]

{ #category : 'initialization' }
MrgConflictsPresenter >> setModelBeforeInitialization: aMerge [

	conflicts := aMerge conflictsWithPlaces
]

{ #category : 'accessing' }
MrgConflictsPresenter >> table [

	^ table
]

{ #category : 'initialization' }
MrgConflictsPresenter >> updatePresenter [

	conflicts ifNotEmpty: [ table selectFirst ]
]

{ #category : 'events' }
MrgConflictsPresenter >> whenChosenDo: aBlock [
	"Evaluate the block when somebody chooses for a conflict, or undoes it."

	whenChosen := aBlock
]
