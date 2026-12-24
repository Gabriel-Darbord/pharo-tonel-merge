"
I test the pane of the inspector without a window.
"
Class {
	#name : 'MrgConflictsPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'merge',
		'presenter'
	],
	#category : 'TonelMerge-UI-Tests',
	#package : 'TonelMerge-UI-Tests'
}

{ #category : 'running' }
MrgConflictsPresenterTest >> mergeBodies: bodies lineEnd: aString [
	"Two methods, each with the three bodies."

	| texts |
	texts := bodies collect: [ :body |
			         | text |
			         text := ('Class { #name : #Foo }<l>Foo %>%> a [ ^ <1s> ]<l>Foo %>%> b [ ^ <1s> ]<l>'
				                  copyReplaceAll: '<l>'
				                  with: aString) expandMacrosWith: body.
			         { ('A/Foo.class.st' -> text utf8Encoded asString) } asDictionary ].
	merge := MrgPackageMerge base: texts first ours: texts second theirs: texts third.
	presenter := MrgConflictsPresenter on: merge
]

{ #category : 'accessing' }
MrgConflictsPresenterTest >> mergedText [

	^ (merge contents at: 'A/Foo.class.st') asByteArray utf8Decoded
]

{ #category : 'running' }
MrgConflictsPresenterTest >> setUp [

	super setUp.
	self mergeBodies: #( '1' '2' '3' ) lineEnd: '<l>'
]

{ #category : 'tests' }
MrgConflictsPresenterTest >> testChooseASide [

	presenter detail choose: #ours.
	presenter table selectIndex: 2.
	self assert: presenter detail item label equals: 'Foo>>#b'.
	presenter detail choose: #theirs.
	self deny: merge hasConflicts.
	self assert: self mergedText equals: 'Class { #name : #Foo }<l>Foo %>%> a [ ^ 2 ]<l>Foo %>%> b [ ^ 3 ]<l>' expandMacros
]

{ #category : 'tests' }
MrgConflictsPresenterTest >> testInspectorFindsThePane [

	{
		merge.
		merge files first.
		merge files first tonel } do: [ :each | self assert: each inspectionConflicts rowsText size equals: 2 ]
]

{ #category : 'tests' }
MrgConflictsPresenterTest >> testKeepsTheBytes [
	"A name with an accent, and the ends of line of Windows."

	| word |
	word := '''' , 233 asCharacter asString , ''''.
	self
		mergeBodies: {
				'1'.
				'2'.
				word }
		lineEnd: '<r><l>'.
	self assert: (presenter detail textOf: #theirs) trimBoth equals: 'Foo >> a [ ^ ' , word , ' ]'.
	presenter detail
		resultText: 'Foo >> a [ ^ 2 , ' , word , ' ]' , String cr;
		chooseWrittenText.
	self assert: (self mergedText includesSubstring: ('Foo %>%> a [ ^ 2 , <1s> ]<r><l>' expandMacrosWith: word))
]

{ #category : 'tests' }
MrgConflictsPresenterTest >> testNoConflict [

	self mergeBodies: #( '1' '1' '3' ) lineEnd: '<l>'.
	self assertEmpty: presenter rowsText.
	self assert: presenter detail resultText equals: ''
]

{ #category : 'tests' }
MrgConflictsPresenterTest >> testRefusesAWrongResult [

	presenter detail chooseWrittenText.
	self assert: (presenter detail messageText includesSubstring: 'markers').
	presenter detail
		resultText: 'Foo >> other [ ^ 2 ]';
		chooseWrittenText.
	self assert: presenter detail messageText equals: 'Foo>>#other is not Foo>>#a'.
	self assert: merge conflicts size equals: 2
]

{ #category : 'tests' }
MrgConflictsPresenterTest >> testShowsTheThreeSides [

	self
		assert: presenter rowsText
		equals: #( 'A/Foo.class.st: Foo>>#a, changed on both sides' 'A/Foo.class.st: Foo>>#b, changed on both sides' ).
	self
		assert: (#( base ours theirs ) collect: [ :side | (presenter detail textOf: side) trimBoth ])
		equals: #( 'Foo >> a [ ^ 1 ]' 'Foo >> a [ ^ 2 ]' 'Foo >> a [ ^ 3 ]' ).
	self assert: (presenter detail resultText includesSubstring: '<<<<<<< ours')
]

{ #category : 'tests' }
MrgConflictsPresenterTest >> testUndo [

	presenter detail choose: #ours.
	self assert: merge conflicts size equals: 1.
	presenter detail undoChoice.
	self assert: merge conflicts size equals: 2.
	self assert: (presenter detail resultText includesSubstring: '<<<<<<< ours')
]

{ #category : 'tests' }
MrgConflictsPresenterTest >> testWriteTheResult [

	presenter detail
		resultText: 'Foo >> a [ ^ 2 + 3 ]' , String cr;
		chooseWrittenText.
	self assert: presenter detail messageText equals: ''.
	self assert: merge conflicts size equals: 1.
	self assert: (self mergedText includesSubstring: 'Foo >> a [ ^ 2 + 3 ]' , String lf)
]
