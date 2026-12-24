"
I write a conflict between two texts, with the marker lines of Git around each side.

My style is one of Git's `merge.conflictStyle`: `#merge` shows our side and their side, `#diff3` and `#zdiff3` also show the text both came from.

```smalltalk
| markers conflict |
markers := MrgConflictMarkers new
	oursLabel: 'HEAD';
	theirsLabel: 'topic';
	yourself.
conflict := String streamContents: [ :stream |
	markers writeOurs: 'a' base: 'b' theirs: 'c' lineEnd: String lf on: stream ].
conflict lines
	"">>> #('<<<<<<< HEAD' 'a' '=======' 'c' '>>>>>>> topic')""
```
"
Class {
	#name : 'MrgConflictMarkers',
	#superclass : 'Object',
	#instVars : [
		'style',
		'size',
		'oursLabel',
		'baseLabel',
		'theirsLabel'
	],
	#category : 'TextMerge-Merge',
	#package : 'TextMerge',
	#tag : 'Merge'
}

{ #category : 'accessing' }
MrgConflictMarkers >> baseLabel [

	^ baseLabel
]

{ #category : 'accessing' }
MrgConflictMarkers >> baseLabel: aString [

	baseLabel := aString
]

{ #category : 'initialization' }
MrgConflictMarkers >> initialize [

	super initialize.
	style := #merge.
	size := 7
]

{ #category : 'accessing' }
MrgConflictMarkers >> oursLabel [

	^ oursLabel
]

{ #category : 'accessing' }
MrgConflictMarkers >> oursLabel: aString [

	oursLabel := aString
]

{ #category : 'testing' }
MrgConflictMarkers >> showsBase [

	^ style ~= #merge
]

{ #category : 'accessing' }
MrgConflictMarkers >> size [

	^ size
]

{ #category : 'accessing' }
MrgConflictMarkers >> size: anInteger [
	"The number of characters of a marker, 7 by default. Git asks for more when a conflict can hold another one."

	size := anInteger
]

{ #category : 'accessing' }
MrgConflictMarkers >> style [

	^ style
]

{ #category : 'accessing' }
MrgConflictMarkers >> style: aSymbol [

	(#( merge diff3 zdiff3 ) includes: aSymbol) ifFalse: [ Error signal: 'Unknown conflict style: ' , aSymbol asString ].
	style := aSymbol
]

{ #category : 'accessing' }
MrgConflictMarkers >> theirsLabel [

	^ theirsLabel
]

{ #category : 'accessing' }
MrgConflictMarkers >> theirsLabel: aString [

	theirsLabel := aString
]

{ #category : 'private' }
MrgConflictMarkers >> writeMarker: aCharacter label: aString lineEnd: lineEnd on: aStream [

	aStream next: size put: aCharacter.
	aString ifNotNil: [
			aStream
				space;
				nextPutAll: aString ].
	aStream nextPutAll: lineEnd
]

{ #category : 'writing' }
MrgConflictMarkers >> writeOurs: oursText base: baseText theirs: theirsText lineEnd: lineEnd on: aStream [
	"A side that does not end with a line feed gets a line end, so that the next marker starts a line."

	self
		writeMarker: $<
		label: oursLabel
		lineEnd: lineEnd
		on: aStream.
	self writeSide: oursText lineEnd: lineEnd on: aStream.
	self showsBase ifTrue: [
			self
				writeMarker: $|
				label: baseLabel
				lineEnd: lineEnd
				on: aStream.
			self writeSide: baseText lineEnd: lineEnd on: aStream ].
	self
		writeMarker: $=
		label: nil
		lineEnd: lineEnd
		on: aStream.
	self writeSide: theirsText lineEnd: lineEnd on: aStream.
	self
		writeMarker: $>
		label: theirsLabel
		lineEnd: lineEnd
		on: aStream
]

{ #category : 'writing' }
MrgConflictMarkers >> writeSide: aString lineEnd: lineEnd on: aStream [

	aStream nextPutAll: aString.
	(aString isEmpty or: [ aString last = Character lf ]) ifFalse: [ aStream nextPutAll: lineEnd ]
]
