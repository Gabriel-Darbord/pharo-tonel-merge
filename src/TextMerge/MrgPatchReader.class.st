"
I read a patch in the format of Git, line by line. I also read a plain unified patch, which has no line `diff --git`.

```smalltalk
(MrgPatchReader on: '--- a/file<l>+++ b/file<l>@@ -1 +1 @@<l>-a<l>+b<l>' expandMacros) read filePatches first newPath
	"">>> 'file'""
```
"
Class {
	#name : 'MrgPatchReader',
	#superclass : 'Object',
	#instVars : [
		'lines',
		'position'
	],
	#category : 'TextMerge-Patch',
	#package : 'TextMerge',
	#tag : 'Patch'
}

{ #category : 'instance creation' }
MrgPatchReader class >> on: aString [

	^ self new setText: aString
]

{ #category : 'private' }
MrgPatchReader >> atEnd [

	^ position > lines size
]

{ #category : 'private - paths' }
MrgPatchReader >> characterEscapedAs: aCharacter in: escapes [

	^ (escapes
		   detect: [ :escape | escape value = aCharacter ]
		   ifNone: [ MrgPatchError signal: 'Unknown escape in a path: ' , aCharacter asString ]) key
]

{ #category : 'private - paths' }
MrgPatchReader >> commonPathIn: aString [
	"The path of a `diff --git` line without any other: both halves are then the same but for their first directory."

	| paths half |
	paths := (aString allButFirst: 'diff --git ' size) copyWithout: Character lf.
	half := paths size // 2.
	^ self stripPath: (self unquotePath: (paths first: half))
]

{ #category : 'private - paths' }
MrgPatchReader >> hasLine: aString in: header [

	^ header anySatisfy: [ :line | line beginsWith: aString ]
]

{ #category : 'private' }
MrgPatchReader >> isAtFile [

	^ (self peekBeginsWith: 'diff --git ') or: [
		  (self peekBeginsWith: '--- ') and: [ position < lines size and: [ (lines at: position + 1) beginsWith: '+++ ' ] ] ]
]

{ #category : 'private' }
MrgPatchReader >> isExtendedHeader: aString [

	^ #( 'old mode ' 'new mode ' 'deleted file mode ' 'new file mode ' 'copy from ' 'copy to ' 'rename from ' 'rename to '
	     'similarity index ' 'dissimilarity index ' 'index ' ) anySatisfy: [ :start | aString beginsWith: start ]
]

{ #category : 'private' }
MrgPatchReader >> next [

	| line |
	line := lines at: position.
	position := position + 1.
	^ line
]

{ #category : 'private - paths' }
MrgPatchReader >> pathIn: header after: prefixes strip: aBoolean [
	"Answer nil when no line has one of the prefixes, and #none for /dev/null."

	prefixes do: [ :prefix |
			header do: [ :line |
					(line beginsWith: prefix) ifTrue: [
							| path |
							path := self unquotePath: ((line allButFirst: prefix size) copyWithout: Character lf).
							path = '/dev/null' ifTrue: [ ^ #none ].
							^ aBoolean
								  ifTrue: [ self stripPath: path ]
								  ifFalse: [ path ] ] ] ].
	^ nil
]

{ #category : 'private - paths' }
MrgPatchReader >> pathsFrom: header [
	"Answer the old path and the new one, each nil when there is no file on that side. The lines that name one file each are read first: the line `diff --git` cannot always be split into two."

	| old new |
	old := self pathIn: header after: #( 'rename from ' 'copy from ' ) strip: false.
	new := self pathIn: header after: #( 'rename to ' 'copy to ' ) strip: false.
	old ifNil: [ old := self pathIn: header after: #( '--- ' ) strip: true ].
	new ifNil: [ new := self pathIn: header after: #( '+++ ' ) strip: true ].
	(old isNil and: [ new isNil ]) ifTrue: [ old := new := self commonPathIn: header first ].
	(old = #none or: [ self hasLine: 'new file mode ' in: header ]) ifTrue: [ old := nil ].
	(new = #none or: [ self hasLine: 'deleted file mode ' in: header ]) ifTrue: [ new := nil ].
	^ {
		  old.
		  new }
]

{ #category : 'private' }
MrgPatchReader >> peekBeginsWith: aString [

	^ self atEnd not and: [ (lines at: position) beginsWith: aString ]
]

{ #category : 'reading' }
MrgPatchReader >> read [

	| filePatches |
	filePatches := OrderedCollection new.
	[
		self skipToNextFile.
		self atEnd ] whileFalse: [ filePatches add: self readFilePatch ].
	^ MrgPatch filePatches: filePatches
]

{ #category : 'private' }
MrgPatchReader >> readFilePatch [

	| header paths hunks |
	header := OrderedCollection new.
	(self peekBeginsWith: 'diff --git ') ifTrue: [ header add: self next ].
	[ self atEnd or: [ (self isExtendedHeader: (lines at: position)) not ] ] whileFalse: [ header add: self next ].
	(self peekBeginsWith: '--- ') ifTrue: [
			header
				add: self next;
				add: self next ].
	((self peekBeginsWith: 'GIT binary patch') or: [ self peekBeginsWith: 'Binary files ' ]) ifTrue: [
		self refuse: 'A binary patch cannot be applied: ' ].
	paths := self pathsFrom: header.
	hunks := OrderedCollection new.
	[ self peekBeginsWith: '@@ -' ] whileTrue: [ hunks add: self readHunk ].
	^ MrgFilePatch
		  oldPath: paths first
		  newPath: paths last
		  headerLines: header
		  hunks: hunks
]

{ #category : 'private' }
MrgPatchReader >> readHunk [

	| header old new hunk |
	header := self next readStream.
	header next: 4.
	old := self readRangeFrom: header.
	(header next: 2) = ' +' ifFalse: [ self refuseHunk ].
	new := self readRangeFrom: header.
	(header next: 3) = ' @@' ifFalse: [ self refuseHunk ].
	hunk := MrgPatchHunk oldStart: old first newStart: new first.
	hunk heading: (header upToEnd copyWithout: Character lf).
	self readLinesOf: hunk old: old last new: new last.
	^ hunk
]

{ #category : 'private' }
MrgPatchReader >> readLinesOf: aHunk old: oldSize new: newSize [

	| oldLeft newLeft |
	oldLeft := oldSize.
	newLeft := newSize.
	[ oldLeft > 0 or: [ newLeft > 0 ] ] whileTrue: [
			| line kind |
			self atEnd ifTrue: [ self refuse: 'A hunk is too short: ' ].
			line := self next.
			kind := line = String lf
				        ifTrue: [ Character space ]
				        ifFalse: [ line first ].
			(' -+' includes: kind) ifFalse: [ self refuseHunk ].
			aHunk addKind: kind line: (line = String lf
					 ifTrue: [ line ]
					 ifFalse: [ line allButFirst ]).
			kind = $+ ifFalse: [ oldLeft := oldLeft - 1 ].
			kind = $- ifFalse: [ newLeft := newLeft - 1 ].
			(oldLeft < 0 or: [ newLeft < 0 ]) ifTrue: [ self refuseHunk ].
			(self peekBeginsWith: '\ ') ifTrue: [
					self next.
					aHunk removeLineEnd ] ]
]

{ #category : 'private' }
MrgPatchReader >> readRangeFrom: aStream [

	| start |
	aStream peek isDigit ifFalse: [ self refuseHunk ].
	start := Integer readFrom: aStream.
	^ {
		  start.
		  ((aStream peekFor: $,)
			   ifTrue: [ Integer readFrom: aStream ]
			   ifFalse: [ 1 ]) }
]

{ #category : 'private' }
MrgPatchReader >> refuse: aString [

	MrgPatchError signal: aString , (lines at: position ifAbsent: [ 'the end of the patch' ]) trimRight
]

{ #category : 'private' }
MrgPatchReader >> refuseHunk [

	position := position - 1.
	self refuse: 'A hunk cannot be read: '
]

{ #category : 'initialization' }
MrgPatchReader >> setText: aString [

	lines := MrgLineDiff linesOf: aString.
	position := 1
]

{ #category : 'private' }
MrgPatchReader >> skipToNextFile [

	[ self atEnd or: [ self isAtFile ] ] whileFalse: [
			(self peekBeginsWith: 'diff --c') ifTrue: [ self refuse: 'A combined patch cannot be applied: ' ].
			position := position + 1 ]
]

{ #category : 'private - paths' }
MrgPatchReader >> stripPath: aString [
	"Leave out the first directory, which is a or b."

	^ aString copyFrom: (aString indexOf: $/) + 1 to: aString size
]

{ #category : 'private - paths' }
MrgPatchReader >> unquotePath: aString [
	"A tab ends a path that is not between quotes. What comes after it, such as a date, is not of the path."

	| source escapes |
	(aString beginsWith: '"') ifFalse: [ ^ aString copyUpTo: Character tab ].
	source := aString allButFirst readStream.
	escapes := MrgFilePatch escapes.
	^ String streamContents: [ :stream |
			  | character |
			  [ source atEnd or: [ (character := source next) = $" ] ] whileFalse: [
					  stream nextPut: (character = $\
							   ifTrue: [
									   source peek isDigit
										   ifTrue: [ Character value: (Integer readFrom: (source next: 3) base: 8) ]
										   ifFalse: [ self characterEscapedAs: source next in: escapes ] ]
							   ifFalse: [ character ]) ] ]
]
