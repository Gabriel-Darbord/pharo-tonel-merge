"
I am the part between braces of a class definition or of the metadata of a method: keys, each with its value. My items are `MrgTonelEntry`.

```smalltalk
| mapping |
mapping := (MrgTonelReader on: '{ #category : #accessing }') readValue.
{ mapping plainAt: 'category'. mapping contents }
	"">>> #('accessing' '{ #category : #accessing }')""
```
"
Class {
	#name : 'MrgTonelMapping',
	#superclass : 'MrgTonelList',
	#category : 'TonelMerge-Reading',
	#package : 'TonelMerge',
	#tag : 'Reading'
}

{ #category : 'writing' }
MrgTonelMapping >> closing [

	^ $}
]

{ #category : 'accessing' }
MrgTonelMapping >> entryAt: aString [
	"The entry with this name, or nil."

	^ items detect: [ :entry | entry name = aString ] ifNone: [ nil ]
]

{ #category : 'testing' }
MrgTonelMapping >> hasLines [
	"Answer whether each entry starts a line, and my closing brace too."

	^ (items collect: [ :entry | entry lead ]) , { tail } allSatisfy: [ :blanks |
		  (blanks beginsWith: String lf) or: [ blanks beginsWith: String cr ] ]
]

{ #category : 'writing' }
MrgTonelMapping >> opening [

	^ ${
]

{ #category : 'accessing' }
MrgTonelMapping >> plainAt: aString [
	"The plain value with this name, or nil."

	^ (self entryAt: aString) ifNotNil: [ :entry | entry value plain ]
]
