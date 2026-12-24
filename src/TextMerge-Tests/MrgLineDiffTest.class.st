"
I test which lines `MrgLineDiff` finds changed, on small texts whose answer can be read.
"
Class {
	#name : 'MrgLineDiffTest',
	#superclass : 'TestCase',
	#category : 'TextMerge-Tests-Tests',
	#package : 'TextMerge-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
MrgLineDiffTest >> changesFrom: oldText to: newText [
	"Each change as its four numbers. In the texts, <l> is a line feed."

	^ (MrgLineDiff fromText: oldText expandMacros toText: newText expandMacros) changes collect: [ :change |
			  {
				  change oldStart.
				  change oldSize.
				  change newStart.
				  change newSize } ]
]

{ #category : 'tests' }
MrgLineDiffTest >> testAddedAndRemovedText [

	self assert: (self changesFrom: '' to: 'a<l>b<l>') equals: #( #( 1 0 1 2 ) ).
	self assert: (self changesFrom: 'a<l>b<l>' to: '') equals: #( #( 1 2 1 0 ) )
]

{ #category : 'tests' }
MrgLineDiffTest >> testAddedLinesGoAsLowAsTheyCan [
	"The new `]` could be the first or the second one."

	self assert: (self changesFrom: 'a<l>]<l>b<l>' to: 'a<l>]<l>x<l>]<l>b<l>') equals: #( #( 3 0 3 2 ) )
]

{ #category : 'tests' }
MrgLineDiffTest >> testAddedLinesTouchTheChangeOfTheOtherText [
	"Two of the three equal lines are new. They could be the last two, but then the text would have two changes."

	self assert: (self changesFrom: 'b<l>a<l>c<l>' to: 'a<l>a<l>c<l>') equals: #( #( 1 1 1 1 ) )
]

{ #category : 'tests' }
MrgLineDiffTest >> testLinesCanBeAnyCollection [

	self assert: (MrgLineDiff from: #( 1 2 3 ) asOrderedCollection to: #( 1 3 )) changes size equals: 1
]

{ #category : 'tests' }
MrgLineDiffTest >> testLinesKeepTheirEnd [

	self assert: (MrgLineDiff linesOf: 'a<l><l>b' expandMacros) equals: {
			('a' , String lf).
			String lf.
			'b' }.
	self assert: (MrgLineDiff linesOf: '') equals: #(  ).
	self assert: (MrgLineDiff linesOf: String lf) equals: { String lf }
]

{ #category : 'tests' }
MrgLineDiffTest >> testMissingLastLineEndIsAChange [

	self assert: (self changesFrom: 'a<l>b<l>' to: 'a<l>b') equals: #( #( 2 1 2 1 ) )
]

{ #category : 'tests' }
MrgLineDiffTest >> testReturnEndsNoLine [

	self assert: (MrgLineDiff linesOf: 'a<r>b<r><l>c' expandMacros) equals: {
			'a<r>b<r><l>' expandMacros.
			'c' }
]

{ #category : 'tests' }
MrgLineDiffTest >> testSameTextHasNoChange [

	self assertEmpty: (self changesFrom: 'a<l>b' to: 'a<l>b').
	self assertEmpty: (self changesFrom: '' to: '')
]

{ #category : 'tests' }
MrgLineDiffTest >> testTwoChanges [

	self assert: (self changesFrom: 'a<l>b<l>c<l>d<l>' to: 'A<l>b<l>c<l>d<l>e<l>') equals: #( #( 1 1 1 1 ) #( 5 0 5 1 ) )
]
