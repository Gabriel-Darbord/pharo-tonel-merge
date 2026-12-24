"
I find the differences between two sequences of lines, as Git does by default: with the algorithm of Eugene Myers (An O(ND) Difference Algorithm and Its Variations, 1986).

A line keeps its line feed, so a last line without one differs from the same line with one. Only a line feed ends a line, as in Git. The text of a method in an image has carriage returns instead: send it `withUnixLineEndings` first.

```smalltalk
| diff |
diff := MrgLineDiff fromText: 'a<l>b<l>c<l>' expandMacros toText: 'a<l>c<l>' expandMacros.
diff changes first
	"">>> a MrgChange(2,1 -> 2,0)""
```

I work in three steps:

1. The lines that cannot help are put aside: the ones both texts start or end with, the ones the other text does not have, and the very frequent ones in the middle of those.
2. An `MrgEditPath` compares what is left.
3. A group of changed lines that can move up or down without changing the result is moved, so that it touches a change of the other text, or as low as it can go. See `MrgLineGroup`.

The result decides which conflicts a merge has. This is why I follow Git in each of these steps.
"
Class {
	#name : 'MrgLineDiff',
	#superclass : 'Object',
	#instVars : [
		'oldLines',
		'newLines',
		'oldNumbers',
		'newNumbers',
		'oldMarks',
		'newMarks',
		'changes'
	],
	#category : 'TextMerge-Differences',
	#package : 'TextMerge',
	#tag : 'Differences'
}

