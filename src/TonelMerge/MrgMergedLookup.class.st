"
I say what a class understands after a merge. I look at the result of the merge, then at the files that no side changed, then at the classes of this image, such as `Object`.

The image can have the project of the merge loaded, in another version. So what comes from a package of the project does not count, and what comes from the packages of this tool does not count either.

`look:meta:for:` answers `#yes`, `#no`, or `#unknown` when a class above is not found: it is in a project that I do not see.

```smalltalk
| texts lookup |
texts := { ('A/Foo.class.st' -> 'Class { #name : #Foo, #superclass : #Object }<l>Foo %>%> bar [ ^ 1 ]<l>' expandMacros) } asDictionary.
lookup := MrgMergedLookup result: (MrgVersionCode ofTexts: texts) unchanged: (MrgUnchangedFiles paths: #() read: [ :path | nil ]) paths: texts keys.
#( bar printOn: zork ) collect: [ :each | lookup look: 'Foo' meta: false for: each ]
	"">>> #(#yes #yes #no)""
```
"
Class {
	#name : 'MrgMergedLookup',
	#superclass : 'Object',
	#instVars : [
		'result',
		'unchanged',
		'projectPackages',
		'implementors'
	],
	#category : 'TonelMerge-Warnings',
	#package : 'TonelMerge',
	#tag : 'Warnings'
}

