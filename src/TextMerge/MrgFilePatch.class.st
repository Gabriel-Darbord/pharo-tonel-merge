"
I am the part of a patch about one file. My old path is nil for a file the patch creates, and my new path is nil for one it deletes.

```smalltalk
| patch |
patch := MrgFilePatch path: 'greeting.txt' from: 'hello<l>' expandMacros to: 'hello<l>world<l>' expandMacros.
{ patch contents lines. (patch applyTo: 'hello<l>' expandMacros) lines }
	"">>> #(#('diff --git a/greeting.txt b/greeting.txt' '--- a/greeting.txt' '+++ b/greeting.txt' '@@ -1 +1,2 @@' ' hello' '+world') #('hello' 'world'))""
```

I place a hunk as `git apply` does: at the line the patch names, else at the nearest place where all its lines fit. A hunk made at the start or at the end of a file fits only there. When there is no place, I signal an `MrgPatchError`.

I am stricter than Git in one case: a last line without a line feed does not fit a line that has one.
"
Class {
	#name : 'MrgFilePatch',
	#superclass : 'Object',
	#instVars : [
		'oldPath',
		'newPath',
		'headerLines',
		'hunks'
	],
	#category : 'TextMerge-Patch',
	#package : 'TextMerge',
	#tag : 'Patch'
}

