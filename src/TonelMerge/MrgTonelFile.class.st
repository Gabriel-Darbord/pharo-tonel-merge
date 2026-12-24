"
I am a file in the Tonel format, cut into pieces: the comment of the class, its definition, and its methods in the order of the file. The pieces keep every character, so my contents are the bytes I was read from.

```smalltalk
| text file |
text := '""I am Foo""<l>Class { #name : #Foo }<l><l>{ #category : #a }<l>Foo %>%> bar [<l><t>^ 1<l>]<l>' expandMacros.
file := MrgTonelFile readFrom: text.
{ file definition name. file methods first selector. file contents = text }
	"">>> #('Foo' #bar true)""
```

I am made of pieces that a merge can put together again: see `MrgTonelMerge`.

`MrgTonelReader` reads me. It is stricter than the parser of Tonel, which forgets how a file was written: a file the reader does not know well signals a `MrgTonelError`.
"
Class {
	#name : 'MrgTonelFile',
	#superclass : 'Object',
	#instVars : [
		'comment',
		'definition',
		'methods',
		'tail'
	],
	#category : 'TonelMerge-Reading',
	#package : 'TonelMerge',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
MrgTonelFile class >> comment: aComment definition: aDefinition methods: aCollection tail: aString [

	^ self new
		  setComment: aComment
		  definition: aDefinition
		  methods: aCollection
		  tail: aString
]

{ #category : 'instance creation' }
MrgTonelFile class >> readFrom: aString [
	"The string holds characters, or bytes with one character for each."

	^ (MrgTonelReader on: aString) readFile
]

{ #category : 'accessing' }
MrgTonelFile >> comment [
	"A MrgTonelComment, or nil."

	^ comment
]

{ #category : 'accessing' }
MrgTonelFile >> contents [

	^ String streamContents: [ :stream | self writeOn: stream ]
]

{ #category : 'accessing' }
MrgTonelFile >> definition [

	^ definition
]

{ #category : 'accessing' }
MrgTonelFile >> methodAt: aKey [
	"The method with this key, or nil."

	^ methods detect: [ :method | method key = aKey ] ifNone: [ nil ]
]

{ #category : 'accessing' }
MrgTonelFile >> methods [

	^ methods
]

{ #category : 'accessing' }
MrgTonelFile >> name [

	^ definition name
]

{ #category : 'accessing' }
MrgTonelFile >> pieces [

	^ Array streamContents: [ :stream |
			  comment ifNotNil: [ stream nextPut: comment ].
			  stream
				  nextPut: definition;
				  nextPutAll: methods ]
]

{ #category : 'printing' }
MrgTonelFile >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: definition kind;
		space;
		print: self name;
		nextPut: $)
]

{ #category : 'initialization' }
MrgTonelFile >> setComment: aComment definition: aDefinition methods: aCollection tail: aString [

	comment := aComment.
	definition := aDefinition.
	methods := aCollection.
	tail := aString
]

{ #category : 'accessing' }
MrgTonelFile >> tail [
	"The blanks after the last method."

	^ tail
]

{ #category : 'writing' }
MrgTonelFile >> writeOn: aStream [

	self pieces do: [ :piece | piece writeOn: aStream ].
	aStream nextPutAll: tail
]
