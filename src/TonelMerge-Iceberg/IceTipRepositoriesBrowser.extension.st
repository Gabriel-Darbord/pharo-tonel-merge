Extension { #name : 'IceTipRepositoriesBrowser' }

{ #category : '*TonelMerge-Iceberg' }
IceTipRepositoriesBrowser class >> tonelMergeCommandsWith: presenter forRootGroup: aCommandGroup [

	<extensionCommands>
	aCommandGroup / self selectionCommandGroupName register: (MrgIcebergMergeCommand forSpecContext: presenter)
]
