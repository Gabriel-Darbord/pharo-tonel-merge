"
I merge one file for the merge driver of Git. My options are also:

- `path`: the path of the file in the repository;
- `base`, `ours`, `theirs`: the files with the three versions. The base is empty when both sides added the file.

The merged file is `result` in my directory. When it has conflicts and I was given no `style`, `result.diff3` and `result.zdiff3` have it with the markers of these styles. My exit status is the one a driver gives to Git: the number of conflicts, at most 127. It is 200 when a version is not a Tonel file that I know: there is no result then, and the script merges the file as Git does.

```smalltalk
| directory options |
directory := FileSystem memory root.
#( 'base' 'ours' 'theirs' ) with: #( '1' '2' '1' ) do: [ :name :value |
	(directory / name) writeStreamDo: [ :stream |
		stream << ('Class { #name : #Foo }<l>Foo %>%> bar [ ^ <1s> ]' expandMacrosWith: value) ] ].
options := 'path=Foo.class.st<l>base=base<l>ours=ours<l>theirs=theirs' expandMacros.
(directory / 'options') writeStreamDo: [ :stream | stream << options ].
{ (MrgDriverCommand on: directory) run. (directory / 'result') contents lines last }
	"">>> #(0 'Foo >> bar [ ^ 2 ]')""
```
"
Class {
	#name : 'MrgDriverCommand',
	#superclass : 'MrgGitCommand',
	#category : 'TonelMerge-Git',
	#package : 'TonelMerge-Git'
}

{ #category : 'accessing' }
MrgDriverCommand class >> commandName [

	^ 'driver'
]

{ #category : 'accessing' }
MrgDriverCommand >> notUnderstood [
	"The exit status that asks the script for the merge of Git."

	^ 200
]

{ #category : 'running' }
MrgDriverCommand >> run [

	| file status |
	file := MrgFileMerge path: (self optionAt: 'path') texts: self versions.
	file refusal ifNotNil: [ :reason |
		self say: ('<1s> is merged as text, because it was not understood: <2s>' expandMacrosWith: file path with: reason) ].
	file tonel ifNil: [ ^ self notUnderstood ].
	file markers: self markers.
	self write: file contents in: directory / 'result'.
	status := file conflictCount min: 127.
	file conflicts do: [ :conflict |
		self say: ('CONFLICT <1s>: <2s>, <3s>' expandMacrosWith: file path with: conflict label with: conflict reason) ].
	(file hasConflicts and: [ (self optionAt: 'style') isNil ]) ifTrue: [ self writeOtherStylesOf: file ].
	^ status
]

{ #category : 'private' }
MrgDriverCommand >> versions [

	^ MrgTriple
		  base: ((self bytesOf: (self fileAt: 'base')) ifEmpty: [ nil ])
		  ours: (self bytesOf: (self fileAt: 'ours'))
		  theirs: (self bytesOf: (self fileAt: 'theirs'))
]

{ #category : 'private' }
MrgDriverCommand >> writeOtherStylesOf: aFileMerge [
	"To ask Git for the style of the markers takes longer than to merge a file. So the script asks only when there is a conflict, and takes the file that has this style."

	#( diff3 zdiff3 ) do: [ :style |
			aFileMerge markers: (self markers
					 style: style;
					 yourself).
			self write: aFileMerge contents in: directory / ('result.' , style) ]
]
