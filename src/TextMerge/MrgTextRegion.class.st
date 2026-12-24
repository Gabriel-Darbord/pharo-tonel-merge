"
I am a place where at least one side of a merge changed the text. On each of the three sides I cover the lines from a start to the one before a stop.

My kind says what becomes of me:

- `#ours` or `#theirs`: only that side changed the lines, or it was chosen.
- `#union`: the lines of both sides, ours first.
- `#conflict`: the two sides are different, and nobody chose.
- `#same`: the two sides made the same change.

```smalltalk
(MrgTextMerge base: 'a' ours: 'b' theirs: 'c') regions first kind
	"">>> #conflict""
```
"
Class {
	#name : 'MrgTextRegion',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'baseStart',
		'baseStop',
		'oursStart',
		'oursStop',
		'theirsStart',
		'theirsStop'
	],
	#category : 'TextMerge-Merge',
	#package : 'TextMerge',
	#tag : 'Merge'
}

{ #category : 'instance creation' }
MrgTextRegion class >> kind: aSymbol base: baseBounds ours: oursBounds theirs: theirsBounds [
	"Each of the bounds is a pair: the first line, and the line after the last."

	^ self new
		  setKind: aSymbol
		  base: baseBounds
		  ours: oursBounds
		  theirs: theirsBounds
]

{ #category : 'combining' }
MrgTextRegion >> absorb: aRegion [

	kind = aRegion kind ifFalse: [ kind := #conflict ].
	self extendTo: aRegion
]

{ #category : 'accessing' }
MrgTextRegion >> base: baseInterval ours: oursInterval theirs: theirsInterval [

	baseStart := baseInterval first.
	baseStop := baseInterval last.
	oursStart := oursInterval first.
	oursStop := oursInterval last.
	theirsStart := theirsInterval first.
	theirsStop := theirsInterval last
]

{ #category : 'accessing' }
MrgTextRegion >> baseStart [

	^ baseStart
]

{ #category : 'accessing' }
MrgTextRegion >> baseStop [

	^ baseStop
]

{ #category : 'combining' }
MrgTextRegion >> extendTo: aRegion [
	"Cover everything from my start to the end of the region."

	baseStop := aRegion baseStop.
	oursStop := aRegion oursStop.
	theirsStop := aRegion theirsStop
]

{ #category : 'testing' }
MrgTextRegion >> hasEmptySide [

	^ oursStart = oursStop or: [ theirsStart = theirsStop ]
]

{ #category : 'testing' }
MrgTextRegion >> isConflict [

	^ kind = #conflict
]

{ #category : 'accessing' }
MrgTextRegion >> kind [

	^ kind
]

{ #category : 'accessing' }
MrgTextRegion >> kind: aSymbol [

	kind := aSymbol
]

{ #category : 'accessing' }
MrgTextRegion >> oursStart [

	^ oursStart
]

{ #category : 'accessing' }
MrgTextRegion >> oursStop [

	^ oursStop
]

{ #category : 'printing' }
MrgTextRegion >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: kind;
		nextPutAll: ' ours ';
		print: oursStart;
		nextPut: $-;
		print: oursStop;
		nextPutAll: ' theirs ';
		print: theirsStart;
		nextPut: $-;
		print: theirsStop;
		nextPut: $)
]

{ #category : 'initialization' }
MrgTextRegion >> setKind: aSymbol base: baseInterval ours: oursInterval theirs: theirsInterval [

	kind := aSymbol.
	self base: baseInterval ours: oursInterval theirs: theirsInterval
]

{ #category : 'accessing' }
MrgTextRegion >> theirsStart [

	^ theirsStart
]

{ #category : 'accessing' }
MrgTextRegion >> theirsStop [

	^ theirsStop
]

{ #category : 'testing' }
MrgTextRegion >> touches: aRegion [
	"Answer whether the region, which starts after me, starts no later than right after my last line, on one side."

	^ aRegion oursStart <= oursStop or: [ aRegion theirsStart <= theirsStop ]
]

{ #category : 'combining' }
MrgTextRegion >> trimHead [
	"Leave my first line out, on our side and on theirs."

	oursStart := oursStart + 1.
	theirsStart := theirsStart + 1
]

{ #category : 'combining' }
MrgTextRegion >> trimTail [

	oursStop := oursStop - 1.
	theirsStop := theirsStop - 1
]
