"
I test that `MrgTonelReader` finds the pieces of a Tonel file, gives the same bytes back, and refuses what it does not know.
"
Class {
	#name : 'MrgTonelReaderTest',
	#superclass : 'TestCase',
	#category : 'TonelMerge-Tests-Tests',
	#package : 'TonelMerge-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
MrgTonelReaderTest >> assert: aString isRefusedWith: aMessage [

	self
		should: [ self read: aString ]
		raise: MrgTonelError
		whoseDescriptionIncludes: aMessage
		description: aMessage
]

{ #category : 'private' }
MrgTonelReaderTest >> assertKept: aString [

	self assert: (self read: aString) contents equals: aString expandMacros
]

{ #category : 'private' }
MrgTonelReaderTest >> read: aString [

	^ MrgTonelFile readFrom: aString expandMacros
]

{ #category : 'private' }
MrgTonelReaderTest >> selectorOf: aString [

	^ (MrgTonelReader on: aString) readSelector
]

{ #category : 'tests - bytes' }
MrgTonelReaderTest >> testAgreesWithTonel [
	"Tonel writes the classes of its own package and of a few others, and reads them."

	| reference |
	reference := MrgTonelReference new.
	#( 'MonticelloTonel-Core' 'Collections-Strings' 'SUnit-Core' ) do: [ :name |
			(self class packageOrganizer packageNamed: name) definedClasses do: [ :class |
					| text |
					text := (TonelWriter sourceCodeOf: class) utf8Encoded asString.
					self assert: (reference differenceIn: text) isNil description: [ class name ] ] ]
]

{ #category : 'tests - pieces' }
MrgTonelReaderTest >> testBracketsThatDoNotCount [

	#( '$]' '''a ] b''' '"a ] b"' '#( ] )' '#( ( ] ) ] )' '''it''''s ]''' '[ $[ ]' '#[ 1 2 ]' ) do: [ :code |
			| file |
			file := self read: 'Class { #name : #Foo }<l>Foo %>%> bar [<l><t>^ ' , code , '<l>]<l>Foo %>%> zork [ ]'.
			self assert: file methods size equals: 2.
			self assert: (file methods first source includesSubstring: code) ]
]

{ #category : 'tests - pieces' }
MrgTonelReaderTest >> testCommentWithQuotes [

	| file |
	file := self read: '"<l>I am ""Foo"".<l>"<l>Class { #name : ''Foo'' }<l>'.
	self assert: file comment text equals: '"<l>I am ""Foo"".<l>"' expandMacros.
	self assert: file comment trail equals: String lf.
	self assert: file name equals: 'Foo'
]

{ #category : 'tests - pieces' }
MrgTonelReaderTest >> testDefinition [

	| mapping |
	mapping := (self read:
		            'Class {<l><t>#name : ''Foo'',<l><t>#superclass : ''Object'',<l><t>#instVars : [<l><t><t>''a'',<l><t><t>''#b =%> WeakSlot''<l><t>],<l><t>#category : ''Bar''<l>}<l>')
		           definition mapping.
	self assert: (mapping plainAt: 'superclass') equals: 'Object'.
	self assert: ((mapping entryAt: 'instVars') value items collect: [ :item | item name ] as: Array) equals: #( 'a' 'b' ).
	self assert: (mapping plainAt: 'pools') isNil
]

{ #category : 'tests - bytes' }
MrgTonelReaderTest >> testKeepsBytes [

	self assertKept: 'Class { #name : #Foo }'.
	self assertKept: '<l><l>""<l> Class{#name:#Foo}<t><l><l><l>'.
	self assertKept: '"a"<r><l>Class {<r><l><t>#name : #Foo<r><l>}<r><l><r><l>{ #category : #a }<r><l>Foo %>%> bar [ ]<r><l>'.
	self assertKept: 'Class { #name : #Foo }<r><r>Foo classSide %>%> bar [ ]<t> <r><r>'.
	self assertKept: 'Class { #name : #Foo , #instVars : [ ], #type : ''it\''s'' }<l>Foo %>%> a [ ]  Foo %>%> b [ ]'.
	self assertKept: 'Package { #name : ''Foo'' }'
]

{ #category : 'tests - pieces' }
MrgTonelReaderTest >> testMethodWithoutMetadata [

	| file |
	file := self read: 'Class { #name : #Foo }<l><l>Foo %>%> bar [<l>]<l>'.
	self assert: file methods first metadata isNil.
	self assert: file methods first selector equals: #bar
]

{ #category : 'tests - pieces' }
MrgTonelReaderTest >> testMethods [

	| file |
	file := self read:
		        'Class { #name : #Foo }<l><l>{ #category : #a }<l>Foo class %>%> at: x put: y [<l><t>^ x<l>]<l><l>{ #category : #''b c'' }<l>Foo %>%> + other [<l>]<l>'.
	self assert: (file methods collect: [ :method | method key ]) equals: #( #( true #at:put: ) #( false #+ ) ).
	self assert: (file methods collect: [ :method | method protocol ]) equals: #( 'a' 'b c' ).
	self assert: file methods first source equals: 'at: x put: y <l><t>^ x<l>' expandMacros
]

{ #category : 'tests - refusals' }
MrgTonelReaderTest >> testRefusals [

	self assert: '' isRefusedWith: 'Line 1: expected Class'.
	self assert: 'Class { #superclass : #Foo }' isRefusedWith: 'no name'.
	self assert: 'Class { #name : #Foo, #name : #Foo }' isRefusedWith: 'a key is there twice'.
	self assert: 'Class { #name : #Foo }<l>Foo %>%> bar [ ]<l>Foo %>%> bar [ ]' isRefusedWith: 'Foo>>#bar is there twice'.
	self assert: 'Class { #name : #Foo }<l>Bar %>%> bar [ ]' isRefusedWith: 'a method of Bar in the file of Foo'.
	self assert: 'Class { #name : #Foo }<l>Foo %>%> bar [ ' isRefusedWith: 'the method is not closed'.
	self assert: 'Class { #name : #Foo }<l>Foo %>%> bar [ '' ]' isRefusedWith: 'is not closed'.
	self assert: 'Class { #name : #Foo<l>Foo %>%> bar [ ]' isRefusedWith: 'expected }'.
	self assert: '<l><l>Class { #name : #Foo }<l>%<%<%<%<%<%<%< HEAD' isRefusedWith: 'Line 4: expected a name'.
	self assert: 'Package { #name : #Foo }<l>Foo %>%> bar [ ]' isRefusedWith: 'a package has no methods'
]

{ #category : 'tests - pieces' }
MrgTonelReaderTest >> testSelectors [

	self assert: (self selectorOf: 'foo ') equals: #foo.
	self assert: (self selectorOf: '%= other') equals: #'%='.
	self assert: (self selectorOf: 'at: x put: y') equals: #at:put:.
	self assert: (self selectorOf: 'at: x "where" put: y "what"') equals: #at:put:.
	self should: [ self selectorOf: 'foo bar' ] raise: MrgTonelError.
	self should: [ self selectorOf: 'at: x put:' ] raise: MrgTonelError
]
