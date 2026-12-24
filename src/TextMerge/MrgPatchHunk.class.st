"
I am one part of a patch: some lines that follow each other in a text, and what becomes of them.

Each line has a kind, the first character it has in a patch: a space for a line that stays, `-` for one that goes away and `+` for a new one. A line keeps its line feed. The last line of a text can have none.

```smalltalk
| patch |
patch := MrgFilePatch path: 'file' from: 'a<l>b<l>' expandMacros to: 'a<l>c<l>' expandMacros.
patch hunks first contents lines
	"">>> #('@@ -1,2 +1,2 @@' ' a' '-b' '+c')""
```

`oldStart` and `newStart` are the numbers written in the patch: the first line of the hunk, or the line before when the hunk has no line on that side.
"
Class {
	#name : 'MrgPatchHunk',
	#superclass : 'Object',
	#instVars : [
		'oldStart',
		'newStart',
		'heading',
		'kinds',
		'lines'
	],
	#category : 'TextMerge-Patch',
	#package : 'TextMerge',
	#tag : 'Patch'
}

{ #category : 'instance creation' }
MrgPatchHunk class >> oldStart: anInteger newStart: anotherInteger [

	^ self new setOldStart: anInteger newStart: anotherInteger
]

{ #category : 'adding' }
MrgPatchHunk >> addKind: aCharacter line: aString [

	kinds add: aCharacter.
	lines add: aString
]

{ #category : 'accessing' }
MrgPatchHunk >> contents [

	^ String streamContents: [ :stream | self writeOn: stream ]
]

{ #category : 'accessing' }
MrgPatchHunk >> heading [
	"What follows the line numbers. Git writes there the last line before the hunk that looks like the start of a function."

	^ heading
]

{ #category : 'accessing' }
MrgPatchHunk >> heading: aString [

	heading := aString
]

{ #category : 'initialization' }
MrgPatchHunk >> initialize [

	super initialize.
	kinds := OrderedCollection new.
	lines := OrderedCollection new.
	heading := ''
]

{ #category : 'testing' }
MrgPatchHunk >> isAtEnd [
	"Answer whether the hunk was made at the end of the file: there are no lines after its last change."

	^ kinds isEmpty or: [ kinds last ~= Character space ]
]

{ #category : 'testing' }
MrgPatchHunk >> isAtStart [
	"Answer whether the hunk was made at the start of the file."

	^ oldStart <= 1
]

{ #category : 'private' }
MrgPatchHunk >> linesWithout: aKind [

	^ Array streamContents: [ :stream | kinds with: lines do: [ :kind :line | kind = aKind ifFalse: [ stream nextPut: line ] ] ]
]

{ #category : 'accessing' }
MrgPatchHunk >> newLines [

	^ self linesWithout: $-
]

{ #category : 'accessing' }
MrgPatchHunk >> newStart [

	^ newStart
]

{ #category : 'accessing' }
MrgPatchHunk >> oldLines [

	^ self linesWithout: $+
]

{ #category : 'accessing' }
MrgPatchHunk >> oldStart [

	^ oldStart
]

{ #category : 'adding' }
MrgPatchHunk >> removeLineEnd [
	"The last line added is the last of its file, and has no line feed."

	lines add: lines removeLast allButLast
]

{ #category : 'initialization' }
MrgPatchHunk >> setOldStart: anInteger newStart: anotherInteger [

	oldStart := anInteger.
	newStart := anotherInteger
]

{ #category : 'writing' }
MrgPatchHunk >> writeOn: aStream [

	aStream nextPutAll: '@@ -'.
	self writeStart: oldStart size: self oldLines size on: aStream.
	aStream nextPutAll: ' +'.
	self writeStart: newStart size: self newLines size on: aStream.
	aStream
		nextPutAll: ' @@';
		nextPutAll: heading;
		lf.
	kinds with: lines do: [ :kind :line |
			aStream
				nextPut: kind;
				nextPutAll: line.
			(line endsWith: String lf) ifFalse: [
					aStream
						lf;
						nextPutAll: '\ No newline at end of file';
						lf ] ]
]

{ #category : 'private' }
MrgPatchHunk >> writeStart: anInteger size: aSize on: aStream [

	aStream print: anInteger.
	aSize = 1 ifFalse: [
			aStream
				nextPut: $,;
				print: aSize ]
]
