"
I break merges, to see that `MrgMergeCheck` finds it. A check that finds nothing proves nothing when it cannot find anything.
"
Class {
	#name : 'MrgMergeCheckTest',
	#superclass : 'TestCase',
	#category : 'TonelMerge-Tests-Tests',
	#package : 'TonelMerge-Tests',
	#tag : 'Tests'
}

{ #category : 'helpers' }
MrgMergeCheckTest >> classWith: aDeclaration protocol: aProtocol lines: lines [

	^ String streamContents: [ :stream |
			  stream
			  << ('Class { #name : #Foo, #superclass : #Object, #category : #Foo }<l><l>{ #category : ''<1s>'' }<l>Foo %>%> <2s> [<l>'
					   expandMacrosWith: aProtocol
					   with: aDeclaration).
			  lines do: [ :each | stream << ('<t>self <1s>.<l>' expandMacrosWith: each) ].
			  stream << ']<l>' expandMacros ]
]

{ #category : 'helpers' }
MrgMergeCheckTest >> faultsOf: aTonelMerge [

	^ (MrgMergeCheck on: aTonelMerge) faults
]

{ #category : 'helpers' }
MrgMergeCheckTest >> mergeOfLines [
	"Both sides changed one method, and put it in no other protocol."

	^ MrgTonelMerge
		  base: (self classWith: 'bar' protocol: 'a' lines: #( 'one' 'two' 'three' 'four' ))
		  ours: (self classWith: 'bar' protocol: 'a' lines: #( 'first' 'two' 'three' 'four' ))
		  theirs: (self classWith: 'bar' protocol: 'a' lines: #( 'one' 'two' 'three' 'last' ))
]

{ #category : 'helpers' }
MrgMergeCheckTest >> mergeOfRename [
	"We renamed the method, they changed its source and its protocol."

	^ MrgTonelMerge
		  base: (self classWith: 'bar' protocol: 'a' lines: #( 'oneThing' 'anotherThing' 'theThirdThing' 'theLastThing' ))
		  ours: (self classWith: 'zork' protocol: 'a' lines: #( 'oneThing' 'anotherThing' 'theThirdThing' 'theLastThing' ))
		  theirs: (self classWith: 'bar' protocol: 'b' lines: #( 'oneThing' 'anotherThing' 'theThirdThing' 'yetAnotherThing' ))
]

{ #category : 'tests' }
MrgMergeCheckTest >> testMergedLinesOfOneSide [

	| merge piece |
	merge := self mergeOfLines.
	piece := merge methodAt: #( false #bar ).
	piece mergedInto: piece versions ours.
	self assert: (self faultsOf: merge) equals: #( #( false #bar source ) )
]

{ #category : 'tests' }
MrgMergeCheckTest >> testMergedMethodIsLost [

	| merge |
	merge := self mergeOfLines.
	(merge methodAt: #( false #bar )) mergedInto: nil.
	self assertCollection: (self faultsOf: merge) hasSameElements: #( #( false #bar source ) #( false #bar protocol ) )
]

{ #category : 'tests' }
MrgMergeCheckTest >> testMergesThatAreRight [

	{
		self mergeOfLines.
		self mergeOfRename } do: [ :merge |
			self deny: merge hasConflicts.
			self assert: (merge pieces anySatisfy: [ :piece | piece isMerged ]).
			self assertEmpty: (self faultsOf: merge) ]
]

{ #category : 'tests' }
MrgMergeCheckTest >> testRenamedMethodIsLost [

	| merge |
	merge := self mergeOfRename.
	(merge methodAt: #( false #zork )) mergedInto: nil.
	self assertCollection: (self faultsOf: merge) hasSameElements: #( #( false #zork source ) #( false #zork protocol ) )
]

{ #category : 'tests' }
MrgMergeCheckTest >> testRenamedMethodWithoutTheChange [

	| merge piece |
	merge := self mergeOfRename.
	piece := merge methodAt: #( false #zork ).
	piece mergedInto: piece versions ours.
	self assertCollection: (self faultsOf: merge) hasSameElements: #( #( false #zork source ) #( false #zork protocol ) )
]

{ #category : 'tests' }
MrgMergeCheckTest >> testTraitIsLost [

	| texts merge definition |
	texts := #( 'TOne' 'TOne + TTwo' 'TOne + TThree' ) collect: [ :traits |
		         'Class { #name : #Foo, #superclass : #Object, #traits : ''<1s>'', #category : #Foo }<l>' expandMacrosWith: traits ].
	merge := MrgTonelMerge base: texts first ours: texts second theirs: texts third.
	self assertEmpty: (self faultsOf: merge).
	definition := merge definition.
	definition mergedInto: definition versions ours.
	self assert: (self faultsOf: merge) equals: #( traits )
]
