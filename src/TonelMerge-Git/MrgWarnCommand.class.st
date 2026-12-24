"
I look at a merge that is committed, and say what it broke without a conflict: see `MrgWarningFinder`. My options are also:

- `root`: a directory with all the Tonel files of the merge commit.

My directory holds the files that a side changed, by their paths, in `base`, `ours` and `theirs`. Its file `there` lists the files of the root. My status is 0 when I have nothing to say, and 1 when there are warnings.

```smalltalk
| directory foo |
directory := FileSystem memory root.
foo := 'Class { #name : #Foo, #superclass : #Object }<l>' expandMacros.
{ 'base' -> 'Foo %>%> a [ ^ 1 ]'. 'ours' -> ''. 'theirs' -> 'Foo %>%> a [ ^ 1 ]<l>Foo %>%> b [ ^ self a ]'. 'root' -> 'Foo %>%> b [ ^ self a ]' } do: [ :each |
	(directory / each key / 'A') ensureCreateDirectory.
	directory / each key / 'A' / 'Foo.class.st' writeStreamDo: [ :stream | stream << foo << (each value expandMacros) << String lf ] ].
directory / 'there' writeStreamDo: [ :stream | stream << 'A/Foo.class.st' << String lf ].
directory / 'options' writeStreamDo: [ :stream | stream << 'root=' << (directory / 'root') fullName ].
(MrgWarnCommand on: directory) run; messages
	"">>> an OrderedCollection('WARNING A/Foo.class.st:2: Foo>>#b calls #a, and we removed Foo>>#a from A/Foo.class.st')""
```
"
Class {
	#name : 'MrgWarnCommand',
	#superclass : 'MrgGitCommand',
	#category : 'TonelMerge-Git',
	#package : 'TonelMerge-Git'
}

{ #category : 'accessing' }
MrgWarnCommand class >> commandName [

	^ 'warn'
]

{ #category : 'running' }
MrgWarnCommand >> run [

	| merge texts warnings |
	merge := self readMerge.
	texts := Dictionary new.
	merge files do: [ :file |
		file paths versions do: [ :path | path ifNotNil: [ (self textAt: path) ifNotNil: [ :text | texts at: path put: text ] ] ] ].
	warnings := (MrgWarningFinder on: merge result: texts) find.
	self sayWarnings: warnings.
	^ warnings isEmpty
		  ifTrue: [ 0 ]
		  ifFalse: [ 1 ]
]
