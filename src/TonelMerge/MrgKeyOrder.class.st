"
I put in order what a merge keeps, from the order it has in three versions. What I order is a key: the key of a method, the name of a variable.

The order is ours, or theirs when only they moved something. What only the other side added comes after what it follows there. When both sides added something at the same place, ours comes first, unless a block says otherwise.

```smalltalk
| order |
order := MrgKeyOrder versions: (MrgTriple base: #( a b c ) ours: #( a x b c ) theirs: #( a b c y )).
order orderOf: #( a x c y ) asSet
	"">>> an OrderedCollection(#a #x #c #y)""
```
"
Class {
	#name : 'MrgKeyOrder',
	#superclass : 'Object',
	#instVars : [
		'versions',
		'isBefore'
	],
	#category : 'TonelMerge-Merging',
	#package : 'TonelMerge',
	#tag : 'Merging'
}

{ #category : 'instance creation' }
MrgKeyOrder class >> versions: aTriple [
	"The versions are collections of keys, each key once."

	^ self versions: aTriple isBefore: [ :one :other | true ]
]

{ #category : 'instance creation' }
MrgKeyOrder class >> versions: aTriple isBefore: aBlock [
	"The block is asked when both sides added a key at the same place: does ours, the first argument, come before theirs?"

	^ self new setVersions: aTriple isBefore: aBlock
]

{ #category : 'testing' }
MrgKeyOrder >> hasMoved: keys [
	"Answer whether the keys that were in the base too are now in another order."

	| common old |
	common := keys asSet intersection: versions base asSet.
	old := versions base select: [ :key | common includes: key ].
	^ (keys select: [ :key | common includes: key ]) asArray ~= old asArray
]

{ #category : 'private' }
MrgKeyOrder >> insert: keys into: result [

	| placed others previous |
	placed := result asSet.
	others := keys asSet.
	keys do: [ :key |
			(placed includes: key) ifFalse: [
					result add: key beforeIndex: (self
							 placeOf: key
							 after: previous
							 in: result
							 unless: others).
					placed add: key ].
			previous := key ].
	^ result
]

{ #category : 'accessing' }
MrgKeyOrder >> orderOf: kept [
	"The keys of the set, which are all in one version at least, in their order."

	| theirsFirst first second |
	theirsFirst := (self hasMoved: versions theirs) and: [ (self hasMoved: versions ours) not ].
	first := versions side: (theirsFirst
			          ifTrue: [ #theirs ]
			          ifFalse: [ #ours ]).
	second := versions side: (theirsFirst
			           ifTrue: [ #ours ]
			           ifFalse: [ #theirs ]).
	^ self
		  insert: (second select: [ :key | kept includes: key ])
		  into: (first select: [ :key | kept includes: key ]) asOrderedCollection
]

{ #category : 'private' }
MrgKeyOrder >> placeOf: aKey after: previousKey in: keys unless: others [
	"Right after the previous key, or further when what follows was added by the first side only and comes before."

	| place |
	place := previousKey ifNil: [ 1 ] ifNotNil: [ (keys indexOf: previousKey) + 1 ].
	[ place <= keys size and: [ (others includes: (keys at: place)) not and: [ isBefore value: (keys at: place) value: aKey ] ] ]
		whileTrue: [ place := place + 1 ].
	^ place
]

{ #category : 'initialization' }
MrgKeyOrder >> setVersions: aTriple isBefore: aBlock [

	versions := aTriple.
	isBefore := aBlock
]
