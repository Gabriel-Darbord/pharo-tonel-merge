"
I do the merge as my superclass, and then I look for warnings without end. See `MrgGitCommandTest>>#testResolveWhenWarningsTakeTooLong`.
"
Class {
	#name : 'MrgSlowWarningsCommand',
	#superclass : 'MrgResolveCommand',
	#category : 'TonelMerge-Git-Tests',
	#package : 'TonelMerge-Git-Tests'
}

{ #category : 'accessing' }
MrgSlowWarningsCommand class >> commandName [

	^ 'resolve with slow warnings'
]

{ #category : 'running' }
MrgSlowWarningsCommand >> warn [

	Semaphore new wait
]
