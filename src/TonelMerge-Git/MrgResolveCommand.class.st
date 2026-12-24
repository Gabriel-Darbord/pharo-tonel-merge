"
I merge all the Tonel files that a merge of Git changed, after Git stopped with conflicts or before the merge is committed. I see what a merge driver cannot see: what goes from one file to another. My options are also:

- `root`: the directory of the work tree;
- `favor`: `ours` or `theirs`, to take that side of what is left; it can be absent.

My directory holds the files that a side changed, by their paths, in `base`, `ours`, `theirs`, and in `git` as Git's own merge leaves them. Its file `there` lists all the Tonel files of the merge: I read the classes that no side changed in the work tree, when I need their superclass.

I do not touch the work tree. I write the files that must change in `files`, and what the script must do in `actions`, a line for each:

- `write <path>` or `remove <path>`: the file in the work tree must change;
- `keep <path>`: it is already right;
- `edited <path>`: somebody changed it after the merge. It is left as it is;
- `resolved <path>`: no conflict is left in it;
- `conflict <path><tab><base path><tab><our path><tab><their path>`: a conflict is left, and the three versions are there. A path is `-` when there is none.

```smalltalk
| directory root |
directory := FileSystem memory root.
root := directory / 'root'.
{ 'base'->'1'. 'ours'->'2'. 'theirs'->'1'. 'git'->'2'. 'root'->'1' } do: [ :each |
	(directory / each key) ensureCreateDirectory.
	directory / each key / 'Foo.st' writeStreamDo: [ :stream | stream << each value ] ].
directory / 'options' writeStreamDo: [ :stream | stream << 'root=' << root fullName ].
(MrgResolveCommand on: directory) run.
(directory / 'actions') contents lines
	"">>> #('edited Foo.st')""
```
"
Class {
	#name : 'MrgResolveCommand',
	#superclass : 'MrgGitCommand',
	#instVars : [
		'merge',
		'git',
		'actions',
		'unchosen'
	],
	#category : 'TonelMerge-Git',
	#package : 'TonelMerge-Git'
}