{ #category : 'instance creation' }
MrgLineDiff class >> from: oldLines to: newLines [

	^ self new setOldLines: oldLines newLines: newLines
]

{ #category : 'instance creation' }
MrgLineDiff class >> fromText: oldText toText: newText [

	^ self from: (self linesOf: oldText) to: (self linesOf: newText)
]

{ #category : 'instance creation' }
MrgLineDiff class >> linesOf: aString [
	"Answer the lines of the text, each with its line feed. Only a line feed ends a line, as in Git: a carriage return before it belongs to the line."

	^ Array streamContents: [ :lines |
			  | start stop |
			  start := 1.
			  [ start <= aString size ] whileTrue: [
					  stop := aString indexOf: Character lf startingAt: start.
					  stop = 0 ifTrue: [ stop := aString size ].
					  lines nextPut: (aString copyFrom: start to: stop).
					  start := stop + 1 ] ]
]

{ #category : 'accessing' }
MrgLineDiff >> changes [
	"My differences, from the first line to the last."

	^ changes ifNil: [
			  self
				  numberLines;
				  markChangedLines;
				  slideGroups.
			  changes := self changesFromMarks ]
]

{ #category : 'private' }
MrgLineDiff >> changesFromMarks [

	| old new |
	old := MrgLineGroup numbers: oldNumbers marks: oldMarks.
	new := MrgLineGroup numbers: newNumbers marks: newMarks.
	^ Array streamContents: [ :stream |
			  [
				  (old isEmpty and: [ new isEmpty ]) ifFalse: [
						  stream nextPut: (MrgChange
								   oldStart: old start
								   size: old size
								   newStart: new start
								   size: new size) ].
				  old next.
				  new next ] whileTrue ]
]

{ #category : 'testing' }
MrgLineDiff >> isEmpty [

	^ self changes isEmpty
]

{ #category : 'private' }
MrgLineDiff >> isNoiseAt: anIndex in: kinds [
	"Answer whether the frequent line at this index is surrounded by lines the other text does not have. The lines looked at are the ones up to the next useful line on each side, one hundred at most. Lines must be absent on both sides, and be more than three times the frequent ones, where the line itself counts twice."

	| absent frequent |
	absent := 0.
	frequent := 2.
	{
		(anIndex - 1 to: (anIndex - 100 max: 1) by: -1).
		(anIndex + 1 to: (anIndex + 100 min: kinds size)) } do: [ :indexes |
			| absentHere |
			absentHere := 0.
			indexes
				detect: [ :index |
						| kind |
						kind := kinds at: index.
						kind = #absent ifTrue: [ absentHere := absentHere + 1 ].
						kind = #frequent ifTrue: [ frequent := frequent + 1 ].
						kind = #useful ]
				ifNone: [ ].
			absentHere = 0 ifTrue: [ ^ false ].
			absent := absent + absentHere ].
	^ absent > (frequent * 3)
]

{ #category : 'private' }
MrgLineDiff >> markChangedLines [

	| shortest head tail oldKept newKept |
	shortest := oldNumbers size min: newNumbers size.
	head := 0.
	[ head < shortest and: [ (oldNumbers at: head + 1) = (newNumbers at: head + 1) ] ] whileTrue: [ head := head + 1 ].
	tail := 0.
	[ tail < (shortest - head) and: [ (oldNumbers at: oldNumbers size - tail) = (newNumbers at: newNumbers size - tail) ] ]
		whileTrue: [ tail := tail + 1 ].
	oldKept := self
		           usefulLinesOf: oldNumbers
		           from: head + 1
		           to: oldNumbers size - tail
		           against: newNumbers
		           marks: oldMarks.
	newKept := self
		           usefulLinesOf: newNumbers
		           from: head + 1
		           to: newNumbers size - tail
		           against: oldNumbers
		           marks: newMarks.
	(MrgEditPath from: (oldKept collect: [ :index | oldNumbers at: index ]) to: (newKept collect: [ :index | newNumbers at: index ]))
		removedDo: [ :index | oldMarks at: (oldKept at: index) put: true ]
		addedDo: [ :index | newMarks at: (newKept at: index) put: true ]
]

{ #category : 'accessing' }
MrgLineDiff >> newLines [

	^ newLines
]

{ #category : 'private' }
MrgLineDiff >> numberLines [
	"Give equal lines the same number, and compare numbers from there on."

	| numbers |
	numbers := Dictionary new.
	oldNumbers := oldLines collect: [ :line | numbers at: line ifAbsentPut: [ numbers size + 1 ] ].
	newNumbers := newLines collect: [ :line | numbers at: line ifAbsentPut: [ numbers size + 1 ] ].
	oldMarks := Array new: oldLines size withAll: false.
	newMarks := Array new: newLines size withAll: false
]

{ #category : 'accessing' }
MrgLineDiff >> oldLines [

	^ oldLines
]

{ #category : 'private' }
MrgLineDiff >> roughSquareRootOf: anInteger [
	"A power of two near the square root."

	| root rest |
	root := 1.
	rest := anInteger.
	[ rest > 0 ] whileTrue: [
			root := root * 2.
			rest := rest // 4 ].
	^ root
]

{ #category : 'initialization' }
MrgLineDiff >> setOldLines: aCollection newLines: anotherCollection [

	oldLines := aCollection asArray.
	newLines := anotherCollection asArray
]

{ #category : 'private' }
MrgLineDiff >> slide: group along: other [
	"Move the group as low as it can go, then back to the lowest place where the other text has changes too, when there is one. What the group takes in on the way can give it more room: start again then."

	| size touches |
	[
		size := group size.
		[ group slideUp ] whileTrue: [ other previous ].
		touches := other isNotEmpty.
		[ group slideDown ] whileTrue: [
				other next.
				touches := touches or: [ other isNotEmpty ] ].
		size = group size ] whileFalse.
	touches ifFalse: [ ^ self ].
	[ other isEmpty ] whileTrue: [
			group slideUp.
			other previous ]
]

{ #category : 'private' }
MrgLineDiff >> slideGroups [

	self
		slideGroupsOf: oldNumbers
		marks: oldMarks
		along: newNumbers
		marks: newMarks.
	self
		slideGroupsOf: newNumbers
		marks: newMarks
		along: oldNumbers
		marks: oldMarks
]

{ #category : 'private' }
MrgLineDiff >> slideGroupsOf: numbers marks: marks along: otherNumbers marks: otherMarks [

	| group other |
	group := MrgLineGroup numbers: numbers marks: marks.
	other := MrgLineGroup numbers: otherNumbers marks: otherMarks.
	[
		group isNotEmpty ifTrue: [ self slide: group along: other ].
		other next.
		group next ] whileTrue
]

{ #category : 'private' }
MrgLineDiff >> usefulLinesOf: numbers from: first to: last against: otherNumbers marks: marks [
	"Answer the indexes of the lines worth comparing. The others are marked as changed: the ones the other text does not have, and the frequent ones between them."

	| counts limit kinds |
	counts := Dictionary new.
	otherNumbers do: [ :number | counts at: number put: (counts at: number ifAbsent: [ 0 ]) + 1 ].
	limit := (self roughSquareRootOf: numbers size) min: 1024.
	kinds := (first to: last) collect: [ :index |
			         | count |
			         count := counts at: (numbers at: index) ifAbsent: [ 0 ].
			         count = 0
				         ifTrue: [ #absent ]
				         ifFalse: [
						         count >= limit
							         ifTrue: [ #frequent ]
							         ifFalse: [ #useful ] ] ].
	^ Array streamContents: [ :kept |
			  kinds withIndexDo: [ :kind :index |
					  (kind = #useful or: [ kind = #frequent and: [ (self isNoiseAt: index in: kinds) not ] ])
						  ifTrue: [ kept nextPut: first + index - 1 ]
						  ifFalse: [ marks at: first + index - 1 put: true ] ] ]
]
