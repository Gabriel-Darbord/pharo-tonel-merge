"
I plant merges that are clean and wrong, one for each kind of warning. Each has a twin that looks the same and is right, or that was wrong before the merge: there must be no warning.

The base has the classes `Shape` and its subclass `Box`, with the method `Shape>>#border` that only `Shape>>#area` calls. They remove something, and we add a use of it.
"
Class {
	#name : 'MrgWarningFinderTest',
	#superclass : 'TestCase',
	#instVars : [
		'base',
		'ours',
		'theirs',
		'unchanged'
	],
	#category : 'TonelMerge-Tests-Tests',
	#package : 'TonelMerge-Tests',
	#tag : 'Tests'
}

{ #category : 'asserting' }
MrgWarningFinderTest >> assertSilent [

	self assertWarnings: #(  )
]

{ #category : 'asserting' }
MrgWarningFinderTest >> assertWarnings: texts [
	"The same when the sides change places, but for who removed it. The merge has no conflict."

	| merge |
	merge := self mergeOurs: ours theirs: theirs.
	self assertEmpty: merge conflicts.
	self assert: (merge warnings collect: [ :each | each text ]) equals: texts asArray.
	merge := self mergeOurs: theirs theirs: ours.
	self
		assert: (merge warnings collect: [ :each | each text ])
		equals: (texts collect: [ :text | text copyReplaceAll: ', and they ' with: ', and we ' ] as: Array)
]

{ #category : 'asserting' }
MrgWarningFinderTest >> assertWarningsOfResult: texts [
	"Git merges the lines, and knows nothing of the names."

	| merge result |
	merge := self mergeOurs: ours theirs: theirs.
	result := Dictionary new.
	merge files do: [ :file | (file texts side: file texts outcome) ifNotNil: [ :text | result at: file path put: text ] ].
	self assert: ((MrgWarningFinder on: merge result: result) find collect: [ :each | each text ]) equals: texts asArray
]

{ #category : 'helpers' }
MrgWarningFinderTest >> mergeOurs: ourTexts theirs: theirTexts [

	| all |
	all := {
		       base.
		       ourTexts.
		       theirTexts } collect: [ :texts |
			       | copy |
			       copy := texts copy.
			       unchanged keysAndValuesDo: [ :path :text | copy at: path put: text ].
			       copy ].
	^ MrgPackageMerge base: all first ours: all second theirs: all third
]

{ #category : 'helpers' }
MrgWarningFinderTest >> putClass: aName superclass: superclassName variables: names methods: associations in: texts [
	"A name with an uppercase letter is a class variable."

	| lists |
	lists := {
		         ('instVars' -> (names reject: [ :each | each first isUppercase ])).
		         ('classVars' -> (names select: [ :each | each first isUppercase ])) }.
	texts at: 'Shapes/' , aName , '.class.st' put: (String streamContents: [ :stream |
				 stream << ('Class {<l><t>#name : ''<1s>'',<l><t>#superclass : ''<2s>'',<l>' expandMacrosWith: aName with: superclassName).
				 lists reject: [ :each | each value isEmpty ] thenDo: [ :each |
						 stream << ('<t>#<1s> : [ <2s> ],<l>'
							  expandMacrosWith: each key
							  with: (', ' join: (each value collect: [ :name | name surroundedBySingleQuotes ]))) ].
				 stream << '<t>#category : ''Shapes'',<l><t>#package : ''Shapes''<l>}<l>' expandMacros.
				 associations do: [ :each |
						 stream
						 <<
						 ('<l>{ #category : ''all'' }<l><1s> %>%> <2s> [<l><t><3s><l>]<l>' expandMacrosWith: aName with: each key with: each value) ] ])
]

{ #category : 'helpers' }
MrgWarningFinderTest >> putExtensionOf: aName selector: aSelector body: aBody in: texts [

	texts
		at: 'More/' , aName , '.extension.st'
		put: ('Extension { #name : ''<1s>'' }<l><l>{ #category : ''*More'' }<l><1s> %>%> <2s> [<l><t><3s><l>]<l>'
				 expandMacrosWith: aName
				 with: aSelector
				 with: aBody)
]

{ #category : 'running' }
MrgWarningFinderTest >> setUp [

	super setUp.
	base := Dictionary new.
	self
		putClass: 'Shape'
		superclass: 'Object'
		variables: #( 'width' 'Default' )
		methods: {
				('area' -> '^ self edgeLine * 2').
				('edgeLine' -> '^ 1').
				('zork' -> '^ 0') }
		in: base;
		putClass: 'Box'
		superclass: 'Shape'
		variables: #(  )
		methods: { ('side' -> '^ 3') }
		in: base;
		putClass: 'Other'
		superclass: 'Object'
		variables: #(  )
		methods: { ('other' -> '^ 4') }
		in: base.
	ours := base copy.
	theirs := base copy.
	unchanged := Dictionary new
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallInAMethodThatIsInConflict [
	"Nobody knows what the method will be."

	self theyRemoveBorder.
	self weAddToShape: '^ self edgeLine'.
	theirs
		at: 'Shapes/Shape.class.st'
		put: (theirs at: 'Shapes/Shape.class.st') , '<l>{ #category : ''all'' }<l>Shape %>%> added [<l><t>^ 9<l>]<l>' expandMacros.
	(self mergeOurs: ours theirs: theirs) in: [ :merge |
			self assert: merge conflicts size equals: 1.
			self assertEmpty: merge warnings.
			merge chooseAll: #ours.
			self assert: merge warnings size equals: 1.
			merge conflicts do: [ :each | each undoChoice ] ]
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallInTheSameFile [

	self theyRemoveBorder.
	self weAddToShape: 'self zork.<l><t>^ self edgeLine + 1' expandMacros.
	self assertWarnings:
		{ 'Shapes/Shape.class.st:13: Shape>>#added calls #edgeLine, and they removed Shape>>#edgeLine from Shapes/Shape.class.st' }
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallThatWasWrongBefore [
	"They still call what they removed."

	self theyRemoveBorder.
	self
		putExtensionOf: 'Shape'
		selector: 'late'
		body: '^ self edgeLine'
		in: theirs.
	self weAdd: '^ [ :shape | shape edgeLine ]'.
	self assertSilent.
	self weAddToShape: '^ self edgeLine'.
	ours at: 'Shapes/Box.class.st' put: (base at: 'Shapes/Box.class.st').
	self assertSilent
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToAClass [
	"The method of the class side is gone, and the one of the instance side does not help."

	{
		base.
		ours.
		theirs } do: [ :texts |
			texts
				at: 'Shapes/Other.class.st'
				put:
				(texts at: 'Shapes/Other.class.st')
				, '<l>{ #category : ''all'' }<l>Other class %>%> size: aNumber [<l><t>^ 1<l>]<l>' expandMacros ].
	theirs at: 'Shapes/Other.class.st' put: ((base at: 'Shapes/Other.class.st') copyUpTo: $}) , '}' , String lf.
	self weAdd: '^ Other size: 2'.
	self assertWarnings:
		{ 'Shapes/Box.class.st:10: Box>>#added calls #size:, and they removed Other class>>#size: from Shapes/Other.class.st' }.
	self weAdd: '^ Other name'.
	self assertSilent
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToAMethodThatBothRemoved [

	self theyRemoveBorder.
	ours := theirs copy.
	self weAdd: '^ self edgeLine'.
	self assertSilent
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToAMethodThatIsPulledUp [

	self theyRemoveBorder.
	self
		putExtensionOf: 'Object'
		selector: 'edgeLine'
		body: '^ 1'
		in: theirs.
	self weAdd: '^ self edgeLine'.
	self assertSilent
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToAMethodThatMoved [

	self theyRemoveBorder.
	self
		putExtensionOf: 'Shape'
		selector: 'edgeLine'
		body: '^ 1'
		in: theirs.
	self weAdd: '^ self edgeLine'.
	self assertSilent
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToAMethodThatNobodyHad [
	"We were wrong before the merge."

	self theyRemoveBorder.
	self weAdd: '^ self edgeLineOfNobody'.
	self assertSilent
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToARenamedMethod [

	| body |
	body := '^ self theSumOfAllThings + self theOtherThings + 1'.
	{
		base.
		ours.
		theirs } do: [ :texts |
			self
				putExtensionOf: 'Shape'
				selector: 'total'
				body: body
				in: texts ].
	self
		putExtensionOf: 'Shape'
		selector: 'sum'
		body: body
		in: theirs.
	self weAdd: '^ self total'.
	self assertWarnings:
		{ 'Shapes/Box.class.st:10: Box>>#added calls #total, and they renamed Shape>>#total of More/Shape.extension.st to #sum' }
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToAnyObject [

	self theyRemoveBorder.
	self weAdd: '^ [ :shape | shape edgeLine ]'.
	self assertWarnings:
		{ 'Shapes/Box.class.st:10: Box>>#added calls #edgeLine, and they removed Shape>>#edgeLine from Shapes/Shape.class.st' }
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToAnyObjectAndAnotherClassHasTheMethod [

	self theyRemoveBorder.
	self weAdd: '^ [ :shape | shape edgeLine ]'.
	self
		putExtensionOf: 'Other'
		selector: 'edgeLine'
		body: '^ 5'
		in: unchanged.
	self assertSilent
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToAnyObjectAndTheImageHasTheMethod [

	{
		base.
		ours.
		theirs } do: [ :texts |
			self
				putExtensionOf: 'Shape'
				selector: 'isEmpty'
				body: '^ true'
				in: texts ].
	theirs removeKey: 'More/Shape.extension.st'.
	self weAdd: '^ [ :shape | shape isEmpty ]'.
	self assertSilent
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToAnyObjectAndTwoClassesHadTheMethod [
	"One of the two has a new name."

	| body |
	body := '^ self theSumOfAllThings + self theOtherThings + 1'.
	{
		base.
		ours } do: [ :texts |
			self
				putExtensionOf: 'Other'
				selector: 'lineTotal'
				body: '^ 1'
				in: texts.
			self
				putExtensionOf: 'Shape'
				selector: 'lineTotal'
				body: body
				in: texts ].
	self
		putExtensionOf: 'Shape'
		selector: 'sumOfAll'
		body: body
		in: theirs.
	self weAdd: '^ [ :shape | shape lineTotal ]'.
	self assertWarnings:
		{ 'Shapes/Box.class.st:10: Box>>#added calls #lineTotal, and they renamed Shape>>#lineTotal of More/Shape.extension.st to #sumOfAll' }
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToSelf [

	self theyRemoveBorder.
	self weAdd: '^ self edgeLine + 1'.
	self assertWarnings:
		{ 'Shapes/Box.class.st:10: Box>>#added calls #edgeLine, and they removed Shape>>#edgeLine from Shapes/Shape.class.st' }
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToSelfAndAnotherClassHasTheMethod [
	"The other class does not help: nothing inherits from it."

	self theyRemoveBorder.
	self weAdd: '^ self edgeLine + 1'.
	self
		putExtensionOf: 'Other'
		selector: 'edgeLine'
		body: '^ 5'
		in: unchanged.
	self assertWarnings:
		{ 'Shapes/Box.class.st:10: Box>>#added calls #edgeLine, and they removed Shape>>#edgeLine from Shapes/Shape.class.st' }
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToSelfAndSubclassHasTheMethod [
	"The class can be abstract."

	self theyRemoveBorder.
	self weAddToShape: '^ self edgeLine + 1'.
	self
		putExtensionOf: 'Box'
		selector: 'edgeLine'
		body: '^ 5'
		in: unchanged.
	self assertSilent
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToSelfAndTheMethodWasInAClassOfTheImage [

	{
		base.
		ours } do: [ :texts |
			self
				putExtensionOf: 'Object'
				selector: 'edgeLines'
				body: '^ 1'
				in: texts ].
	self weAdd: '^ self edgeLines'.
	self assertWarnings:
		{ 'Shapes/Box.class.st:10: Box>>#added calls #edgeLines, and they removed Object>>#edgeLines from More/Object.extension.st' }
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToSelfAndTheMethodWasInAnotherClass [
	"The class never had the method: it was wrong before, or it comes from another version of what is above."

	self theyRemoveBorder.
	self
		putExtensionOf: 'Other'
		selector: 'late'
		body: '^ self edgeLine'
		in: ours.
	self assertSilent
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToSelfAndTheSuperclassHasTheMethod [

	self theyRemoveBorder.
	self weAdd: '^ self edgeLine + 1'.
	self
		putExtensionOf: 'Object'
		selector: 'edgeLine'
		body: '^ 5'
		in: unchanged.
	self assertSilent
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToSelfInAClassThatInheritsFromAnotherProject [
	"Nobody can know what the class above has, but some class of this image has the method."

	#( 'printOn: aStream' 'edgeLine' ) with: #( 'self printOn: nil' 'self edgeLine' ) do: [ :pattern :call |
			self setUp.
			{
				base.
				ours.
				theirs } do: [ :texts |
					self
						putClass: 'Shape'
						superclass: 'ClassOfAnotherProject'
						variables: #(  )
						methods: { (pattern -> '^ 1') }
						in: texts ].
			self
				putClass: 'Shape'
				superclass: 'ClassOfAnotherProject'
				variables: #(  )
				methods: {  }
				in: theirs.
			self weAdd: '^ ' , call.
			self assert: (self mergeOurs: ours theirs: theirs) warnings size equals: (pattern = 'edgeLine'
					 ifTrue: [ 1 ]
					 ifFalse: [ 0 ]) ]
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToSuper [

	self theyRemoveBorder.
	self weAdd: '^ super edgeLine'.
	self assertWarnings:
		{ 'Shapes/Box.class.st:10: Box>>#added calls #edgeLine, and they removed Shape>>#edgeLine from Shapes/Shape.class.st' }.
	self
		putExtensionOf: 'Object'
		selector: 'edgeLine'
		body: '^ 5'
		in: unchanged.
	self assertSilent
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToSuperAndTheyCallSelf [
	"Their class can be abstract now, so their message to `self` is right. It does not make the one to `super` right."

	self theyRemoveBorder.
	self
		putClass: 'Shape'
		superclass: 'Object'
		variables: #( 'width' 'Default' )
		methods: {
				('area' -> '^ self edgeLine * 2').
				('zork' -> '^ 0') }
		in: theirs.
	self weAdd: '^ super edgeLine'.
	self assertWarnings:
		{ 'Shapes/Box.class.st:10: Box>>#added calls #edgeLine, and they removed Shape>>#edgeLine from Shapes/Shape.class.st' }.
	self weAdd: '^ self edgeLine'.
	self
		putExtensionOf: 'Box'
		selector: 'edgeLine'
		body: '^ 5'
		in: unchanged.
	self assertSilent
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToSuperInTheSameMethod [
	"The override does not help: `super` never finds a method of a subclass."

	self theyRemoveBorder.
	self
		putClass: 'Box'
		superclass: 'Shape'
		variables: #(  )
		methods: { ('edgeLine' -> '^ super edgeLine + 1') }
		in: ours.
	self assertWarnings:
		{ 'Shapes/Box.class.st:10: Box>>#edgeLine calls #edgeLine, and they removed Shape>>#edgeLine from Shapes/Shape.class.st' }.
	self
		putExtensionOf: 'Object'
		selector: 'edgeLine'
		body: '^ 5'
		in: unchanged.
	self assertSilent
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testCallToTheClassOfSelf [

	| method |
	method := '<l>{ #category : ''all'' }<l>Shape class %>%> defaultBorder [<l><t>^ 1<l>]<l>' expandMacros.
	base at: 'Shapes/Shape.class.st' ifPresent: [ :text | base at: 'Shapes/Shape.class.st' put: text , method ].
	ours := base copy.
	self weAdd: '^ self class defaultBorder'.
	self assertWarnings:
		{ 'Shapes/Box.class.st:10: Box>>#added calls #defaultBorder, and they removed Shape class>>#defaultBorder from Shapes/Shape.class.st' }.
	self weAdd: '^ self class name'.
	self assertSilent
]

{ #category : 'tests - classes' }
MrgWarningFinderTest >> testNameThatIsNoClass [
	"A temporary variable hides the class."

	theirs removeKey: 'Shapes/Other.class.st'.
	self weAdd: '^ [ :Other | Other ]'.
	self assertSilent
]

{ #category : 'tests - classes' }
MrgWarningFinderTest >> testSubclassOfARemovedClass [
	"`MrgPackageMerge` makes a conflict of it, so there is a warning only for the result of somebody else."

	theirs removeKey: 'Shapes/Other.class.st'.
	self
		putClass: 'Small'
		superclass: 'Other'
		variables: #(  )
		methods: #(  )
		in: ours.
	(self mergeOurs: ours theirs: theirs) in: [ :merge |
			self assert: merge hasConflicts.
			self assertEmpty: merge warnings ].
	self assertWarningsOfResult:
		{ 'Shapes/Small.class.st:1: Small needs the class Other, and they removed the class Other from Shapes/Other.class.st' }
]

{ #category : 'tests - methods' }
MrgWarningFinderTest >> testSymbolIsNoCall [

	self theyRemoveBorder.
	self weAdd: '^ self perform: #edgeLine'.
	self assertSilent
]

{ #category : 'tests' }
MrgWarningFinderTest >> testUnchangedFileIsReadOnce [
	"A project can have thousands of them, and each search looks at all."

	| texts files count |
	texts := base copyWith: 'Bad.class.st' -> 'Class edgeLine side'.
	count := 0.
	files := MrgUnchangedFiles paths: texts keys read: [ :path |
			         count := count + 1.
			         texts at: path ].
	self assert: (files filesWith: 'edgeLine') size equals: 1.
	self assert: (files filesWith: 'side') size equals: 1.
	self assert: (files filesWith: 'zork') first value identicalTo: (files filesWith: 'edgeLine') first value.
	self assert: (files definitionOf: 'Shape') identicalTo: (files filesWith: 'zork') first value definition.
	self assert: (files definitionOf: 'Bad') isNil.
	self assert: (files definitionOf: 'Nobody') isNil.
	self assert: count equals: texts size
]

{ #category : 'tests - classes' }
MrgWarningFinderTest >> testUseOfAClass [

	theirs removeKey: 'Shapes/Other.class.st'.
	self weAdd: '^ Other new'.
	self assertWarnings:
		{ 'Shapes/Box.class.st:10: Box>>#added uses the class Other, and they removed the class Other from Shapes/Other.class.st' }
]

{ #category : 'tests - classes' }
MrgWarningFinderTest >> testUseOfAClassOfTheImage [

	{
		base.
		ours } do: [ :texts |
			self
				putClass: 'OrderedCollection'
				superclass: 'Object'
				variables: #(  )
				methods: #(  )
				in: texts ].
	self weAdd: '^ OrderedCollection new'.
	self assertSilent
]

{ #category : 'tests - classes' }
MrgWarningFinderTest >> testUseOfAClassThatMoved [

	theirs at: 'More/Other.class.st' put: ((theirs removeKey: 'Shapes/Other.class.st') copyReplaceAll: '''Shapes''' with: '''More''').
	self weAdd: '^ Other new'.
	self assertSilent
]

{ #category : 'tests - classes' }
MrgWarningFinderTest >> testUseOfAClassThatTheySayElsewhere [
	"They still use it: it comes from another project now."

	theirs removeKey: 'Shapes/Other.class.st'.
	self
		putExtensionOf: 'Shape'
		selector: 'late'
		body: '^ Other new'
		in: theirs.
	self weAdd: '^ Other new'.
	self assertSilent
]

{ #category : 'tests - classes' }
MrgWarningFinderTest >> testUseOfAClassThatWasRenamed [

	| body |
	body := '^ self theSumOfAllThings + self theOtherThings + 1'.
	{
		base.
		ours } do: [ :texts |
			self
				putClass: 'Other'
				superclass: 'Object'
				variables: #(  )
				methods: { ('other' -> body) }
				in: texts ].
	theirs removeKey: 'Shapes/Other.class.st'.
	self
		putClass: 'Another'
		superclass: 'Object'
		variables: #(  )
		methods: { ('other' -> body) }
		in: theirs.
	self weAdd: '^ Other new'.
	self assertWarnings:
		{ 'Shapes/Box.class.st:10: Box>>#added uses the class Other, and they renamed the class Other of Shapes/Other.class.st to Another' }
]

{ #category : 'tests - variables' }
MrgWarningFinderTest >> testUseOfAClassVariable [

	self
		putClass: 'Shape'
		superclass: 'Object'
		variables: #( 'width' )
		methods: {
				('area' -> '^ self edgeLine * 2').
				('edgeLine' -> '^ 1').
				('zork' -> '^ 0') }
		in: theirs.
	self weAdd: '^ Default'.
	self assertWarningsOfResult:
		{ 'Shapes/Box.class.st:10: Box>>#added uses the variable Default, and they removed the variable Default from Shapes/Shape.class.st' }.
	self assert: (self mergeOurs: ours theirs: theirs) conflicts size equals: 1
]

{ #category : 'tests - variables' }
MrgWarningFinderTest >> testUseOfAVariable [

	self
		putClass: 'Shape'
		superclass: 'Object'
		variables: #( 'Default' )
		methods: {
				('area' -> '^ self edgeLine * 2').
				('edgeLine' -> '^ 1').
				('zork' -> '^ 0') }
		in: theirs.
	self weAdd: '^ width'.
	self assertWarningsOfResult:
		{ 'Shapes/Box.class.st:10: Box>>#added uses the variable width, and they removed the variable width from Shapes/Shape.class.st' }.
	self assert: (self mergeOurs: ours theirs: theirs) conflicts size equals: 1
]

{ #category : 'tests - variables' }
MrgWarningFinderTest >> testUseOfAVariableThatMovedUp [

	{
		base.
		ours.
		theirs } do: [ :texts |
			self
				putClass: 'Shape'
				superclass: 'Other'
				variables: #( 'width' )
				methods: #(  )
				in: texts ].
	self
		putClass: 'Shape'
		superclass: 'Other'
		variables: #(  )
		methods: #(  )
		in: theirs.
	self
		putClass: 'Other'
		superclass: 'Object'
		variables: #( 'width' )
		methods: #(  )
		in: theirs.
	self weAdd: '^ width'.
	self assertSilent.
	self assertWarningsOfResult: #(  )
]

{ #category : 'helpers' }
MrgWarningFinderTest >> theyRemoveBorder [
	"With the only call to it."

	self
		putClass: 'Shape'
		superclass: 'Object'
		variables: #( 'width' 'Default' )
		methods: {
				('area' -> '^ 2').
				('zork' -> '^ 0') }
		in: theirs
]

{ #category : 'helpers' }
MrgWarningFinderTest >> weAdd: aBody [
	"A method in another file."

	self
		putClass: 'Box'
		superclass: 'Shape'
		variables: #(  )
		methods: {
				('added' -> aBody).
				('side' -> '^ 3') }
		in: ours
]

{ #category : 'helpers' }
MrgWarningFinderTest >> weAddToShape: aBody [

	self
		putClass: 'Shape'
		superclass: 'Object'
		variables: #( 'width' 'Default' )
		methods: {
				('added' -> aBody).
				('area' -> '^ self edgeLine * 2').
				('edgeLine' -> '^ 1').
				('zork' -> '^ 0') }
		in: ours
]