{ #category : 'accessing' }
MrgResolveCommand class >> commandName [

	^ 'resolve'
]

{ #category : 'private' }
MrgResolveCommand >> do: aVerb with: aPath [
	"The script reads bytes."

	actions add: ('<1s> <2s>' expandMacrosWith: aVerb with: aPath utf8Encoded asString)
]

{ #category : 'private' }
MrgResolveCommand >> driverResultsAt: aPath of: aFileMerge [
	"What my driver makes of the three files, and of the three versions of this path alone. Git chooses which ones it gives."

	| alone |
	alone := merge versions collect: [ :texts | texts at: aPath ifAbsent: [ nil ] ].
	^ {
		  aFileMerge texts.
		  alone } select: [ :texts | texts hasBothSides ] thenCollect: [ :texts |
			  (MrgFileMerge path: aPath texts: texts)
				  markers: self markers;
				  contents ]
]

{ #category : 'private' }
MrgResolveCommand >> file: aPath in: aDirectory [

	^ aDirectory resolve: aPath
]

{ #category : 'testing' }
MrgResolveCommand >> isAsMerged: aPath of: aFileMerge [
	"Answer whether the file of the work tree is as a merge left it: the one of Git, the one of my driver, or mine. The names in the markers do not count."

	| text |
	text := self withoutLabels: (self textAt: aPath).
	({
		 git.
		 unchosen } anySatisfy: [ :files | (self withoutLabels: (files at: aPath ifAbsent: [ nil ])) = text ]) ifTrue: [ ^ true ].
	^ (self driverResultsAt: aPath of: aFileMerge) anySatisfy: [ :each | (self withoutLabels: each) = text ]
]

{ #category : 'testing' }
MrgResolveCommand >> isMarker: aLine [

	^ #( $< $> $| ) anySatisfy: [ :character | aLine beginsWith: (String new: 7 withAll: character) , ' ' ]
]

{ #category : 'testing' }
MrgResolveCommand >> isTaken: aPath [
	"Another file is there after the merge."

	^ merge files anySatisfy: [ :file | file path = aPath ]
]

{ #category : 'private' }
MrgResolveCommand >> place: aFileMerge [
	"Say what to do with the file, and with the paths it no longer has."

	| wanted edited |
	wanted := self wantedFilesOf: aFileMerge.
	edited := wanted keys reject: [ :path | (self textAt: path) = (wanted at: path) or: [ self isAsMerged: path of: aFileMerge ] ].
	edited ifNotEmpty: [ ^ edited do: [ :path | self do: 'edited' with: path ] ].
	wanted keysAndValuesDo: [ :path :text | self put: text at: path ].
	aFileMerge hasConflicts ifTrue: [
			self reportConflictsOf: aFileMerge.
			wanted removeKey: aFileMerge path ].
	wanted keysDo: [ :path | self do: 'resolved' with: path ]
]

{ #category : 'private' }
MrgResolveCommand >> put: aText at: aPath [

	(self textAt: aPath) = aText ifTrue: [ ^ self do: 'keep' with: aPath ].
	aText ifNil: [ ^ self do: 'remove' with: aPath ].
	self write: aText in: (self file: aPath in: directory / 'files').
	self do: 'write' with: aPath
]

{ #category : 'private' }
MrgResolveCommand >> reportConflictsOf: aFileMerge [

	| path |
	path := aFileMerge path utf8Encoded asString.
	aFileMerge conflicts do: [ :conflict |
		self say: ('CONFLICT <1s>: <2s>, <3s>' expandMacrosWith: path with: conflict label with: conflict reason) ].
	self
		do: 'conflict'
		with: (String tab join: { aFileMerge path } , (aFileMerge paths versions collect: [ :each | each ifNil: [ '-' ] ]))
]

{ #category : 'running' }
MrgResolveCommand >> run [

	actions := OrderedCollection new.
	git := MrgPackageFiles inDirectory: directory / 'git'.
	merge := self readMerge.
	merge markers: self markers.
	unchosen := merge contents.
	(self optionAt: 'favor') ifNotNil: [ :side | merge chooseAll: side asSymbol ].
	merge files do: [ :file | self place: file ].
	self writeActions.
	status := 0.
	self warn.
	^ status
]

{ #category : 'private' }
MrgResolveCommand >> wantedFilesOf: aFileMerge [
	"The text for each path the file has or had. It is nil when no file must be there."

	| wanted |
	wanted := OrderedDictionary new.
	aFileMerge paths versions do: [ :path | (path isNil or: [ self isTaken: path ]) ifFalse: [ wanted at: path put: nil ] ].
	wanted at: aFileMerge path put: aFileMerge contents.
	^ wanted
]

{ #category : 'running' }
MrgResolveCommand >> warn [
	"The merge is done and written, so nothing here can stop it: not an error, and not the time limit. I do not know what somebody wrote in a file by hand."

	| warnings |
	warnings := [ merge warnings ]
		            on: Error
		            do: [ :error | ^ self say: 'The search for warnings failed: ' , error description ].
	self sayWarnings: (warnings reject: [ :warning | actions includes: 'edited ' , warning path utf8Encoded asString ])
]

{ #category : 'private' }
MrgResolveCommand >> withoutLabels: aText [
	"The text without what comes after the markers."

	aText ifNil: [ ^ nil ].
	(aText includesSubstring: '%<%<%<%<%<%<%<' expandMacros) ifFalse: [ ^ aText ].
	^ String streamContents: [ :stream |
			  aText linesDo: [ :line |
					  stream
						  << ((self isMarker: line)
								   ifTrue: [ line first: 7 ]
								   ifFalse: [ line ]);
						  lf ] ]
]

{ #category : 'private' }
MrgResolveCommand >> writeActions [
	"When the file has its name, it is complete, and the script can use it whatever comes next."

	| file new |
	file := directory / 'actions'.
	new := directory / 'actions.new'.
	self
		write: (String streamContents: [ :stream |
					 actions do: [ :action |
							 stream
								 << action;
								 lf ] ])
		in: new.
	file ensureDelete.
	new moveTo: file
]
