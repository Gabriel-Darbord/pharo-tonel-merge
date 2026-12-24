"
I run a `MrgGitCommand` for the script `bin/tonel-merge`. The script starts an image so:

```
pharo --headless tonel-merge.image --no-default-preferences perform MrgCommandLine run:in:seconds: driver /tmp/some-directory 30
```

Every version of Pharo knows this `perform`, and nothing has to be registered in the image.

The messages go to the standard output, and the image leaves with the status of the command. An image that stays runs me too, and gives me another `output:`; see `MrgCommandServer`. When anything goes wrong, or when the command takes more than these seconds, the status is above 200: the script then does what Git would do.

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
		'timeLimit',
		'output',
		'command'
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

{ #category : 'accessing' }
MrgCommandLine >> output [

	^ output ifNil: [ output := Stdio stdout ]
]

{ #category : 'accessing' }
MrgCommandLine >> output: aBinaryStream [
	"Where the messages for the person go."

	output := aBinaryStream
]

{ #category : 'running' }
MrgCommandLine >> run [
	"Answer the exit status of the command. A merge that does not end would block Git: the command has only my time limit."

	| status done process |
	done := Semaphore new.
	process := [
		           status := self runCommand.
		           done signal ] forkAt: Processor userBackgroundPriority named: 'Merge for Git'.
	(done waitTimeoutMilliseconds: timeLimit asMilliSeconds) ifTrue: [
			process terminate.
			status := self stop ].
	self writeMessages.
	^ status
]

{ #category : 'running' }
MrgCommandLine >> runAndQuit [

	(Exit status: self run) signal
]

{ #category : 'private' }
MrgCommandLine >> runCommand [

	^ [
		  command := (MrgGitCommand named: commandName) on: directory.
		  command run ]
		  on: Error
		  do: [ :error |
				  self write: 'The tool failed: ' , error description.
				  self failed ]
]

{ #category : 'initialization' }
MrgCommandLine >> setName: aName directory: aFileReference timeLimit: aDuration [

	commandName := aName.
	directory := aFileReference.
	timeLimit := aDuration
]

{ #category : 'private' }
MrgCommandLine >> stop [
	"The time is over. What the command has completed still counts: see `MrgGitCommand>>#status`."

	^ (command ifNotNil: [ command status ])
		  ifNil: [
				  self write: 'The tool took too long'.
				  self failed ]
		  ifNotNil: [ :status |
				  self write: 'The search for warnings took too long, and was stopped'.
				  status ]
]

{ #category : 'accessing' }
MrgCommandLine >> timeLimit [

	^ timeLimit
]

{ #category : 'private' }
MrgCommandLine >> write: aString [
	"A string holds bytes, or characters when one of them is not a byte."

	self output
		nextPutAll: (aString isWideString
				 ifTrue: [ aString utf8Encoded ]
				 ifFalse: [ aString asByteArray ]);
		nextPut: Character lf asInteger;
		flush
]

{ #category : 'private' }
MrgCommandLine >> writeMessages [

	command ifNotNil: [ command messages do: [ :message | self write: message ] ]
]
