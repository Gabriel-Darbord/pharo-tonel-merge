Extension { #name : 'MrgPackageMerge' }

{ #category : '*TonelMerge-UI' }
MrgPackageMerge >> conflictsWithPlaces [
	"The conflicts, also the ones that somebody chose for, each with the path of its file."

	^ files flatCollect: [ :file | file conflictsWithPlaces ]
]

{ #category : '*TonelMerge-UI' }
MrgPackageMerge >> inspectionConflicts [

	<inspectorPresentationOrder: 0 title: 'Conflicts'>
	^ MrgConflictsPresenter on: self
]
