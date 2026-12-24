"
I merge three versions of a file in the Tonel format: a class, a trait, extensions or a package. I compare the methods by their selectors, so two methods that were added at the same place are no conflict.

```smalltalk
| texts merge |
texts := #( '' 'bar' 'zork' ) collect: [ :each |
	         'Class { #name : #Foo }<l><l>Foo %>%> a<1s> [<l>]<l>' expandMacrosWith: each ].
merge := MrgTonelMerge base: 'Class { #name : #Foo }<l>' expandMacros ours: texts second theirs: texts third.
{ merge hasConflicts. merge file methods collect: [ :method | method selector ] }
	"">>> #(false #(#abar #azork))""
```

Ask me for:

- `contents`: the merged file, with markers around its conflicts. Set them with `markers:`.
- `conflicts`: what is left to choose, each a `MrgPieceMerge`.
- `pieces`: everything, also what was merged, with what happened to it.
- `file`: the merged `MrgTonelFile`, when no conflict is left.

I signal a `MrgTonelError` when a version is not a Tonel file that I know, or when both sides gave the class a new name. `MrgTextMerge` can merge such texts.
"
Class {
	#name : 'MrgTonelMerge',
	#superclass : 'Object',
	#instVars : [
		'files',
		'name',
		'pieces',
		'markers'
	],
	#category : 'TonelMerge-Merging',
	#package : 'TonelMerge',
	#tag : 'Merging'
}

