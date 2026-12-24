"
I am a list of values between brackets, such as the instance variables of a class. I keep each item with the blanks around it, and the blanks before my closing bracket.

```smalltalk
| list |
list := (MrgTonelReader on: '[ ''name'', ''age'' ]') readValue.
{ list plain. list contents }
	"">>> #(#('name' 'age') '[ ''name'', ''age'' ]')""
```
"
Class {
	#name : 'MrgTonelList',
	#superclass : 'MrgTonelValue',
	#instVars : [
		'items',
		'tail'
	],
	#category : 'TonelMerge-Reading',
	#package : 'TonelMerge',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
MrgTonelList class >> items: aCollection tail: aString [

	^ self new setItems: aCollection tail: aString
]

{ #category : 'writing' }
MrgTonelList >> closing [

	^ $]
]

{ #category : 'testing' }
MrgTonelList >> isList [

	^ true
]

{ #category : 'accessing' }
MrgTonelList >> items [

	^ items
]

{ #category : 'writing' }
MrgTonelList >> opening [

	^ $[
]

{ #category : 'accessing' }
MrgTonelList >> plain [

	^ items collect: [ :item | item plain ] as: Array
]

{ #category : 'initialization' }
MrgTonelList >> setItems: aCollection tail: aString [

	items := aCollection.
	tail := aString
]

{ #category : 'accessing' }
MrgTonelList >> tail [

	^ tail
]

{ #category : 'accessing' }
MrgTonelList >> text [

	^ self contents
]

{ #category : 'writing' }
MrgTonelList >> writeOn: aStream [

	aStream nextPut: self opening.
	items do: [ :item | item writeOn: aStream ] separatedBy: [ aStream nextPut: $, ].
	aStream
		nextPutAll: tail;
		nextPut: self closing
]
