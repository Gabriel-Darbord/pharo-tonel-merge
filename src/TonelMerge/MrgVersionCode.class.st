"
I am the classes and the methods that one version of a project has in the files of a merge: the base, a side, or the result. The files that no side changed are not in me: see `MrgUnchangedFiles`.

A method is known by its class, its side and its selector. In a result that has conflicts, `isOpen:` says for which selectors nobody knows yet. When a file cannot be read, I am not complete, and nothing certain can be said from me.

```smalltalk
| code |
code := MrgVersionCode ofTexts: { ('A/Foo.class.st' -> 'Class { #name : #Foo }<l>Foo %>%> bar [ ^ self zork ]<l>' expandMacros) } asDictionary.
{ (code pathOf: #('Foo' false bar)). (code methodAt: #('Foo' false bar)) label. (code implements: #zork). (code sends: #zork) }
	"">>> #('A/Foo.class.st' 'Foo>>#bar' false true)""
```
"
Class {
	#name : 'MrgVersionCode',
	#superclass : 'Object',
	#instVars : [
		'methods',
		'definitions',
		'open',
		'isComplete',
		'openClasses'
	],
	#category : 'TonelMerge-Warnings',
	#package : 'TonelMerge',
	#tag : 'Warnings'
}

{ #category : 'instance creation' }
MrgVersionCode class >> ofSide: aSide in: fileMerges [

	| code |
	code := self new.
	fileMerges do: [ :file | (file texts side: aSide) ifNotNil: [ :text | code addText: text at: (file paths side: aSide) ] ].
	^ code
]

{ #category : 'instance creation' }
MrgVersionCode class >> ofTexts: aDictionary [
	"From the path of each file to its text."

	| code |
	code := self new.
	aDictionary keysAndValuesDo: [ :path :text | code addText: text at: path ].
	^ code
]

{ #category : 'instance creation' }
MrgVersionCode class >> resultOf: fileMerges [
	"What nobody has chosen yet is open."

	| code |
	code := self new.
	fileMerges do: [ :file | code addResultOf: file ].
	^ code
]

{ #category : 'adding' }
MrgVersionCode >> addDefinition: aDefinition at: aPath [

	aDefinition isClassOrTrait ifTrue: [ definitions at: aDefinition name asString put: aPath -> aDefinition ]
]

{ #category : 'adding' }
MrgVersionCode >> addMethod: aMethod at: aPath [

	methods at: { aMethod className asString } , aMethod key put: aPath -> aMethod
]

{ #category : 'adding' }
MrgVersionCode >> addResultOf: aFileMerge [

	aFileMerge tonel ifNil: [ ^ self addWholeResultOf: aFileMerge ].
	aFileMerge isRemoved ifTrue: [ ^ self ].
	aFileMerge definition ifNotNil: [ :definition | self addDefinition: definition at: aFileMerge path ].
	aFileMerge tonel methods do: [ :merge |
			merge isConflict
				ifTrue: [ open add: merge key last ]
				ifFalse: [ merge result ifNotNil: [ :method | self addMethod: method at: aFileMerge path ] ] ]
]

{ #category : 'adding' }
MrgVersionCode >> addText: aText at: aPath [

	| file |
	file := [ MrgTonelFile readFrom: aText ]
		        on: MrgTonelError
		        do: [ :error |
				        isComplete := false.
				        ^ self ].
	self addDefinition: file definition at: aPath.
	file methods do: [ :method | self addMethod: method at: aPath ]
]

{ #category : 'adding' }
MrgVersionCode >> addWholeResultOf: aFileMerge [
	"In a conflict, all that a side has in the file can be there."

	aFileMerge hasConflicts ifFalse: [ ^ aFileMerge contents ifNotNil: [ :text | self addText: text at: aFileMerge path ] ].
	#( ours theirs ) do: [ :side |
			| code |
			code := self class ofSide: side in: { aFileMerge }.
			isComplete := isComplete and: [ code isComplete ].
			open addAll: (code methodKeys collect: [ :key | key last ]).
			openClasses addAll: code classNames.
			code definitionsDo: [ :definition | self addDefinition: definition at: aFileMerge path ] ]
]

{ #category : 'accessing' }
MrgVersionCode >> classNames [

	^ definitions keys
]

{ #category : 'accessing' }
MrgVersionCode >> classesThatNeed: aClassName [
	"The names of the classes that inherit from this class, or use this trait. The ones in conflict can still change."

	^ definitions keys select: [ :name |
		  (openClasses includes: name) not and: [ (self definitionOf: name) neededNames includes: aClassName ] ]
]

{ #category : 'accessing' }
MrgVersionCode >> definitionOf: aClassName [

	^ definitions at: aClassName ifPresent: [ :found | found value ] ifAbsent: [ nil ]
]

{ #category : 'enumerating' }
MrgVersionCode >> definitionsDo: aBlock [
	"The ones of the classes and the traits."

	definitions do: [ :each | aBlock value: each value ]
]

{ #category : 'testing' }
MrgVersionCode >> hasMethod: aKey [

	^ methods includesKey: aKey
]

{ #category : 'accessing' }
MrgVersionCode >> implementorsOf: aSelector [
	"The keys of the methods."

	^ methods keys select: [ :key | key last = aSelector ]
]

{ #category : 'testing' }
MrgVersionCode >> implements: aSelector [

	^ methods keys anySatisfy: [ :key | key last = aSelector ]
]

{ #category : 'initialization' }
MrgVersionCode >> initialize [

	super initialize.
	methods := Dictionary new.
	definitions := Dictionary new.
	open := Set new.
	openClasses := Set new.
	isComplete := true
]

{ #category : 'testing' }
MrgVersionCode >> isComplete [

	^ isComplete
]

{ #category : 'testing' }
MrgVersionCode >> isOpen: aSelector [

	^ open includes: aSelector
]

{ #category : 'accessing' }
MrgVersionCode >> methodAt: aKey [

	^ methods at: aKey ifPresent: [ :found | found value ] ifAbsent: [ nil ]
]

{ #category : 'accessing' }
MrgVersionCode >> methodKeys [
	"Each an array: the name of the class, whether it is a method of the class side, and the selector."

	^ methods keys
]

{ #category : 'accessing' }
MrgVersionCode >> methodsOf: aClassName [

	^ methods associations select: [ :each | each key first = aClassName ] thenCollect: [ :each | each value value ]
]

{ #category : 'accessing' }
MrgVersionCode >> methodsWith: aString [
	"The keys of the methods that have this text."

	^ methods associations select: [ :each | each value value source includesSubstring: aString ] thenCollect: [ :each | each key ]
]

{ #category : 'accessing' }
MrgVersionCode >> pathOf: aKey [

	^ (methods at: aKey) key
]

{ #category : 'accessing' }
MrgVersionCode >> pathOfClass: aClassName [

	^ (definitions at: aClassName) key
]

{ #category : 'accessing' }
MrgVersionCode >> sendersOf: aSelector [
	"The keys of the methods."

	^ (self methodsWith: aSelector keywords first) select: [ :key | (MrgMethodCode on: (self methodAt: key) source) sends: aSelector ]
]

{ #category : 'testing' }
MrgVersionCode >> sends: aSelector [

	^ (self sendersOf: aSelector) isNotEmpty
]

{ #category : 'accessing' }
MrgVersionCode >> usersOf: aName [
	"The keys of the methods that use this variable or this class."

	^ (self methodsWith: aName) select: [ :key | ((self methodAt: key) freeNamesIn: { aName }) isNotEmpty ]
]

{ #category : 'testing' }
MrgVersionCode >> uses: aName [

	^ (self usersOf: aName) isNotEmpty
]
