"
I merge three versions of a mapping, entry by entry: the definition of a class, or the metadata of a method.

The category, the package and the tag of a class say the same thing twice. When what I merged no longer agrees, the three are a conflict.

```smalltalk
| mappings merge |
mappings := #( '{ #superclass : #A, #category : #X }' '{ #superclass : #B, #category : #X }' '{ #superclass : #A, #category : #Y }' )
	            collect: [ :each | (MrgTonelReader on: each) readValue ].
merge := MrgMappingMerge versions: (MrgTriple base: mappings first ours: mappings second theirs: mappings third).
(merge resultFor: #ours) contents
	"">>> '{ #superclass : #B, #category : #Y }'""
```
"
Class {
	#name : 'MrgMappingMerge',
	#superclass : 'Object',
	#instVars : [
		'versions',
		'entries'
	],
	#category : 'TonelMerge-Merging',
	#package : 'TonelMerge',
	#tag : 'Merging'
}

{ #category : 'instance creation' }
MrgMappingMerge class >> versions: aTriple [

	^ self new setVersions: aTriple
]

{ #category : 'private' }
MrgMappingMerge >> checkCategory [
	"What does not agree in a version already is not the fault of the merge."

	| names |
	self isConflict ifTrue: [ ^ self ].
	(self hasAgreeingCategory: (self resultFor: #ours)) ifTrue: [ ^ self ].
	(versions versions allSatisfy: [ :mapping | self hasAgreeingCategory: mapping ]) ifFalse: [ ^ self ].
	names := #( 'category' 'package' 'tag' ).
	entries select: [ :entry | names includes: entry name ] thenDo: [ :entry | entry becomeConflict ]
]

{ #category : 'accessing' }
MrgMappingMerge >> conflicts [

	^ entries select: [ :entry | entry isConflict ]
]

{ #category : 'accessing' }
MrgMappingMerge >> entries [

	^ entries
]

{ #category : 'private' }
MrgMappingMerge >> entriesNamed: aString [

	^ versions collect: [ :mapping | mapping entryAt: aString ]
]

{ #category : 'private' }
MrgMappingMerge >> hasAgreeingCategory: aMapping [
	"With a package, the category is the package, or the package and the tag with a hyphen between them."

	| package tag |
	package := (aMapping plainAt: 'package') ifNil: [ ^ (aMapping entryAt: 'tag') isNil ].
	tag := aMapping plainAt: 'tag'.
	^ (aMapping plainAt: 'category') = (tag ifNil: [ package ] ifNotNil: [ package , '-' , tag ])
]

{ #category : 'testing' }
MrgMappingMerge >> isConflict [

	^ entries anySatisfy: [ :entry | entry isConflict ]
]

{ #category : 'private' }
MrgMappingMerge >> keptNamesOf: merges [

	| kept |
	kept := Set new.
	merges keysAndValuesDo: [ :name :merge | (merge isConflict or: [ merge result isNotNil ]) ifTrue: [ kept add: name ] ].
	^ (MrgKeyOrder versions: self namesOfVersions) orderOf: kept
]

{ #category : 'private' }
MrgMappingMerge >> namesOfVersions [

	^ versions collect: [ :mapping | mapping items collect: [ :entry | entry name ] as: Array ]
]

{ #category : 'accessing' }
MrgMappingMerge >> resultFor: aSide [
	"The merged mapping, with the entries of the side where there is a conflict."

	^ MrgTonelMapping
		  items: (entries collect: [ :entry | entry resultFor: aSide ] thenSelect: [ :entry | entry isNotNil ])
		  tail: (versions collect: [ :mapping | mapping tail ]) chosen
]

{ #category : 'initialization' }
MrgMappingMerge >> setVersions: aTriple [

	| merges |
	versions := aTriple.
	merges := Dictionary new.
	self namesOfVersions versions do: [ :names |
		names do: [ :name | merges at: name ifAbsentPut: [ MrgEntryMerge versions: (self entriesNamed: name) ] ] ].
	entries := (self keptNamesOf: merges) collect: [ :name | merges at: name ] as: Array.
	self checkCategory
]
