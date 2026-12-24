"
I am a group of changed lines that follow each other in one text, and I can walk from one group to the next.

The lines are from `start` to the one before `stop`. Between two unchanged lines there is always one group, which can be empty. So two texts have the same number of groups, and the group at the same rank in both is the same place.

When the line before me is the same as my last one, I can slide up: the result of the change stays the same. In the same way I can slide down. When I touch another group, I take it in.

```smalltalk
| group |
group := MrgLineGroup numbers: #( 1 2 2 3 ) marks: { false. false. true. false }.
group next; next; slideUp.
group start
	"">>> 2""
```
"
Class {
	#name : 'MrgLineGroup',
	#superclass : 'Object',
	#instVars : [
		'numbers',
		'marks',
		'start',
		'stop'
	],
	#category : 'TextMerge-Differences',
	#package : 'TextMerge',
	#tag : 'Differences'
}

{ #category : 'instance creation' }
MrgLineGroup class >> numbers: anArray marks: aBooleanArray [
	"Answer the first group of the text whose lines have these numbers. A mark is true when its line is changed."

	^ self new setNumbers: anArray marks: aBooleanArray
]

{ #category : 'private' }
MrgLineGroup >> extendDown [

	[ stop <= marks size and: [ marks at: stop ] ] whileTrue: [ stop := stop + 1 ]
]

{ #category : 'private' }
MrgLineGroup >> extendUp [

	[ start > 1 and: [ marks at: start - 1 ] ] whileTrue: [ start := start - 1 ]
]

{ #category : 'testing' }
MrgLineGroup >> isEmpty [

	^ start = stop
]

{ #category : 'testing' }
MrgLineGroup >> isNotEmpty [

	^ self isEmpty not
]

{ #category : 'moving' }
MrgLineGroup >> next [
	"Become the group after the next unchanged line. Answer whether there was one."

	stop > numbers size ifTrue: [ ^ false ].
	start := stop := stop + 1.
	self extendDown.
	^ true
]

{ #category : 'moving' }
MrgLineGroup >> previous [
	"Become the group before the previous unchanged line. Answer whether there was one."

	start = 1 ifTrue: [ ^ false ].
	start := stop := start - 1.
	self extendUp.
	^ true
]

{ #category : 'initialization' }
MrgLineGroup >> setNumbers: anArray marks: aBooleanArray [

	numbers := anArray.
	marks := aBooleanArray.
	start := stop := 1.
	self extendDown
]

{ #category : 'accessing' }
MrgLineGroup >> size [

	^ stop - start
]

{ #category : 'moving' }
MrgLineGroup >> slideDown [
	"Move one line down when the result stays the same, and take in the group I touch then. Answer whether I moved."

	(stop <= numbers size and: [ (numbers at: start) = (numbers at: stop) ]) ifFalse: [ ^ false ].
	marks at: start put: false.
	marks at: stop put: true.
	start := start + 1.
	stop := stop + 1.
	self extendDown.
	^ true
]

{ #category : 'moving' }
MrgLineGroup >> slideUp [
	"Move one line up when the result stays the same, and take in the group I touch then. Answer whether I moved."

	(start > 1 and: [ (numbers at: start - 1) = (numbers at: stop - 1) ]) ifFalse: [ ^ false ].
	start := start - 1.
	stop := stop - 1.
	marks at: start put: true.
	marks at: stop put: false.
	self extendUp.
	^ true
]

{ #category : 'accessing' }
MrgLineGroup >> start [

	^ start
]

{ #category : 'accessing' }
MrgLineGroup >> stop [
	"The line after my last one. It is my start when I am empty."

	^ stop
]
