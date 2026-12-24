"
I test the loop of the image that stays, on files in memory. What the script does with it is in `scripts/check-staying-image.sh`.
"
Class {
	#name : 'MrgCommandServerTest',
	#superclass : 'TestCase',
	#instVars : [
		'directory',
		'server'
	],
	#category : 'TonelMerge-Git-Tests',
	#package : 'TonelMerge-Git-Tests'
}

{ #category : 'asserting' }
MrgCommandServerTest >> assertEndsAfter: aBlock [
	"The server runs until the block changes something."

	| ended process |
	ended := Semaphore new.
	process := [
		           server run.
		           ended signal ] fork.
	[
		self assert: (ended waitTimeoutMilliseconds: 100).
		aBlock value.
		self deny: (ended waitTimeoutMilliseconds: 5000) ] ensure: [ process terminate ]
]

{ #category : 'accessing' }
MrgCommandServerTest >> put: aString at: aPath [

	(directory resolve: aPath) binaryWriteStreamDo: [ :stream | stream nextPutAll: aString utf8Encoded ]
]

{ #category : 'running' }
MrgCommandServerTest >> putFilesOfMerge [

	#( 'O' 'A' 'B' ) with: #( '1' '2' '1' ) do: [ :name :value |
			self
				put:
					('Class { #name : #Foo, #superclass : #Object, #category : #Bar }<l><l>{ #category : #all }<l>Foo %>%> a [<l><t>^ <1s><l>]<l>'
						 expandMacrosWith: value)
				at: name ]
]

{ #category : 'accessing' }
MrgCommandServerTest >> request [

	^ 'command=driver<l>seconds=30<l>path=Foo.class.st<l>base=<1s>/O<l>ours=<1s>/A<l>theirs=<1s>/B<l>end<l>' expandMacrosWith:
		  directory fullName
]

{ #category : 'running' }
MrgCommandServerTest >> setUp [

	super setUp.
	directory := FileSystem memory root / 'server' / 'box'.
	directory ensureCreateDirectory.
	server := MrgCommandServer in: directory idle: 1 minute
]

{ #category : 'tests' }
MrgCommandServerTest >> testAnswer [

	self putFilesOfMerge.
	self put: self request at: '42.ask'.
	server answerAll.
	self assert: (self textAt: '42/status') equals: '0' , String lf.
	self assert: (self textAt: '42/messages') equals: ''.
	self assert: (self textAt: '42/result') equals: (self textAt: 'A').
	self deny: (directory / '42.ask') exists
]

{ #category : 'tests' }
MrgCommandServerTest >> testAnswerIsDeletedWhenTaken [

	self put: self request at: '42.ask'.
	server answerAll.
	server answerAll.
	self assert: (directory / '42') exists.
	self put: '' at: '42/taken'.
	server answerAll.
	self deny: (directory / '42') exists
]

{ #category : 'tests' }
MrgCommandServerTest >> testEndsWhenDirectoryIsDeleted [

	self assertEndsAfter: [ directory ensureDeleteAll ].
	self assertEmpty: directory parent children
]

{ #category : 'tests' }
MrgCommandServerTest >> testEndsWhenDirectoryIsMadeAgain [
	"An answer that was on its way makes the directory again."

	self assertEndsAfter: [
			directory ensureDeleteAll.
			(directory / '42') ensureCreateDirectory ].
	self assertEmpty: directory parent children
]

{ #category : 'tests' }
MrgCommandServerTest >> testEndsWhenImageChanges [

	| image |
	image := directory parent / 'tonel-merge.image'.
	image writeStreamDo: [ :stream | stream << 'one' ].
	server useImageFile: image.
	self assertEndsAfter: [ image ensureDelete ].
	self assertEmpty: directory parent children
]

{ #category : 'tests' }
MrgCommandServerTest >> testEndsWhenNobodyAsks [

	server := MrgCommandServer in: directory idle: 10 milliSeconds.
	self should: [ server run ] notTakeMoreThan: 5 seconds.
	self assertEmpty: directory parent children
]

{ #category : 'tests' }
MrgCommandServerTest >> testErrorIsAnAnswer [

	self put: self request at: '42.ask'.
	server answerAll.
	self assert: (self textAt: '42/status') equals: '201' , String lf.
	self assert: ((self textAt: '42/messages') beginsWith: 'The tool failed: ')
]

{ #category : 'tests' }
MrgCommandServerTest >> testRequestThatIsNotComplete [
	"The script still writes it."

	self put: (self request allButLast: 4) at: '42.ask'.
	server answerAll.
	self deny: (directory / '42') exists.
	self assert: (directory / '42.ask') exists
]

{ #category : 'tests' }
MrgCommandServerTest >> testRequestThatWasTakenBack [

	server answer: directory / '42.ask'.
	self assertEmpty: directory children
]

{ #category : 'tests' }
MrgCommandServerTest >> testTimeLimitIsAnAnswer [

	self putFilesOfMerge.
	self put: (self request copyReplaceAll: 'seconds=30' with: 'seconds=0') at: '42.ask'.
	server answerAll.
	self assert: (self textAt: '42/status') equals: '201' , String lf.
	self assert: (self textAt: '42/messages') equals: 'The tool took too long' , String lf
]

{ #category : 'accessing' }
MrgCommandServerTest >> textAt: aPath [

	^ (directory resolve: aPath) binaryReadStreamDo: [ :stream | stream upToEnd utf8Decoded ]
]
