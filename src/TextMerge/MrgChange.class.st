"
I am one difference between two sequences of lines: `oldSize` lines, from the line `oldStart` of the old one, became `newSize` lines, from the line `newStart` of the new one. Lines are counted from 1.

A size can be 0. The start is then the line before which the other lines were removed or added.

```smalltalk
| diff |
diff := MrgLineDiff fromText: 'a<l>b<l>' expandMacros toText: 'a<l>c<l>d<l>' expandMacros.
diff changes first
	"">>> a MrgChange(2,1 -> 2,2)""
```
"
Class {
	#name : 'MrgChange',
	#superclass : 'Object',
	#instVars : [
		'oldStart',
		'oldSize',
		'newStart',
		'newSize'
	],
	#category : 'TextMerge-Differences',
	#package : 'TextMerge',
	#tag : 'Differences'
}

{ #category : 'instance creation' }
MrgChange class >> oldStart: oldPosition size: oldCount newStart: newPosition size: newCount [

	^ self new
		  setOldStart: oldPosition
		  size: oldCount
		  newStart: newPosition
		  size: newCount
]

{ #category : 'accessing' }
MrgChange >> newSize [

	^ newSize
]

{ #category : 'accessing' }
MrgChange >> newStart [

	^ newStart
]

{ #category : 'accessing' }
MrgChange >> newStop [
	"The new line after the change."

	^ newStart + newSize
]

{ #category : 'accessing' }
MrgChange >> oldSize [

	^ oldSize
]

{ #category : 'accessing' }
MrgChange >> oldStart [

	^ oldStart
]

{ #category : 'accessing' }
MrgChange >> oldStop [
	"The old line after the change."

	^ oldStart + oldSize
]

{ #category : 'printing' }
MrgChange >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: oldStart;
		nextPut: $,;
		print: oldSize;
		nextPutAll: ' -> ';
		print: newStart;
		nextPut: $,;
		print: newSize;
		nextPut: $)
]

{ #category : 'initialization' }
MrgChange >> setOldStart: oldPosition size: oldCount newStart: newPosition size: newCount [

	oldStart := oldPosition.
	oldSize := oldCount.
	newStart := newPosition.
	newSize := newCount
]
