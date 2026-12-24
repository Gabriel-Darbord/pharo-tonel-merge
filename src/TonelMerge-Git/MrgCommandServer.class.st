"
I am the loop of an image that stays after a merge, so that the next files do not wait for an image to start. The script `bin/tonel-merge` starts me so, and nobody has to stop me:

```
pharo --headless tonel-merge.image --no-default-preferences perform MrgCommandServer stayIn:idle: /some/new/directory 60
```

We talk with files, in a new directory that only the user can open. I look at it again and again: no socket, and nothing on the network. For a file that the script calls `42`:

- the script writes the request in `42.ask`: the lines of the `options` of a `MrgGitCommand`, with `command` and `seconds` too, and `end` as the last line;
- I make the directory `42`, and take the request there. The script can take it back before, by deleting it;
- I run the command in the directory `42`. When all is there, I write its exit status in `42/status`;
- the script writes `42/taken` when it has read the answer, and I delete the directory.

I leave when nobody asked anything for some time, when my directory is no longer there, or when the file of the image changed. My directory goes first, so that nobody asks something that I will not do. When I crash, the script sees that my process is no longer there. It starts another image for its file.

```smalltalk
| directory server |
directory := FileSystem memory root / 'server'.
directory ensureCreateDirectory.
server := MrgCommandServer in: directory idle: 60 seconds.
directory / '42.ask' writeStreamDo: [ :stream | stream << ('command=unknown<l>seconds=30<l>end<l>' expandMacros) ].
server answerAll.
(directory / '42' / 'status') contents trimRight
	"">>> '201'""
```

"
Class {
	#name : 'MrgCommandServer',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'idleTime',
		'imageFile',
		'imageState',
		'lastUse',
		'answered'
	],
	#category : 'TonelMerge-Git',
	#package : 'TonelMerge-Git'
}

{ #category : 'instance creation' }
MrgCommandServer class >> in: aFileReference idle: aDuration [

	^ self new setDirectory: aFileReference idleTime: aDuration
]

{ #category : 'running' }
MrgCommandServer class >> stayIn: aPath idle: aNumberString [
	"Answer the requests in this directory until nobody needs me for this number of seconds, and leave the image."

	[ (self in: aPath asFileReference idle: aNumberString asInteger seconds) run ]
		on: Error
		do: [ :error | (Exit status: 201) signal ].
	(Exit status: 0) signal
]

{ #category : 'running' }
MrgCommandServer >> answer: aFileReference [
	"The script can take its request back until I move it."

	| place |
	(self isComplete: aFileReference) ifFalse: [ ^ self ].
	place := directory / aFileReference basenameWithoutExtension.
	place ensureCreateDirectory.
	[ aFileReference moveTo: place / 'options' ]
		on: FileDoesNotExistException
		do: [ :error | ^ place ensureDeleteAll ].
	self writeFile: place / 'status.new' with: (self statusOfRequestIn: place) printString , String lf.
	place / 'status.new' moveTo: place / 'status'.
	answered add: place.
	self noteUse
]

{ #category : 'running' }
MrgCommandServer >> answerAll [

	| files |
	self deleteTaken.
	files := directory exists
		         ifTrue: [ directory children ]
		         ifFalse: [ #(  ) ].
	files select: [ :file | file extension = 'ask' ] thenDo: [ :file | self answer: file ]
]

{ #category : 'running' }
MrgCommandServer >> close [
	"The directory gets another name first. So a request comes before, or the script sees that I am no longer there."

	| closed |
	directory exists ifFalse: [ ^ self ].
	closed := directory parent / (directory basename , '.closed').
	directory moveTo: closed.
	closed ensureDeleteAll
]

{ #category : 'private' }
MrgCommandServer >> currentImageState [

	^ imageFile exists ifTrue: [
			  {
				  imageFile modificationTime.
				  imageFile size } ]
]

{ #category : 'private' }
MrgCommandServer >> deleteTaken [

	| taken |
	taken := answered select: [ :place | (place / 'taken') exists ].
	taken do: [ :place | place ensureDeleteAll ].
	answered removeAll: taken
]

{ #category : 'private' }
MrgCommandServer >> idleTimeNow [

	^ DateAndTime now - lastUse
]

{ #category : 'initialization' }
MrgCommandServer >> initialize [

	super initialize.
	answered := OrderedCollection new
]

{ #category : 'testing' }
MrgCommandServer >> isComplete: aFileReference [
	"The script can still be writing, or can have deleted the file."

	| lines |
	lines := [ (aFileReference binaryReadStreamDo: [ :stream | stream upToEnd ]) asString ]
		         on: FileDoesNotExistException
		         do: [ :error | ^ false ].
	^ lines endsWith: '<l>end<l>' expandMacros
]

{ #category : 'testing' }
MrgCommandServer >> isIdleTooLong [
	"The clock counts the time when the computer sleeps, too. When somebody set it back, I start again."

	self idleTimeNow negative ifTrue: [ self noteUse ].
	^ self idleTimeNow >= idleTime
]

{ #category : 'testing' }
MrgCommandServer >> isWanted [
	"To write an answer can make a directory again that somebody deleted. So I look for a file that only `run` writes."

	^ self readyFile exists and: [ self isIdleTooLong not and: [ self currentImageState = imageState ] ]
]

{ #category : 'private' }
MrgCommandServer >> noteUse [

	lastUse := DateAndTime now
]

{ #category : 'private' }
MrgCommandServer >> pause [
	"Git calls the driver for one file after the other: the next one comes at once, or not soon."

	^ self idleTimeNow < 1 second
		  ifTrue: [ 1 milliSecond ]
		  ifFalse: [ 20 milliSeconds ]
]

{ #category : 'private' }
MrgCommandServer >> readyFile [

	^ directory / 'ready'
]

{ #category : 'running' }
MrgCommandServer >> run [

	self writeFile: self readyFile with: ''.
	[ self isWanted ] whileTrue: [
			self answerAll.
			self pause wait ].
	self close
]

{ #category : 'initialization' }
MrgCommandServer >> setDirectory: aFileReference idleTime: aDuration [

	directory := aFileReference.
	idleTime := aDuration.
	self useImageFile: Smalltalk imageFile.
	self noteUse
]

{ #category : 'private' }
MrgCommandServer >> statusOfRequestIn: aFileReference [

	| options |
	options := MrgGitCommand optionsIn: aFileReference.
	^ aFileReference / 'messages' binaryWriteStreamDo: [ :stream |
			  (MrgCommandLine
				   named: (options at: 'command' ifAbsent: [ '' ])
				   in: aFileReference
				   seconds: (options at: 'seconds' ifAbsent: [ '0' ]))
				  output: stream;
				  run ]
]

{ #category : 'initialization' }
MrgCommandServer >> useImageFile: aFileReference [
	"When somebody installs another image, I am an old one."

	imageFile := aFileReference.
	imageState := self currentImageState
]

{ #category : 'private' }
MrgCommandServer >> writeFile: aFileReference with: aString [

	aFileReference binaryWriteStreamDo: [ :stream | stream nextPutAll: aString asByteArray ]
]
