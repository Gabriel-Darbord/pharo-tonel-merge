"
I compare what `MrgTonelReader` finds in a file with what the parser of Tonel finds in it. Tonel is the reference: the methods must have the same class, side, selector, protocol and source.

```smalltalk
MrgTonelReference new differenceIn: 'Class { #name : #Foo, #superclass : #Object, #category : #Foo }<l><l>{ #category : #a }<l>Foo %>%> bar [<l><t>^ 1<l>]<l>' expandMacros
	"">>> nil""
```

On all the files of a directory:

```smalltalk
MrgTonelReference new checkDirectory: '/some/clone' asFileReference
```
"
Class {
	#name : 'MrgTonelReference',
	#superclass : 'Object',
	#category : 'TonelMerge-Tests-Support',
	#package : 'TonelMerge-Tests',
	#tag : 'Support'
}

{ #category : 'private' }
MrgTonelReference >> bytesOf: aFileReference [

	^ aFileReference binaryReadStreamDo: [ :stream | stream contents asString ]
]

{ #category : 'running' }
MrgTonelReference >> checkDirectory: aFileReference [
	"Answer how many files were compared, and what was found for the others."

	| found compared |
	found := OrderedCollection new.
	compared := 0.
	self tonelFilesIn: aFileReference do: [ :file |
			| difference |
			difference := [ self differenceIn: (self bytesOf: file) ]
				              on: MrgTonelError
				              do: [ :error | #refused -> error messageText ].
			difference
				ifNil: [ compared := compared + 1 ]
				ifNotNil: [ found add: (file relativeTo: aFileReference) pathString -> difference ] ].
	^ {
		  compared.
		  found asArray }
]

{ #category : 'running' }
MrgTonelReference >> differenceIn: aString [
	"Answer nil, or the first thing that is different, as my reader found it and as Tonel did."

	| file mine theirs |
	file := MrgTonelFile readFrom: aString.
	file contents = aString ifFalse: [ ^ #contents -> file contents ].
	file definition kind = 'Package' ifTrue: [ ^ nil ].
	mine := file methods collect: [ :method | self factsOf: method ].
	theirs := (self tonelMethodsIn: aString) collect: [ :method | self factsOfTonel: method ].
	mine size = theirs size ifFalse: [ ^ mine size -> theirs size ].
	mine with: theirs do: [ :one :other | one = other ifFalse: [ ^ one -> other ] ].
	^ nil
]

{ #category : 'private' }
MrgTonelReference >> factsOf: aMethod [
	"Tonel adds a space before the opening bracket and a line end before the closing one."

	| declaration body |
	declaration := aMethod declaration withUnixLineEndings trimLeft.
	(declaration endsWith: ' ') ifTrue: [ declaration := declaration allButLast ].
	body := aMethod body allButFirst allButLast withUnixLineEndings.
	(body endsWith: String lf) ifTrue: [ body := body allButLast ].
	^ {
		  aMethod className.
		  aMethod isMeta.
		  aMethod selector.
		  (aMethod protocol ifNil: [ '' ]).
		  (declaration , body) }
]

{ #category : 'private' }
MrgTonelReference >> factsOfTonel: aMethodDefinition [
	"Monticello gives a protocol to a method that has none in its file."

	| protocol |
	protocol := aMethodDefinition category asString.
	protocol = Protocol unclassified ifTrue: [ protocol := '' ].
	^ {
		  aMethodDefinition className asString.
		  aMethodDefinition classIsMeta.
		  aMethodDefinition selector.
		  protocol.
		  aMethodDefinition source withUnixLineEndings }
]

{ #category : 'running' }
MrgTonelReference >> tonelFilesIn: aFileReference do: aBlock [

	aFileReference allFiles do: [ :file |
			(file basename = 'package.st' or: [
				 #( '.class.st' '.extension.st' '.trait.st' ) anySatisfy: [ :end | file basename endsWith: end ] ]) ifTrue: [
				aBlock value: file ] ]
]

{ #category : 'private' }
MrgTonelReference >> tonelMethodsIn: aString [

	^ (TonelParser parseString: aString) select: #isMethodDefinition
]
