"
I am a method in a Tonel file. The characters I am written with are, in this order: my lead, the metadata with the protocol, a gap, the name of the class, the side text up to `>> `, the declaration up to the bracket, the body with its two brackets, and my trail.

Two methods of a class are the same method when their keys are equal: the side of the class and the selector.

```smalltalk
| method |
method := (MrgTonelFile readFrom: 'Class { #name : #Foo }<l><l>{ #category : #a }<l>Foo class %>%> bar [<l><t>^ 1<l>]<l>' expandMacros) methods first.
{ method isMeta. method selector. method protocol. method source lines }
	"">>> #(true #bar 'a' #('bar ' '	^ 1'))""
```
"
Class {
	#name : 'MrgTonelMethod',
	#superclass : 'MrgTonelPiece',
	#instVars : [
		'metadata',
		'gap',
		'className',
		'sideText',
		'declaration',
		'body',
		'selector'
	],
	#category : 'TonelMerge-Reading',
	#package : 'TonelMerge',
	#tag : 'Reading'
}

{ #category : 'accessing' }
MrgTonelMethod >> body [

	^ body
]

{ #category : 'accessing' }
MrgTonelMethod >> className [

	^ className
]

{ #category : 'accessing' }
MrgTonelMethod >> codeText [
	"The declaration and the body with its brackets, as they are in the file."

	^ declaration , body
]

{ #category : 'accessing' }
MrgTonelMethod >> declaration [

	^ declaration
]

{ #category : 'accessing' }
MrgTonelMethod >> freeNamesIn: names [
	"Those of the names that I use for something outside of me. To read the source takes time, so I look for the text first."

	| source |
	source := self source.
	^ (names anySatisfy: [ :name | source includesSubstring: name ])
		  ifTrue: [ (MrgMethodCode on: source) freeNamesIn: names ]
		  ifFalse: [ Set new ]
]

{ #category : 'accessing' }
MrgTonelMethod >> gap [

	^ gap
]

{ #category : 'testing' }
MrgTonelMethod >> hasSameCodeAs: aMethod [

	^ declaration = aMethod declaration and: [ body = aMethod body ]
]

{ #category : 'testing' }
MrgTonelMethod >> hasSameMetadataAs: aMethod [

	metadata ifNil: [ ^ aMethod metadata isNil ].
	^ metadata sameAs: aMethod metadata
]

{ #category : 'testing' }
MrgTonelMethod >> isMeta [

	^ sideText includesSubstring: 'class'
]

{ #category : 'accessing' }
MrgTonelMethod >> key [
	"What makes me the same method in two versions of a file."

	^ {
		  self isMeta.
		  selector }
]

{ #category : 'accessing' }
MrgTonelMethod >> label [
	"For a person: Foo class>>#bar"

	^ String streamContents: [ :stream |
			  stream nextPutAll: className.
			  self isMeta ifTrue: [ stream nextPutAll: ' class' ].
			  stream
				  nextPutAll: '>>#';
				  nextPutAll: selector ]
]

{ #category : 'accessing' }
MrgTonelMethod >> metadata [
	"A mapping, or nil when the method has none."

	^ metadata
]

{ #category : 'printing' }
MrgTonelMethod >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self label;
		nextPut: $)
]

{ #category : 'accessing' }
MrgTonelMethod >> protocol [

	^ metadata ifNotNil: [ metadata plainAt: 'category' ]
]

{ #category : 'testing' }
MrgTonelMethod >> sameAs: aMethod [
	"Answer whether the method is mine, apart from the way its metadata and the name of its class are written."

	^ aMethod isNotNil and: [ self key = aMethod key and: [ (self hasSameCodeAs: aMethod) and: [ self hasSameMetadataAs: aMethod ] ] ]
]

{ #category : 'accessing' }
MrgTonelMethod >> selector [

	^ selector
]

{ #category : 'initialization' }
MrgTonelMethod >> setClassName: aString [

	className := aString
]

{ #category : 'initialization' }
MrgTonelMethod >> setDeclaration: declarationText body: bodyText selector: aSymbol [

	declaration := declarationText.
	body := bodyText.
	selector := aSymbol
]

{ #category : 'initialization' }
MrgTonelMethod >> setMetadata: aMapping gap: gapText [

	metadata := aMapping.
	gap := gapText
]

{ #category : 'initialization' }
MrgTonelMethod >> setMetadata: aMapping gap: gapText className: aString sideText: sideString declaration: declarationText body: bodyText selector: aSymbol [

	metadata := aMapping.
	gap := gapText.
	className := aString.
	sideText := sideString.
	declaration := declarationText.
	body := bodyText.
	selector := aSymbol
]

{ #category : 'initialization' }
MrgTonelMethod >> setSideText: aString [

	sideText := aString
]

{ #category : 'accessing' }
MrgTonelMethod >> sideText [
	"What is between the name of the class and the declaration."

	^ sideText
]

{ #category : 'accessing' }
MrgTonelMethod >> source [
	"The source for the compiler, without the brackets of Tonel."

	^ declaration , (body copyFrom: 2 to: body size - 1)
]

{ #category : 'copying' }
MrgTonelMethod >> withClassName: aString [

	className = aString ifTrue: [ ^ self ].
	^ self copy setClassName: aString
]

{ #category : 'copying' }
MrgTonelMethod >> withCode: aString [
	"The string is a declaration and a body with its brackets, and nothing else."

	| reader code newDeclaration newBody |
	reader := MrgTonelReader on: aString.
	code := reader readCode.
	newDeclaration := code first.
	newBody := code second.
	^ self copy setDeclaration: newDeclaration body: newBody selector: code third
]

{ #category : 'copying' }
MrgTonelMethod >> withDeclarationOf: aMethod [
	"My body under the selector of another method."

	^ self copy setDeclaration: aMethod declaration body: body selector: aMethod selector
]

{ #category : 'copying' }
MrgTonelMethod >> withMetadata: aMapping [

	^ self copy setMetadata: aMapping gap: gap
]

{ #category : 'copying' }
MrgTonelMethod >> withMetadataOf: aMethod [

	^ self copy setMetadata: aMethod metadata gap: aMethod gap
]

{ #category : 'copying' }
MrgTonelMethod >> withSideText: aString [

	^ self copy setSideText: aString
]

{ #category : 'writing' }
MrgTonelMethod >> writeOwnTextOn: aStream [

	metadata ifNotNil: [ metadata writeOn: aStream ].
	aStream
		nextPutAll: gap;
		nextPutAll: className;
		nextPutAll: sideText;
		nextPutAll: declaration;
		nextPutAll: body
]
