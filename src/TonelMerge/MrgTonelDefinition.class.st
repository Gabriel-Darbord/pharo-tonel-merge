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

{ #category : 'testing' }
MrgTonelDefinition >> isClassOrTrait [

	^ kind = 'Class' or: [ kind = 'Trait' ]
]

{ #category : 'testing' }
MrgTonelDefinition >> isExtension [

	^ kind = 'Extension'
]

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

{ #category : 'accessing' }
MrgTonelDefinition >> neededNames [
	"The names of the classes and traits that must be there before me."

	^ #( 'superclass' 'traits' 'classTraits' ) flatCollect: [ :key |
		  (mapping plainAt: key) ifNil: [ #(  ) ] ifNotNil: [ :text | text asString substrings: ' +-{}().,@' ] ]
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

{ #category : 'accessing' }
MrgTonelDefinition >> variableNames [
	"The names of the variables that the methods can use: of the instances, of the class side, and shared by both."

	^ #( 'instVars' 'classVars' 'classInstVars' ) flatCollect: [ :key |
			  (mapping entryAt: key) ifNil: [ #(  ) ] ifNotNil: [ :entry |
					  entry value isList
						  ifTrue: [ entry value items collect: [ :item | item name ] ]
						  ifFalse: [ #(  ) ] ] ]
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
