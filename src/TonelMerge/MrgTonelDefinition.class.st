"
I am the definition in a Tonel file. My kind is `Class`, `Trait`, `Extension` or `Package`, and my mapping holds the rest.

```smalltalk
| definition |
definition := (MrgTonelFile readFrom: 'Extension { #name : ''Foo'' }') definition.
{ definition kind. definition name }
	"">>> #('Extension' 'Foo')""
```
"
Class {
	#name : 'MrgTonelDefinition',
	#superclass : 'MrgTonelPiece',
	#instVars : [
		'kind',
		'gap',
		'mapping'
	],
	#category : 'TonelMerge-Reading',
	#package : 'TonelMerge',
	#tag : 'Reading'
}

{ #category : 'accessing' }
MrgTonelDefinition >> kind [

	^ kind
]

{ #category : 'accessing' }
MrgTonelDefinition >> mapping [

	^ mapping
]

{ #category : 'accessing' }
MrgTonelDefinition >> name [

	^ mapping plainAt: 'name'
]

{ #category : 'testing' }
MrgTonelDefinition >> sameAs: aDefinition [

	^ kind = aDefinition kind and: [ mapping sameAs: aDefinition mapping ]
]

{ #category : 'initialization' }
MrgTonelDefinition >> setKind: aString gap: gapText mapping: aMapping [

	kind := aString.
	gap := gapText.
	mapping := aMapping
]

{ #category : 'copying' }
MrgTonelDefinition >> withMapping: aMapping [

	^ self copy setKind: kind gap: gap mapping: aMapping
]

{ #category : 'writing' }
MrgTonelDefinition >> writeHeadOn: aStream [

	aStream
		nextPutAll: kind;
		nextPutAll: gap
]

{ #category : 'writing' }
MrgTonelDefinition >> writeOwnTextOn: aStream [

	self writeHeadOn: aStream.
	mapping writeOn: aStream
]