{ #category : 'instance creation' }
MrgTonelMerge class >> base: baseText ours: oursText theirs: theirsText [
	"The base is empty or nil when both sides added the file."

	| texts |
	texts := MrgTriple
		         base: (baseText ifNotNil: [ :text | text ifNotEmpty: [ text ] ifEmpty: [ nil ] ])
		         ours: oursText
		         theirs: theirsText.
	^ self files: ((self withSameLineEnds: texts) collect: [ :text | MrgTonelFile readFrom: text ])
]

{ #category : 'instance creation' }
MrgTonelMerge class >> files: aTriple [
	"The base can be nil."

	^ self new setFiles: aTriple
]

{ #category : 'private' }
MrgTonelMerge class >> lineEndOf: aString [
	"The end of the lines when they all have the same, or nil."

	| returns feeds pairs |
	returns := aString occurrencesOf: Character cr.
	feeds := aString occurrencesOf: Character lf.
	returns = 0 ifTrue: [ ^ feeds > 0 ifTrue: [ String lf ] ].
	feeds = 0 ifTrue: [ ^ String cr ].
	pairs := (aString allRangesOfSubstring: String crlf) size.
	^ (pairs = returns and: [ pairs = feeds ]) ifTrue: [ String crlf ]
]

{ #category : 'private' }
MrgTonelMerge class >> withSameLineEnds: texts [
	"When one side wrote the file with other line ends, write the three versions as it did, so that this is no change of every method."

	| ends |
	ends := texts collect: [ :text | self lineEndOf: text ].
	texts versions with: ends versions do: [ :text :end | (text isNotNil and: [ end isNil ]) ifTrue: [ ^ texts ] ].
	(ends versions copyWithout: nil) asSet size = 1 ifTrue: [ ^ texts ].
	^ texts collect: [ :text | text withLineEndings: ends chosen ]
]

{ #category : 'private' }
MrgTonelMerge >> checkContents [
	"What I write without a conflict must be a file that I can read."

	self hasConflicts ifFalse: [ self file ]
]

{ #category : 'checking' }
MrgTonelMerge >> checkRemovedNames: names by: aSide [

	self methods do: [ :method | method checkRemovedNames: names by: aSide ]
]

{ #category : 'private' }
MrgTonelMerge >> checkRemovedVariables [

	#( ours theirs ) do: [ :side |
		(self definition removedVariablesOf: side) ifNotEmpty: [ :names | self checkRemovedNames: names by: side ] ]
]

{ #category : 'choosing' }
MrgTonelMerge >> chooseAll: aSide [

	self conflicts do: [ :piece | piece choose: aSide ]
]

{ #category : 'accessing' }
MrgTonelMerge >> conflictCount [
	"How many times the markers are written. It can be more than the pieces in conflict: a comment can have several."

	^ pieces sumNumbers: [ :piece | piece conflictCountWith: markers ]
]

{ #category : 'accessing' }
MrgTonelMerge >> conflicts [

	^ pieces select: [ :piece | piece isConflict ]
]

{ #category : 'accessing' }
MrgTonelMerge >> contents [

	^ String streamContents: [ :stream | self writeOn: stream ]
]

{ #category : 'accessing' }
MrgTonelMerge >> definition [

	^ pieces detect: [ :piece | piece isDefinition ]
]

{ #category : 'accessing' }
MrgTonelMerge >> file [
	"The merged file. There is none while a conflict is left."

	self hasConflicts ifTrue: [ Error signal: 'There are conflicts left' ].
	^ MrgTonelFile readFrom: self contents
]

{ #category : 'accessing' }
MrgTonelMerge >> files [
	"The three versions."

	^ files
]

{ #category : 'private' }
MrgTonelMerge >> followRenamesIn: merges tables: tables [
	"A method that one side renamed and the other changed is no longer a conflict: the change goes under the new selector. When the other side has the method no more, the new one becomes a conflict."

	| old |
	old := merges values select: [ :merge | merge versions base isNotNil and: [ #( conflict same ) includes: merge outcome ] ].
	#( ours theirs ) do: [ :side |
			| finder |
			old select: [ :merge | (merge versions side: side) isNil ] thenDo: [ :merge |
					finder := finder ifNil: [ MrgRenameFinder fromMethods: tables base values to: (tables side: side) values ].
					(finder newMethodFor: merge versions base) ifNotNil: [ :method |
							merge isConflict
								ifTrue: [ self rename: merge to: method in: merges ]
								ifFalse: [
										self
											renameRemoved: merge
											to: method
											by: side
											in: merges ] ] ] ]
]

{ #category : 'testing' }
MrgTonelMerge >> hasConflicts [

	^ pieces anySatisfy: [ :piece | piece isConflict ]
]

{ #category : 'initialization' }
MrgTonelMerge >> initialize [

	super initialize.
	markers := MrgConflictMarkers new
]

{ #category : 'private' }
MrgTonelMerge >> isLineEnd: aCharacter [

	^ aCharacter = Character lf or: [ aCharacter = Character cr ]
]

{ #category : 'private' }
MrgTonelMerge >> lineEnd [
	"The end of the first line of our file."

	| text feed |
	text := files ours contents.
	feed := text indexOf: Character lf.
	feed = 0 ifTrue: [
			^ (text includes: Character cr)
				  ifTrue: [ String cr ]
				  ifFalse: [ String lf ] ].
	^ (feed > 1 and: [ (text at: feed - 1) = Character cr ])
		  ifTrue: [ String crlf ]
		  ifFalse: [ String lf ]
]

{ #category : 'accessing' }
MrgTonelMerge >> markers [

	^ markers
]

{ #category : 'accessing' }
MrgTonelMerge >> markers: aConflictMarkers [

	markers := aConflictMarkers
]

{ #category : 'private' }
MrgTonelMerge >> mergeNames [
	"When one side renamed the class, the methods of the other are methods of the renamed class."

	| names |
	names := files collect: [ :each | each name ].
	names outcome = #conflict ifTrue: [
		MrgTonelError signal: 'both sides gave the class a new name: ' , names ours , ' and ' , names theirs ].
	name := names chosen
]

{ #category : 'private' }
MrgTonelMerge >> mergePieces [

	| definition comment |
	pieces := OrderedCollection new.
	comment := files collect: [ :file | file comment ].
	(comment versions allSatisfy: #isNil) ifFalse: [ pieces add: (MrgCommentMerge versions: comment) ].
	definition := MrgDefinitionMerge versions: (files collect: [ :file | file definition ]).
	pieces add: definition.
	pieces addAll: self mergedMethods
]

{ #category : 'private' }
MrgTonelMerge >> mergedMethods [
	"The methods in the order of the file, then the ones that are removed."

	| tables merges kept order removed |
	tables := files collect: [ :file | self tableOf: file ].
	merges := self mergesOfMethods: tables.
	tables isComplete ifTrue: [ self followRenamesIn: merges tables: tables ].
	kept := (merges keys select: [ :key | (merges at: key) in: [ :merge | merge isConflict or: [ merge result isNotNil ] ] ]) asSet.
	order := (self orderOfMethods: tables) orderOf: kept.
	removed := merges keys reject: [ :key | kept includes: key ].
	^ order asArray , removed asArray collect: [ :key | merges at: key ]
]

{ #category : 'private' }
MrgTonelMerge >> mergesOfMethods: tables [
	"A merge for each method that a version has."

	| merges |
	merges := OrderedDictionary new.
	tables versions select: [ :table | table isNotNil ] thenDo: [ :table |
			table keysDo: [ :key |
				merges at: key ifAbsentPut: [ MrgMethodMerge versions: (tables collect: [ :each | each at: key ifAbsent: [ nil ] ]) ] ] ].
	^ merges
]

{ #category : 'merging' }
MrgTonelMerge >> methodAt: aKey [
	"The merge of the method that has this side and selector, or nil."

	^ pieces detect: [ :piece | piece isMethod and: [ piece key = aKey ] ] ifNone: [ nil ]
]

{ #category : 'accessing' }
MrgTonelMerge >> methods [

	^ pieces select: [ :piece | piece isMethod ]
]

{ #category : 'accessing' }
MrgTonelMerge >> name [

	^ name
]

{ #category : 'private' }
MrgTonelMerge >> needsLineEndBetween: aText and: nextText [
	"The last piece of a file can have no line end. When another one comes after it now, it needs one. Two pieces that are on one line in a version stay so."

	((self isLineEnd: aText last) or: [ self isLineEnd: nextText first ]) ifTrue: [ ^ false ].
	^ files versions noneSatisfy: [ :file | file isNotNil and: [ file contents includesSubstring: aText , nextText ] ]
]

{ #category : 'private' }
MrgTonelMerge >> orderOfMethods: tables [
	"Tonel writes the class side first, and the methods of a side in the order of their selectors."

	| keys |
	keys := MrgTriple
		        base: (tables base ifNil: [ #(  ) ] ifNotNil: [ :table | table keys ])
		        ours: tables ours keys
		        theirs: tables theirs keys.
	^ MrgKeyOrder versions: keys isBefore: [ :one :other |
			  one first = other first
				  ifTrue: [ one second < other second ]
				  ifFalse: [ one first ] ]
]

{ #category : 'accessing' }
MrgTonelMerge >> pieces [

	^ pieces
]

{ #category : 'printing' }
MrgTonelMerge >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: name;
		space;
		print: self conflicts size;
		nextPutAll: ' conflicts)'
]

{ #category : 'private' }
MrgTonelMerge >> rename: aMerge to: aMethod in: merges [
	"Nothing is done when the other side has a method with the new selector, or changed the declaration too. The two sides can still have put the method in two protocols: then the conflict goes to the new selector."

	| changed versions renamed |
	changed := aMerge versions ours ifNil: [ aMerge versions theirs ].
	changed declaration = aMerge versions base declaration ifFalse: [ ^ self ].
	(merges at: aMethod key) versions hasBothSides ifTrue: [ ^ self ].
	versions := aMerge versions collect: [ :method | method withDeclarationOf: aMethod ].
	versions := MrgTriple base: versions base ours: (versions ours ifNil: [ aMethod ]) theirs: (versions theirs ifNil: [ aMethod ]).
	renamed := MrgMethodMerge versions: versions.
	renamed isConflict ifFalse: [ renamed becomeMerged: 'one side changed ' , aMerge label , ', the other gave it this name' ].
	merges at: aMethod key put: renamed.
	aMerge
		mergedInto: nil;
		becomeMerged: 'its change is in ' , aMethod label , ', the new name of the method'
]

{ #category : 'private' }
MrgTonelMerge >> renameRemoved: aMerge to: aMethod by: aSide in: merges [
	"The other side has neither the old selector nor the new one: it removed the method, or gave it a third name."

	| base renamed |
	(merges at: aMethod key) versions hasBothSides ifTrue: [ ^ self ].
	base := aMerge versions base withDeclarationOf: aMethod.
	renamed := MrgMethodMerge versions: (aSide = #ours
			            ifTrue: [ MrgTriple base: base ours: aMethod theirs: nil ]
			            ifFalse: [ MrgTriple base: base ours: nil theirs: aMethod ]).
	renamed becomeConflict: ((aSide = #ours
			  ifTrue: [ 'renamed by us from <1s>, removed or renamed by them' ]
			  ifFalse: [ 'renamed by them from <1s>, removed or renamed by us' ]) expandMacrosWith: aMerge label).
	merges at: aMethod key put: renamed
]

{ #category : 'merging' }
MrgTonelMerge >> replace: aPiece with: anotherPiece [
	"Somebody who sees the other files has a better merge of the piece."

	pieces at: (pieces identityIndexOf: aPiece) put: anotherPiece
]

{ #category : 'initialization' }
MrgTonelMerge >> setFiles: aTriple [

	files := aTriple.
	self mergeNames.
	self mergePieces.
	self checkRemovedVariables.
	self checkContents
]

{ #category : 'private' }
MrgTonelMerge >> tableOf: aFile [
	"The methods by their keys, in the order of the file."

	| table |
	table := OrderedDictionary new.
	aFile methods do: [ :method | table at: method key put: (method withClassName: name) ].
	^ table
]

{ #category : 'writing' }
MrgTonelMerge >> writeOn: aStream [

	| lineEnd previous |
	lineEnd := self lineEnd.
	previous := lineEnd.
	pieces do: [ :piece |
			| text |
			text := piece contentsWith: markers lineEnd: lineEnd.
			text ifNotEmpty: [
					(self needsLineEndBetween: previous and: text) ifTrue: [ aStream nextPutAll: lineEnd ].
					aStream nextPutAll: text.
					previous := text ] ].
	aStream nextPutAll: (files collect: [ :file | file tail ]) chosen
]
