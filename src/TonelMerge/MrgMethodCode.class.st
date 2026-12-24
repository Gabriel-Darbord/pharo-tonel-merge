"
I read the source of a method to say whether a merge of its lines can be trusted.

Lines that go well together as text can make a method that does not compile, or one that does something else. So I look at the names:

- a free name is not defined in the method: an instance variable, a class, a global;
- a bound name is a temporary variable or an argument;
- a hiding name is bound at a place where it is bound already.

A merged method is safe when it can be read, when no name changed its role from what the side it comes from meant, and when no statement comes after a return, where it would never run.

```smalltalk
| ours theirs merged |
ours := MrgMethodCode on: 'foo ^ 1'.
theirs := MrgMethodCode on: 'foo | a | a := 1. ^ a'.
merged := MrgMethodCode on: 'foo ^ a'.
{ merged freeNames asArray. merged isSafeMergeOf: ours with: theirs }
	"">>> #(#(#a) false)""
```
"
Class {
	#name : 'MrgMethodCode',
	#superclass : 'Object',
	#instVars : [
		'ast',
		'freeNames',
		'source'
	],
	#category : 'TonelMerge-Merging',
	#package : 'TonelMerge',
	#tag : 'Merging'
}

{ #category : 'instance creation' }
MrgMethodCode class >> on: aString [
	"The string is the source of a method, in characters or in the bytes of UTF-8."

	^ self new setSource: aString
]

{ #category : 'accessing' }
MrgMethodCode >> argumentNames [

	^ ast arguments collect: [ :argument | argument name ] as: Array
]

{ #category : 'accessing' }
MrgMethodCode >> boundNames [

	^ self namesOfVariablesThat: [ :node | self is: node name boundAt: node ]
]

{ #category : 'private' }
MrgMethodCode >> decode: aString [

	^ [ aString asByteArray utf8Decoded ]
		  on: Error
		  do: [ :error | aString ]
]

{ #category : 'private' }
MrgMethodCode >> definitionsIn: aNode [

	aNode isSequence ifTrue: [ ^ aNode temporaries ].
	^ (aNode isMethod or: [ aNode isBlock ])
		  ifTrue: [ aNode arguments ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'accessing' }
MrgMethodCode >> freeNames [

	^ freeNames ifNil: [ freeNames := self namesOfVariablesThat: [ :node | (self is: node name boundAt: node) not ] ]
]

{ #category : 'accessing' }
MrgMethodCode >> freeNamesIn: names [

	^ self isReadable
		  ifTrue: [ self freeNames select: [ :name | names includes: name ] ]
		  ifFalse: [ Set new ]
]

{ #category : 'testing' }
MrgMethodCode >> hasSyntaxError [
	"From Pharo 14 on, a statement after a return is an error. It can still be read."

	| unreachable |
	unreachable := self unreachableStatements.
	^ ast allNotices anySatisfy: [ :notice | notice isWarning not and: [ (unreachable identityIncludes: notice node) not ] ]
]

{ #category : 'testing' }
MrgMethodCode >> hasUnreachableCode [

	^ self unreachableStatements isNotEmpty
]

{ #category : 'accessing' }
MrgMethodCode >> hidingNames [

	^ self namesOfVariablesThat: [ :node | (self isDefinition: node) and: [ self isBoundAround: node ] ]
]

{ #category : 'testing' }
MrgMethodCode >> is: aName boundAt: aNode [
	"Answer whether the node, or a node around it, defines the name."

	| node |
	node := aNode.
	[ node isNil ] whileFalse: [
			((self definitionsIn: node) anySatisfy: [ :each | each name = aName ]) ifTrue: [ ^ true ].
			node := node parent ].
	^ false
]

{ #category : 'private' }
MrgMethodCode >> is: aNode sentToSelf: aSelector [

	^ aNode isMessage and: [ aNode selector = aSelector and: [ aNode receiver isVariable and: [ aNode receiver name = 'self' ] ] ]
]

{ #category : 'testing' }
MrgMethodCode >> isBoundAround: aNode [
	"Answer whether the place that defines the name does so twice, or is inside of another one that does."

	| place |
	place := aNode parent.
	^ ((self definitionsIn: place) count: [ :each | each name = aNode name ]) > 1 or: [ self is: aNode name boundAt: place parent ]
]

{ #category : 'testing' }
MrgMethodCode >> isDefinition: aNode [

	^ (self definitionsIn: aNode parent) identityIncludes: aNode
]

{ #category : 'private' }
MrgMethodCode >> isDeprecation: aNode [

	^ aNode isMessage and: [ (aNode selector beginsWith: 'deprecated:') and: [ self is: aNode sentToSelf: aNode selector ] ]
]

{ #category : 'testing' }
MrgMethodCode >> isReadable [

	^ ast isNotNil
]

{ #category : 'testing' }
MrgMethodCode >> isSafeMergeOf: ours with: theirs [

	| sides |
	sides := {
		         ours.
		         theirs }.
	(self isReadable and: [ sides allSatisfy: [ :side | side isReadable ] ]) ifFalse: [ ^ false ].
	(self selector = ours selector and: [ self usesNamesAs: sides ]) ifFalse: [ ^ false ].
	^ self hasUnreachableCode not or: [ sides anySatisfy: [ :side | side hasUnreachableCode ] ]
]

{ #category : 'accessing' }
MrgMethodCode >> lineOf: aNode [
	"The line of the source, from 1, where the name of the variable or the selector of the message is. All the messages of a cascade start at their receiver."

	| place |
	place := aNode isMessage
		         ifTrue: [
		         (aNode keywordsPositions ifNil: [ #(  ) ]) ifNotEmpty: [ :positions | positions first ] ifEmpty: [ aNode start ] ]
		         ifFalse: [ aNode start ].
	^ ((source first: (place min: source size)) withUnixLineEndings occurrencesOf: Character lf) + 1
]

{ #category : 'accessing' }
MrgMethodCode >> messagesNamed: aSelector [
	"The nodes that send this message. There is none in a method that cannot be read."

	self isReadable ifFalse: [ ^ #(  ) ].
	^ ast allChildren select: [ :node | node isMessage and: [ node selector = aSelector ] ]
]

{ #category : 'private' }
MrgMethodCode >> namesOfVariablesThat: aBlock [

	| names |
	names := Set new.
	ast allChildren select: [ :node | node isVariable and: [ aBlock value: node ] ] thenDo: [ :node | names add: node name ].
	^ names
]

{ #category : 'accessing' }
MrgMethodCode >> nodesOfFreeName: aName [

	self isReadable ifFalse: [ ^ #(  ) ].
	^ ast allChildren select: [ :node | node isVariable and: [ node name = aName and: [ (self is: aName boundAt: node) not ] ] ]
]

{ #category : 'testing' }
MrgMethodCode >> onlyCalls: aSelector [
	"Answer whether all I do is to send this message to self, with my own arguments. I can also say before that I am deprecated."

	| statements call |
	(self isReadable and: [ ast body statements isNotEmpty ]) ifFalse: [ ^ false ].
	statements := ast body statements.
	call := statements last.
	call isReturn ifTrue: [ call := call value ].
	^ (self is: call sentToSelf: aSelector) and: [
			  (call arguments collect: [ :argument | argument formattedCode ] as: Array) = self argumentNames and: [
				  statements allButLast allSatisfy: [ :each | self isDeprecation: each ] ] ]
]

{ #category : 'accessing' }
MrgMethodCode >> selector [

	^ ast selector
]

{ #category : 'testing' }
MrgMethodCode >> sends: aSelector [

	^ (self messagesNamed: aSelector) isNotEmpty
]

{ #category : 'initialization' }
MrgMethodCode >> setSource: aString [

	source := self decode: aString.
	[ ast := OCParser parseFaultyMethod: source ]
		on: Error
		do: [ :error | ^ self ].
	self hasSyntaxError ifTrue: [ ast := nil ]
]

{ #category : 'accessing' }
MrgMethodCode >> unreachableStatements [

	| statements |
	statements := OrderedCollection new.
	ast allChildren select: [ :node | node isSequence ] thenDo: [ :node |
			node statements
				detect: [ :statement | statement isReturn ]
				ifFound: [ :return | statements addAll: (node statements allButFirst: (node statements identityIndexOf: return)) ] ].
	^ statements
]

{ #category : 'testing' }
MrgMethodCode >> usesFree: aName [
	"Answer whether the name is only free: one side means something outside of the method by it."

	^ (self freeNames includes: aName) and: [ (self boundNames includes: aName) not ]
]

{ #category : 'testing' }
MrgMethodCode >> usesNamesAs: sides [
	"Answer whether each name is free, bound or hiding as it is in one of the sides, and no name that is only free in a side is bound now."

	^ (self freeNames allSatisfy: [ :name | sides anySatisfy: [ :side | side freeNames includes: name ] ]) and: [
			  (self hidingNames allSatisfy: [ :name | sides anySatisfy: [ :side | side hidingNames includes: name ] ]) and: [
				  self boundNames noneSatisfy: [ :name | sides anySatisfy: [ :side | side usesFree: name ] ] ] ]
]
