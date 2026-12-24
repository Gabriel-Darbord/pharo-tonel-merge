"
I merge three versions of the definition of a class, entry by entry: see `MrgMappingMerge`.

A conflict is around the entries that are in conflict. It is around the whole definition when one side changed its kind, for example from a class to a trait, and the other changed something else; when both sides added the file; and when the entries are not each on lines of their own.

```smalltalk
| texts merge |
texts := #( 'a' 'a'', ''b' 'a'', ''c' ) collect: [ :each | 'Class { #name : #Foo, #instVars : [ ''<1s>'' ] }' expandMacrosWith: each ].
merge := MrgTonelMerge base: texts first ours: texts second theirs: texts third.
merge contents
	"">>> 'Class { #name : #Foo, #instVars : [ ''a'', ''b'', ''c'' ] }'""
```
"
Class {
	#name : 'MrgDefinitionMerge',
	#superclass : 'MrgPieceMerge',
	#instVars : [
		'entries'
	],
	#category : 'TonelMerge-Merging',
	#package : 'TonelMerge',
	#tag : 'Merging'
}

{ #category : 'accessing' }
MrgDefinitionMerge >> conflictCountWith: markers [

	self isConflict ifFalse: [ ^ 0 ].
	self isWholeConflict ifTrue: [ ^ 1 ].
	^ self runs count: [ :run | run first isConflict ]
]

{ #category : 'accessing' }
MrgDefinitionMerge >> entries [
	"The merge of the entries, or nil when they were not merged one by one."

	^ entries
]

{ #category : 'testing' }
MrgDefinitionMerge >> isDefinition [

	^ true
]

{ #category : 'testing' }
MrgDefinitionMerge >> isWholeConflict [
	"Answer whether the markers go around the whole definition. They can go around entries when each starts a line, and when each side has one to end the list with."

	| last |
	entries ifNil: [ ^ true ].
	(versions versions allSatisfy: [ :definition | definition mapping hasLines ]) ifFalse: [ ^ true ].
	last := self runs last.
	^ last first isConflict and: [
		  #( ours theirs ) anySatisfy: [ :side | last allSatisfy: [ :entry | (entry resultFor: side) isNil ] ] ]
]

{ #category : 'accessing' }
MrgDefinitionMerge >> label [

	^ 'class definition'
]

{ #category : 'private' }
MrgDefinitionMerge >> linesOf: run on: aSide lineEnd: lineEnd isLast: aBoolean [
	"The entries of the side, one after the other. The last of the definition has no comma."

	| present |
	present := run collect: [ :entry | entry resultFor: aSide ] thenSelect: [ :entry | entry isNotNil ].
	^ String streamContents: [ :stream |
			  present do: [ :entry |
					  stream
						  nextPutAll: (self withoutLineEnd: entry lead);
						  nextPutAll: entry ownText.
					  (aBoolean and: [ entry == present last ]) ifFalse: [ stream nextPut: $, ].
					  stream nextPutAll: lineEnd ] ]
]

{ #category : 'initialization' }
MrgDefinitionMerge >> mergeForm [
	"Two versions of Tonel write the entries in two ways."

	super mergeForm.
	(entries isNil and: [ self bothWrote and: [ versions ours kind = versions theirs kind ] ]) ifFalse: [ ^ self ].
	entries := MrgMappingMerge versions: (versions collect: [ :definition | definition mapping ]).
	entries isConflict ifFalse: [ result := result withMapping: (entries resultFor: #ours) ]
]

{ #category : 'initialization' }
MrgDefinitionMerge >> mergeInside [

	versions isComplete ifFalse: [ ^ self ].
	versions ours kind = versions theirs kind ifFalse: [ ^ self ].
	entries := MrgMappingMerge versions: (versions collect: [ :definition | definition mapping ]).
	entries isConflict ifFalse: [ ^ self mergedInto: (versions ours withMapping: (entries resultFor: #ours)) ].
	reason := String streamContents: [ :stream |
			          stream nextPutAll: 'changed on both sides: '.
			          entries conflicts do: [ :entry | stream nextPutAll: entry name ] separatedBy: [ stream nextPutAll: ', ' ] ]
]

{ #category : 'accessing' }
MrgDefinitionMerge >> pieceOf: aSide [
	"The entries that are in no conflict are merged, whatever the side."

	(entries isNil or: [ aSide = #base ]) ifTrue: [ ^ super pieceOf: aSide ].
	^ (versions side: aSide) withMapping: (entries resultFor: aSide)
]

{ #category : 'private' }
MrgDefinitionMerge >> readPiece: aString [

	^ (MrgTonelReader on: aString) readOnlyDefinition
]

{ #category : 'accessing' }
MrgDefinitionMerge >> removedVariablesOf: aSide [
	"The names of the variables that this side removed and that are not in my result."

	| left |
	(result isNil or: [ versions isComplete not ]) ifTrue: [ ^ #(  ) ].
	left := result variableNames.
	^ versions base variableNames reject: [ :name |
		  (left includes: name) or: [ (versions side: aSide) variableNames includes: name ] ]
]

{ #category : 'private' }
MrgDefinitionMerge >> runs [
	"The entries in groups: some in conflict, then some that are not, and so on."

	| runs |
	runs := OrderedCollection new.
	entries entries do: [ :entry |
			(runs isEmpty or: [ runs last last isConflict ~= entry isConflict ])
				ifTrue: [ runs add: (OrderedCollection with: entry) ]
				ifFalse: [ runs last add: entry ] ].
	^ runs
]

{ #category : 'private' }
MrgDefinitionMerge >> withoutLineEnd: blanks [

	| start |
	start := blanks findFirst: [ :character | character = Character lf ].
	start = 0 ifTrue: [ start := blanks findFirst: [ :character | character = Character cr ] ].
	^ blanks allButFirst: start
]

{ #category : 'writing' }
MrgDefinitionMerge >> writeConflictWith: markers lineEnd: lineEnd on: aStream [

	| runs |
	self isWholeConflict ifTrue: [ ^ super writeConflictWith: markers lineEnd: lineEnd on: aStream ].
	versions ours writeHeadOn: aStream.
	aStream
		nextPut: ${;
		nextPutAll: lineEnd.
	runs := self runs.
	runs do: [ :run |
			| texts |
			texts := #( ours base theirs ) collect: [ :side |
					         self
						         linesOf: run
						         on: side
						         lineEnd: lineEnd
						         isLast: run == runs last ].
			run first isConflict
				ifFalse: [ aStream nextPutAll: texts first ]
				ifTrue: [
						markers
							writeOurs: texts first
							base: texts second
							theirs: texts third
							lineEnd: lineEnd
							on: aStream ] ].
	aStream
		nextPutAll: (self withoutLineEnd: versions ours mapping tail);
		nextPut: $};
		nextPutAll: versions ours trail
]
