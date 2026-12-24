"
I check a merge without conflicts, and I do not use the reader nor the merge to know what is right: I read the three versions and the result with the parser of Tonel, and I compare what it finds.

For each method, and for each part of the definition:

- what only one side changed must be as this side has it;
- what no side changed must be as it was;
- a source or a comment that both sides changed must be what `git merge-file` makes of the three texts;
- of the traits, each must be there when a side added it, or when no side removed it;
- when a side gave a method another selector, the change of the other side must be under the new selector, and the old one must be gone;
- the result must have nothing else.

Two things I take from the merge. A piece that it reports as a conflict, where somebody chose, is left out. And I look for the new selector of a method only when the merge reports the old one as merged. What it then wrote is checked as the rest.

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
		'result',
		'known'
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

{ #category : 'private' }
MrgMergeCheck >> bodyOf: aSource [
	"Without the first line. A method that is all on one line has none that I know."

	^ aSource allButFirst: (self declarationOf: aSource) size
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
MrgMergeCheck >> declarationOf: aSource [

	^ aSource lines first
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
	"What is not as the versions say, and is in no conflict where somebody chose."

	| keys |
	keys := Set new.
	{
		base.
		ours.
		theirs.
		result } do: [ :facts | keys addAll: facts keys ].
	^ keys asArray select: [ :key | (self isRight: key) not and: [ (self isReported: key) not ] ]
]

{ #category : 'private' }
MrgMergeCheck >> followRenameOf: aKey by: renamer changedBy: changer [
	"Write the base and the side that changed the method as if they had the new selector, so that all three can be compared. When there is not one new selector, nothing is done, and the method is a fault."

	| old new |
	old := aKey , #( source ).
	new := renamer keys select: [ :key |
			       (self isSource: key) and: [
					       key first = aKey first and: [
						       (base includesKey: key) not and: [ (self bodyOf: (renamer at: key)) = (self bodyOf: (base at: old)) ] ] ] ].
	new size = 1 ifFalse: [ ^ self ].
	{
		base.
		changer } do: [ :facts |
			facts
				at: new anyOne put: (self declarationOf: (renamer at: new anyOne)) , (self bodyOf: (facts removeKey: old));
				at: (new anyOne first: 2) , #( protocol ) put: (facts removeKey: aKey , #( protocol )) ]
]

{ #category : 'private' }
MrgMergeCheck >> followRenames [
	"When the merge reports a method as merged and a side does not have it, this side must have it under another selector."

	merge pieces
		select: [ :piece |
		piece isMethod and: [ piece isMerged and: [ piece versions hasBothSides not and: [ piece versions base isNotNil ] ] ] ]
		thenDo: [ :piece |
				piece versions ours
					ifNil: [ self followRenameOf: piece key by: ours changedBy: theirs ]
					ifNotNil: [ self followRenameOf: piece key by: theirs changedBy: ours ] ]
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
	"Somebody chose a side."

	^ merge pieces anySatisfy: [ :piece | (self isKey: aKey of: piece) and: [ piece outcome = #conflict ] ]
]

{ #category : 'testing' }
MrgMergeCheck >> isRight: aKey [

	| triple found |
	triple := MrgTriple
		          base: (base at: aKey ifAbsent: [ nil ])
		          ours: (ours at: aKey ifAbsent: [ nil ])
		          theirs: (theirs at: aKey ifAbsent: [ nil ]).
	found := result at: aKey ifAbsent: [ nil ].
	triple outcome = #conflict ifFalse: [ ^ triple chosen = found ].
	(triple isComplete and: [ found isNotNil ]) ifFalse: [ ^ false ].
	(#( traits classTraits ) includes: aKey) ifTrue: [ ^ self isTraits: found mergeOf: triple ].
	^ (aKey = #comment or: [ self isSource: aKey ]) and: [ self isText: found mergeOf: triple ]
]

{ #category : 'testing' }
MrgMergeCheck >> isSource: aKey [

	^ aKey isArray and: [ aKey size = 3 and: [ aKey third = #source ] ]
]

{ #category : 'testing' }
MrgMergeCheck >> isText: aString mergeOf: aTriple [

	| merged |
	merged := (MrgGitReference seed: 1) textOfMerge: (aTriple versions collect: [ :text | text , String lf ]).
	^ merged = (aString , String lf)
]

{ #category : 'testing' }
MrgMergeCheck >> isTraits: aString mergeOf: aTriple [
	"Each trait is there or not, so two sides cannot change it in two ways."

	| lists found names |
	lists := aTriple collect: [ :text | self traitsIn: text ].
	found := self traitsIn: aString.
	names := found asSet.
	lists versions do: [ :list | names addAll: list ].
	^ names allSatisfy: [ :name | (lists collect: [ :list | list includes: name ]) chosen = (found includes: name) ]
]

{ #category : 'running' }
MrgMergeCheck >> methodsThatDoNotCompile [
	"A method that is as in a version is not my work: it is left out."

	| names |
	names := Undeclared keys asSet.
	^ [
		  result keys select: [ :key |
			  (self isSource: key) and: [ (known includes: (result at: key)) not and: [ (self compiles: (result at: key)) not ] ] ] ]
		  ensure: [
		  Undeclared keys reject: [ :name | names includes: name ] thenDo: [ :name | Undeclared removeKey: name ifAbsent: [ nil ] ] ]
]

{ #category : 'initialization' }
MrgMergeCheck >> setMerge: aTonelMerge [

	merge := aTonelMerge.
	base := self factsOf: merge files base.
	ours := self factsOf: merge files ours.
	theirs := self factsOf: merge files theirs.
	result := self factsOfText: merge contents.
	known := Set new.
	{
		base.
		ours.
		theirs } do: [ :facts | known addAll: facts values ].
	self followRenames
]

{ #category : 'private' }
MrgMergeCheck >> traitsIn: aString [

	^ (aString substrings: '+{}.') collect: [ :each | each trimBoth ] thenSelect: [ :each | each isNotEmpty ]
]
