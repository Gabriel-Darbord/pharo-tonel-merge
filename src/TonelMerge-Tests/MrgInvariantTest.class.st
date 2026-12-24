"
I make random edits on both sides of classes of this image, and I test what must be true of every merge:

- with a side that did not change, the result is the other side;
- when the sides change places, the methods and the conflicts are the same;
- each method of the result is the one of a version, or is reported as merged;
- `MrgMergeCheck` finds nothing wrong.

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
			base := (TonelWriter sourceCodeOf: (self classes atWrap: seed)) utf8Encoded asString withUnixLineEndings.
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

{ #category : 'tests' }
MrgInvariantTest >> testRandomEdits [

	self checkSeeds: (1 to: 60)
]
