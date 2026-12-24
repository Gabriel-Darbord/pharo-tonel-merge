"
I read a text in the Tonel format and make a `MrgTonelFile` of it, without losing a character.

I know the versions 1, 2 and 3 of the format: names written as symbols or as strings, with or without the package and the tag, and methods without metadata. I find the end of a method as the parser of Tonel does: brackets in strings, comments, characters and literal arrays do not count.

I signal a `MrgTonelError` for anything else, because a merge must not guess:

- a key, a method or a comment that is there twice;
- a method of another class than the one of the file;
- a method whose selector I cannot read;
- anything between two pieces that is not blank.

```smalltalk
(MrgTonelReader on: 'Trait { #name : #TFoo }') readFile definition kind
	"">>> 'Trait'""
```
"
Class {
	#name : 'MrgTonelReader',
	#superclass : 'Object',
	#instVars : [
		'contents',
		'position'
	],
	#category : 'TonelMerge-Reading',
	#package : 'TonelMerge',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
MrgTonelReader class >> on: aString [

	^ self new setContents: aString
]

{ #category : 'private - characters' }
MrgTonelReader >> atEnd [

	^ position > contents size
]

{ #category : 'private - reading' }
MrgTonelReader >> check: methods in: aDefinition [

	| keys |
	(aDefinition kind = 'Package' and: [ methods isNotEmpty ]) ifTrue: [ self fail: 'a package has no methods' ].
	keys := Set new.
	methods do: [ :method |
			(keys includes: method key) ifTrue: [ self fail: method label , ' is there twice' ].
			keys add: method key ]
]

{ #category : 'private - errors' }
MrgTonelReader >> fail: aString [

	| line |
	line := ((contents first: (position - 1 min: contents size)) occurrencesOf: Character lf) + 1.
	^ MrgTonelError signal: 'Line ' , line printString , ': ' , aString
]

{ #category : 'private - code' }
MrgTonelReader >> isLiteralArrayStart: aCharacter [

	^ aCharacter = $( and: [ (contents at: position - 1) = $# ]
]

{ #category : 'testing' }
MrgTonelReader >> isNameCharacter: aCharacter [
	"The bytes above 127 are parts of letters."

	^ aCharacter = $_ or: [ aCharacter isAlphaNumeric or: [ aCharacter asInteger > 127 ] ]
]

{ #category : 'private - characters' }
MrgTonelReader >> peek [
	"The next character, or nil at the end."

	^ contents at: position ifAbsent: [ nil ]
]

{ #category : 'private - code' }
MrgTonelReader >> readBinarySelector [

	| selector |
	selector := self readWhile: [ :character | '+-/\*~<>=@,%|&?!' includes: character ].
	selector ifEmpty: [ self fail: 'expected a selector' ].
	self skipBlanksAndComments.
	self readName.
	^ selector
]

{ #category : 'private - characters' }
MrgTonelReader >> readBlanks [

	^ self readWhile: [ :character | character isSeparator ]
]

{ #category : 'private - reading' }
MrgTonelReader >> readBody [

	| start |
	start := position.
	self skipBody.
	^ self textFrom: start
]

{ #category : 'reading' }
MrgTonelReader >> readCode [
	"The declaration, the body with its brackets and the selector of a method, which must be all the text."

	| declaration body |
	declaration := self readDeclaration.
	body := self readBody.
	self atEnd ifFalse: [ self fail: 'expected the end of the method' ].
	^ {
		  declaration.
		  body.
		  (self selectorOf: declaration) }
]

{ #category : 'private - reading' }
MrgTonelReader >> readComment [
	"Answer nil when there is no comment, and read nothing then."

	| lead start text |
	lead := self readBlanks.
	self peek = $" ifFalse: [
			position := 1.
			^ nil ].
	start := position.
	self skipQuoted: $".
	text := self textFrom: start.
	^ MrgTonelComment new
		  text: text;
		  lead: lead;
		  trail: self readLineEnd;
		  yourself
]

{ #category : 'private - reading' }
MrgTonelReader >> readDeclaration [

	| start |
	start := position.
	self skipPast: $[.
	position := position - 1.
	^ self textFrom: start
]

{ #category : 'private - reading' }
MrgTonelReader >> readDefinition [

	| lead kind gap mapping |
	lead := self readBlanks.
	kind := #( 'Class' 'Trait' 'Extension' 'Package' )
		        detect: [ :each | self takes: each ]
		        ifNone: [ self fail: 'expected Class, Trait, Extension or Package' ].
	gap := self readBlanks.
	mapping := self readMapping.
	(mapping plainAt: 'name') ifNil: [ self fail: 'the definition has no name' ].
	^ MrgTonelDefinition new
		  setKind: kind gap: gap mapping: mapping;
		  lead: lead;
		  trail: self readLineEnd;
		  yourself
]

{ #category : 'private - values' }
MrgTonelReader >> readEntryAfter: lead [

	| start key |
	start := position.
	self peek = $# ifFalse: [ self fail: 'expected a key' ].
	key := self readValue.
	self readBlanks.
	self take: ':'.
	self readBlanks.
	^ (MrgTonelEntry new setName: key plain keyText: (self textFrom: start))
		  setLead: lead
		  value: self readValue
		  trail: self readBlanks
]

{ #category : 'reading' }
MrgTonelReader >> readFile [

	| comment definition methods lead |
	comment := self readComment.
	definition := self readDefinition.
	methods := OrderedCollection new.
	[
		lead := self readBlanks.
		self atEnd ] whileFalse: [ methods add: ((self readMethodOfClass: definition name) lead: lead) ].
	self check: methods in: definition.
	^ MrgTonelFile
		  comment: comment
		  definition: definition
		  methods: methods asArray
		  tail: lead
]

{ #category : 'private - values' }
MrgTonelReader >> readItemsOf: aClass between: opening and: closing with: aBlock [
	"The blanks after the last item belong to the list, so that another item can come after it."

	| items lead last |
	self take: opening.
	items := OrderedCollection new.
	lead := self readBlanks.
	(self takes: closing) ifTrue: [ ^ aClass items: #(  ) tail: lead ].
	[
		items add: (aBlock value: lead).
		self takes: ',' ] whileTrue: [ lead := self readBlanks ].
	self take: closing.
	last := items last.
	lead := last trail.
	last setLead: last lead value: last value trail: ''.
	^ aClass items: items asArray tail: lead
]

{ #category : 'private - characters' }
MrgTonelReader >> readLineEnd [
	"The rest of the line with its end, when it is blank. When it is not, nothing is read."

	| start |
	start := position.
	self readWhile: [ :character | character = Character space or: [ character = Character tab ] ].
	self atEnd ifFalse: [
		((self takes: String crlf) or: [ (self takes: String lf) or: [ self takes: String cr ] ]) ifFalse: [ position := start ] ].
	^ self textFrom: start
]

{ #category : 'private - values' }
MrgTonelReader >> readList [

	^ self
		  readItemsOf: MrgTonelList
		  between: '['
		  and: ']'
		  with: [ :lead | MrgTonelItem lead: lead value: self readValue trail: self readBlanks ]
]

{ #category : 'private - values' }
MrgTonelReader >> readMapping [

	| mapping names |
	mapping := self
		           readItemsOf: MrgTonelMapping
		           between: '{'
		           and: '}'
		           with: [ :lead | self readEntryAfter: lead ].
	names := mapping items collect: [ :entry | entry name ] as: Set.
	names size = mapping items size ifFalse: [ self fail: 'a key is there twice' ].
	^ mapping
]

{ #category : 'private - reading' }
MrgTonelReader >> readMethodOfClass: expectedName [

	| metadata gap className sideText declaration body |
	metadata := nil.
	gap := ''.
	self peek = ${ ifTrue: [
			metadata := self readMapping.
			gap := self readBlanks ].
	className := self readName.
	className = expectedName ifFalse: [ self fail: 'a method of ' , className , ' in the file of ' , expectedName asString ].
	sideText := self readSide.
	declaration := self readDeclaration.
	body := self readBody.
	^ MrgTonelMethod new
		  setMetadata: metadata
		  gap: gap
		  className: className
		  sideText: sideText
		  declaration: declaration
		  body: body
		  selector: (self selectorOf: declaration);
		  trail: self readLineEnd;
		  yourself
]

{ #category : 'private - characters' }
MrgTonelReader >> readName [

	| name |
	name := self readWhile: [ :character | self isNameCharacter: character ].
	(name isEmpty or: [ name first isDigit ]) ifTrue: [ self fail: 'expected a name' ].
	^ name
]

{ #category : 'private - code' }
MrgTonelReader >> readNamedSelector [

	| name selector |
	name := self readName.
	(self takes: ':') ifFalse: [ ^ name ].
	selector := name , ':'.
	[
		self skipBlanksAndComments.
		self readName.
		self skipBlanksAndComments.
		self atEnd ] whileFalse: [ selector := selector , self readName , (self take: ':') ].
	^ selector
]

{ #category : 'reading' }
MrgTonelReader >> readOnlyComment [
	"A comment, which must be all the text."

	| comment |
	comment := self readComment ifNil: [ self fail: 'expected a comment' ].
	self readBlanks.
	self atEnd ifFalse: [ self fail: 'expected the end of the comment' ].
	^ comment
]

{ #category : 'reading' }
MrgTonelReader >> readOnlyDefinition [
	"A definition, which must be all the text."

	| definition |
	definition := self readDefinition.
	self readBlanks.
	self atEnd ifFalse: [ self fail: 'expected the end of the definition' ].
	^ definition
]

{ #category : 'reading' }
MrgTonelReader >> readOnlyMethodOf: className [
	"A method of this class, which must be all the text."

	| lead method |
	lead := self readBlanks.
	method := (self readMethodOfClass: className) lead: lead.
	self readBlanks.
	self atEnd ifFalse: [ self fail: 'expected the end of the method' ].
	^ method
]

{ #category : 'reading' }
MrgTonelReader >> readSelector [
	"The selector of a declaration, such as at: index put: value, which must end the text."

	| selector |
	self skipBlanksAndComments.
	selector := (self isNameCharacter: (self peek ifNil: [ self fail: 'expected a selector' ]))
		            ifTrue: [ self readNamedSelector ]
		            ifFalse: [ self readBinarySelector ].
	self skipBlanksAndComments.
	self atEnd ifFalse: [ self fail: 'expected the end of the declaration' ].
	^ selector asSymbol
]

{ #category : 'private - reading' }
MrgTonelReader >> readSide [

	#( ' class >> ' ' classSide >> ' ' >> ' ) do: [ :each | (self takes: each) ifTrue: [ ^ each ] ].
	^ self fail: 'expected >>'
]

{ #category : 'reading' }
MrgTonelReader >> readValue [
	"A value of STON, as far as Tonel uses it."

	| start |
	self peek = ${ ifTrue: [ ^ self readMapping ].
	self peek = $[ ifTrue: [ ^ self readList ].
	start := position.
	self takes: '#'.
	self peek = $'
		ifTrue: [ self skipString ]
		ifFalse: [
				(self readWhile: [ :character | (self isNameCharacter: character) or: [ '-./' includes: character ] ]) ifEmpty: [
					self fail: 'expected a value' ] ].
	^ MrgTonelValue text: (self textFrom: start)
]

{ #category : 'private - characters' }
MrgTonelReader >> readWhile: aBlock [

	| start |
	start := position.
	[ self atEnd not and: [ aBlock value: (contents at: position) ] ] whileTrue: [ position := position + 1 ].
	^ self textFrom: start
]

{ #category : 'private - code' }
MrgTonelReader >> selectorOf: aDeclaration [

	| reader |
	reader := self class on: aDeclaration.
	^ [ reader readSelector ]
		  on: MrgTonelError
		  do: [ :error | self fail: 'no selector in ' , aDeclaration trimBoth ]
]

{ #category : 'initialization' }
MrgTonelReader >> setContents: aString [

	contents := aString.
	position := 1
]

{ #category : 'private - code' }
MrgTonelReader >> skipBlanksAndComments [

	[
		self readBlanks.
		self peek = $" ] whileTrue: [ self skipQuoted: $" ]
]

{ #category : 'private - code' }
MrgTonelReader >> skipBody [
	"Go past the bracket that closes the one here, as TonelSourceScanner does."

	| depth |
	depth := 0.
	[
		| character |
		character := self peek ifNil: [ self fail: 'the method is not closed' ].
		character = $[ ifTrue: [ depth := depth + 1 ].
		character = $] ifTrue: [ depth := depth - 1 ].
		(self isLiteralArrayStart: character)
			ifTrue: [ self skipLiteralArray ]
			ifFalse: [ self skipToken: character ].
		depth = 0 ] whileFalse
]

{ #category : 'private - code' }
MrgTonelReader >> skipLiteralArray [

	| depth |
	depth := 0.
	[
		| character |
		character := self peek ifNil: [ self fail: 'a literal array is not closed' ].
		character = $( ifTrue: [ depth := depth + 1 ].
		character = $) ifTrue: [ depth := depth - 1 ].
		self skipToken: character.
		depth = 0 ] whileFalse
]

{ #category : 'private - characters' }
MrgTonelReader >> skipPast: aCharacter [

	(position := contents indexOf: aCharacter startingAt: position) = 0 ifTrue: [
			position := contents size + 1.
			self fail: 'a ' , aCharacter asString , ' is not closed' ].
	position := position + 1
]

{ #category : 'private - characters' }
MrgTonelReader >> skipQuoted: aCharacter [
	"Go past a string or a comment that starts here. The same character twice stands for one and does not end it."

	position := position + 1.
	[
		self skipPast: aCharacter.
		self peek = aCharacter ] whileTrue: [ position := position + 1 ]
]

{ #category : 'private - values' }
MrgTonelReader >> skipString [
	"In STON a backslash comes before a quote that does not end the string."

	[
		position := position + 1.
		(self peek ifNil: [ self fail: 'a string is not closed' ]) = $' ] whileFalse: [
		self peek = $\ ifTrue: [ position := position + 1 ] ].
	position := position + 1
]

{ #category : 'private - code' }
MrgTonelReader >> skipToken: aCharacter [
	"Go past the character that is next, or past the string, the comment or the literal character it starts."

	aCharacter = $' ifTrue: [ ^ self skipQuoted: $' ].
	aCharacter = $" ifTrue: [ ^ self skipQuoted: $" ].
	position := position + (aCharacter = $$
		             ifTrue: [ 2 ]
		             ifFalse: [ 1 ])
]

{ #category : 'private - characters' }
MrgTonelReader >> take: aString [

	(self takes: aString) ifFalse: [ self fail: 'expected ' , aString ].
	^ aString
]

{ #category : 'private - characters' }
MrgTonelReader >> takes: aString [
	"Go past the string when it is next. Answer whether it was."

	aString withIndexDo: [ :character :index |
		(contents at: position + index - 1 ifAbsent: [ nil ]) = character ifFalse: [ ^ false ] ].
	position := position + aString size.
	^ true
]

{ #category : 'private - characters' }
MrgTonelReader >> textFrom: anInteger [

	^ contents copyFrom: anInteger to: position - 1
]
