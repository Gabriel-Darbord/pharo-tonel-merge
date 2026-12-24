"
I merge three versions of one entry of a definition, such as its superclass, its instance variables or its traits.

Lists are merged item by item. Traits are merged when all three versions are names with a plus sign between them. Any other value that both sides changed in two ways is a conflict.

```smalltalk
| entries |
entries := #( '{ #traits : ''TA'' }' '{ #traits : ''TA + TB'' }' '{ #traits : ''TC + TA'' }' ) collect: [ :each |
	           (MrgTonelReader on: each) readValue items first ].
(MrgEntryMerge versions: (MrgTriple base: entries first ours: entries second theirs: entries third)) result value text
	"">>> '''TC + TA + TB'''""
```
"
Class {
	#name : 'MrgEntryMerge',
	#superclass : 'Object',
	#instVars : [
		'versions',
		'result',
		'outcome'
	],
	#category : 'TonelMerge-Merging',
	#package : 'TonelMerge',
	#tag : 'Merging'
}

{ #category : 'instance creation' }
MrgEntryMerge class >> versions: aTriple [

	^ self new setVersions: aTriple
]

{ #category : 'initialization' }
MrgEntryMerge >> becomeConflict [

	outcome := #conflict.
	result := nil
]

{ #category : 'private' }
MrgEntryMerge >> compositionOf: aCollection [

	^ MrgTonelValue text: ((' + ' join: aCollection) surroundedBy: '''')
]

{ #category : 'testing' }
MrgEntryMerge >> isComposition [

	^ (#( 'traits' 'classTraits' ) includes: self name) and: [
		  versions versions allSatisfy: [ :entry | entry isNil or: [ self isSimpleComposition: entry value plain ] ] ]
]

{ #category : 'testing' }
MrgEntryMerge >> isConflict [

	^ outcome = #conflict
]

{ #category : 'testing' }
MrgEntryMerge >> isList [

	^ versions versions allSatisfy: [ :entry | entry isNil or: [ entry value isList ] ]
]

{ #category : 'private' }
MrgEntryMerge >> isSimpleComposition: aString [
	"Names with a plus sign between them. On the class side, each name has classTrait after it."

	^ (self traitsOf: aString) allSatisfy: [ :trait |
			  | name |
			  name := trait copyReplaceAll: ' classTrait' with: ''.
			  name isNotEmpty and: [ name allSatisfy: [ :character | character isAlphaNumeric or: [ character = $_ ] ] ] ]
]

{ #category : 'private' }
MrgEntryMerge >> listOf: aString [

	^ MrgTonelList
		  items: ((self traitsOf: aString) collect: [ :trait | MrgTonelItem lead: '' value: (MrgTonelValue text: trait) trail: '' ])
		  tail: ''
]

{ #category : 'private' }
MrgEntryMerge >> mergeCompositions [
	"A composition is merged as the list of its traits."

	| merge |
	merge := MrgListMerge versions: (versions collect: [ :entry | self listOf: entry value plain ]).
	merge isConflict ifTrue: [ ^ self ].
	outcome := #merged.
	result := merge result ifNotNil: [ :list |
		          (versions ours ifNil: [ versions theirs ]) withValue: (self compositionOf: list plain) ]
]

{ #category : 'private' }
MrgEntryMerge >> mergeInside [

	self isList ifTrue: [ ^ self mergeLists: (versions collect: [ :entry | entry value ]) ].
	self isComposition ifTrue: [ self mergeCompositions ]
]

{ #category : 'private' }
MrgEntryMerge >> mergeLists: lists [

	| merge |
	merge := MrgListMerge versions: lists.
	merge isConflict ifTrue: [ ^ self ].
	outcome := #merged.
	result := merge result ifNotNil: [ :list | (versions ours ifNil: [ versions theirs ]) withValue: list ]
]

{ #category : 'accessing' }
MrgEntryMerge >> name [

	^ (versions versions detect: #isNotNil) name
]

{ #category : 'accessing' }
MrgEntryMerge >> outcome [
	"An outcome of MrgTriple, or #merged when I put the changes of both sides together."

	^ outcome
]

{ #category : 'accessing' }
MrgEntryMerge >> result [
	"The merged entry, or nil when it is removed. In a conflict it is nil too."

	^ result
]

{ #category : 'accessing' }
MrgEntryMerge >> resultFor: aSide [
	"The merged entry, and in a conflict the one of the side."

	^ self isConflict
		  ifTrue: [ versions side: aSide ]
		  ifFalse: [ result ]
]

{ #category : 'initialization' }
MrgEntryMerge >> setVersions: aTriple [

	versions := aTriple.
	outcome := versions outcomeWith: [ :one :other | one sameAs: other ].
	outcome = #conflict
		ifTrue: [ self mergeInside ]
		ifFalse: [ result := versions chosenFor: outcome ]
]

{ #category : 'private' }
MrgEntryMerge >> traitsOf: aString [

	^ aString splitOn: ' + '
]

{ #category : 'accessing' }
MrgEntryMerge >> versions [

	^ versions
]
