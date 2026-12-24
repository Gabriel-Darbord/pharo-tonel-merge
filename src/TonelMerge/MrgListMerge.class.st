"
I merge three versions of a list of named items, such as the instance variables of a class. Each side can add, remove, move and change items.

It is a conflict when

- both sides changed one item in two ways, or one removed what the other changed;
- both sides removed the same item and each added another one: they may have given it two names;
- a list has the same name twice.

```smalltalk
| lists |
lists := #( '[ ''a'', ''b'' ]' '[ ''a'', ''b'', ''c'' ]' '[ ''b'' ]' ) collect: [ :each | (MrgTonelReader on: each) readValue ].
(MrgListMerge versions: (MrgTriple base: lists first ours: lists second theirs: lists third)) result plain
	"">>> #('b' 'c')""
```
"
Class {
	#name : 'MrgListMerge',
	#superclass : 'Object',
	#instVars : [
		'versions',
		'items',
		'isConflict'
	],
	#category : 'TonelMerge-Merging',
	#package : 'TonelMerge',
	#tag : 'Merging'
}

{ #category : 'instance creation' }
MrgListMerge class >> versions: aTriple [

	^ self new setVersions: aTriple
]

{ #category : 'testing' }
MrgListMerge >> hasTwins [

	^ self names versions anySatisfy: [ :names | names asSet size < names size ]
]

{ #category : 'testing' }
MrgListMerge >> isConflict [

	^ isConflict
]

{ #category : 'testing' }
MrgListMerge >> isRenamedTwice [

	| names |
	names := self names collect: [ :each | each asSet ].
	^ (names base anySatisfy: [ :name | ((names ours includes: name) or: [ names theirs includes: name ]) not ]) and: [
			  ((names ours difference: names theirs) difference: names base) isNotEmpty and: [
				  ((names theirs difference: names ours) difference: names base) isNotEmpty ] ]
]

{ #category : 'private' }
MrgListMerge >> itemNamed: aString in: aSide [

	^ (self itemsOf: aSide) detect: [ :item | item name = aString ] ifNone: [ nil ]
]

{ #category : 'private' }
MrgListMerge >> itemsNamed: aString [

	^ MrgTriple
		  base: (self itemNamed: aString in: #base)
		  ours: (self itemNamed: aString in: #ours)
		  theirs: (self itemNamed: aString in: #theirs)
]

{ #category : 'private' }
MrgListMerge >> itemsOf: aSide [

	^ (versions side: aSide) ifNil: [ #(  ) ] ifNotNil: [ :list | list items ]
]

{ #category : 'private' }
MrgListMerge >> mergedItems [
	"The items that are left, in their order. An item both sides changed in two ways makes the whole list a conflict."

	| kept names |
	kept := Dictionary new.
	names := self names.
	names versions do: [ :each |
			each do: [ :name |
					| item outcome |
					item := self itemsNamed: name.
					outcome := item outcomeWith: [ :one :other | one sameAs: other ].
					outcome = #conflict ifTrue: [
							isConflict := true.
							^ #(  ) ].
					(item chosenFor: outcome) ifNotNil: [ :chosen | kept at: name put: chosen ] ] ].
	^ ((MrgKeyOrder versions: names) orderOf: kept keys asSet) collect: [ :name | kept at: name ] as: Array
]

{ #category : 'private' }
MrgListMerge >> names [

	^ MrgTriple base: (self namesOf: #base) ours: (self namesOf: #ours) theirs: (self namesOf: #theirs)
]

{ #category : 'private' }
MrgListMerge >> namesOf: aSide [

	^ (self itemsOf: aSide) collect: [ :item | item name ] as: Array
]

{ #category : 'accessing' }
MrgListMerge >> result [
	"The merged list, which is nil in a conflict and when nothing is left in it."

	items ifEmpty: [ ^ nil ].
	^ MrgTonelList items: items tail: (self tailOf: (versions ours ifNil: [ versions theirs ]))
]

{ #category : 'initialization' }
MrgListMerge >> setVersions: aTriple [
	"A version that is nil is an empty list."

	versions := aTriple.
	isConflict := self hasTwins or: [ self isRenamedTwice ].
	items := isConflict
		         ifTrue: [ #(  ) ]
		         ifFalse: [ self mergedItems ]
]

{ #category : 'private' }
MrgListMerge >> tailOf: aList [

	^ aList tail
]