{ #category : 'instance creation' }
MrgMergedLookup class >> result: aVersionCode unchanged: unchangedFiles paths: paths [
	"The paths are the ones of all the files of the project, in any version. They say which packages it has."

	^ self new setResult: aVersionCode unchanged: unchangedFiles paths: paths
]

{ #category : 'looking up' }
MrgMergedLookup >> classesAbove: aName [
	"The name of the class, then of its superclasses and its traits, as far as I know them."

	| found left |
	found := OrderedCollection new.
	left := OrderedCollection with: aName.
	[ left isEmpty ] whileFalse: [
			| name |
			name := left removeFirst.
			(found includes: name) ifFalse: [
					found add: name.
					left addAll: (self namesAbove: name) ] ].
	^ found
]

{ #category : 'accessing' }
MrgMergedLookup >> definitionOf: aName [

	^ (result definitionOf: aName) ifNil: [ unchanged definitionOf: aName ]
]

{ #category : 'looking up' }
MrgMergedLookup >> does: aName inherit: aVariableName from: anotherName [
	"Answer whether the class inherits from the other one, and nothing above it has the variable now."

	| above |
	above := self classesAbove: aName.
	^ (above includes: anotherName) and: [
			  above noneSatisfy: [ :name |
				  (self definitionOf: name) isNotNil and: [ (self definitionOf: name) variableNames includes: aVariableName ] ] ]
]

{ #category : 'testing' }
MrgMergedLookup >> hasGlobal: aName [
	"Answer whether the name is a class or another global that is there after the merge."

	| value |
	(self definitionOf: aName) ifNotNil: [ ^ true ].
	value := self class environment at: aName asSymbol ifAbsent: [ ^ false ].
	^ value isBehavior not or: [ self isForeign: value package name ]
]

{ #category : 'private' }
MrgMergedLookup >> imageClassNamed: aName [
	"The class or the trait of the image, or nil."

	| class |
	class := self class environment at: aName asSymbol ifAbsent: [ ^ nil ].
	^ (class isBehavior and: [ self isForeign: class package name ]) ifTrue: [ class ]
]

{ #category : 'testing' }
MrgMergedLookup >> imageImplements: aSelector [

	^ (SystemNavigation default allImplementorsOf: aSelector) anySatisfy: [ :method | self isForeign: method package name ]
]

{ #category : 'accessing' }
MrgMergedLookup >> implementorsOf: aSelector [
	"In the project."

	^ implementors at: aSelector ifAbsentPut: [ (result implementorsOf: aSelector) , (self unchangedImplementorsOf: aSelector) ]
]

{ #category : 'testing' }
MrgMergedLookup >> is: aName below: anotherName [
	"Answer whether the class inherits from the other one, or can do so for all I know."

	| name seen |
	name := aName.
	seen := Set new.
	[ (seen includes: name) or: [ name = anotherName ] ] whileFalse: [
			| definition |
			seen add: name.
			definition := self definitionOf: name.
			definition ifNil: [ ^ (self imageClassNamed: name) isNil ].
			definition kind = 'Class' ifFalse: [ ^ true ].
			name := (definition mapping plainAt: 'superclass') asString ].
	^ name = anotherName
]

{ #category : 'testing' }
MrgMergedLookup >> isForeign: aPackageName [
	"Answer whether the package is neither of the project nor of this tool."

	^ (projectPackages includes: aPackageName asString) not and: [
		  #( 'TonelMerge' 'TextMerge' 'BaselineOfTonelMerge' ) noneSatisfy: [ :prefix | aPackageName beginsWith: prefix ] ]
]

{ #category : 'looking up' }
MrgMergedLookup >> look: aName meta: aBoolean for: aSelector [
	"Answer #yes, #no or #unknown."

	(result isOpen: aSelector) ifTrue: [ ^ #unknown ].
	^ self
		  look: aName
		  meta: aBoolean
		  for: aSelector
		  among: (self implementorsOf: aSelector)
		  seen: Set new
]

{ #category : 'looking up' }
MrgMergedLookup >> look: aName meta: aBoolean for: aSelector among: keys seen: seen [

	| definition |
	(keys includes: {
			 aName.
			 aBoolean.
			 aSelector }) ifTrue: [ ^ #yes ].
	(seen includes: aName) ifTrue: [ ^ #unknown ].
	seen add: aName.
	definition := self definitionOf: aName.
	^ definition
		  ifNil: [
				  self
					  lookInImage: aName
					  meta: aBoolean
					  for: aSelector
					  among: keys ]
		  ifNotNil: [
				  self
					  lookAbove: definition
					  meta: aBoolean
					  for: aSelector
					  among: keys
					  seen: seen ]
]

{ #category : 'private' }
MrgMergedLookup >> lookAbove: aDefinition meta: aBoolean for: aSelector among: keys seen: seen [
	"First in the traits. One that gives a method another name can have any selector."

	| superclassName answers |
	aDefinition kind = 'Class' ifFalse: [ ^ #unknown ].
	superclassName := (aDefinition mapping plainAt: 'superclass') ifNil: [ ^ #unknown ] ifNotNil: [ :name | name asString ].
	answers := (aDefinition neededNames copyWithout: superclassName) collect: [ :name |
			           self
				           lookInTrait: name
				           meta: aBoolean
				           for: aSelector
				           among: keys ].
	superclassName = 'nil' ifTrue: [ ^ #unknown ].
	answers := answers copyWith: (self
			            look: superclassName
			            meta: aBoolean
			            for: aSelector
			            among: keys
			            seen: seen).
	(answers includes: #yes) ifTrue: [ ^ #yes ].
	^ (answers includes: #unknown)
		  ifTrue: [ #unknown ]
		  ifFalse: [ #no ]
]

{ #category : 'private' }
MrgMergedLookup >> lookInImage: aName meta: aBoolean for: aSelector among: keys [
	"The project can have extensions of a class of the image, too. Above the class side are the methods of Class."

	| class |
	class := self imageClassNamed: aName.
	(class isNil or: [ class isTrait ]) ifTrue: [ ^ #unknown ].
	aBoolean ifTrue: [ class := class class ].
	class withAllSuperclassesDo: [ :each |
			(keys includes: {
					 each instanceSide name asString.
					 each isMeta.
					 aSelector }) ifTrue: [ ^ #yes ].
			(each compiledMethodAt: aSelector ifAbsent: [ nil ]) ifNotNil: [ :method |
				(self isForeign: method package name) ifTrue: [ ^ #yes ] ] ].
	^ #no
]

{ #category : 'private' }
MrgMergedLookup >> lookInTrait: aName meta: aBoolean for: aSelector among: keys [
	"Of a trait of the project I only know its own methods. The names in its composition can also be the ones of methods."

	| trait |
	(keys includes: {
			 aName.
			 aBoolean.
			 aSelector }) ifTrue: [ ^ #yes ].
	trait := self imageClassNamed: aName.
	(trait isNil or: [ trait isTrait not ]) ifTrue: [ ^ #unknown ].
	^ ((aBoolean
		    ifTrue: [ trait class ]
		    ifFalse: [ trait ]) includesSelector: aSelector)
		  ifTrue: [ #yes ]
		  ifFalse: [ #no ]
]

{ #category : 'private' }
MrgMergedLookup >> namesAbove: aName [

	^ (self definitionOf: aName)
		  ifNil: [
				  ((self imageClassNamed: aName) ifNotNil: [ :class | class superclass ])
					  ifNil: [ #(  ) ]
					  ifNotNil: [ :superclass | { superclass name asString } ] ]
		  ifNotNil: [ :definition | definition neededNames ]
]

{ #category : 'initialization' }
MrgMergedLookup >> setResult: aVersionCode unchanged: unchangedFiles paths: paths [

	result := aVersionCode.
	unchanged := unchangedFiles.
	implementors := Dictionary new.
	projectPackages := paths collect: [ :path | (path copyUpToLast: $/) copyAfterLast: $/ ] as: Set
]

{ #category : 'testing' }
MrgMergedLookup >> somebodyImplements: aSelector [

	^ (result isOpen: aSelector) or: [ (self implementorsOf: aSelector) isNotEmpty or: [ self imageImplements: aSelector ] ]
]

{ #category : 'looking up' }
MrgMergedLookup >> superclassNameOf: aName [
	"It is nil when I do not know it."

	^ (self definitionOf: aName) ifNotNil: [ :definition |
		  (definition mapping plainAt: 'superclass') ifNotNil: [ :name | name asString ] ]
]

{ #category : 'accessing' }
MrgMergedLookup >> unchangedImplementorsOf: aSelector [
	"Each is the name of a class, whether the method is of the class side, and the selector."

	| found |
	found := OrderedCollection new.
	(unchanged filesWith: aSelector keywords first) do: [ :each |
			each value methods
				select: [ :method | method selector = aSelector ]
				thenDo: [ :method | found add: { method className asString } , method key ] ].
	^ found
]
