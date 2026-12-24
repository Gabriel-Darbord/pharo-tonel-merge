"
I run a `MrgGitCommand` for the script `bin/tonel-merge`. The script starts an image so:

```
pharo --headless tonel-merge.image --no-default-preferences perform MrgCommandLine run:in:seconds: driver /tmp/some-directory 30
```

Every version of Pharo knows this `perform`, and nothing has to be registered in the image.

The messages go to the standard output, and the image leaves with the status of the command. When anything goes wrong, or when the command takes more than these seconds, the status is above 200: the script then does what Git would do.

```smalltalk
(MrgCommandLine named: 'driver' in: FileSystem memory root seconds: '30') timeLimit
	"">>> 0:00:00:30""
```
"
Class {
	#name : 'MrgCommandLine',
	#superclass : 'Object',
	#instVars : [
		'commandName',
		'directory',
		'timeLimit'
	],
	#category : 'TonelMerge-Git',
	#package : 'TonelMerge-Git'
}

{ #category : 'instance creation' }
MrgCommandLine class >> named: aName in: aFileReference seconds: aNumberString [

	^ self new setName: aName directory: aFileReference timeLimit: aNumberString asInteger seconds
]

{ #category : 'running' }
MrgCommandLine class >> run: aName in: aPath seconds: aNumberString [
	"Run a command on the files of this directory, and leave the image."

	(self named: aName in: aPath asFileReference seconds: aNumberString) runAndQuit
]

{ #category : 'accessing' }
MrgCommandLine >> failed [

	^ 201
]

{ #category : 'running' }
MrgCommandLine >> run [

	| command status |
	command := (MrgGitCommand named: commandName) on: directory.
	status := command run.
	command messages do: [ :message | self write: message ].
	^ status
]

{ #category : 'running' }
MrgCommandLine >> runAndQuit [

	| status |
	self startTimeLimit.
	status := [ self run ]
		          on: Error
		          do: [ :error |
				          self write: 'The tool failed: ' , error description.
				          self failed ].
	(Exit status: status) signal
]

{ #category : 'initialization' }
MrgCommandLine >> setName: aName directory: aFileReference timeLimit: aDuration [

	commandName := aName.
	directory := aFileReference.
	timeLimit := aDuration
]

{ #category : 'private' }
MrgCommandLine >> startTimeLimit [
	"A merge that does not end would block Git."

	[
		timeLimit wait.
		self write: 'The tool took too long'.
		(Exit status: self failed) signal ] forkAt: Processor highIOPriority named: 'Time limit of the merge'
]

{ #category : 'accessing' }
MrgCommandLine >> timeLimit [

	^ timeLimit
]

{ #category : 'private' }
MrgCommandLine >> write: aString [
	"A string holds bytes, or characters when one of them is not a byte."

	Stdio stdout
		nextPutAll: (aString isWideString
				 ifTrue: [ aString utf8Encoded ]
				 ifFalse: [ aString asByteArray ]);
		nextPut: Character lf asInteger;
		flush
]
