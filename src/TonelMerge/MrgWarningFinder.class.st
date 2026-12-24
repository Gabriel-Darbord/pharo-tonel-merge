"
I look for what is wrong in a merge that has no conflict there: one side removed or renamed a method, a class or a variable, and the other side added a method that uses it. Each version is right alone, and the merge is not. I answer a `MrgWarning` for each such method.

I only say what is certain enough. The other side had what was removed, the side that removed it does not use it any more, and nobody else has it:

- a message to `self`, to `super`, to `self class` or to a class is looked up from this class, with `MrgMergedLookup`. I am silent when a class above is not known, and when a subclass has the method. A message to `super` never reaches a subclass, so there I do not look at them;
- any other message can go to any object. I am silent when any class has a method with this selector, in the project or in this image;
- a class is wrong when neither the project nor this image has one with this name;
- a variable is wrong when no class above has it now. `MrgPackageMerge` makes a conflict of this one, so I find it only in a result that somebody else made.

What is in conflict is not known yet, so I say nothing about it. What is only a symbol, as in `perform: #zork`, is no message for me.

```smalltalk
| foo bar merge |
foo := [ :methods | 'Class { #name : #Foo, #superclass : #Object }<l>' expandMacros , methods ].
bar := 'Foo %>%> zork [ ^ 1 ]<l>' expandMacros.
merge := MrgPackageMerge
	base: { ('A/Foo.class.st' -> (foo value: bar)) } asDictionary
	ours: { ('A/Foo.class.st' -> (foo value: 'Foo %>%> a [ ^ self zork ]<l>' expandMacros , bar)) } asDictionary
	theirs: { ('A/Foo.class.st' -> (foo value: '')) } asDictionary.
(MrgWarningFinder on: merge) find collect: [ :each | each text ]
	"">>> #('A/Foo.class.st:2: Foo>>#a calls #zork, and they removed Foo>>#zork from A/Foo.class.st')""
```
"
Class {
	#name : 'MrgWarningFinder',
	#superclass : 'Object',
	#instVars : [
		'versions',
		'sides',
		'result',
		'unchanged',
		'lookup',
		'reader',
		'warnings',
		'receivers'
	],
	#category : 'TonelMerge-Warnings',
	#package : 'TonelMerge',
	#tag : 'Warnings'
}

