"
I am a value of a definition or of the metadata of a method, with the characters it is written with.

Tonel has changed how it writes names: `#Foo` in the first versions, `'Foo'` today. My plain value is the same for both.

```smalltalk
(MrgTonelValue text: '#Foo') sameAs: (MrgTonelValue text: '''Foo''')
	"">>> true""
```
"
Class {
	#name : 'MrgTonelValue',
	#superclass : 'Object',
	#instVars : [
		'text'
	],
	#category : 'TonelMerge-Reading',
	#package : 'TonelMerge',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
MrgTonelValue class >> text: aString [

	^ self new text: aString
]

{ #category : 'accessing' }
MrgTonelValue >> contents [

	^ String streamContents: [ :stream | self writeOn: stream ]
]

{ #category : 'testing' }
MrgTonelValue >> isList [

	^ false
]

{ #category : 'accessing' }
MrgTonelValue >> plain [
	"The text without what only says how it is written: a sharp sign, or quotes."

	| plain |
	plain := text.
	(plain beginsWith: '#') ifTrue: [ plain := plain allButFirst ].
	(plain size > 1 and: [ plain first = $' and: [ plain last = $' ] ]) ifTrue: [ plain := plain copyFrom: 2 to: plain size - 1 ].
	^ plain
]

{ #category : 'printing' }
MrgTonelValue >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self contents;
		nextPut: $)
]

{ #category : 'testing' }
MrgTonelValue >> sameAs: aValue [

	^ aValue isNotNil and: [ self isList = aValue isList and: [ self plain = aValue plain ] ]
]

{ #category : 'accessing' }
MrgTonelValue >> text [

	^ text
]

{ #category : 'accessing' }
MrgTonelValue >> text: aString [

	text := aString
]

{ #category : 'writing' }
MrgTonelValue >> writeOn: aStream [

	aStream nextPutAll: text
]
