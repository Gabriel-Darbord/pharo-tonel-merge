"
I say that a merge without conflict is wrong: one side removed something, and the other added a method that uses it. I know the two places. `MrgWarningFinder` makes me.

- `path`, `line` and `label` are where it is used: the file of the result, the line in it, and the method;
- `use` says how: that it calls a selector, or uses a class or a variable;
- `side` removed it: `#ours` or `#theirs`;
- `removed` and `removedPath` are what it was, and the file of the base that it was in;
- `newName` is the name that it has now, when the side only renamed it, or nil.

`text` puts them together for a person:

```smalltalk
(MrgWarning new
	setPath: 'A/Foo.class.st' line: 7 label: 'Foo>>#bar' use: 'calls #zork';
	setSide: #theirs removed: 'Foo>>#zork' path: 'B/Foo.extension.st' newName: nil;
	text)
	"">>> 'A/Foo.class.st:7: Foo>>#bar calls #zork, and they removed Foo>>#zork from B/Foo.extension.st'""
```
"
Class {
	#name : 'MrgWarning',
	#superclass : 'Object',
	#instVars : [
		'path',
		'line',
		'label',
		'use',
		'side',
		'removed',
		'removedPath',
		'newName'
	],
	#category : 'TonelMerge-Warnings',
	#package : 'TonelMerge',
	#tag : 'Warnings'
}

{ #category : 'accessing' }
MrgWarning >> label [

	^ label
]

{ #category : 'accessing' }
MrgWarning >> line [

	^ line
]

{ #category : 'accessing' }
MrgWarning >> newName [

	^ newName
]

{ #category : 'accessing' }
MrgWarning >> path [

	^ path
]

{ #category : 'printing' }
MrgWarning >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self text;
		nextPut: $)
]

{ #category : 'accessing' }
MrgWarning >> removed [

	^ removed
]

{ #category : 'accessing' }
MrgWarning >> removedPath [

	^ removedPath
]

{ #category : 'initialization' }
MrgWarning >> setPath: aPath line: aNumber label: aLabel use: aString [

	path := aPath.
	line := aNumber.
	label := aLabel.
	use := aString
]

{ #category : 'private' }
MrgWarning >> setPathsInBytes [

	path := path utf8Encoded asString.
	removedPath := removedPath utf8Encoded asString
]

{ #category : 'initialization' }
MrgWarning >> setSide: aSide removed: aString path: aPath newName: aName [

	side := aSide.
	removed := aString.
	removedPath := aPath.
	newName := aName
]

{ #category : 'accessing' }
MrgWarning >> side [

	^ side
]

{ #category : 'accessing' }
MrgWarning >> text [

	^ String streamContents: [ :stream |
			  stream
				  << path;
				  << ':';
				  << line asString;
				  << ': ';
				  << label;
				  << ' ';
				  << use;
				  << (side = #ours
						   ifTrue: [ ', and we ' ]
						   ifFalse: [ ', and they ' ]).
			  newName
				  ifNil: [ stream << 'removed ' << removed << ' from ' << removedPath ]
				  ifNotNil: [ stream << 'renamed ' << removed << ' of ' << removedPath << ' to ' << newName ] ]
]

{ #category : 'accessing' }
MrgWarning >> textInBytes [
	"The names of the code are in the bytes of the files already."

	^ self copy setPathsInBytes text
]

{ #category : 'accessing' }
MrgWarning >> use [

	^ use
]
