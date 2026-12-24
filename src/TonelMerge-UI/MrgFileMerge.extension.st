Extension { #name : 'MrgFileMerge' }

{ #category : '*TonelMerge-UI' }
MrgFileMerge >> conflictsWithPlaces [

	^ self pieces select: [ :piece | piece outcome = #conflict ] thenCollect: [ :piece | self path -> piece ]
]

{ #category : '*TonelMerge-UI' }
MrgFileMerge >> inspectionConflicts [

	<inspectorPresentationOrder: 0 title: 'Conflicts'>
	^ MrgConflictsPresenter on: self
]
