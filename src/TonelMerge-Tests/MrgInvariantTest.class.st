"
I make random edits on both sides of classes of this image, and I test what must be true of every merge:

- with a side that did not change, the result is the other side;
- when the sides change places, the methods and the conflicts are the same;
- each method of the result is the one of a version, or is reported as merged;
- `MrgMergeCheck` finds nothing wrong.

Half of the classes keep only a few methods, so that both sides edit the same ones.

For more edits than in the tests of each day:

```smalltalk
MrgInvariantTest new checkSeeds: (1 to: 1000)
```
"
Class {
	#name : 'MrgInvariantTest',
	#superclass : 'TestCase',
	#category : 'TonelMerge-Tests-Tests',
	#package : 'TonelMerge-Tests',
	#tag : 'Tests'
}

{ #category : 'helpers' }
MrgInvariantTest >> check: base with: ours and: theirs seed: seed [
	"The seed is in what I compare, so that a failure prints it."

	| merge swapped |
	merge := MrgTonelMerge base: base ours: ours theirs: theirs.
	swapped := MrgTonelMerge base: base ours: theirs theirs: ours.
	self assertCollection: (merge conflicts collect: #label) hasSameElements: (swapped conflicts collect: #label).
	merge chooseAll: #ours.
	swapped chooseAll: #theirs.
	self assertCollection: (merge file methods collect: #contents) hasSameElements: (swapped file methods collect: #contents).
	self checkOriginOfMethods: merge.
	{
		merge.
		swapped } do: [ :each | self assert: seed -> (MrgMergeCheck on: each) faults equals: seed -> #(  ) ]
]

{ #category : 'helpers' }
MrgInvariantTest >> checkOriginOfMethods: merge [
	"A conflict was reported too, and the chosen side can have the protocol that the other side gave."

	| known |
	known := Set new.
	merge files versions do: [ :file | known addAll: (file methods collect: #contents) ].
	merge pieces
		select: [ :piece | piece isMethod and: [ #( merged conflict ) includes: piece outcome ] ]
		thenDo: [ :piece | piece result ifNotNil: [ :method | known add: method contents ] ].
	merge file methods do: [ :method | self assert: (known includes: method contents) ]
]

{ #category : 'helpers' }
MrgInvariantTest >> checkSeeds: anInterval [

	anInterval do: [ :seed |
			| edits base ours theirs |
			edits := MrgRandomEdits seed: seed.
			base := self textFor: seed.
			ours := edits edit: base times: 1 + (seed \\ 12).
			theirs := edits edit: base times: 1 + (seed // 12 \\ 12).
			self checkUnchangedSides: base with: ours.
			self checkUnchangedSides: base with: theirs.
			self
				check: base
				with: ours
				and: theirs
				seed: seed ]
]

{ #category : 'helpers' }
MrgInvariantTest >> checkUnchangedSides: base with: changed [

	#( #( 1 1 2 ) #( 1 2 1 ) #( 1 2 2 ) ) do: [ :places |
			| texts |
			texts := places collect: [ :place |
					         {
						         base.
						         changed } at: place ].
			self assert: (MrgTonelMerge base: texts first ours: texts second theirs: texts third) contents equals: changed ]
]

{ #category : 'helpers' }
MrgInvariantTest >> classes [
	"Classes with slots, class side methods, and strings that look like code."

	^ {
		  OrderedCollection.
		  Interval.
		  Date.
		  TestResult.
		  ReadStream.
		  Fraction.
		  MrgTonelReader.
		  MrgPatchReader.
		  String.
		  Announcer }
]

{ #category : 'accessing' }
MrgInvariantTest >> defaultTimeLimit [
	"Each class is written, merged and read again several times."

	^ 5 minutes
]

{ #category : 'helpers' }
MrgInvariantTest >> editsOfOneMethod [
	"Each is a selector, a protocol, and what changes in the source: nothing, the first line or the last one. Or nil, when the method is removed."

	| edits |
	edits := OrderedCollection with: nil.
	#( old new third ) do: [ :selector |
			#( a b c ) do: [ :protocol |
					#( nothing first last ) do: [ :change |
							edits add: {
									selector.
									protocol.
									change } ] ] ].
	^ edits
]

{ #category : 'testing' }
MrgInvariantTest >> is: aValue and: anotherValue bothChangedFrom: anOldValue [

	^ aValue ~= anotherValue and: [ aValue ~= anOldValue and: [ anotherValue ~= anOldValue ] ]
]

{ #category : 'testing' }
MrgInvariantTest >> mustConflict: anEdit with: anotherEdit [
	"Answer whether the two sides made of the method two things that cannot be put together. A method with a new selector and another source is not known to be the old one: its side removed the old one."

	| edits known |
	edits := {
		         anEdit.
		         anotherEdit }.
	anEdit = anotherEdit ifTrue: [ ^ false ].
	(edits includes: #( old a nothing )) ifTrue: [ ^ false ].
	known := edits select: [ :edit | edit isNotNil and: [ edit first = #old or: [ edit third = #nothing ] ] ].
	known size = 1 ifTrue: [ ^ true ].
	known ifEmpty: [ ^ (edits includes: nil) not and: [ anEdit first = anotherEdit first ] ].
	^ (self is: anEdit first and: anotherEdit first bothChangedFrom: #old) or: [
		  self is: anEdit second and: anotherEdit second bothChangedFrom: #a ]
]

{ #category : 'tests' }
MrgInvariantTest >> testEveryPairOfEditsOfOneMethod [

	| base |
	base := self textWithEdit: #( old a nothing ).
	self editsOfOneMethod do: [ :one |
			self editsOfOneMethod do: [ :other |
					| ours theirs |
					ours := self textWithEdit: one.
					theirs := self textWithEdit: other.
					(self mustConflict: one with: other) ifTrue: [
							self
								assert: {
										one.
										other } -> (MrgTonelMerge base: base ours: ours theirs: theirs) hasConflicts
								equals: {
										one.
										other } -> true ].
					self
						check: base
						with: ours
						and: theirs
						seed: {
								one.
								other } ] ]
]

{ #category : 'tests' }
MrgInvariantTest >> testRandomEdits [

	self checkSeeds: (1 to: 60)
]

{ #category : 'helpers' }
MrgInvariantTest >> textFor: seed [
	"One of the classes. Every other time it keeps only its longest methods, so that both sides often edit the same one."

	| text file longest |
	text := (TonelWriter sourceCodeOf: (self classes atWrap: seed // 2)) utf8Encoded asString withUnixLineEndings.
	seed even ifTrue: [ ^ text ].
	file := MrgTonelFile readFrom: text.
	longest := (file methods asArray sorted: [ :one :other | one contents size > other contents size ]) first: 4.
	^ String streamContents: [ :stream |
			  file pieces
				  select: [ :piece | (file methods includes: piece) not or: [ longest includes: piece ] ]
				  thenDo: [ :piece | stream nextPutAll: piece contents ] ]
]

{ #category : 'helpers' }
MrgInvariantTest >> textWithEdit: anEdit [
	"A class where one method is edited so, between two that are not."

	| method |
	method := [ :selector :protocol :first :last |
		          '<l>{ #category : ''<2s>'' }<l>Foo %>%> <1s> [<l><t>self <3s>.<l><t>self doAnotherThing.<l><t>self doTheThirdThing.<l><t>^ self <4s><l>]<l>'
			          expandMacrosWith: selector
			          with: protocol
			          with: first
			          with: last ].
	^ String streamContents: [ :stream |
			  stream
				  << 'Class { #name : #Foo, #superclass : #Object, #category : #Foo }<l>' expandMacros;
				  << (method valueWithArguments: #( 'before' 'a' 'one' 'two' )).
			  anEdit ifNotNil: [
					  stream << (method valueWithArguments: {
							   anEdit first.
							   anEdit second.
							   (anEdit third = #first
								    ifTrue: [ 'beginAnew' ]
								    ifFalse: [ 'begin' ]).
							   (anEdit third = #last
								    ifTrue: [ 'endAnew' ]
								    ifFalse: [ 'end' ]) }) ].
			  stream << (method valueWithArguments: #( 'zork' 'a' 'three' 'four' )) ]
]
