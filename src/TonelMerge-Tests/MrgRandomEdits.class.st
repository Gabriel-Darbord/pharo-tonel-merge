"
I change the Tonel file of a class as a person could do it: I add, remove, rename and move methods, I add and remove statements, I put methods in other protocols, I add and remove variables, I add a line to the comment. A seed says which edits I make, so that a failure can be seen again.

```smalltalk
| text edits |
text := 'Class { #name : #Foo, #superclass : #Object, #category : #Foo }<l>{ #category : #a }<l>Foo %>%> bar [<l><t>^ 1<l>]' expandMacros.
edits := MrgRandomEdits seed: 42.
(edits edit: text times: 3) = ((MrgRandomEdits seed: 42) edit: text times: 3)
	"">>> true""
```
"
Class {
	#name : 'MrgRandomEdits',
	#superclass : 'Object',
	#instVars : [
		'random',
		'parts',
		'count',
		'file'
	],
	#category : 'TonelMerge-Tests-Support',
	#package : 'TonelMerge-Tests',
	#tag : 'Support'
}

{ #category : 'instance creation' }
MrgRandomEdits class >> seed: anInteger [

	^ self new setSeed: anInteger
]

{ #category : 'edits' }
MrgRandomEdits >> addMethod [
	"Where Tonel would write it in a sorted file, or at the end."

	| name text next |
	name := (self any: #( 'add' 'make' 'update' 'zoom' )) , self nextNumber asString.
	text := '<l>{ #category : ''added'' }<l><1s> %>%> <2s> [<l><t>self doOneThing: <3p>.<l><t>^ self<l>]<l>'
		        expandMacrosWith: file name
		        with: name
		        with: self nextNumber.
	next := file methods detect: [ :method | method isMeta not and: [ method selector > name ] ] ifNone: [ ^ parts add: text ].
	parts add: text beforeIndex: (parts identityIndexOf: next)
]

{ #category : 'edits' }
MrgRandomEdits >> addStatement [

	self withAnyMethod: [ :method |
			self withAnyStatementOf: method do: [ :statement |
					self
						in: method
						replaceFrom: statement start
						to: statement start - 1
						with: ('self note: <1p>.<l><t>' expandMacrosWith: self nextNumber) ] ]
]

{ #category : 'edits' }
MrgRandomEdits >> addVariable [

	| text start |
	text := file definition contents.
	start := '#instVars : [' , String lf.
	(text includesSubstring: start) ifFalse: [ ^ self ].
	self
		replace: file definition
		with: (text copyReplaceAll: start with: start , ('<t><t>''variable<1p>'',<l>' expandMacrosWith: self nextNumber))
]

{ #category : 'private' }
MrgRandomEdits >> any: aCollection [

	^ aCollection at: (random nextInteger: aCollection size)
]

{ #category : 'edits' }
MrgRandomEdits >> changeComment [

	file comment ifNotNil: [ :comment |
		self replace: comment with: ('"<l>Note <1p>.<l>' expandMacrosWith: self nextNumber) , comment contents trimLeft allButFirst ]
]

{ #category : 'edits' }
MrgRandomEdits >> changeProtocol [

	self withAnyMethod: [ :method |
			method protocol ifNotNil: [ :protocol |
					self
						replace: method
						with: (method contents copyReplaceAll: '''' , protocol , ''' }' with: '''protocol ' , self nextNumber asString , ''' }') ] ]
]

{ #category : 'running' }
MrgRandomEdits >> edit: aString [
	"One edit. When it cannot be done on this file, the answer is the same text."

	file := MrgTonelFile readFrom: aString.
	parts := file pieces asOrderedCollection.
	self perform: self randomEdit.
	^ String streamContents: [ :stream | parts do: [ :part | stream nextPutAll: (self textOf: part) ] ]
]

{ #category : 'running' }
MrgRandomEdits >> edit: aString times: anInteger [

	| text |
	text := aString.
	anInteger timesRepeat: [ text := self edit: text ].
	^ text
]

{ #category : 'private' }
MrgRandomEdits >> in: aMethod replaceFrom: start to: stop with: aString [

	| code |
	code := aMethod codeText copyReplaceFrom: start + 1 to: stop + 1 with: aString.
	self replace: aMethod with: (aMethod withCode: code) contents
]

{ #category : 'edits' }
MrgRandomEdits >> moveMethod [

	self withAnyMethod: [ :method |
			parts
				remove: method;
				add: method ]
]

{ #category : 'private' }
MrgRandomEdits >> nextNumber [
	"Another number for each edit, and for each seed."

	count := count + 1.
	^ (random nextInteger: 1000000) * 100 + count
]

{ #category : 'private' }
MrgRandomEdits >> randomEdit [

	^ self any: #( addMethod addMethod removeMethod renameMethod moveMethod addStatement addStatement removeStatement changeProtocol
		     addVariable removeVariable changeComment )
]

{ #category : 'edits' }
MrgRandomEdits >> removeMethod [

	self withAnyMethod: [ :method | parts remove: method ]
]

{ #category : 'edits' }
MrgRandomEdits >> removeStatement [
	"The last statement stays."

	self withAnyMethod: [ :method |
			self withAnyStatementOf: method do: [ :statement |
					| statements next |
					statements := statement parent statements.
					next := statements after: statement ifAbsent: [ nil ].
					next ifNotNil: [
							self
								in: method
								replaceFrom: statement start
								to: next start - 1
								with: '' ] ] ]
]

{ #category : 'edits' }
MrgRandomEdits >> removeVariable [
	"The last one stays: it ends the list."

	| text variables |
	text := file definition contents.
	variables := text lines select: [ :line | (line beginsWith: '<t><t>''' expandMacros) and: [ line endsWith: ''',' ] ].
	variables ifEmpty: [ ^ self ].
	self replace: file definition with: (text copyReplaceAll: (self any: variables) , String lf with: '')
]

{ #category : 'edits' }
MrgRandomEdits >> renameMethod [

	self withAnyMethod: [ :method |
			method selector isUnary ifTrue: [
					self
						replace: method
						with: (method contents copyReplaceAll: '>> ' , method selector with: '>> ' , method selector , self nextNumber asString) ] ]
]

{ #category : 'private' }
MrgRandomEdits >> replace: aPart with: aString [

	parts at: (parts identityIndexOf: aPart) put: aString
]

{ #category : 'initialization' }
MrgRandomEdits >> setSeed: anInteger [

	random := Random seed: anInteger.
	count := 0
]

{ #category : 'private' }
MrgRandomEdits >> textOf: aPart [

	^ aPart isString
		  ifTrue: [ aPart ]
		  ifFalse: [ aPart contents ]
]

{ #category : 'private' }
MrgRandomEdits >> withAnyMethod: aBlock [

	file methods ifNotEmpty: [ :methods | aBlock value: (self any: methods) ]
]

{ #category : 'private' }
MrgRandomEdits >> withAnyStatementOf: aMethod do: aBlock [
	"The places are those of the source: a method that has other characters than ASCII is left alone."

	| statements |
	(aMethod source allSatisfy: [ :character | character asInteger < 128 ]) ifFalse: [ ^ self ].
	statements := (OCParser parseMethod: aMethod source) body statements.
	statements ifNotEmpty: [ aBlock value: (self any: statements) ]
]
