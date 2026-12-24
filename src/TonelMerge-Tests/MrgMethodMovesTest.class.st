"
I merge every pair of edits of one method that can be in two files: in the file of its class, and in an extension of another package. An edit is what a side has in each of the two files, nil or an array with:

- the selector, old or new;
- the protocol;
- what changed in the body: nothing, the first line, the last line, or everything. A body can also only call the new selector.

I do this with a body that sends messages, and with one that has only literals.

I do not know the right result. I know facts of each version: which method is in which file, and which lines and protocols are there. A fact that a side removed must not be in a result without conflict, and a fact that a side added must be there. No method can be in both files.
"
Class {
	#name : 'MrgMethodMovesTest',
	#superclass : 'TestCase',
	#instVars : [
		'template'
	],
	#category : 'TonelMerge-Tests-Tests',
	#package : 'TonelMerge-Tests',
	#tag : 'Tests'
}

{ #category : 'helpers' }
MrgMethodMovesTest >> bodyFor: anEdit side: aNumber [
	"Each side writes its own text in what it changes. The other body has nothing of the old one, and is the same on each side."

	| change number |
	change := anEdit third.
	number := aNumber asString.
	change = #call ifTrue: [ ^ '^ self new' ].
	change = #other ifTrue: [ ^ '^ #' , anEdit first ].
	change = #another ifTrue: [ ^ '^ #' , anEdit first , number ].
	^ template
		  expandMacrosWith: (change = #first
				   ifTrue: [ 'begin' , number ]
				   ifFalse: [ 'begin' ])
		  with: (change = #last
				   ifTrue: [ 'end' , number ]
				   ifFalse: [ 'end' ])
]

{ #category : 'helpers' }
MrgMethodMovesTest >> checkEveryPairFrom: baseEdit [

	| base |
	base := self versionFor: baseEdit side: 0.
	self edits do: [ :one |
			self edits do: [ :two |
					| merge |
					merge := MrgPackageMerge base: base ours: (self versionFor: one side: 1) theirs: (self versionFor: two side: 2).
					merge hasConflicts ifFalse: [
							| faults |
							faults := self faultsOf: merge isClear: ((self is: one clearFrom: baseEdit) and: [ self is: two clearFrom: baseEdit ]).
							self
								assert: {
										one.
										two } -> faults
								equals: {
										one.
										two } -> #(  ) ] ] ]
]

{ #category : 'helpers' }
MrgMethodMovesTest >> edits [
	"What a side can have, but not the same selector in both files."

	| inClass inExtension all |
	inClass := OrderedCollection with: nil.
	#( old new ) do: [ :selector |
			#( a b ) do: [ :protocol |
					#( nothing first last ) do: [ :change |
							inClass add: {
									selector.
									protocol.
									change } ] ] ].
	inExtension := OrderedCollection with: nil with: #( old '*B' call ).
	#( old new ) do: [ :selector |
			#( nothing first other another ) do: [ :change |
					inExtension add: {
							selector.
							'*B'.
							change } ] ].
	all := OrderedCollection new.
	inClass do: [ :one |
			inExtension do: [ :two |
					(one isNotNil and: [ two isNotNil and: [ one first = two first ] ]) ifFalse: [
							all add: {
									one.
									two } ] ] ].
	^ all
]

{ #category : 'helpers' }
MrgMethodMovesTest >> factsOf: texts [
	"The protocol of an extension says only in which file it is."

	| facts |
	facts := Set new.
	texts keysAndValuesDo: [ :path :text |
			(TonelParser parseString: text) select: [ :each | each isMethodDefinition ] thenDo: [ :method |
					facts add: #method -> (method selector -> path).
					method protocol first = $* ifFalse: [ facts add: #protocol -> method protocol ].
					method source lines allButFirst do: [ :line | facts add: #line -> line trimBoth ] ] ].
	^ facts
]

{ #category : 'helpers' }
MrgMethodMovesTest >> faultsOf: aPackageMerge isClear: aBoolean [
	"The facts that are not as the versions say, and the selectors that are in both files. When it is not clear which method is the old one, only the facts about the places can be compared."

	| result versions all selectors |
	result := self factsOf: aPackageMerge contents.
	versions := aPackageMerge versions collect: [ :texts | self factsOf: texts ].
	all := Set withAll: result.
	versions versions do: [ :facts | all addAll: facts ].
	aBoolean ifFalse: [ all := all select: [ :fact | fact key = #method ] ].
	selectors := (result select: [ :fact | fact key = #method ]) asArray collect: [ :fact | fact value key ].
	^ (all reject: [ :fact | (versions collect: [ :facts | facts includes: fact ]) chosen = (result includes: fact) ]) asArray
	  , (selectors asBag select: [ :selector | (selectors occurrencesOf: selector) > 1 ]) asSet asArray
]

{ #category : 'testing' }
MrgMethodMovesTest >> is: anEdit clearFrom: baseEdit [
	"Answer whether each method of the side is known to be the old one, or another one. With a new name, and also a changed line, nothing proves that it is the old one: the side added a method, and its lines say nothing about the lines of the base. In another file, the same body is a proof only when the side has the old name no more and the base did not have the new one."

	| isNewMethod |
	isNewMethod := (anEdit noneSatisfy: [ :edit | edit isNotNil and: [ edit first = #old ] ]) and: [
		               baseEdit noneSatisfy: [ :edit | edit isNotNil and: [ edit first = #new ] ] ].
	anEdit with: baseEdit do: [ :edit :before |
			(edit isNil or: [ edit first = #old or: [ #( other another ) includes: edit third ] ]) ifFalse: [
				(edit third = #nothing and: [ isNewMethod or: [ before isNotNil and: [ before first = #old ] ] ]) ifFalse: [ ^ false ] ] ].
	^ true
]

{ #category : 'helpers' }
MrgMethodMovesTest >> methodFor: anEdit side: aNumber [

	anEdit ifNil: [ ^ '' ].
	^ '<l>{ #category : ''<1s>'' }<l>Foo %>%> <2s> [<l><t><3s><l>]<l>'
		  expandMacrosWith: anEdit second
		  with: anEdit first
		  with: (self bodyFor: anEdit side: aNumber)
]

{ #category : 'running' }
MrgMethodMovesTest >> setUp [

	super setUp.
	template := 'self <1s>.<l><t>self doAnotherThing.<l><t>self doTheThirdThing.<l><t>^ self <2s>'
]

{ #category : 'tests' }
MrgMethodMovesTest >> testLiteralsInTheClass [

	self useLiterals.
	self checkEveryPairFrom: #( #( old a nothing ) nil )
]

{ #category : 'tests' }
MrgMethodMovesTest >> testLiteralsInTheExtension [

	self useLiterals.
	self checkEveryPairFrom: #( nil #( old '*B' nothing ) )
]

{ #category : 'tests' }
MrgMethodMovesTest >> testMethodInTheClass [

	self checkEveryPairFrom: #( #( old a nothing ) nil )
]

{ #category : 'tests' }
MrgMethodMovesTest >> testMethodInTheClassAndAnotherInTheExtension [

	self checkEveryPairFrom: #( #( old a nothing ) #( new '*B' other ) )
]

{ #category : 'tests' }
MrgMethodMovesTest >> testMethodInTheExtension [

	self checkEveryPairFrom: #( nil #( old '*B' nothing ) )
]

{ #category : 'helpers' }
MrgMethodMovesTest >> useLiterals [

	template := '^ #( <1s><l><t>#doAnotherThing<l><t>#doTheThirdThing<l><t><2s> )'
]

{ #category : 'helpers' }
MrgMethodMovesTest >> versionFor: anEdit side: aNumber [

	| texts |
	texts := Dictionary new.
	texts
		at: 'A/Foo.class.st'
		put:
		'Class { #name : #Foo, #superclass : #Object, #category : #A }<l>' expandMacros , (self methodFor: anEdit first side: aNumber).
	anEdit second ifNotNil: [ :edit |
		texts at: 'B/Foo.extension.st' put: 'Extension { #name : #Foo }<l>' expandMacros , (self methodFor: edit side: aNumber) ].
	^ texts
]
