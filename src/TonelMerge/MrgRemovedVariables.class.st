"
I look for the methods that use a variable of a class in another file, when one side removed this variable and the other made the method use it: an extension of the class, or a subclass. Each becomes a conflict.

I go up from the class of the method, through its superclasses and its traits. A variable that one of them still has is not removed for the method: it can have moved to another class.

I ask my `MrgPackageMerge` for the classes that no side changed, one by one, and only when a side removed a variable.

```smalltalk
| foo bar ours |
foo := 'Class { #name : #Foo, #superclass : #Object, #instVars : [ ''x'', ''y'' ] }<l>' expandMacros.
bar := 'Class { #name : #Bar, #superclass : #Foo }<l>Bar %>%> m [ ^ x ]<l>' expandMacros.
ours := foo copyReplaceAll: '''x'', ' with: ''.
(MrgPackageMerge
	base: { ('Foo.class.st' -> foo) } asDictionary
	ours: { ('Foo.class.st' -> ours) } asDictionary
	theirs: { ('Foo.class.st' -> foo). ('Bar.class.st' -> bar) } asDictionary) conflicts collect: [ :each | each reason ]
	"">>> #('Bar>>#m uses the variable x, which the other side removed')""
```
"
Class {
	#name : 'MrgRemovedVariables',
	#superclass : 'Object',
	#instVars : [
		'merge',
		'definitions'
	],
	#category : 'TonelMerge-Files',
	#package : 'TonelMerge',
	#tag : 'Files'
}

{ #category : 'running' }
MrgRemovedVariables class >> checkIn: aPackageMerge [

	(self new setMerge: aPackageMerge) check
]

{ #category : 'running' }
MrgRemovedVariables >> check [

	#( ours theirs ) do: [ :side | self checkRemovedBy: side ]
]

{ #category : 'running' }
MrgRemovedVariables >> checkRemovedBy: aSide [

	| removed |
	removed := self namesRemovedBy: aSide.
	removed ifEmpty: [ ^ self ].
	self readDefinitions.
	merge files do: [ :file | (self namesFor: file in: removed) ifNotEmpty: [ :names | file checkRemovedNames: names by: aSide ] ]
]

{ #category : 'private' }
MrgRemovedVariables >> classesAbove: aName [
	"The class, its superclasses and its traits, as far as they are known."

	| found left |
	found := OrderedCollection new.
	left := OrderedCollection with: aName.
	[ left isEmpty ] whileFalse: [
			| name |
			name := left removeFirst.
			(found includes: name) ifFalse: [
					found add: name.
					(self definitionOf: name) ifNotNil: [ :definition | left addAll: definition neededNames ] ] ].
	^ found
]

{ #category : 'private' }
MrgRemovedVariables >> definitionOf: aName [

	^ definitions at: aName ifAbsentPut: [ merge unchanged definitionOf: aName ]
]

{ #category : 'private' }
MrgRemovedVariables >> namesFor: aFileMerge in: removed [
	"The removed variables that the methods of this file could use, and that no class above has now."

	| definition above names |
	definition := aFileMerge definition ifNil: [ ^ #(  ) ].
	(definition isClassOrTrait or: [ definition isExtension ]) ifFalse: [ ^ #(  ) ].
	above := self classesAbove: definition name.
	names := above flatCollect: [ :each | removed at: each ifAbsent: [ #(  ) ] ] as: Set.
	above do: [ :each | (self definitionOf: each) ifNotNil: [ :one | names removeAllFoundIn: one variableNames ] ].
	^ names
]

{ #category : 'private' }
MrgRemovedVariables >> namesRemovedBy: aSide [
	"For each class, the variables that this side removed from it."

	| removed |
	removed := Dictionary new.
	merge files
		select: [ :file | file tonel isNotNil ]
		thenDo: [ :file |
		(file tonel definition removedVariablesOf: aSide) ifNotEmpty: [ :names | removed at: file tonel name put: names ] ].
	^ removed
]

{ #category : 'private' }
MrgRemovedVariables >> readDefinitions [
	"The classes and traits of the files that changed, as they are in the merge."

	merge files do: [ :file |
		file definition ifNotNil: [ :definition | definition isClassOrTrait ifTrue: [ definitions at: definition name put: definition ] ] ]
]

{ #category : 'initialization' }
MrgRemovedVariables >> setMerge: aPackageMerge [

	merge := aPackageMerge.
	definitions := Dictionary new
]
