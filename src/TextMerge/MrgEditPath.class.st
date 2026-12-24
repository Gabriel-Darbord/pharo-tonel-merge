"
I find a shortest way to change one array of numbers into another by removing and adding elements.

I search from both ends at once, and split the problem where the two searches meet. This is the variant of Myers' algorithm that needs little memory. `forward` and `backward` hold, for each diagonal, how far the search from that end came.

```smalltalk
| removed added |
removed := OrderedCollection new.
added := OrderedCollection new.
(MrgEditPath from: #( 1 2 3 ) to: #( 1 3 4 ))
	removedDo: [ :index | removed add: index ] addedDo: [ :index | added add: index ].
{ removed asArray. added asArray }
	"">>> #(#(2) #(3))""
```
"
Class {
	#name : 'MrgEditPath',
	#superclass : 'Object',
	#instVars : [
		'old',
		'new',
		'forward',
		'backward',
		'origin',
		'splitOld',
		'splitNew',
		'removedBlock',
		'addedBlock'
	],
	#category : 'TextMerge-Differences',
	#package : 'TextMerge',
	#tag : 'Differences'
}

{ #category : 'instance creation' }
MrgEditPath class >> from: anArray to: anotherArray [

	^ self new setOld: anArray new: anotherArray
]

{ #category : 'private' }
MrgEditPath >> compareOldFrom: oldStart to: oldStop newFrom: newStart to: newStop [
	"The positions are the number of elements before them, so the elements compared are from oldStart + 1 to oldStop."

	| oldFirst newFirst oldLast newLast |
	oldFirst := oldStart.
	newFirst := newStart.
	oldLast := oldStop.
	newLast := newStop.
	[ oldFirst < oldLast and: [ newFirst < newLast and: [ (old at: oldFirst + 1) = (new at: newFirst + 1) ] ] ] whileTrue: [
			oldFirst := oldFirst + 1.
			newFirst := newFirst + 1 ].
	[ oldFirst < oldLast and: [ newFirst < newLast and: [ (old at: oldLast) = (new at: newLast) ] ] ] whileTrue: [
			oldLast := oldLast - 1.
			newLast := newLast - 1 ].
	oldFirst = oldLast ifTrue: [ ^ newFirst + 1 to: newLast do: addedBlock ].
	newFirst = newLast ifTrue: [ ^ oldFirst + 1 to: oldLast do: removedBlock ].
	self
		splitOldFrom: oldFirst
		to: oldLast
		newFrom: newFirst
		to: newLast.
	self
		compareSplitOldFrom: oldFirst
		to: oldLast
		newFrom: newFirst
		to: newLast
]

{ #category : 'private' }
MrgEditPath >> compareSplitOldFrom: oldStart to: oldStop newFrom: newStart to: newStop [

	| oldMiddle newMiddle |
	oldMiddle := splitOld.
	newMiddle := splitNew.
	self
		compareOldFrom: oldStart
		to: oldMiddle
		newFrom: newStart
		to: newMiddle.
	self
		compareOldFrom: oldMiddle
		to: oldStop
		newFrom: newMiddle
		to: newStop
]

{ #category : 'enumerating' }
MrgEditPath >> removedDo: aRemovedBlock addedDo: anAddedBlock [
	"Evaluate the first block with the index of each element of the old array that goes away, and the second with the index of each element of the new array that comes in."

	removedBlock := aRemovedBlock.
	addedBlock := anAddedBlock.
	self
		compareOldFrom: 0
		to: old size
		newFrom: 0
		to: new size
]

{ #category : 'initialization' }
MrgEditPath >> setOld: anArray new: anotherArray [

	old := anArray.
	new := anotherArray.
	origin := new size + 2.
	forward := Array new: old size + new size + 3.
	backward := Array new: old size + new size + 3
]

{ #category : 'private' }
MrgEditPath >> splitOldFrom: oldStart to: oldStop newFrom: newStart to: newStop [
	"Search from both ends, one more edit at each turn, until the searches meet. The meeting point goes into splitOld and splitNew. A diagonal is the position in the old array minus the one in the new."

	| lowest highest forwardMiddle backwardMiddle forwardLow forwardHigh backwardLow backwardHigh meetsForward oldPosition newPosition |
	lowest := oldStart - newStop.
	highest := oldStop - newStart.
	forwardLow := forwardHigh := forwardMiddle := oldStart - newStart.
	backwardLow := backwardHigh := backwardMiddle := oldStop - newStop.
	meetsForward := (forwardMiddle - backwardMiddle) odd.
	forward at: forwardMiddle + origin put: oldStart.
	backward at: backwardMiddle + origin put: oldStop.
	[
		forwardLow > lowest
			ifTrue: [
					forwardLow := forwardLow - 1.
					forward at: forwardLow - 1 + origin put: -1 ]
			ifFalse: [ forwardLow := forwardLow + 1 ].
		forwardHigh < highest
			ifTrue: [
					forwardHigh := forwardHigh + 1.
					forward at: forwardHigh + 1 + origin put: -1 ]
			ifFalse: [ forwardHigh := forwardHigh - 1 ].
		forwardHigh to: forwardLow by: -2 do: [ :diagonal |
				oldPosition := (forward at: diagonal - 1 + origin) + 1 max: (forward at: diagonal + 1 + origin).
				newPosition := oldPosition - diagonal.
				[ oldPosition < oldStop and: [ newPosition < newStop and: [ (old at: oldPosition + 1) = (new at: newPosition + 1) ] ] ]
					whileTrue: [
							oldPosition := oldPosition + 1.
							newPosition := newPosition + 1 ].
				forward at: diagonal + origin put: oldPosition.
				(meetsForward and: [
					 (diagonal between: backwardLow and: backwardHigh) and: [ (backward at: diagonal + origin) <= oldPosition ] ]) ifTrue: [
						splitOld := oldPosition.
						splitNew := newPosition.
						^ self ] ].
		backwardLow > lowest
			ifTrue: [
					backwardLow := backwardLow - 1.
					backward at: backwardLow - 1 + origin put: SmallInteger maxVal ]
			ifFalse: [ backwardLow := backwardLow + 1 ].
		backwardHigh < highest
			ifTrue: [
					backwardHigh := backwardHigh + 1.
					backward at: backwardHigh + 1 + origin put: SmallInteger maxVal ]
			ifFalse: [ backwardHigh := backwardHigh - 1 ].
		backwardHigh to: backwardLow by: -2 do: [ :diagonal |
				oldPosition := (backward at: diagonal - 1 + origin) min: (backward at: diagonal + 1 + origin) - 1.
				newPosition := oldPosition - diagonal.
				[ oldPosition > oldStart and: [ newPosition > newStart and: [ (old at: oldPosition) = (new at: newPosition) ] ] ] whileTrue: [
						oldPosition := oldPosition - 1.
						newPosition := newPosition - 1 ].
				backward at: diagonal + origin put: oldPosition.
				(meetsForward not and: [
					 (diagonal between: forwardLow and: forwardHigh) and: [ oldPosition <= (forward at: diagonal + origin) ] ]) ifTrue: [
						splitOld := oldPosition.
						splitNew := newPosition.
						^ self ] ] ] repeat
]
