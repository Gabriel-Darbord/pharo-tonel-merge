"
I am the comment of a class, with its double quotes.

```smalltalk
| file |
file := MrgTonelFile readFrom: '""I am Foo""<l>Class { #name : #Foo }' expandMacros.
file comment text size
	"">>> 10""
```
"
Class {
	#name : 'MrgTonelComment',
	#superclass : 'MrgTonelPiece',
	#instVars : [
		'text'
	],
	#category : 'TonelMerge-Reading',
	#package : 'TonelMerge',
	#tag : 'Reading'
}

{ #category : 'testing' }
MrgTonelComment >> sameAs: aComment [

	^ text = aComment text
]

{ #category : 'accessing' }
MrgTonelComment >> text [

	^ text
]

{ #category : 'accessing' }
MrgTonelComment >> text: aString [

	text := aString
]

{ #category : 'writing' }
MrgTonelComment >> writeOwnTextOn: aStream [

	aStream nextPutAll: text
]
