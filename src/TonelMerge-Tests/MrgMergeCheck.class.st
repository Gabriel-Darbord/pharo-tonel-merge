"
I check a merge without conflicts, and I do not use the reader nor the merge to know what is right: I read the three versions and the result with the parser of Tonel, and I compare what it finds.

For each method, and for each part of the definition:

- what only one side changed must be as this side has it;
- what no side changed must be as it was;
- what both sides changed in two ways must be a piece that the merge reports as merged;
- the result must have nothing else.

My faults are what is wrong, for a person. There should be none.

```smalltalk
| texts |
texts := #( '1' '2' '1' ) collect: [ :each | 'Class { #name : #Foo, #superclass : #Object, #category : #Foo }<l>{ #category : #a }<l>Foo %>%> bar [<l><t>^ <1s><l>]' expandMacrosWith: each ].
(MrgMergeCheck on: (MrgTonelMerge base: texts first ours: texts second theirs: texts third)) faults isEmpty
	"">>> true""
```
"
Class {
	#name : 'MrgMergeCheck',
	#superclass : 'Object',
	#instVars : [
		'merge',
		'base',
		'ours',
		'theirs',
		'result'
	],
	#category : 'TonelMerge-Tests-Support',
	#package : 'TonelMerge-Tests',
	#tag : 'Support'
}

{ #category : 'instance creation' }
MrgMergeCheck class >> on: aTonelMerge [

	^ self new setMerge: aTonelMerge
]

{ #category : 'private' }
MrgMergeCheck >> addClass: aDefinition to: facts [

	facts
		at: #superclass put: aDefinition superclassName asString;
		at: #type put: aDefinition type asString;
		at: #category put: aDefinition category asString;
		at: #traits put: aDefinition traitCompositionString;
		at: #classTraits put: aDefinition classTraitCompositionString;
		at: #comment put: aDefinition comment asString withUnixLineEndings.
	aDefinition variables do: [ :variable |
			facts
				at: {
						variable class name.
						variable name }
				put: variable name ]
]

{ #category : 'private' }
MrgMergeCheck >> addMethod: aDefinition to: facts [

	| key |
	key := {
		       aDefinition classIsMeta.
		       aDefinition selector }.
	facts
		at: key , #( source ) put: aDefinition source withUnixLineEndings trimBoth;
		at: key , #( protocol ) put: aDefinition category asString
]

{ #category : 'testing' }
MrgMergeCheck >> canMergeInside: aKey [
	"Each entry of a definition is merged alone: the facts about it must be right even when both sides changed the definition."

	^ (aKey isArray and: [ aKey size = 3 ]) or: [ #( comment traits classTraits ) includes: aKey ]
]

{ #category : 'testing' }
MrgMergeCheck >> compiles: aString [
	"The class of the method is not in the image: a name that is not known is no error."

	^ [
		  OpalCompiler new
			  permitUndeclared: true;
			  class: UndefinedObject;
			  source: aString;
			  compile.
		  true ]
		  on: Error
		  do: [ false ]
]

{ #category : 'private' }
MrgMergeCheck >> factsOf: aFile [

	^ aFile ifNil: [ Dictionary new ] ifNotNil: [ self factsOfText: aFile contents ]
]

{ #category : 'private' }
MrgMergeCheck >> factsOfText: aString [
	"Each fact is something that can change alone."

	| facts |
	facts := Dictionary new.
	(TonelParser parseString: aString) do: [ :definition |
			definition isMethodDefinition
				ifTrue: [ self addMethod: definition to: facts ]
				ifFalse: [ definition isClassDefinition ifTrue: [ self addClass: definition to: facts ] ] ].
	^ facts
]

{ #category : 'running' }
MrgMergeCheck >> faults [
	"What is not as the versions say, and is in no piece that is reported as merged."

	| keys |
	keys := Set new.
	{
		base.
		ours.
		theirs.
		result } do: [ :facts | keys addAll: facts keys ].
	^ keys asArray select: [ :key | (self isRight: key) not and: [ (self isReported: key) not ] ]
]

{ #category : 'testing' }
MrgMergeCheck >> isInAVersion: aKey [

	^ {
		  base.
		  ours.
		  theirs } anySatisfy: [ :facts | (facts at: aKey ifAbsent: [ nil ]) = (result at: aKey) ]
]

{ #category : 'testing' }
MrgMergeCheck >> isKey: aKey of: aPiece [

	aPiece isMethod ifTrue: [
		^ aKey isArray and: [ aKey size = 3 and: [ (aKey first: 2) = (aPiece versions versions detect: #notNil) key ] ] ].
	aKey = #comment ifTrue: [ ^ aPiece isDefinition not ].
	^ aPiece isDefinition and: [ aKey isSymbol or: [ aKey size = 2 ] ]
]

{ #category : 'testing' }
MrgMergeCheck >> isReported: aKey [
	"A piece that is in conflict was reported too, when somebody chose a side."

	^ merge pieces anySatisfy: [ :piece |
		  (self isKey: aKey of: piece) and: [ piece outcome = #conflict or: [ piece isMerged and: [ self canMergeInside: aKey ] ] ] ]
]

{ #category : 'testing' }
MrgMergeCheck >> isRight: aKey [

	| triple found |
	triple := MrgTriple
		          base: (base at: aKey ifAbsent: [ nil ])
		          ours: (ours at: aKey ifAbsent: [ nil ])
		          theirs: (theirs at: aKey ifAbsent: [ nil ]).
	found := result at: aKey ifAbsent: [ nil ].
	^ triple outcome ~= #conflict and: [ triple chosen = found ]
]

{ #category : 'testing' }
MrgMergeCheck >> isSource: aKey [

	^ aKey isArray and: [ aKey size = 3 and: [ aKey third = #source ] ]
]

{ #category : 'running' }
MrgMergeCheck >> methodsThatDoNotCompile [
	"A method that is as in a version is not my work: it is left out."

	| known |
	known := Undeclared keys asSet.
	^ [
		  result keys select: [ :key |
			  (self isSource: key) and: [ (self isInAVersion: key) not and: [ (self compiles: (result at: key)) not ] ] ] ] ensure: [
		  Undeclared keys reject: [ :name | known includes: name ] thenDo: [ :name | Undeclared removeKey: name ifAbsent: [ nil ] ] ]
]

{ #category : 'initialization' }
MrgMergeCheck >> setMerge: aTonelMerge [

	merge := aTonelMerge.
	base := self factsOf: merge files base.
	ours := self factsOf: merge files ours.
	theirs := self factsOf: merge files theirs.
	result := self factsOfText: merge contents
]
