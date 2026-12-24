"
I am one item of a list, with the blanks before and after it. The commas belong to the list.

When I am a variable of a class, my name is the name of the variable, without the slot that defines it.

```smalltalk
| list |
list := (MrgTonelReader on: '[ ''name'', ''#age => ObservableSlot'' ]') readValue.
list items collect: [ :item | item name ] as: Array
	"">>> #('name' 'age')""
```
"
Class {
	#name : 'MrgTonelItem',
	#superclass : 'Object',
	#instVars : [
		'lead',
		'value',
		'trail'
	],
	#category : 'TonelMerge-Reading',
	#package : 'TonelMerge',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
MrgTonelItem class >> lead: leadText value: aValue trail: trailText [

	^ self new setLead: leadText value: aValue trail: trailText
]

{ #category : 'accessing' }
MrgTonelItem >> contents [

	^ String streamContents: [ :stream | self writeOn: stream ]
]

{ #category : 'accessing' }
MrgTonelItem >> lead [

	^ lead
]

{ #category : 'accessing' }
MrgTonelItem >> name [
	"A slot is written #name => SlotClass."

	| plain |
	plain := value plain.
	value isList ifTrue: [ ^ plain ].
	plain := (plain copyUpToSubstring: '=>') trimBoth.
	^ (plain beginsWith: '#')
		  ifTrue: [ plain allButFirst ]
		  ifFalse: [ plain ]
]

{ #category : 'accessing' }
MrgTonelItem >> ownText [
	"What I am written with, without the blanks around it."

	^ value text
]

{ #category : 'accessing' }
MrgTonelItem >> plain [

	^ value plain
]

{ #category : 'printing' }
MrgTonelItem >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self ownText;
		nextPut: $)
]

{ #category : 'testing' }
MrgTonelItem >> sameAs: anItem [

	^ anItem isNotNil and: [ value sameAs: anItem value ]
]

{ #category : 'initialization' }
MrgTonelItem >> setLead: leadText value: aValue trail: trailText [

	lead := leadText.
	value := aValue.
	trail := trailText
]

{ #category : 'accessing' }
MrgTonelItem >> trail [

	^ trail
]

{ #category : 'accessing' }
MrgTonelItem >> value [

	^ value
]

{ #category : 'copying' }
MrgTonelItem >> withValue: aValue [

	^ self copy setLead: lead value: aValue trail: trail
]

{ #category : 'writing' }
MrgTonelItem >> writeOn: aStream [

	aStream
		nextPutAll: lead;
		nextPutAll: self ownText;
		nextPutAll: trail
]
