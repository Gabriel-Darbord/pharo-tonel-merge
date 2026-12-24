"
I run a `MrgGitCommand` for the script `bin/tonel-merge`. The script starts an image so:

```
pharo --headless tonel-merge.image --no-default-preferences tonelMerge driver /tmp/some-directory
```

The messages go to the standard output, and the image leaves with the status of the command. When anything goes wrong, or when the command takes too long, the status is above 200: the script then does what Git would do.

```smalltalk
(CommandLineHandler allHandlers includes: MrgCommandLineHandler)
	"">>> true""
```
"
Class {
	#name : 'MrgCommandLineHandler',
	#superclass : 'CommandLineHandler',
	#category : 'TonelMerge-Git',
	#package : 'TonelMerge-Git'
}

{ #category : 'accessing' }
MrgCommandLineHandler class >> commandName [

	^ 'tonelMerge'
]

{ #category : 'accessing' }
MrgCommandLineHandler class >> description [

	^ 'Merge Tonel files for the script bin/tonel-merge'
]

{ #category : 'activation' }
MrgCommandLineHandler >> activate [

	| status |
	self startTimeLimit.
	status := [ self runCommand ]
		          on: Error
		          do: [ :error |
				          self write: 'The tool failed: ' , error description.
				          self failed ].
	(Exit status: status) signal
]

{ #category : 'accessing' }
MrgCommandLineHandler >> failed [

	^ 201
]

{ #category : 'private' }
MrgCommandLineHandler >> runCommand [

	| command status |
	command := (MrgGitCommand named: (self argumentAt: 1)) on: (self argumentAt: 2) asFileReference.
	status := command run.
	command messages do: [ :message | self write: message ].
	^ status
]

{ #category : 'private' }
MrgCommandLineHandler >> startTimeLimit [
	"A merge that does not end would block Git."

	[
		self timeLimit wait.
		self write: 'The tool took too long'.
		(Exit status: self failed) signal ] forkAt: Processor highIOPriority named: 'Time limit of the merge'
]

{ #category : 'accessing' }
MrgCommandLineHandler >> timeLimit [
	"The second argument after the directory, in seconds."

	^ (self arguments size > 2
		   ifTrue: [ (self argumentAt: 3) asInteger ]
		   ifFalse: [ 30 ]) seconds
]

{ #category : 'private' }
MrgCommandLineHandler >> write: aString [
	"A string holds bytes, or characters when one of them is not a byte."

	Stdio stdout
		nextPutAll: (aString isWideString
				 ifTrue: [ aString utf8Encoded ]
				 ifFalse: [ aString asByteArray ]);
		nextPut: Character lf asInteger;
		flush
]
