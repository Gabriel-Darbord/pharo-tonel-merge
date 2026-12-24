"
I find the classes that one side moved to another package, or gave a new name. I compare the files that this side no longer has with the ones it added. My answer is a dictionary, from the old path to the new one.

- A class with the same name in another file is the same class.
- A class with another name is the same class when they have at least half of the lines of their methods in common, and when no other class looks like one of the two.
- The extensions of a renamed class in the same package go with it.

When I am not sure, I find nothing: the class is then one that was removed, and another that was added.

```smalltalk
| method old new |
method := '{ #category : #all }<l><1s> %>%> area [<l><t>^ self width * self height + (self border * self border)<l>]' .
old := 'Class { #name : #Box }<l>' expandMacros , (method expandMacrosWith: 'Box').
new := 'Class { #name : #Shape }<l>' expandMacros , (method expandMacrosWith: 'Shape').
(MrgClassMatcher
	 from: { ('A/Box.class.st' -> old) } asDictionary
	 to: { ('A/Shape.class.st' -> new) } asDictionary) pairs associations
	"">>> {'A/Box.class.st'->'A/Shape.class.st'}""
```
"
Class {
	#name : 'MrgClassMatcher',
	#superclass : 'Object',
	#instVars : [
		'removed',
		'added',
		'pairs'
	],
	#category : 'TonelMerge-Files',
	#package : 'TonelMerge',
	#tag : 'Files'
}

{ #category : 'instance creation' }
MrgClassMatcher class >> from: baseTexts to: newTexts [
	"Two dictionaries, from the path of a file to its text."

	^ self new setFrom: baseTexts to: newTexts
]

{ #category : 'private' }
MrgClassMatcher >> classesIn: files without: paths [

	^ files keys select: [ :path |
		  (#( 'Class' 'Trait' ) includes: (files at: path) definition kind) and: [ (paths includes: path) not ] ]
]

{ #category : 'private' }
MrgClassMatcher >> directoryOf: aPath [

	^ aPath copyUpToLast: $/
]

{ #category : 'initialization' }
MrgClassMatcher >> filesOf: texts without: otherTexts [
	"The files that I can read, by their paths."

	| files |
	files := Dictionary new.
	texts keysAndValuesDo: [ :path :text |
			((path endsWith: '.st') and: [ (otherTexts includesKey: path) not ]) ifTrue: [
					[ files at: path put: (MrgTonelFile readFrom: text) ]
						on: MrgTonelError
						do: [ :error | error return ] ] ].
	^ files
]

{ #category : 'testing' }
MrgClassMatcher >> is: someLines like: otherLines [

	| shared |
	shared := 0.
	someLines doWithOccurrences: [ :line :count | shared := shared + (line size * (count min: (otherLines occurrencesOf: line))) ].
	^ shared >= self minimumLength and: [ shared * 2 >= ((self sizeOf: someLines) max: (self sizeOf: otherLines)) ]
]

{ #category : 'private' }
MrgClassMatcher >> linesOf: aFile [
	"The lines of the methods without their blanks. The name of the class does not count."

	| lines |
	lines := Bag new.
	aFile methods do: [ :method |
			lines add: method selector asString.
			method body linesDo: [ :line | lines add: (line reject: [ :character | character isSeparator ]) ] ].
	^ lines
]

{ #category : 'accessing' }
MrgClassMatcher >> minimumLength [
	"How many characters two classes have in common at least. Many small classes have the same few short methods."

	^ 40
]

{ #category : 'accessing' }
MrgClassMatcher >> names [
	"From the old name of a class to the new one."

	| names |
	names := Dictionary new.
	pairs keysAndValuesDo: [ :old :new | names at: (removed at: old) name put: (added at: new) name ].
	^ names
]

{ #category : 'private' }
MrgClassMatcher >> pairClassesWhere: aBlock [
	"Two classes make a pair when each has no other candidate."

	| olds news candidates |
	olds := self classesIn: removed without: pairs keys.
	news := self classesIn: added without: pairs values.
	candidates := OrderedCollection new.
	olds do: [ :old |
		news do: [ :new | (aBlock value: (removed at: old) value: (added at: new)) ifTrue: [ candidates add: old -> new ] ] ].
	candidates do: [ :pair |
		(candidates count: [ :each | each key = pair key or: [ each value = pair value ] ]) = 1 ifTrue: [ pairs add: pair ] ]
]

{ #category : 'private' }
MrgClassMatcher >> pairExtensions [

	| names |
	names := self names.
	removed keysAndValuesDo: [ :path :file |
			(file definition kind = 'Extension' and: [ names includesKey: file name ]) ifTrue: [
					| newPath |
					newPath := added keys
						           detect: [ :each |
						           (self directoryOf: each) = (self directoryOf: path) and: [ (added at: each) name = (names at: file name) ] ]
						           ifNone: [ nil ].
					(newPath isNotNil and: [ (added at: newPath) definition kind = 'Extension' ]) ifTrue: [ pairs at: path put: newPath ] ] ]
]

{ #category : 'private' }
MrgClassMatcher >> pairSameCode [

	| lines |
	lines := IdentityDictionary new.
	self pairClassesWhere: [ :old :new |
		self is: (lines at: old ifAbsentPut: [ self linesOf: old ]) like: (lines at: new ifAbsentPut: [ self linesOf: new ]) ]
]

{ #category : 'private' }
MrgClassMatcher >> pairSameNames [

	self pairClassesWhere: [ :old :new | old name = new name ]
]

{ #category : 'accessing' }
MrgClassMatcher >> pairs [
	"From the old path of a class or of its extensions to the new one."

	^ pairs
]

{ #category : 'initialization' }
MrgClassMatcher >> setFrom: baseTexts to: newTexts [

	removed := self filesOf: baseTexts without: newTexts.
	added := self filesOf: newTexts without: baseTexts.
	pairs := Dictionary new.
	self pairSameNames.
	self pairSameCode.
	self pairExtensions
]

{ #category : 'private' }
MrgClassMatcher >> sizeOf: lines [

	^ lines sumNumbers: [ :line | line size ]
]
