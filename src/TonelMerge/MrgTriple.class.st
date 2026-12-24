"
I am the same thing in three versions: the one both sides started from, ours and theirs. A version is nil when the thing is not there.

My outcome says which side changed it:

- `#unchanged`: no side.
- `#ours` or `#theirs`: only that side.
- `#same`: both sides, in the same way.
- `#conflict`: both sides, in two ways.

```smalltalk
| triple |
triple := MrgTriple base: 1 ours: 1 theirs: 2.
{ triple outcome. triple chosen }
	"">>> #(#theirs 2)""
```
"
Class {
	#name : 'MrgTriple',
	#superclass : 'Object',
	#instVars : [
		'base',
		'ours',
		'theirs'
	],
	#category : 'TonelMerge-Merging',
	#package : 'TonelMerge',
	#tag : 'Merging'
}

{ #category : 'instance creation' }
MrgTriple class >> base: baseVersion ours: oursVersion theirs: theirsVersion [

	^ self new setBase: baseVersion ours: oursVersion theirs: theirsVersion
]

{ #category : 'accessing' }
MrgTriple >> base [

	^ base
]

{ #category : 'outcome' }
MrgTriple >> chosen [
	"The version of the side that changed it, and ours when both did."

	^ self side: (self outcome = #theirs
			   ifTrue: [ #theirs ]
			   ifFalse: [ #ours ])
]

{ #category : 'outcome' }
MrgTriple >> chosenFor: anOutcome [
	"The version to keep of a thing that has contents. When no side changed more than the way it is written, the side that wrote it anew is right."

	anOutcome = #theirs ifTrue: [ ^ theirs ].
	(anOutcome = #ours or: [ ours isNil ]) ifTrue: [ ^ ours ].
	^ (self collect: [ :version | version contents ]) outcome = #theirs
		  ifTrue: [ theirs ]
		  ifFalse: [ ours ]
]

{ #category : 'enumerating' }
MrgTriple >> collect: aBlock [
	"Answer a triple of what the block makes of each version that is there."

	^ self class base: (base ifNotNil: aBlock) ours: (ours ifNotNil: aBlock) theirs: (theirs ifNotNil: aBlock)
]

{ #category : 'testing' }
MrgTriple >> hasBothSides [

	^ ours isNotNil and: [ theirs isNotNil ]
]

{ #category : 'testing' }
MrgTriple >> isComplete [
	"Answer whether the three versions are there."

	^ self versions noneSatisfy: #isNil
]

{ #category : 'accessing' }
MrgTriple >> ours [

	^ ours
]

{ #category : 'outcome' }
MrgTriple >> outcome [

	^ self outcomeWith: [ :one :other | one = other ]
]

{ #category : 'outcome' }
MrgTriple >> outcomeWith: aBlock [
	"The block answers whether two versions that are there are the same."

	| isSame |
	isSame := [ :one :other |
		          (one isNil or: [ other isNil ])
			          ifTrue: [ one isNil and: [ other isNil ] ]
			          ifFalse: [ aBlock value: one value: other ] ].
	(isSame value: ours value: base) ifTrue: [
			^ (isSame value: theirs value: base)
				  ifTrue: [ #unchanged ]
				  ifFalse: [ #theirs ] ].
	(isSame value: theirs value: base) ifTrue: [ ^ #ours ].
	^ (isSame value: ours value: theirs)
		  ifTrue: [ #same ]
		  ifFalse: [ #conflict ]
]

{ #category : 'printing' }
MrgTriple >> printOn: aStream [

	super printOn: aStream.
	self versions printElementsOn: aStream
]

{ #category : 'initialization' }
MrgTriple >> setBase: baseVersion ours: oursVersion theirs: theirsVersion [

	base := baseVersion.
	ours := oursVersion.
	theirs := theirsVersion
]

{ #category : 'accessing' }
MrgTriple >> side: aSymbol [

	aSymbol = #ours ifTrue: [ ^ ours ].
	aSymbol = #theirs ifTrue: [ ^ theirs ].
	aSymbol = #base ifTrue: [ ^ base ].
	^ Error signal: 'Unknown side: ' , aSymbol asString
]

{ #category : 'accessing' }
MrgTriple >> theirs [

	^ theirs
]

{ #category : 'accessing' }
MrgTriple >> versions [

	^ {
		  base.
		  ours.
		  theirs }
]