{ #category : 'instance creation' }
MrgFilePatch class >> escapes [

	^ {
		  ((Character value: 7) -> $a).
		  (Character backspace -> $b).
		  (Character tab -> $t).
		  (Character lf -> $n).
		  ((Character value: 11) -> $v).
		  ((Character value: 12) -> $f).
		  (Character cr -> $r).
		  ($" -> $").
		  ($\ -> $\) }
]

{ #category : 'instance creation' }
MrgFilePatch class >> isPlain: aCharacter [

	^ (aCharacter asInteger between: 32 and: 126) and: [ aCharacter ~= $" and: [ aCharacter ~= $\ ] ]
]

{ #category : 'instance creation' }
MrgFilePatch class >> oldPath: oldPath newPath: newPath headerLines: lines hunks: hunks [

	^ self new
		  setOldPath: oldPath
		  newPath: newPath
		  headerLines: lines
		  hunks: hunks
]

{ #category : 'instance creation' }
MrgFilePatch class >> path: aString from: oldText to: newText [
	"A text is nil when the file is not there."

	^ self new setPath: aString from: oldText to: newText
]

{ #category : 'instance creation' }
MrgFilePatch class >> quotePath: aString [
	"Git writes a path between quotes, with escapes, when it holds a byte that is not a plain visible character."

	(aString allSatisfy: [ :character | self isPlain: character ]) ifTrue: [ ^ aString ].
	^ String streamContents: [ :stream |
			  stream nextPut: $".
			  aString do: [ :character |
					  (self isPlain: character)
						  ifTrue: [ stream nextPut: character ]
						  ifFalse: [ self writeEscapeOf: character on: stream ] ].
			  stream nextPut: $" ]
]

{ #category : 'instance creation' }
MrgFilePatch class >> writeEscapeOf: aCharacter on: aStream [

	aStream nextPut: $\.
	self escapes
		detect: [ :escape | escape key = aCharacter ]
		ifFound: [ :escape | aStream nextPut: escape value ]
		ifNone: [ aStream nextPutAll: (aCharacter asInteger printStringBase: 8 length: 3 padded: true) ]
]

{ #category : 'applying' }
MrgFilePatch >> applyTo: aString [
	"Answer what the patch makes of the text of the old file."

	| result patched |
	result := (MrgLineDiff linesOf: aString) asOrderedCollection.
	patched := result collect: [ :line | false ].
	hunks do: [ :hunk |
			| old start |
			old := hunk oldLines.
			start := self placeOf: hunk in: result patched: patched.
			old size timesRepeat: [
					result removeAt: start.
					patched removeAt: start ].
			hunk newLines reverseDo: [ :line |
					result add: line beforeIndex: start.
					patched add: true beforeIndex: start ] ].
	^ String streamContents: [ :stream | result do: [ :line | stream nextPutAll: line ] ]
]

{ #category : 'accessing' }
MrgFilePatch >> contents [

	^ String streamContents: [ :stream | self writeOn: stream ]
]

{ #category : 'accessing' }
MrgFilePatch >> contextSize [
	"The number of unchanged lines around a change."

	^ 3
]

{ #category : 'accessing' }
MrgFilePatch >> headerLines [
	"The lines before the first hunk, as they are written in the patch."

	^ headerLines
]

{ #category : 'private' }
MrgFilePatch >> headerLinesFor: aPath [

	| old new |
	old := self class quotePath: 'a/' , aPath.
	new := self class quotePath: 'b/' , aPath.
	^ OrderedCollection streamContents: [ :stream |
			  stream nextPut: ('diff --git {1} {2}' format: {
						   old.
						   new }) , String lf.
			  oldPath ifNil: [ stream nextPut: 'new file mode 100644' , String lf ].
			  newPath ifNil: [ stream nextPut: 'deleted file mode 100644' , String lf ].
			  hunks ifNotEmpty: [
					  stream
						  nextPut: '--- ' , (self headerPath: old present: oldPath isNotNil);
						  nextPut: '+++ ' , (self headerPath: new present: newPath isNotNil) ] ]
]

{ #category : 'private' }
MrgFilePatch >> headerPath: aString present: aBoolean [
	"A tab says where a path with spaces ends."

	aBoolean ifFalse: [ ^ '/dev/null' , String lf ].
	^ (aString includes: Character space)
		  ifTrue: [ aString , String tab , String lf ]
		  ifFalse: [ aString , String lf ]
]

{ #category : 'private' }
MrgFilePatch >> hunkOf: changes in: aDiff [

	| start stop newStart hunk position |
	start := changes first oldStart - self contextSize max: 1.
	stop := changes last oldStop + self contextSize min: aDiff oldLines size + 1.
	newStart := changes first newStart - changes first oldStart + start.
	hunk := MrgPatchHunk
		        oldStart: (stop = start
				         ifTrue: [ start - 1 ]
				         ifFalse: [ start ])
		        newStart: (changes last newStop - changes last oldStop + stop = newStart
				         ifTrue: [ newStart - 1 ]
				         ifFalse: [ newStart ]).
	position := start.
	changes do: [ :change |
			position to: change oldStart - 1 do: [ :index | hunk addKind: Character space line: (aDiff oldLines at: index) ].
			change oldStart to: change oldStop - 1 do: [ :index | hunk addKind: $- line: (aDiff oldLines at: index) ].
			change newStart to: change newStop - 1 do: [ :index | hunk addKind: $+ line: (aDiff newLines at: index) ].
			position := change oldStop ].
	position to: stop - 1 do: [ :index | hunk addKind: Character space line: (aDiff oldLines at: index) ].
	^ hunk
]

{ #category : 'accessing' }
MrgFilePatch >> hunks [

	^ hunks
]

{ #category : 'private' }
MrgFilePatch >> hunksFrom: oldText to: newText [

	| diff groups |
	diff := MrgLineDiff fromText: oldText toText: newText.
	groups := OrderedCollection new.
	diff changes do: [ :change |
			(groups isNotEmpty and: [ change oldStart - groups last last oldStop <= (self contextSize * 2) ])
				ifTrue: [ groups last add: change ]
				ifFalse: [ groups add: (OrderedCollection with: change) ] ].
	^ groups collect: [ :group | self hunkOf: group in: diff ]
]

{ #category : 'testing' }
MrgFilePatch >> isCopy [
	"Answer whether the old file stays where it is, next to the new one."

	^ headerLines anySatisfy: [ :line | line beginsWith: 'copy from ' ]
]

{ #category : 'testing' }
MrgFilePatch >> isEmpty [
	"Answer whether applying me changes nothing."

	^ hunks isEmpty and: [ oldPath = newPath ]
]

{ #category : 'private - applying' }
MrgFilePatch >> nearestPlaceOf: aHunk in: lines suchThat: aBlock [
	"Look at the line the patch names, then one line below, one above, two below, and so on."

	| named |
	named := (aHunk newStart max: 1) min: lines size + 1.
	(aBlock value: named) ifTrue: [ ^ named ].
	1 to: lines size + 1 do: [ :distance |
			(aBlock value: named + distance) ifTrue: [ ^ named + distance ].
			(aBlock value: named - distance) ifTrue: [ ^ named - distance ] ].
	MrgPatchError signal: ('A hunk does not fit: {1}, line {2}' format: {
				 (newPath ifNil: [ oldPath ]).
				 aHunk oldStart })
]

{ #category : 'accessing' }
MrgFilePatch >> newPath [

	^ newPath
]

{ #category : 'accessing' }
MrgFilePatch >> oldPath [

	^ oldPath
]

{ #category : 'private - applying' }
MrgFilePatch >> placeOf: aHunk in: lines patched: patched [
	"Answer the index of the first line the hunk replaces. A hunk made at the start of the file, or at its end, fits only there. A line another hunk put there, or kept, does not count."

	| old last fits |
	old := aHunk oldLines.
	last := lines size - old size + 1.
	fits := [ :start |
		        (start between: 1 and: last) and: [
				        (aHunk isAtStart not or: [ start = 1 ]) and: [
						        (aHunk isAtEnd not or: [ start = last ]) and: [
								        (1 to: old size) allSatisfy: [ :index |
									        (patched at: start + index - 1) not and: [ (lines at: start + index - 1) = (old at: index) ] ] ] ] ] ].
	^ self nearestPlaceOf: aHunk in: lines suchThat: fits
]

{ #category : 'initialization' }
MrgFilePatch >> setOldPath: aString newPath: anotherString headerLines: lineCollection hunks: hunkCollection [

	oldPath := aString.
	newPath := anotherString.
	headerLines := lineCollection.
	hunks := hunkCollection
]

{ #category : 'initialization' }
MrgFilePatch >> setPath: aString from: oldText to: newText [

	oldPath := oldText ifNotNil: [ aString ].
	newPath := newText ifNotNil: [ aString ].
	hunks := self hunksFrom: (oldText ifNil: [ '' ]) to: (newText ifNil: [ '' ]).
	headerLines := self headerLinesFor: aString
]

{ #category : 'writing' }
MrgFilePatch >> writeOn: aStream [

	headerLines do: [ :line | aStream nextPutAll: line ].
	hunks do: [ :hunk | hunk writeOn: aStream ]
]