{ #category : 'instance creation' }
MrgWarningFinder class >> on: aPackageMerge [
	"The result is the one of the merge."

	^ self new
		  setMerge: aPackageMerge
		  result: (MrgVersionCode resultOf: aPackageMerge files)
		  reader: [ :path | (aPackageMerge files detect: [ :file | file path = path ]) contents ]
]

{ #category : 'instance creation' }
MrgWarningFinder class >> on: aPackageMerge result: texts [
	"The result is what somebody else made of the files that a side changed: a dictionary, from their paths to their texts."

	^ self new setMerge: aPackageMerge result: (MrgVersionCode ofTexts: texts) reader: [ :path | texts at: path ]
]

{ #category : 'checking' }
MrgWarningFinder >> checkCallsOf: aSelector removed: removedKeys by: aSide [

	| callers |
	callers := self new: (result sendersOf: aSelector) butNotIn: ((sides side: aSide) sendersOf: aSelector).
	callers do: [ :key |
			| code |
			code := MrgMethodCode on: (result methodAt: key) source.
			(code messagesNamed: aSelector)
				detect: [ :message |
						self
							is: message
							in: key
							wrongWithout: removedKeys
							by: aSide ]
				ifFound: [ :message |
						self
							warnOf: 'calls #' , aSelector
							in: key
							at: (code lineOf: message)
							removed: (self keyFor: (self receiverOf: message in: key) in: removedKeys by: aSide)
							by: aSide ] ]
]

{ #category : 'checking' }
MrgWarningFinder >> checkUsesOf: aVariableName from: aClassName removedBy: aSide [

	| users |
	(lookup hasGlobal: aVariableName) ifTrue: [ ^ self ].
	users := self new: (result usersOf: aVariableName) butNotIn: ((sides side: aSide) usersOf: aVariableName).
	users select: [ :key | lookup does: key first inherit: aVariableName from: aClassName ] thenDo: [ :key |
			self
				warnOf: 'uses the variable ' , aVariableName
				in: key
				at: (self lineOf: aVariableName in: key)
				removedVariable: aVariableName
				from: aClassName
				by: aSide ]
]

{ #category : 'checking' }
MrgWarningFinder >> checkUsesOfClass: aName removedBy: aSide [

	| mine users subclasses extensions |
	mine := sides side: aSide.
	users := self new: (result usersOf: aName) butNotIn: (mine usersOf: aName).
	extensions := result methodKeys select: [ :key | key first = aName and: [ (mine hasMethod: key) not ] ].
	subclasses := (result classesThatNeed: aName) copyWithoutAll: (mine classesThatNeed: aName).
	((users isEmpty and: [ extensions isEmpty and: [ subclasses isEmpty ] ]) or: [
		 (lookup hasGlobal: aName) or: [ self does: aSide use: aName ] ]) ifTrue: [ ^ self ].
	users do: [ :key |
			self
				warnOf: 'uses the class ' , aName
				in: key
				at: (self lineOf: aName in: key)
				removedClass: aName
				by: aSide ].
	extensions do: [ :key |
			self
				warnOf: 'is a method of the class ' , aName
				in: key
				at: 1
				removedClass: aName
				by: aSide ].
	subclasses do: [ :name | self warnOfSubclass: name removedClass: aName by: aSide ]
]

{ #category : 'testing' }
MrgWarningFinder >> does: aSide send: aSelector to: aReceiver [
	"Answer whether the side still sends this message. Then it knows somebody who understands it, or it was wrong before the merge. When there is no receiver, any will do."

	| known |
	known := receivers
		         at: {
				         aSide.
				         aSelector }
		         ifAbsentPut: [ self receiversOf: aSelector by: aSide ].
	^ aReceiver ifNil: [ known isNotEmpty ] ifNotNil: [ known includes: aReceiver ]
]

{ #category : 'testing' }
MrgWarningFinder >> does: aSide use: aName [
	"Answer whether the side still uses the class, which can come from another project now."

	| code |
	code := sides side: aSide.
	((code uses: aName) or: [ (code classesThatNeed: aName) isNotEmpty or: [ (code methodsOf: aName) isNotEmpty ] ]) ifTrue: [
		^ true ].
	^ (unchanged filesWith: aName) anySatisfy: [ :file |
			  file value name = aName or: [
					  (file value definition neededNames includes: aName) or: [
						  file value methods anySatisfy: [ :method | (method freeNamesIn: { aName }) isNotEmpty ] ] ] ]
]

{ #category : 'running' }
MrgWarningFinder >> find [

	warnings := OrderedCollection new.
	((sides versions copyWith: result) allSatisfy: [ :code | code isComplete ]) ifFalse: [ ^ warnings ].
	#( ours theirs ) do: [ :side |
			self findMethodsRemovedBy: side.
			self findClassesRemovedBy: side.
			self findVariablesRemovedBy: side ].
	^ warnings asArray sort: [ :one :other | one text <= other text ]
]

{ #category : 'running' }
MrgWarningFinder >> findClassesRemovedBy: aSide [

	| mine |
	mine := sides side: aSide.
	sides base classNames
		select: [ :name |
				(mine definitionOf: name) isNil and: [
					((self otherThan: aSide) definitionOf: name) isNotNil and: [ (result definitionOf: name) isNil ] ] ]
		thenDo: [ :name | self checkUsesOfClass: name removedBy: aSide ]
]

{ #category : 'running' }
MrgWarningFinder >> findMethodsRemovedBy: aSide [

	| removed selectors |
	removed := sides base methodKeys select: [ :key |
		           ((sides side: aSide) hasMethod: key) not and: [
			           ((self otherThan: aSide) hasMethod: key) and: [ (result hasMethod: key) not ] ] ].
	selectors := removed collect: [ :key | key last ] as: Set.
	selectors do: [ :selector | self checkCallsOf: selector removed: (removed select: [ :key | key last = selector ]) by: aSide ]
]

{ #category : 'running' }
MrgWarningFinder >> findVariablesRemovedBy: aSide [

	sides base classNames do: [ :name |
			| definitions |
			definitions := {
				               (sides side: aSide).
				               (self otherThan: aSide) } collect: [ :code | code definitionOf: name ].
			(definitions includes: nil) ifFalse: [
					((sides base definitionOf: name) variableNames copyWithoutAll: definitions first variableNames)
						select: [ :variable | definitions second variableNames includes: variable ]
						thenDo: [ :variable | self checkUsesOf: variable from: name removedBy: aSide ] ] ]
]

{ #category : 'testing' }
MrgWarningFinder >> hasSubclassOf: aReceiver with: aSelector [
	"Then the class can be abstract, and wait for the method of its subclass. A message to `super` never finds that one."

	aReceiver third ifTrue: [ ^ false ].
	^ (lookup implementorsOf: aSelector) anySatisfy: [ :key |
		  key second = aReceiver second and: [ lookup is: key first below: aReceiver first ] ]
]

{ #category : 'initialization' }
MrgWarningFinder >> initialize [

	super initialize.
	receivers := Dictionary new
]

{ #category : 'testing' }
MrgWarningFinder >> is: aMessage in: aKey wrongWithout: removedKeys by: aSide [
	"When I know the class that gets the message, it must be one that had the removed method. If not, this is not what makes the message wrong."

	| receiver answer selector |
	selector := aMessage selector.
	receiver := self receiverOf: aMessage in: aKey.
	receiver ifNotNil: [
			answer := lookup look: receiver first meta: receiver second for: selector.
			answer = #yes ifTrue: [ ^ false ].
			answer = #no ifTrue: [
					^ (self keysAbove: receiver in: removedKeys) isNotEmpty and: [
						  (self hasSubclassOf: receiver with: selector) not and: [ (self does: aSide send: selector to: receiver) not ] ] ] ].
	^ (lookup somebodyImplements: selector) not and: [ (self does: aSide send: selector to: nil) not ]
]

{ #category : 'private' }
MrgWarningFinder >> isClassOfSelf: aNode [

	^ aNode isMessage and: [ aNode selector = #class and: [ aNode receiver isVariable and: [ aNode receiver name = 'self' ] ] ]
]

{ #category : 'private' }
MrgWarningFinder >> keyFor: aReceiver in: removedKeys by: aSide [
	"The removed method that the call meant. When there are several, one that has a new name says more."

	| above |
	above := aReceiver ifNil: [ #(  ) ] ifNotNil: [ self keysAbove: aReceiver in: removedKeys ].
	above ifNotEmpty: [ ^ above first ].
	^ removedKeys detect: [ :key | (self newNameOfMethod: key by: aSide) isNotNil ] ifNone: [ removedKeys first ]
]

{ #category : 'private' }
MrgWarningFinder >> keysAbove: aReceiver in: removedKeys [

	| above |
	above := lookup classesAbove: aReceiver first.
	^ removedKeys select: [ :key | key second = aReceiver second and: [ above includes: key first ] ]
]

{ #category : 'private' }
MrgWarningFinder >> lineIn: aText at: anIndex [

	^ ((aText first: anIndex) withUnixLineEndings occurrencesOf: Character lf) + 1
]

{ #category : 'private' }
MrgWarningFinder >> lineOf: aName in: aKey [

	| code |
	code := MrgMethodCode on: (result methodAt: aKey) source.
	^ code lineOf: (code nodesOfFreeName: aName) first
]

{ #category : 'private' }
MrgWarningFinder >> new: keys butNotIn: otherKeys [
	"The methods that the side which removed something has not with the same use. The class can have another name there."

	| known |
	known := otherKeys collect: [ :key | key allButFirst ] as: Set.
	^ keys reject: [ :key | known includes: key allButFirst ]
]

{ #category : 'private' }
MrgWarningFinder >> newNameOfClass: aName by: aSide [

	^ (MrgClassMatcher from: versions base to: (versions side: aSide)) names at: aName ifAbsent: [ nil ]
]

{ #category : 'private' }
MrgWarningFinder >> newNameOfMethod: aKey by: aSide [

	| finder |
	finder := MrgRenameFinder fromMethods: (sides base methodsOf: aKey first) to: ((sides side: aSide) methodsOf: aKey first).
	^ (finder newMethodFor: (sides base methodAt: aKey)) ifNotNil: [ :new | new selector ]
]

{ #category : 'private' }
MrgWarningFinder >> otherThan: aSide [

	^ sides side: (aSide = #ours
			   ifTrue: [ #theirs ]
			   ifFalse: [ #ours ])
]

{ #category : 'private' }
MrgWarningFinder >> receiverNamed: aName in: aKey [

	aName = 'self' ifTrue: [
			^ {
				  aKey first.
				  aKey second.
				  false } ].
	aName = 'super' ifTrue: [
			^ (lookup superclassNameOf: aKey first) ifNotNil: [ :name |
					  {
						  name.
						  aKey second.
						  true } ] ].
	^ (aName first isUppercase and: [ (lookup definitionOf: aName) isNotNil ]) ifTrue: [
			  {
				  aName.
				  true.
				  false } ]
]

{ #category : 'private' }
MrgWarningFinder >> receiverOf: aMessage in: aKey [
	"The class whose method the message finds, whether it is a method of the class side, and whether the message is for `super`. It is nil when I cannot know it."

	| receiver |
	receiver := aMessage receiver.
	receiver isVariable ifTrue: [ ^ self receiverNamed: receiver name asString in: aKey ].
	^ ((self isClassOfSelf: receiver) and: [ aKey second not ]) ifTrue: [
			  {
				  aKey first.
				  true.
				  false } ]
]

{ #category : 'private' }
MrgWarningFinder >> receiversOf: aSelector by: aSide [
	"The receivers of all the messages with this selector that the side sends: see `receiverOf:in:`."

	| code senders found |
	code := sides side: aSide.
	senders := (code sendersOf: aSelector) collect: [ :key | key -> (code methodAt: key) ].
	found := Set new.
	senders asArray , (self unchangedMethodsWith: aSelector keywords first) asArray do: [ :each |
			((MrgMethodCode on: each value source) messagesNamed: aSelector) do: [ :message |
				found add: (self receiverOf: message in: each key) ] ].
	^ found
]

{ #category : 'initialization' }
MrgWarningFinder >> setMerge: aPackageMerge result: aVersionCode reader: aBlock [

	versions := aPackageMerge versions.
	unchanged := aPackageMerge unchanged.
	sides := MrgTriple
		         base: (MrgVersionCode ofSide: #base in: aPackageMerge files)
		         ours: (MrgVersionCode ofSide: #ours in: aPackageMerge files)
		         theirs: (MrgVersionCode ofSide: #theirs in: aPackageMerge files).
	result := aVersionCode.
	reader := aBlock.
	lookup := MrgMergedLookup
		          result: result
		          unchanged: unchanged
		          paths: (versions versions flatCollect: [ :texts | texts keys ]) , unchanged paths
]

{ #category : 'private' }
MrgWarningFinder >> unchangedMethodsWith: aString [
	"Each as its key -> the method."

	^ (unchanged filesWith: aString) flatCollect: [ :file |
			  file value methods
				  select: [ :method | method source includesSubstring: aString ]
				  thenCollect: [ :method | { method className asString } , method key -> method ] ]
]

{ #category : 'reporting' }
MrgWarningFinder >> warnOf: aString in: aKey at: aLine [
	"The line is one of the method. The person wants the one of the file."

	| method path text |
	method := result methodAt: aKey.
	path := result pathOf: aKey.
	text := reader value: path.
	^ warnings add: (MrgWarning new
			   setPath: path
			   line: (self lineIn: text at: (text findString: method declaration , method body)) + aLine - 1
			   label: method label
			   use: aString)
]

{ #category : 'reporting' }
MrgWarningFinder >> warnOf: aString in: aKey at: aLine removed: removedKey by: aSide [

	(self warnOf: aString in: aKey at: aLine)
		setSide: aSide
		removed: (sides base methodAt: removedKey) label
		path: (sides base pathOf: removedKey)
		newName: ((self newNameOfMethod: removedKey by: aSide) ifNotNil: [ :name | '#' , name ])
]

{ #category : 'reporting' }
MrgWarningFinder >> warnOf: aString in: aKey at: aLine removedClass: aName by: aSide [

	(self warnOf: aString in: aKey at: aLine)
		setSide: aSide
		removed: 'the class ' , aName
		path: (sides base pathOfClass: aName)
		newName: (self newNameOfClass: aName by: aSide)
]

{ #category : 'reporting' }
MrgWarningFinder >> warnOf: aString in: aKey at: aLine removedVariable: aName from: aClassName by: aSide [

	(self warnOf: aString in: aKey at: aLine)
		setSide: aSide
		removed: 'the variable ' , aName
		path: (sides base pathOfClass: aClassName)
		newName: nil
]

{ #category : 'reporting' }
MrgWarningFinder >> warnOfSubclass: aName removedClass: removedName by: aSide [

	| path text |
	path := result pathOfClass: aName.
	text := reader value: path.
	(warnings add: (MrgWarning new
			  setPath: path
			  line: (self lineIn: text at: (text findString: (result definitionOf: aName) contents trimBoth))
			  label: aName
			  use: 'needs the class ' , removedName))
		setSide: aSide
		removed: 'the class ' , removedName
		path: (sides base pathOfClass: removedName)
		newName: (self newNameOfClass: removedName by: aSide)
]
