"
I merge two texts that come from the same one, line by line. My result has the bytes that `git merge-file` writes for the same three texts.

```smalltalk
| merge |
merge := MrgTextMerge
	base: 'a<l>b<l>c<l>d<l>' expandMacros
	ours: 'A<l>b<l>c<l>d<l>' expandMacros
	theirs: 'a<l>b<l>c<l>D<l>' expandMacros.
{ merge hasConflicts. merge contents lines }
	"">>> #(false #('A' 'b' 'c' 'D'))""
```

The texts can be strings of characters or of bytes, one character for a byte. A line ends with a line feed: see `MrgLineDiff class>>#linesOf:`.

Send me, before asking for the result:

- `markers:` with the style of the conflicts, their labels and the size of the markers. See `MrgConflictMarkers`.
- `favor:` with `#ours`, `#theirs` or `#union`, to have no conflict at all.
"
Class {
	#name : 'MrgTextMerge',
	#superclass : 'Object',
	#instVars : [
		'base',
		'ours',
		'theirs',
		'markers',
		'favor',
		'oursDiff',
		'theirsDiff',
		'regions'
	],
	#category : 'TextMerge-Merge',
	#package : 'TextMerge',
	#tag : 'Merge'
}

{ #category : 'instance creation' }
MrgTextMerge class >> base: baseText ours: oursText theirs: theirsText [

	^ self new setBase: baseText ours: oursText theirs: theirsText
]

{ #category : 'private - regions' }
MrgTextMerge >> addRegion: aRegion to: found [

	(found isNotEmpty and: [ found last touches: aRegion ])
		ifTrue: [ found last absorb: aRegion ]
		ifFalse: [ found add: aRegion ]
]

{ #category : 'accessing' }
MrgTextMerge >> baseTextOf: aRegion [

	^ self textOf: base from: aRegion baseStart to: aRegion baseStop
]

{ #category : 'accessing' }
MrgTextMerge >> conflictCount [

	^ self regions count: #isConflict
]

{ #category : 'accessing' }
MrgTextMerge >> conflicts [

	^ self regions select: #isConflict
]

{ #category : 'private - conflicts' }
MrgTextMerge >> conflictsToReduceDo: aBlock [

	regions select: [ :region | region isConflict and: [ region hasEmptySide not ] ] thenDo: aBlock
]

{ #category : 'accessing' }
MrgTextMerge >> contents [
	"The merged text, with markers around its conflicts."

	^ String streamContents: [ :stream | self writeOn: stream ]
]

{ #category : 'accessing' }
MrgTextMerge >> favor [

	^ favor
]

{ #category : 'accessing' }
MrgTextMerge >> favor: aSymbol [
	"What to do with a conflict: #ours or #theirs takes that side, #union takes both, and nil leaves the conflict."

	(#( ours theirs union nil ) includes: aSymbol) ifFalse: [ Error signal: 'Unknown choice: ' , aSymbol asString ].
	favor := aSymbol.
	regions := nil
]

{ #category : 'testing' }
MrgTextMerge >> hasConflicts [

	^ self regions anySatisfy: #isConflict
]

{ #category : 'private - conflicts' }
MrgTextMerge >> hasLetterOrDigit: aString [
	"Only the letters and digits of ASCII count, as in Git."

	^ aString anySatisfy: [ :character | character asInteger < 128 and: [ character isAlphaNumeric ] ]
]

{ #category : 'private - writing' }
MrgTextMerge >> hasReturn: lines at: anIndex [
	"Answer whether the line, or the first one when there is no line before, ends with a carriage return and a line feed; nil when the text does not tell. A last line without an end is judged by the one before."

	| line |
	lines ifEmpty: [ ^ nil ].
	line := lines at: (anIndex max: 1).
	line last = Character lf ifTrue: [ ^ line endsWith: String crlf ].
	anIndex > 1 ifFalse: [ ^ nil ].
	^ (lines at: anIndex - 1) endsWith: String crlf
]

{ #category : 'private - conflicts' }
MrgTextMerge >> isConflict: aRegion near: nextRegion [

	^ aRegion isConflict and: [
			  nextRegion isConflict and: [
					  nextRegion oursStart - aRegion oursStop <= 3 or: [
						  (aRegion oursStop to: nextRegion oursStart - 1) noneSatisfy: [ :index | self hasLetterOrDigit: (ours at: index) ] ] ] ]
]

{ #category : 'private - regions' }
MrgTextMerge >> isSameChange: our and: their [

	^ our oldStart = their oldStart and: [
			  our oldSize = their oldSize and: [
					  our newSize = their newSize and: [
						  (0 to: our newSize - 1) allSatisfy: [ :offset | (ours at: our newStart + offset) = (theirs at: their newStart + offset) ] ] ] ]
]

{ #category : 'private - conflicts' }
MrgTextMerge >> joinNearConflicts [
	"Two conflicts with three lines or fewer between them are easier to read as one, and so are two with only punctuation between them."

	| joined |
	joined := OrderedCollection new.
	regions do: [ :region |
			(joined isNotEmpty and: [ self isConflict: joined last near: region ])
				ifTrue: [ joined last extendTo: region ]
				ifFalse: [ joined add: region ] ].
	regions := joined
]

{ #category : 'private - writing' }
MrgTextMerge >> lineEndFor: aRegion [
	"The line end of the markers: a carriage return and a line feed when the lines before the region end so on both sides, and so does the first line of the base. A side that cannot tell does not count, but the base must."

	| answers |
	answers := {
		           (self hasReturn: ours at: aRegion oursStart - 1).
		           (self hasReturn: theirs at: aRegion theirsStart - 1).
		           (self hasReturn: base at: 1) }.
	^ (answers last isNil or: [ answers includes: false ])
		  ifTrue: [ String lf ]
		  ifFalse: [ String crlf ]
]

{ #category : 'accessing' }
MrgTextMerge >> markers [

	^ markers
]

{ #category : 'accessing' }
MrgTextMerge >> markers: aConflictMarkers [

	markers := aConflictMarkers.
	regions := nil
]

{ #category : 'accessing' }
MrgTextMerge >> oursTextOf: aRegion [

	^ self textOf: ours from: aRegion oursStart to: aRegion oursStop
]

{ #category : 'private - conflicts' }
MrgTextMerge >> reduceConflicts [
	"Make the conflicts small, as far as the style allows it. With the style diff3 a conflict shows the lines of the base it comes from, so it is left whole."

	markers style = #zdiff3 ifTrue: [ ^ self conflictsToReduceDo: [ :region | self trim: region ] ].
	markers style = #merge ifFalse: [ ^ self ].
	regions := regions flatCollect: [ :region |
			           (region isConflict and: [ region hasEmptySide not ])
				           ifTrue: [ self split: region ]
				           ifFalse: [ { region } ] ].
	self joinNearConflicts
]

{ #category : 'private - regions' }
MrgTextMerge >> regionOf: our and: their [
	"The region covers all the lines of the base that one of the changes covers."

	| start stop |
	start := our oldStart min: their oldStart.
	stop := our oldStop max: their oldStop.
	^ MrgTextRegion
		  kind: #conflict
		  base: {
				  start.
				  stop }
		  ours: {
				  (our newStart - our oldStart + start).
				  (our newStop - our oldStop + stop) }
		  theirs: {
				  (their newStart - their oldStart + start).
				  (their newStop - their oldStop + stop) }
]

{ #category : 'private - regions' }
MrgTextMerge >> regionOfOurs: aChange shifted: anInteger [

	^ MrgTextRegion
		  kind: #ours
		  base: {
				  aChange oldStart.
				  aChange oldStop }
		  ours: {
				  aChange newStart.
				  aChange newStop }
		  theirs: {
				  (aChange oldStart + anInteger).
				  (aChange oldStop + anInteger) }
]

{ #category : 'private - regions' }
MrgTextMerge >> regionOfTheirs: aChange shifted: anInteger [

	^ MrgTextRegion
		  kind: #theirs
		  base: {
				  aChange oldStart.
				  aChange oldStop }
		  ours: {
				  (aChange oldStart + anInteger).
				  (aChange oldStop + anInteger) }
		  theirs: {
				  aChange newStart.
				  aChange newStop }
]

{ #category : 'accessing' }
MrgTextMerge >> regions [
	"The places where a side changed something, from the first to the last."

	^ regions ifNil: [
			  regions := self regionsOfBothSides.
			  self reduceConflicts.
			  favor ifNotNil: [ regions select: #isConflict thenDo: [ :region | region kind: favor ] ].
			  regions ]
]

{ #category : 'private - regions' }
MrgTextMerge >> regionsOfBothSides [
	"Walk through the changes of both sides together. Two changes that overlap or touch are a conflict, unless they are the same."

	| found oursChanges theirsChanges |
	found := OrderedCollection new.
	oursChanges := (oursDiff := MrgLineDiff from: base to: ours) changes readStream.
	theirsChanges := (theirsDiff := MrgLineDiff from: base to: theirs) changes readStream.
	[ oursChanges atEnd and: [ theirsChanges atEnd ] ] whileFalse: [
			| our their |
			our := oursChanges peek.
			their := theirsChanges peek.
			(their isNil or: [ our isNotNil and: [ our oldStop < their oldStart ] ])
				ifTrue: [ self addRegion: (self regionOfOurs: oursChanges next shifted: (self shiftBefore: theirsChanges)) to: found ]
				ifFalse: [
						(our isNil or: [ their oldStop < our oldStart ])
							ifTrue: [ self addRegion: (self regionOfTheirs: theirsChanges next shifted: (self shiftBefore: oursChanges)) to: found ]
							ifFalse: [
									(self isSameChange: our and: their) ifFalse: [ self addRegion: (self regionOf: our and: their) to: found ].
									our oldStop >= their oldStop ifTrue: [ theirsChanges next ].
									their oldStop >= our oldStop ifTrue: [ oursChanges next ] ] ] ].
	^ found
]

{ #category : 'initialization' }
MrgTextMerge >> setBase: baseText ours: oursText theirs: theirsText [

	base := MrgLineDiff linesOf: baseText.
	ours := MrgLineDiff linesOf: oursText.
	theirs := MrgLineDiff linesOf: theirsText.
	markers := MrgConflictMarkers new
]

{ #category : 'private - regions' }
MrgTextMerge >> shiftBefore: aChangeStream [
	"How many lines a side has more than the base, before its next change."

	aChangeStream peek ifNotNil: [ :change | ^ change newStart - change oldStart ].
	^ aChangeStream originalContents ifEmpty: [ 0 ] ifNotEmpty: [ :all | all last newStop - all last oldStop ]
]

{ #category : 'private - conflicts' }
MrgTextMerge >> split: aRegion [
	"Answer a conflict for each place where our side and their side of the region differ."

	| changes |
	changes := (MrgLineDiff
		            from: (ours copyFrom: aRegion oursStart to: aRegion oursStop - 1)
		            to: (theirs copyFrom: aRegion theirsStart to: aRegion theirsStop - 1)) changes.
	changes ifEmpty: [ ^ { (aRegion kind: #same) } ].
	^ changes collect: [ :change |
			  MrgTextRegion
				  kind: #conflict
				  base: {
						  aRegion baseStart.
						  aRegion baseStop }
				  ours: {
						  (aRegion oursStart + change oldStart - 1).
						  (aRegion oursStart + change oldStop - 1) }
				  theirs: {
						  (aRegion theirsStart + change newStart - 1).
						  (aRegion theirsStart + change newStop - 1) } ]
]

{ #category : 'private - writing' }
MrgTextMerge >> textOf: lines from: start to: stop [

	^ String streamContents: [ :stream |
			  self
				  writeLinesOf: lines
				  from: start
				  to: stop
				  on: stream ]
]

{ #category : 'accessing' }
MrgTextMerge >> theirsTextOf: aRegion [

	^ self textOf: theirs from: aRegion theirsStart to: aRegion theirsStop
]

{ #category : 'private - conflicts' }
MrgTextMerge >> trim: aRegion [
	"Leave out the lines both sides start with and the lines both sides end with."

	[ aRegion hasEmptySide not and: [ (ours at: aRegion oursStart) = (theirs at: aRegion theirsStart) ] ] whileTrue: [
		aRegion trimHead ].
	[ aRegion hasEmptySide not and: [ (ours at: aRegion oursStop - 1) = (theirs at: aRegion theirsStop - 1) ] ] whileTrue: [
		aRegion trimTail ]
]

{ #category : 'private - writing' }
MrgTextMerge >> writeLinesOf: lines from: start to: stop on: aStream [
	"The stop is the line after the last one written."

	start to: stop - 1 do: [ :index | aStream nextPutAll: (lines at: index) ]
]

{ #category : 'writing' }
MrgTextMerge >> writeOn: aStream [

	| position |
	position := 1.
	self regions do: [ :region |
			region kind = #same ifFalse: [
					self
						writeLinesOf: ours
						from: position
						to: region oursStart
						on: aStream.
					self writeRegion: region on: aStream.
					position := region oursStop ] ].
	self
		writeLinesOf: ours
		from: position
		to: ours size + 1
		on: aStream
]

{ #category : 'private - writing' }
MrgTextMerge >> writeRegion: aRegion on: aStream [

	aRegion isConflict ifTrue: [
			^ markers
				  writeOurs: (self oursTextOf: aRegion)
				  base: (self baseTextOf: aRegion)
				  theirs: (self theirsTextOf: aRegion)
				  lineEnd: (self lineEndFor: aRegion)
				  on: aStream ].
	aRegion kind = #union ifTrue: [ markers writeSide: (self oursTextOf: aRegion) lineEnd: (self lineEndFor: aRegion) on: aStream ].
	aRegion kind = #ours ifTrue: [ aStream nextPutAll: (self oursTextOf: aRegion) ].
	(#( theirs union ) includes: aRegion kind) ifTrue: [ aStream nextPutAll: (self theirsTextOf: aRegion) ]
]
