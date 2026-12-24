"
I test the merge of one Tonel file. My helpers write the three versions of a class `Foo` in a few words: `fileWith:` takes a dictionary-like list of methods, each a selector line and a body.
"
Class {
	#name : 'MrgTonelMergeTest',
	#superclass : 'TestCase',
	#category : 'TonelMerge-Tests-Tests',
	#package : 'TonelMerge-Tests',
	#tag : 'Tests'
}

{ #category : 'helpers' }
MrgTonelMergeTest >> assertConflict: base with: ours and: theirs in: labels [

	| merge |
	merge := self merge: base with: ours and: theirs.
	self assert: (merge conflicts collect: [ :piece | piece label ] as: Array) equals: labels.
	merge := self merge: base with: theirs and: ours.
	self assert: (merge conflicts collect: [ :piece | piece label ] as: Array) equals: labels
]

{ #category : 'helpers' }
MrgTonelMergeTest >> assertConflict: base with: ours and: theirs in: aLabel because: aReason [

	| conflict |
	self
		assertConflict: base
		with: ours
		and: theirs
		in: { aLabel }.
	conflict := (self merge: base with: ours and: theirs) conflicts first.
	self assert: conflict reason equals: aReason
]

{ #category : 'helpers' }
MrgTonelMergeTest >> assertMerge: base with: ours and: theirs gives: aString [
	"The result is the same when the sides change places."

	| merge |
	merge := self merge: base with: ours and: theirs.
	self deny: merge hasConflicts.
	self assert: merge contents equals: aString.
	self assert: (self merge: base with: theirs and: ours) contents equals: aString
]

{ #category : 'helpers' }
MrgTonelMergeTest >> conflictIn: aStyle [

	| merge |
	merge := self
		         merge: (self fileWith: {
					          ('a' -> '^ 0').
					          ('b' -> '^ 0') })
		         with: (self fileWith: {
					          ('a' -> '^ 1').
					          ('b' -> '^ 0') })
		         and: (self fileWith: {
					          ('a' -> '^ 2').
					          ('b' -> '^ 3') }).
	merge markers style: aStyle.
	^ merge
]

{ #category : 'helpers' }
MrgTonelMergeTest >> definitionWith: variableNames [

	^ String streamContents: [ :stream |
			  stream << 'Class {<l><t>#name : ''Foo'',<l><t>#superclass : ''Object'',<l><t>#instVars : [<l>' expandMacros.
			  variableNames
				  do: [ :each | stream << ('<t><t>''<1s>''' expandMacrosWith: each) ]
				  separatedBy: [ stream << ',<l>' expandMacros ].
			  stream << '<l><t>],<l><t>#category : ''Foo'',<l><t>#package : ''Foo''<l>}<l>' expandMacros ]
]

{ #category : 'helpers' }
MrgTonelMergeTest >> fileWith: associations [
	"The methods, as declaration -> body."

	^ self variables: #( 'x' ) methods: associations
]

{ #category : 'helpers' }
MrgTonelMergeTest >> longBody: aString [
	"Long enough to know the method again under another name."

	^ 'self doOneThing.<l><t>self doAnotherThing.<l><t>self doTheLastThing: <1s>' expandMacrosWith: aString
]

{ #category : 'helpers' }
MrgTonelMergeTest >> merge: base with: ours and: theirs [

	^ MrgTonelMerge base: base ours: ours theirs: theirs
]

{ #category : 'helpers' }
MrgTonelMergeTest >> method: aDeclaration body: aBody [

	^ self method: aDeclaration body: aBody protocol: 'all'
]

{ #category : 'helpers' }
MrgTonelMergeTest >> method: aDeclaration body: aBody protocol: aProtocol [

	^ '<l>{ #category : ''<3s>'' }<l>Foo %>%> <1s> [<l><t><2s><l>]<l>' expandMacrosWith: aDeclaration with: aBody with: aProtocol
]

{ #category : 'tests - comment' }
MrgTonelMergeTest >> testAddAndRemoveComment [

	| bare commented |
	bare := self fileWith: { ('a' -> '^ 0') }.
	commented := '"<l>I am a class.<l>"<l>' expandMacros , bare.
	self
		assertMerge: bare
		with: commented
		and: (self fileWith: { ('a' -> '^ 1') })
		gives: '"<l>I am a class.<l>"<l>' expandMacros , (self fileWith: { ('a' -> '^ 1') }).
	self
		assertMerge: commented
		with: bare
		and: '"<l>I am a class.<l>"<l>' expandMacros , (self fileWith: { ('a' -> '^ 1') })
		gives: (self fileWith: { ('a' -> '^ 1') })
]

{ #category : 'tests - definition' }
MrgTonelMergeTest >> testAddAndRemoveVariables [

	self
		assertMerge: (self variables: #( 'x' 'y' ) methods: {  })
		with: (self variables: #( 'y' ) methods: {  })
		and: (self variables: #( 'x' 'y' 'z' ) methods: {  })
		gives: (self variables: #( 'y' 'z' ) methods: {  })
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testAddAtSamePlace [
	"The lines are in one place of the file: this is a conflict for Git."

	self
		assertMerge: (self fileWith: { ('a' -> '^ 0') })
		with: (self fileWith: {
					 ('a' -> '^ 0').
					 ('c' -> '^ 1') })
		and: (self fileWith: {
					 ('a' -> '^ 0').
					 ('b' -> '^ 2') })
		gives: (self fileWith: {
					 ('a' -> '^ 0').
					 ('b' -> '^ 2').
					 ('c' -> '^ 1') })
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testAddMethodInTwoWays [

	self
		assertConflict: (self fileWith: {  })
		with: (self fileWith: { ('a' -> '^ 1') })
		and: (self fileWith: { ('a' -> '^ 2') })
		in: 'Foo>>#a'
		because: 'added on both sides'
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testAddOnBothSides [

	self
		assertMerge: (self fileWith: { ('m' -> '^ 0') })
		with: (self fileWith: {
					 ('a' -> '^ 1').
					 ('m' -> '^ 0') })
		and: (self fileWith: {
					 ('m' -> '^ 0').
					 ('z' -> '^ 2') })
		gives: (self fileWith: {
					 ('a' -> '^ 1').
					 ('m' -> '^ 0').
					 ('z' -> '^ 2') })
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testAddSameMethod [

	| base added |
	base := self fileWith: {  }.
	added := self fileWith: { ('a' -> '^ 1') }.
	self
		assertMerge: base
		with: added
		and: added
		gives: added
]

{ #category : 'tests - definition' }
MrgTonelMergeTest >> testAddTraitsOnBothSides [

	| versions merge |
	versions := #( 'TOne' 'TOne + TTwo' 'TOne + TThree' ) collect: [ :traits |
			            (self variables: #( 'x' ) methods: {  })
				            copyReplaceAll: '''Object'','
				            with: ('''Object'',<l><t>#traits : ''<1s>'',<l><t>#classTraits : ''TOne classTrait'',' expandMacrosWith: traits) ].
	merge := self merge: versions first with: versions second and: versions third.
	self deny: merge hasConflicts.
	self assert: (merge contents includesSubstring: '#traits : ''TOne + TTwo + TThree'',')
]

{ #category : 'tests - definition' }
MrgTonelMergeTest >> testAddVariablesOnBothSides [

	| merge |
	merge := self
		         merge: (self variables: #( 'x' ) methods: {  })
		         with: (self variables: #( 'x' 'y' ) methods: {  })
		         and: (self variables: #( 'x' 'z' ) methods: {  }).
	self deny: merge hasConflicts.
	self assert: merge contents equals: (self variables: #( 'x' 'y' 'z' ) methods: {  })
]

{ #category : 'tests - bytes' }
MrgTonelMergeTest >> testBytesThatAreNotUTF8 [

	| latin |
	latin := String with: (Character value: 233).
	self
		assertMerge: (self fileWith: {
					 ('a' -> ('^ ''<1s>''' expandMacrosWith: latin)).
					 ('b' -> '^ 0') })
		with: (self fileWith: {
					 ('a' -> ('^ ''<1s>''' expandMacrosWith: latin)).
					 ('b' -> '^ 1') })
		and: (self fileWith: {
					 ('a' -> ('^ ''<1s><1s>''' expandMacrosWith: latin)).
					 ('b' -> '^ 0') })
		gives: (self fileWith: {
					 ('a' -> ('^ ''<1s><1s>''' expandMacrosWith: latin)).
					 ('b' -> '^ 1') })
]

{ #category : 'tests - comment' }
MrgTonelMergeTest >> testChangeCommentAndMethod [

	| withComment |
	withComment := [ :comment :body | ('"<l><1s><l>"<l>' expandMacrosWith: comment) , (self fileWith: { ('a' -> body) }) ].
	self
		assertMerge: (withComment value: 'I am old.' value: '^ 0')
		with: (withComment value: 'I am new.' value: '^ 0')
		and: (withComment value: 'I am old.' value: '^ 1')
		gives: (withComment value: 'I am new.' value: '^ 1')
]

{ #category : 'tests - comment' }
MrgTonelMergeTest >> testChangeCommentInTwoWays [
	"The markers are inside the comment, around the lines in conflict."

	| versions merge |
	versions := #( 'old' 'our' 'their' ) collect: [ :word |
		            ('"<l>First line.<l>My <1s> line.<l>"<l>' expandMacrosWith: word) , (self fileWith: {  }) ].
	merge := self merge: versions first with: versions second and: versions third.
	self assert: (merge conflicts collect: [ :piece | piece label ] as: Array) equals: #( 'class comment' ).
	self
		assert: merge contents
		equals: '"<l>First line.<l>%<%<%<%<%<%<%<<l>My our line.<l>=======<l>My their line.<l>%>%>%>%>%>%>%><l>"<l>' expandMacros
			, (self fileWith: {  })
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testChangeLinesOfOneMethod [

	| body merge |
	body := [ :first :last |
	        self fileWith:
		        { ('a' -> ('self <1s>.<l><t>self two.<l><t>self three.<l><t>self <2s>' expandMacrosWith: first with: last)) } ].
	self
		assertMerge: (body value: 'one' value: 'four')
		with: (body value: 'uno' value: 'four')
		and: (body value: 'one' value: 'quattro')
		gives: (body value: 'uno' value: 'quattro').
	merge := self
		         merge: (body value: 'one' value: 'four')
		         with: (body value: 'uno' value: 'four')
		         and: (body value: 'one' value: 'quattro').
	self
		assert: (merge pieces select: [ :piece | piece isMerged ] thenCollect: [ :piece | piece label ]) asArray
		equals: #( 'Foo>>#a' )
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testChangeSameLine [

	self
		assertConflict: (self fileWith: { ('a' -> '^ 0') })
		with: (self fileWith: { ('a' -> '^ 1') })
		and: (self fileWith: { ('a' -> '^ 2') })
		in: 'Foo>>#a'
		because: 'changed on both sides'
]

{ #category : 'tests - definition' }
MrgTonelMergeTest >> testChangeSlotAndAddAnother [

	| base |
	base := self variables: #( 'x' ) methods: {  }.
	self
		assertMerge: base
		with: (base copyReplaceAll: '''x''' with: '''#x => WeakSlot''')
		and: (self variables: #( 'x' 'y' ) methods: {  })
		gives: ((self variables: #( 'x' 'y' ) methods: {  }) copyReplaceAll: '''x''' with: '''#x => WeakSlot''')
]

{ #category : 'tests - definition' }
MrgTonelMergeTest >> testChangeSlotInTwoWays [

	| base |
	base := self variables: #( 'x' ) methods: {  }.
	self
		assertConflict: base
		with: (base copyReplaceAll: '''x''' with: '''#x => WeakSlot''')
		and: (base copyReplaceAll: '''x''' with: '''#x => LazySlot''')
		in: { 'class definition' }
]

{ #category : 'tests - definition' }
MrgTonelMergeTest >> testChangeSuperclassAndVariables [

	| base |
	base := self variables: #( 'x' ) methods: {  }.
	self
		assertMerge: base
		with: (base copyReplaceAll: '''Object''' with: '''Model''')
		and: (self variables: #( 'x' 'y' ) methods: {  })
		gives: ((self variables: #( 'x' 'y' ) methods: {  }) copyReplaceAll: '''Object''' with: '''Model''')
]

{ #category : 'tests - definition' }
MrgTonelMergeTest >> testChangeSuperclassInTwoWays [

	| base |
	base := self variables: #( 'x' ) methods: {  }.
	self
		assertConflict: base
		with: (base copyReplaceAll: '''Object''' with: '''Model''')
		and: (base copyReplaceAll: '''Object''' with: '''Morph''')
		in: 'class definition'
		because: 'changed on both sides: superclass'
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testChangeTwoMethods [

	self
		assertMerge: (self fileWith: {
					 ('a' -> '^ 0').
					 ('b' -> '^ 0') })
		with: (self fileWith: {
					 ('a' -> '^ 1').
					 ('b' -> '^ 0') })
		and: (self fileWith: {
					 ('a' -> '^ 0').
					 ('b' -> '^ 2') })
		gives: (self fileWith: {
					 ('a' -> '^ 1').
					 ('b' -> '^ 2') })
]

{ #category : 'tests - conflicts' }
MrgTonelMergeTest >> testChooseBase [

	| merge |
	merge := self conflictIn: #merge.
	merge chooseAll: #base.
	self assert: merge contents equals: (self fileWith: {
				 ('a' -> '^ 0').
				 ('b' -> '^ 3') })
]

{ #category : 'tests - conflicts' }
MrgTonelMergeTest >> testChooseNoText [

	| merge |
	merge := self conflictIn: #merge.
	merge conflicts first chooseText: ''.
	self assert: merge contents equals: (self fileWith: { ('b' -> '^ 3') })
]

{ #category : 'tests - conflicts' }
MrgTonelMergeTest >> testChooseRemoval [

	| merge |
	merge := self merge: (self fileWith: { ('a' -> '^ 0') }) with: (self fileWith: {  }) and: (self fileWith: { ('a' -> '^ 1') }).
	merge conflicts first choose: #ours.
	self assert: merge contents equals: (self fileWith: {  })
]

{ #category : 'tests - conflicts' }
MrgTonelMergeTest >> testChooseSide [

	| merge |
	merge := self conflictIn: #merge.
	merge conflicts first choose: #theirs.
	self deny: merge hasConflicts.
	self assert: merge contents equals: (self fileWith: {
				 ('a' -> '^ 2').
				 ('b' -> '^ 3') })
]

{ #category : 'tests - conflicts' }
MrgTonelMergeTest >> testChooseSideOfComment [
	"What is in no conflict stays merged."

	| versions merge |
	versions := #( #( 'old' 'end' ) #( 'our' 'end' ) #( 'their' 'last' ) ) collect: [ :words |
			            ('"<l>My <1s> line.<l>Two.<l>Three.<l>Four.<l>The <2s>.<l>"<l>' expandMacrosWith: words first with: words second)
			            , (self fileWith: {  }) ].
	merge := self merge: versions first with: versions second and: versions third.
	merge chooseAll: #ours.
	self
		assert: merge contents
		equals: '"<l>My our line.<l>Two.<l>Three.<l>Four.<l>The last.<l>"<l>' expandMacros , (self fileWith: {  })
]

{ #category : 'tests - conflicts' }
MrgTonelMergeTest >> testChooseText [

	| merge |
	merge := self conflictIn: #merge.
	merge conflicts first chooseText: (self method: 'a' body: '^ 1 + 2').
	self assert: merge contents equals: (self fileWith: {
				 ('a' -> '^ 1 + 2').
				 ('b' -> '^ 3') })
]

{ #category : 'tests - conflicts' }
MrgTonelMergeTest >> testChooseWrongText [

	| merge conflict |
	merge := self conflictIn: #merge.
	conflict := merge conflicts first.
	self should: [ conflict chooseText: (self method: 'other' body: '^ 1') ] raise: MrgTonelError.
	self should: [ conflict chooseText: 'a ^ 1' ] raise: MrgTonelError.
	self assert: merge hasConflicts
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testClassSideIsAnotherMethod [

	| base ours theirs |
	base := (self fileWith: { ('a' -> '^ 0') }) copyReplaceAll: 'Foo >>' with: 'Foo class >>'.
	ours := base copyReplaceAll: '^ 0' with: '^ 1'.
	theirs := base , (self method: 'a' body: '^ 2').
	self
		assertMerge: base
		with: ours
		and: theirs
		gives: ours , (self method: 'a' body: '^ 2')
]

{ #category : 'tests - sound methods' }
MrgTonelMergeTest >> testCodeAfterReturnThatWasThere [
	"Each version has the same code after a return. The merge does not make it worse."

	| file |
	file := [ :first :last |
		        self fileWith:
			        { ('a' -> ('<l><t>self <1s>.<l><t>^ 1.<l><t>self two.<l><t>self three.<l><t>^ <2s>' expandMacrosWith: first with: last)) } ].
	self
		assertMerge: (file value: 'one' value: '2')
		with: (file value: 'ONE' value: '2')
		and: (file value: 'one' value: '3')
		gives: (file value: 'ONE' value: '3')
]

{ #category : 'tests - files' }
MrgTonelMergeTest >> testExtension [

	| versions |
	versions := {
		            { ('a' -> '^ 0') }.
		            {
			            ('a' -> '^ 0').
			            ('b' -> '^ 1') }.
		            { ('a' -> '^ 2') }.
		            {
			            ('a' -> '^ 2').
			            ('b' -> '^ 1') } } collect: [ :methods |
			            'Extension { #name : ''Foo'' }<l>' expandMacros
			            , (String streamContents: [ :stream | methods do: [ :each | stream << (self method: each key body: each value) ] ]) ].
	self
		assertMerge: versions first
		with: versions second
		and: versions third
		gives: versions fourth
]

{ #category : 'tests - files' }
MrgTonelMergeTest >> testFileAddedOnBothSides [

	| merge |
	self
		assertMerge: nil
		with: (self fileWith: { ('a' -> '^ 0') })
		and: (self fileWith: {
					 ('a' -> '^ 0').
					 ('b' -> '^ 1') })
		gives: (self fileWith: {
					 ('a' -> '^ 0').
					 ('b' -> '^ 1') }).
	merge := self merge: '' with: (self fileWith: { ('a' -> '^ 0') }) and: (self fileWith: { ('a' -> '^ 1') }).
	self assert: merge conflicts size equals: 1
]

{ #category : 'tests - files' }
MrgTonelMergeTest >> testFileThatIsNotUnderstood [

	| good |
	good := self fileWith: { ('a' -> '^ 0') }.
	{
		'Hello'.
		(good allButLast: 3).
		(good , (self method: 'a' body: '^ 1')).
		(good copyReplaceAll: 'Foo >>' with: 'Bar >>') } do: [ :bad |
			self should: [ self merge: good with: good and: bad ] raise: MrgTonelError.
			self should: [ self merge: bad with: good and: good ] raise: MrgTonelError ]
]

{ #category : 'tests - bytes' }
MrgTonelMergeTest >> testKeepLineEnds [

	| versions |
	versions := {
		            {
			            ('a' -> '^ 0').
			            ('b' -> '^ 0') }.
		            {
			            ('a' -> '^ 1').
			            ('b' -> '^ 0') }.
		            {
			            ('a' -> '^ 0').
			            ('b' -> '^ 2') }.
		            {
			            ('a' -> '^ 1').
			            ('b' -> '^ 2') } } collect: [ :methods | self fileWith: methods ].
	{
		String cr.
		String crlf } do: [ :lineEnd |
			| texts |
			texts := versions collect: [ :text | text withLineEndings: lineEnd ].
			self
				assertMerge: texts first
				with: texts second
				and: texts third
				gives: texts fourth ]
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testKeepOrderOfFile [
	"The methods of this file are not sorted, and they stay so."

	self
		assertMerge: (self fileWith: {
					 ('z' -> '^ 0').
					 ('a' -> '^ 0') })
		with: (self fileWith: {
					 ('z' -> '^ 1').
					 ('a' -> '^ 0') })
		and: (self fileWith: {
					 ('z' -> '^ 0').
					 ('a' -> '^ 2') })
		gives: (self fileWith: {
					 ('z' -> '^ 1').
					 ('a' -> '^ 2') })
]

{ #category : 'tests - bytes' }
MrgTonelMergeTest >> testLastMethodWithoutLineEnd [
	"A method comes after the one that has no line end."

	| base |
	base := (self fileWith: { ('a' -> '^ 0') }) allButLast.
	self
		assertMerge: base
		with: (base copyReplaceAll: '^ 0' with: '^ 1')
		and: base , String lf , (self method: 'b' body: '^ 2') allButLast
		gives: (self fileWith: {
					 ('a' -> '^ 1').
					 ('b' -> '^ 2') }) allButLast
]

{ #category : 'tests - sound methods' }
MrgTonelMergeTest >> testLinesTogetherLeaveCodeAfterReturn [
	"One side answers the result, the other answers something else after it. Pharo 14 and later do not compile both together."

	self
		assertConflict: (self fileWith: { ('a' -> 'self<l><t><t>x: 1<l><t><t>y: 2<l><t><t>z: 3' expandMacros) })
		with: (self fileWith: { ('a' -> '^ self<l><t><t>x: 1<l><t><t>y: 2<l><t><t>z: 3' expandMacros) })
		and: (self fileWith: { ('a' -> 'self<l><t><t>x: 1<l><t><t>y: 2<l><t><t>z: 3.<l><t>^ 0' expandMacros) })
		in: 'Foo>>#a'
		because: 'changed on both sides, and the lines put together would not be a sound method'
]

{ #category : 'tests - sound methods' }
MrgTonelMergeTest >> testLinesTogetherUseRemovedTemporary [
	"Each change is right alone. Together, a line uses a variable that is no longer declared."

	self
		assertConflict: (self fileWith: { ('a' -> '| t |<l><t>self one.<l><t>self two.<l><t>self three.<l><t>^ 0' expandMacros) })
		with: (self fileWith: { ('a' -> '| u |<l><t>self one.<l><t>self two.<l><t>self three.<l><t>^ 0' expandMacros) })
		and: (self fileWith: { ('a' -> '| t |<l><t>self one.<l><t>self two.<l><t>self three.<l><t>^ t' expandMacros) })
		in: 'Foo>>#a'
		because: 'changed on both sides, and the lines put together would not be a sound method'
]

{ #category : 'tests - conflicts' }
MrgTonelMergeTest >> testMarkersAroundEntry [

	| base merge |
	base := self variables: #( 'x' ) methods: {  }.
	merge := self
		         merge: base
		         with: (base copyReplaceAll: '''Object''' with: '''Model''')
		         and: (base copyReplaceAll: '''Object''' with: '''Morph''').
	self assert: merge conflictCount equals: 1.
	self assert: merge contents equals: (base
			 copyReplaceAll: '<t>#superclass : ''Object'',<l>' expandMacros
			 with: '%<%<%<%<%<%<%<<l><t>#superclass : ''Model'',<l>=======<l><t>#superclass : ''Morph'',<l>%>%>%>%>%>%>%><l>' expandMacros)
]

{ #category : 'tests - conflicts' }
MrgTonelMergeTest >> testMarkersAroundOneMethod [

	self assert: (self conflictIn: #merge) contents equals: (self definitionWith: #( 'x' ))
		,
			'<l>%<%<%<%<%<%<%<<l>{ #category : ''all'' }<l>Foo %>%> a [<l><t>^ 1<l>]<l>=======<l>{ #category : ''all'' }<l>Foo %>%> a [<l><t>^ 2<l>]<l>%>%>%>%>%>%>%><l>'
				expandMacros , (self method: 'b' body: '^ 3')
]

{ #category : 'tests - conflicts' }
MrgTonelMergeTest >> testMarkersWithBase [

	#( diff3 zdiff3 ) do: [ :style |
			self assert: ((self conflictIn: style) contents includesSubstring:
					 '|||||||<l>{ #category : ''all'' }<l>Foo %>%> a [<l><t>^ 0<l>]<l>=======<l>' expandMacros) ]
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testMoveInFileAndChange [
	"One side sorted the methods, the other changed one."

	self
		assertMerge: (self fileWith: {
					 ('z' -> '^ 0').
					 ('a' -> '^ 0') })
		with: (self fileWith: {
					 ('a' -> '^ 0').
					 ('z' -> '^ 0') })
		and: (self fileWith: {
					 ('z' -> '^ 0').
					 ('a' -> '^ 2') })
		gives: (self fileWith: {
					 ('a' -> '^ 2').
					 ('z' -> '^ 0') })
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testMoveToAnotherProtocolAndChange [

	self
		assertMerge: (self definitionWith: #( 'x' )) , (self method: 'a' body: '^ 0' protocol: 'old')
		with: (self definitionWith: #( 'x' )) , (self method: 'a' body: '^ 0' protocol: 'new')
		and: (self definitionWith: #( 'x' )) , (self method: 'a' body: '^ 1' protocol: 'old')
		gives: (self definitionWith: #( 'x' )) , (self method: 'a' body: '^ 1' protocol: 'new')
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testMoveToTwoProtocols [

	self
		assertConflict: (self definitionWith: #( 'x' )) , (self method: 'a' body: '^ 0' protocol: 'old')
		with: (self definitionWith: #( 'x' )) , (self method: 'a' body: '^ 0' protocol: 'one')
		and: (self definitionWith: #( 'x' )) , (self method: 'a' body: '^ 0' protocol: 'two')
		in: 'Foo>>#a'
		because: 'put in two protocols'
]

{ #category : 'tests - definition' }
MrgTonelMergeTest >> testMovedToTwoTags [
	"The category, the package and the tag say one thing in three entries."

	| versions |
	versions := #( 'A' 'B' 'C' ) collect: [ :tag |
			            (self variables: #( 'x' ) methods: {  })
				            copyReplaceAll: '#category : ''Foo'',<l><t>#package : ''Foo''' expandMacros
				            with: ('#category : ''Foo-<1s>'',<l><t>#package : ''Foo'',<l><t>#tag : ''<1s>''' expandMacrosWith: tag) ].
	self
		assertConflict: versions first
		with: versions second
		and: versions third
		in: #( 'class definition' )
]

{ #category : 'tests - bytes' }
MrgTonelMergeTest >> testOneSideChangedLineEnds [

	self
		assertMerge: (self fileWith: { ('a' -> '^ 0') })
		with: ((self fileWith: { ('a' -> '^ 0') }) withLineEndings: String crlf)
		and: (self fileWith: { ('a' -> '^ 1') })
		gives: ((self fileWith: { ('a' -> '^ 1') }) withLineEndings: String crlf)
]

{ #category : 'tests - bytes' }
MrgTonelMergeTest >> testOneSideWroteWithNewTonel [
	"Symbols became strings: this changes nothing for Pharo. The other side's change is kept, and so is the new form."

	| new |
	new := self fileWith: { ('a' -> '^ 0') }.
	self
		assertMerge: ((new copyReplaceAll: '''all''' with: '#all') copyReplaceAll: '''Object''' with: '#Object')
		with: new
		and: (((self fileWith: { ('a' -> '^ 1') }) copyReplaceAll: '''all''' with: '#all') copyReplaceAll: '''Object''' with: '#Object')
		gives: (self fileWith: { ('a' -> '^ 1') })
]

{ #category : 'tests - files' }
MrgTonelMergeTest >> testPackageFile [

	| text |
	text := 'Package { #name : ''Foo'' }<l>' expandMacros.
	self
		assertMerge: text
		with: text , String lf
		and: text
		gives: text , String lf
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testRemoveOnOneSide [
	"The other side changed the next method."

	self
		assertMerge: (self fileWith: {
					 ('a' -> '^ 0').
					 ('b' -> '^ 0') })
		with: (self fileWith: { ('b' -> '^ 0') })
		and: (self fileWith: {
					 ('a' -> '^ 0').
					 ('b' -> '^ 1') })
		gives: (self fileWith: { ('b' -> '^ 1') })
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testRemoveWhatTheOtherChanged [

	self
		assertConflict: (self fileWith: { ('a' -> '^ 0') })
		with: (self fileWith: {  })
		and: (self fileWith: { ('a' -> '^ 1') })
		in: 'Foo>>#a'
		because: 'removed by us, changed by them'
]

{ #category : 'tests - names' }
MrgTonelMergeTest >> testRenameClassAndChangeMethod [

	| rename |
	rename := [ :text | (text copyReplaceAll: '''Foo''' with: '''Bar''') copyReplaceAll: 'Foo >>' with: 'Bar >>' ].
	self
		assertMerge: (self fileWith: { ('a' -> '^ 0') })
		with: (rename value: (self fileWith: { ('a' -> '^ 0') }))
		and: (self fileWith: {
					 ('a' -> '^ 1').
					 ('b' -> '^ 2') })
		gives: (rename value: (self fileWith: {
						  ('a' -> '^ 1').
						  ('b' -> '^ 2') }))
]

{ #category : 'tests - names' }
MrgTonelMergeTest >> testRenameClassInTwoWays [

	| base |
	base := self fileWith: {  }.
	self
		should: [
		self merge: base with: (base copyReplaceAll: '''Foo''' with: '''Bar''') and: (base copyReplaceAll: '''Foo''' with: '''Zork''') ]
		raise: MrgTonelError
]

{ #category : 'tests - names' }
MrgTonelMergeTest >> testRenameMethodAndChangeIt [
	"The change goes in the method with the new name."

	| body merge |
	body := [ :end | 'self doOneThing.<l><t>self doAnotherThing.<l><t>self doTheLastThing: <1s>' expandMacrosWith: end ].
	self
		assertMerge: (self fileWith: { ('old' -> (body value: '1')) })
		with: (self fileWith: { ('new' -> (body value: '1')) })
		and: (self fileWith: { ('old' -> (body value: '2')) })
		gives: (self fileWith: { ('new' -> (body value: '2')) }).
	merge := self
		         merge: (self fileWith: { ('old' -> (body value: '1')) })
		         with: (self fileWith: { ('new' -> (body value: '1')) })
		         and: (self fileWith: { ('old' -> (body value: '2')) }).
	self
		assert: (merge pieces select: [ :piece | piece isMerged ] thenCollect: [ :piece | piece reason ]) asArray
		equals: #( 'one side changed Foo>>#old, the other gave it this name' 'its change is in Foo>>#new, the new name of the method' )
]

{ #category : 'tests - names' }
MrgTonelMergeTest >> testRenameMethodAndMoveToTwoProtocols [
	"One side gave it a name and a protocol, the other a body and another protocol. It must not be lost."

	| base ours theirs merge |
	base := (self definitionWith: #( 'x' )) , (self method: 'old' body: (self longBody: '1') protocol: 'private').
	ours := (self definitionWith: #( 'x' )) , (self method: 'new' body: (self longBody: '1') protocol: 'accessing').
	theirs := (self definitionWith: #( 'x' )) , (self method: 'old' body: (self longBody: '2') protocol: 'computing').
	self
		assertConflict: base
		with: ours
		and: theirs
		in: 'Foo>>#new'
		because: 'put in two protocols'.
	self
		assertConflict: base
		with: theirs
		and: ours
		in: 'Foo>>#new'
		because: 'put in two protocols'.
	merge := self merge: base with: ours and: theirs.
	merge chooseAll: #theirs.
	self
		assert: merge contents
		equals: (self definitionWith: #( 'x' )) , (self method: 'new' body: (self longBody: '2') protocol: 'computing')
]

{ #category : 'tests - names' }
MrgTonelMergeTest >> testRenameMethodInTheSameWay [

	| new |
	new := self fileWith: { ('new' -> (self longBody: '1')) }.
	self
		assertMerge: (self fileWith: { ('old' -> (self longBody: '1')) })
		with: new
		and: new
		gives: new
]

{ #category : 'tests - names' }
MrgTonelMergeTest >> testRenameMethodInTwoWays [

	| base ours theirs merge |
	base := self fileWith: { ('old' -> (self longBody: '1')) }.
	ours := self fileWith: { ('one' -> (self longBody: '1')) }.
	theirs := self fileWith: { ('two' -> (self longBody: '1')) }.
	self
		assertConflict: base
		with: ours
		and: theirs
		in: #( 'Foo>>#one' 'Foo>>#two' ).
	merge := self merge: base with: ours and: theirs.
	merge chooseAll: #theirs.
	self assert: merge contents equals: theirs
]

{ #category : 'tests - names' }
MrgTonelMergeTest >> testRenameMethodThatTheOtherRemoved [

	| base ours theirs merge |
	base := self fileWith: { ('old' -> (self longBody: '1')) }.
	ours := self fileWith: { ('new' -> (self longBody: '1')) }.
	theirs := self fileWith: {  }.
	self
		assertConflict: base
		with: ours
		and: theirs
		in: 'Foo>>#new'
		because: 'renamed by us from Foo>>#old, removed or renamed by them'.
	self
		assertConflict: base
		with: theirs
		and: ours
		in: 'Foo>>#new'
		because: 'renamed by them from Foo>>#old, removed or renamed by us'.
	merge := self merge: base with: ours and: theirs.
	merge chooseAll: #theirs.
	self assert: merge contents equals: theirs
]

{ #category : 'tests - names' }
MrgTonelMergeTest >> testShortMethodIsNotSeenAsRenamed [

	self
		assertConflict: (self fileWith: { ('old' -> '^ 0') })
		with: (self fileWith: { ('new' -> '^ 0') })
		and: (self fileWith: { ('old' -> '^ 1') })
		in: #( 'Foo>>#old' )
]

{ #category : 'tests - sound methods' }
MrgTonelMergeTest >> testTemporaryWithTheNameOfARemovedVariable [

	self
		assertMerge: (self variables: #( 'x' 'y' ) methods: { ('a' -> '^ 0') })
		with: (self variables: #( 'x' ) methods: { ('a' -> '^ 0') })
		and: (self variables: #( 'x' 'y' ) methods: { ('a' -> '| y | ^ y') })
		gives: (self variables: #( 'x' ) methods: { ('a' -> '| y | ^ y') })
]

{ #category : 'tests - methods' }
MrgTonelMergeTest >> testTextInMethodLooksLikeMethod [
	"A string of a method can have lines that look like another method."

	| body |
	body := [ :end | '^ ''<l>{ #category : #a }<l>Foo %>%> b [<l><t>^ 1<l>]<l>'' , <1s>' expandMacrosWith: end ].
	self
		assertMerge: (self fileWith: {
					 ('a' -> (body value: 'self one')).
					 ('c' -> '^ 0') })
		with: (self fileWith: {
					 ('a' -> (body value: 'self two')).
					 ('c' -> '^ 0') })
		and: (self fileWith: {
					 ('a' -> (body value: 'self one')).
					 ('b' -> '^ 5').
					 ('c' -> '^ 0') })
		gives: (self fileWith: {
					 ('a' -> (body value: 'self two')).
					 ('b' -> '^ 5').
					 ('c' -> '^ 0') })
]

{ #category : 'tests - bytes' }
MrgTonelMergeTest >> testUnchangedSideGivesTheOther [

	| base changed |
	base := self fileWith: {
			        ('z' -> '^ 0').
			        ('a' -> '^   0  ') }.
	changed := (self variables: #( 'x' 'y' ) methods: { ('b' -> '^ 1') }) , (String new: 3 withAll: Character lf).
	self
		assertMerge: base
		with: base
		and: changed
		gives: changed.
	self
		assertMerge: changed
		with: changed
		and: base
		gives: base.
	self
		assertMerge: base
		with: changed
		and: changed
		gives: changed
]

{ #category : 'tests - conflicts' }
MrgTonelMergeTest >> testUndoChoice [

	| merge conflict |
	merge := self conflictIn: #merge.
	conflict := merge conflicts first.
	conflict choose: #ours.
	conflict undoChoice.
	self assert: merge hasConflicts.
	self assert: merge contents equals: (self conflictIn: #merge) contents
]

{ #category : 'tests - sound methods' }
MrgTonelMergeTest >> testUseVariableThatTheOtherRemoved [

	self
		assertConflict: (self variables: #( 'x' 'y' ) methods: { ('a' -> '^ 0') })
		with: (self variables: #( 'x' ) methods: { ('a' -> '^ 0') })
		and: (self variables: #( 'x' 'y' ) methods: { ('a' -> '^ y') })
		in: 'Foo>>#a'
		because: 'uses the variable y, which the other side removed'
]

{ #category : 'helpers' }
MrgTonelMergeTest >> variables: variableNames methods: associations [

	^ String streamContents: [ :stream |
			  stream << (self definitionWith: variableNames).
			  associations do: [ :each | stream << (self method: each key body: each value) ] ]
]
