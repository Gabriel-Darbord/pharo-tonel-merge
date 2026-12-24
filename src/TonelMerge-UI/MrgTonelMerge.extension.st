Extension { #name : 'MrgTonelMerge' }

{ #category : '*TonelMerge-UI' }
MrgTonelMerge >> conflictsWithPlaces [

	^ self pieces select: [ :piece | piece outcome = #conflict ] thenCollect: [ :piece | self name -> piece ]
]

{ #category : '*TonelMerge-UI' }
MrgTonelMerge >> inspectionConflicts [

	<inspectorPresentationOrder: 0 title: 'Conflicts'>
	^ MrgConflictsPresenter on: self
]
