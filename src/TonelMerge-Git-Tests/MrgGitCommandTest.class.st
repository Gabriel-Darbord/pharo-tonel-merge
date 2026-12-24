"
I test the commands that the script asks of the image, on files in memory.
"
Class {
	#name : 'MrgGitCommandTest',
	#superclass : 'TestCase',
	#instVars : [
		'directory'
	],
	#category : 'TonelMerge-Git-Tests',
	#package : 'TonelMerge-Git-Tests'
}

{ #category : 'accessing' }
MrgGitCommandTest >> actions [

	^ (self textAt: 'actions') lines
]

{ #category : 'accessing' }
MrgGitCommandTest >> classNamed: aName methods: anArray [
	"The Tonel text of a class. A method is an association from its selector to its body."

	^ String streamContents: [ :stream |
			  stream << ('Class { #name : #<1s>, #superclass : #Object, #category : #Bar }<l>' expandMacrosWith: aName).
			  anArray do: [ :each |
				  stream
				  << ('<l>{ #category : #all }<l><1s> %>%> <2s> [<l><t><3s><l>]<l>' expandMacrosWith: aName with: each key with: each value) ] ]
]

{ #category : 'running' }
MrgGitCommandTest >> merge: aBase ours: ours theirs: theirs [
	"Run the driver, and answer its command."

	self put: aBase at: 'O'.
	self put: ours at: 'A'.
	self put: theirs at: 'B'.
	self
		put:
			'path=src/Bar/Foo.class.st<l>base=O<l>ours=A<l>theirs=B<l>style=diff3<l>base-label=old<l>ours-label=HEAD<l>theirs-label=topic<l>'
				expandMacros
		at: 'options'.
	^ MrgDriverCommand on: directory
]

{ #category : 'accessing' }
MrgGitCommandTest >> put: aText at: aPath [

	| file |
	file := directory resolve: aPath.
	file parent ensureCreateDirectory.
	file ensureDelete.
	file binaryWriteStreamDo: [ :stream | stream nextPutAll: aText utf8Encoded ]
]

{ #category : 'accessing' }
MrgGitCommandTest >> put: aText inAll: directories at: aPath [

	directories do: [ :each | self put: aText at: each , '/' , aPath ]
]

{ #category : 'accessing' }
MrgGitCommandTest >> putConflictAt: aPath [

	#( 'base' 'ours' 'theirs' 'git' 'root' )
		with: #( '1' '2' '3' '4' '4' )
		do: [ :each :value | self put: (self classNamed: 'Foo' methods: { ('a' -> value) }) at: each , '/' , aPath ]
]

{ #category : 'helpers' }
MrgGitCommandTest >> putRemovedMethodIn: result [
	"We removed a method, and they call it. The result is in the directories."

	| foo bar |
	foo := self classNamed: 'Foo' methods: { ('zork' -> '^ 1') }.
	bar := self classNamed: 'Bar' methods: { ('a' -> '^ 1') }.
	self put: foo inAll: #( 'base' 'theirs' ) at: 'A/Foo.class.st'.
	self put: (self classNamed: 'Foo' methods: #(  )) inAll: #( 'ours' ) , result at: 'A/Foo.class.st'.
	self put: bar inAll: #( 'base' 'ours' ) at: 'A/Bar.class.st'.
	self put: (bar copyReplaceAll: '^ 1' with: '^ Foo new zork') inAll: #( 'theirs' ) , result at: 'A/Bar.class.st'.
	self put: 'A/Bar.class.st<l>A/Baz.class.st<l>A/Foo.class.st<l>' expandMacros at: 'there'.
	self put: (self classNamed: 'Baz' methods: { ('b' -> '^ 1') }) at: 'root/A/Baz.class.st'
]

{ #category : 'running' }
MrgGitCommandTest >> resolveWith: aString [

	self put: ('root=root<l><1s><l>' expandMacrosWith: aString) at: 'options'.
	(MrgResolveCommand on: directory) run
]

{ #category : 'running' }
MrgGitCommandTest >> setUp [

	super setUp.
	directory := FileSystem memory root
]

{ #category : 'tests' }
MrgGitCommandTest >> testCommandsHaveNames [

	self assert: (MrgGitCommand named: 'driver') equals: MrgDriverCommand.
	self assert: (MrgGitCommand named: 'resolve') equals: MrgResolveCommand.
	self assert: (MrgGitCommand named: 'warn') equals: MrgWarnCommand.
	self assert: (MrgGitCommand named: 'other') isNil
]

{ #category : 'tests - driver' }
MrgGitCommandTest >> testDriverConflict [

	| command |
	command := self
		           merge: (self classNamed: 'Foo' methods: { ('a' -> '^ 1') })
		           ours: (self classNamed: 'Foo' methods: { ('a' -> '^ 2') })
		           theirs: (self classNamed: 'Foo' methods: { ('a' -> '^ 3') }).
	self assert: command run equals: 1.
	self assert: command messages asArray equals: #( 'CONFLICT src/Bar/Foo.class.st: Foo>>#a, changed on both sides' ).
	self
		assert:
		((self textAt: 'result') lines select: [ :line | #( $< $| $> ) includes: (line ifEmpty: [ nil ] ifNotEmpty: [ line first ]) ])
		equals: #( '<<<<<<< HEAD' '||||||| old' '>>>>>>> topic' )
]

{ #category : 'tests - driver' }
MrgGitCommandTest >> testDriverDoesNotUnderstandTheFile [

	| command |
	command := self merge: 'one' ours: 'two' theirs: 'three'.
	self assert: command run equals: 200.
	self assert: command messages size equals: 1.
	self deny: (directory / 'result') exists
]

{ #category : 'tests - driver' }
MrgGitCommandTest >> testDriverMerges [

	| command |
	command := self
		           merge: (self classNamed: 'Foo' methods: {
					            ('a' -> '^ 1').
					            ('b' -> '^ 1') })
		           ours: (self classNamed: 'Foo' methods: {
					            ('a' -> '^ 2').
					            ('b' -> '^ 1') })
		           theirs: (self classNamed: 'Foo' methods: {
					            ('a' -> '^ 1').
					            ('b' -> '^ 2') }).
	self assert: command run equals: 0.
	self assert: (self textAt: 'result') equals: (self classNamed: 'Foo' methods: {
				 ('a' -> '^ 2').
				 ('b' -> '^ 2') }).
	self assertEmpty: command messages
]

{ #category : 'tests - driver' }
MrgGitCommandTest >> testDriverWhenBothAddedTheFile [

	| text command |
	text := self classNamed: 'Foo' methods: { ('a' -> '^ 1') }.
	command := self merge: '' ours: text theirs: text.
	self assert: command run equals: 0.
	self assert: (self textAt: 'result') equals: text
]

{ #category : 'tests - resolve' }
MrgGitCommandTest >> testResolveChoosesASide [

	self putConflictAt: 'A/Foo.class.st'.
	self resolveWith: 'favor=theirs'.
	self assert: self actions equals: #( 'write A/Foo.class.st' 'resolved A/Foo.class.st' ).
	self assert: (self textAt: 'files/A/Foo.class.st') equals: (self classNamed: 'Foo' methods: { ('a' -> '3') })
]

{ #category : 'tests - resolve' }
MrgGitCommandTest >> testResolveChoosesAfterItRan [

	self putConflictAt: 'A/Foo.class.st'.
	self resolveWith: ''.
	self put: (self textAt: 'files/A/Foo.class.st') at: 'root/A/Foo.class.st'.
	self resolveWith: 'favor=ours'.
	self assert: self actions equals: #( 'write A/Foo.class.st' 'resolved A/Foo.class.st' )
]

{ #category : 'tests' }
MrgGitCommandTest >> testResolveDoesNotWarnAboutAnEditedFile [

	| command |
	self putRemovedMethodIn: #( 'git' 'root' ).
	self put: (self classNamed: 'Bar' methods: { ('a' -> '^ 2') }) at: 'root/A/Bar.class.st'.
	self put: 'root=root<l>' expandMacros at: 'options'.
	command := MrgResolveCommand on: directory.
	command run.
	self assert: (self actions includes: 'edited A/Bar.class.st').
	self assertEmpty: command messages
]

{ #category : 'tests - resolve' }
MrgGitCommandTest >> testResolveFindsTheSuperclassInTheWorkTree [
	"Foo <- Middle <- Bar. No side changed Middle, so only the work tree has it."

	| foo middle bar |
	foo := [ :variables |
	       'Class { #name : #Foo, #superclass : #Object, #instVars : [ <1s> ], #category : #A }<l>' expandMacrosWith: variables ].
	middle := 'Class { #name : #Middle, #superclass : #Foo, #category : #A }<l>' expandMacros.
	bar := [ :body |
		       'Class { #name : #Bar, #superclass : #Middle, #category : #A }<l><l>{ #category : #all }<l>Bar %>%> m [<l><t><1s><l>]<l>'
			       expandMacrosWith: body ].
	self put: (foo value: '''x'', ''y''') inAll: #( 'base' 'theirs' ) at: 'A/Foo.class.st'.
	self put: (foo value: '''y''') inAll: #( 'ours' 'git' 'root' ) at: 'A/Foo.class.st'.
	self put: (bar value: '^ 0') inAll: #( 'base' 'ours' ) at: 'A/Bar.class.st'.
	self put: (bar value: '^ x') inAll: #( 'theirs' 'git' 'root' ) at: 'A/Bar.class.st'.
	self put: middle at: 'root/A/Middle.class.st'.
	self put: 'A/Bar.class.st<l>A/Foo.class.st<l>A/Middle.class.st<l>' expandMacros at: 'there'.
	self resolveWith: ''.
	self assert: (self actions anySatisfy: [ :action | action beginsWith: 'conflict A/Bar.class.st' ])
]

{ #category : 'tests - resolve' }
MrgGitCommandTest >> testResolveFollowsTheMovedClass [
	"We moved the class to another package, and they changed a method."

	| old new |
	old := self classNamed: 'Foo' methods: {
			       ('a' -> '^ self theFirstThing + self theOther').
			       ('b' -> '^ 1') }.
	new := self classNamed: 'Foo' methods: {
			       ('a' -> '^ self theFirstThing + self theOther').
			       ('b' -> '^ 2') }.
	self put: old at: 'base/A/Foo.class.st'.
	self put: old inAll: #( 'ours' 'git' 'root' ) at: 'B/Foo.class.st'.
	self put: new inAll: #( 'theirs' 'git' 'root' ) at: 'A/Foo.class.st'.
	self resolveWith: ''.
	self
		assertCollection: self actions
		hasSameElements: #( 'remove A/Foo.class.st' 'write B/Foo.class.st' 'resolved A/Foo.class.st' 'resolved B/Foo.class.st' ).
	self assert: (self textAt: 'files/B/Foo.class.st') equals: new
]

{ #category : 'tests - resolve' }
MrgGitCommandTest >> testResolveKnowsTheMarkersOfGit [
	"The names after the markers depend on the command that merged."

	self putConflictAt: 'A/Foo.class.st'.
	self put: '<<<<<<< HEAD<l>a<l>=======<l>b<l>>>>>>>> topic<l>' at: 'git/A/Foo.class.st'.
	self put: '<<<<<<< ours<l>a<l>=======<l>b<l>>>>>>>> 1234567 (Change)<l>' at: 'root/A/Foo.class.st'.
	self resolveWith: ''.
	self assert: self actions first equals: 'write A/Foo.class.st'
]

{ #category : 'tests - resolve' }
MrgGitCommandTest >> testResolveLeavesAnEditedFile [

	| path |
	path := 'A/Foo.class.st'.
	#( 'base' 'ours' 'theirs' 'git' 'root' )
		with: #( '1' '2' '3' '4' '5' )
		do: [ :each :value | self put: (self classNamed: 'Foo' methods: { ('a' -> value) }) at: each , '/' , path ].
	self resolveWith: ''.
	self assert: self actions equals: { ('edited ' , path) }
]

{ #category : 'tests - resolve' }
MrgGitCommandTest >> testResolveReportsAConflict [

	self putConflictAt: 'A/Foo.class.st'.
	self resolveWith: ''.
	self assert: self actions equals: {
			'write A/Foo.class.st'.
			(String tab join: #( 'conflict A/Foo.class.st' 'A/Foo.class.st' 'A/Foo.class.st' 'A/Foo.class.st' )) }
]

{ #category : 'tests' }
MrgGitCommandTest >> testResolveWarns [

	| command |
	self putRemovedMethodIn: #( 'git' 'root' ).
	self put: 'root=root<l>' expandMacros at: 'options'.
	command := MrgResolveCommand on: directory.
	self assert: command run equals: 0.
	self assert: command messages asArray equals: { self warning }.
	self denyEmpty: (self actions select: [ :action | action = 'resolved A/Bar.class.st' ])
]

{ #category : 'tests - resolve' }
MrgGitCommandTest >> testResolveWhenWarningsTakeTooLong [
	"The merge is done, and counts."

	| output line |
	self putConflictAt: 'A/Foo.class.st'.
	self put: 'root=root<l>' expandMacros at: 'options'.
	output := WriteStream on: ByteArray new.
	line := MrgCommandLine named: MrgSlowWarningsCommand commandName in: directory seconds: '3'.
	line output: output.
	self assert: line run equals: 0.
	self
		assert: output contents utf8Decoded lines
		equals: #( 'The search for warnings took too long, and was stopped' 'CONFLICT A/Foo.class.st: Foo>>#a, changed on both sides' ).
	self assert: self actions first equals: 'write A/Foo.class.st'
]

{ #category : 'tests - resolve' }
MrgGitCommandTest >> testResolveWithNamesThatAreNotAscii [

	| path |
	path := 'A' , 233 asCharacter asString , '/Foo.class.st'.
	self putConflictAt: path.
	self resolveWith: 'favor=ours'.
	self assert: self actions first equals: 'write ' , path
]

{ #category : 'tests' }
MrgGitCommandTest >> testWarn [

	| command |
	self putRemovedMethodIn: #( 'root' ).
	self put: 'root=root<l>' expandMacros at: 'options'.
	command := MrgWarnCommand on: directory.
	self assert: command run equals: 1.
	self assert: command messages asArray equals: { self warning }
]

{ #category : 'tests' }
MrgGitCommandTest >> testWarnWhenAFileThatNobodyChangedHasTheMethod [

	| command |
	self putRemovedMethodIn: #( 'root' ).
	self put: 'root=root<l>' expandMacros at: 'options'.
	self put: (self classNamed: 'Baz' methods: { ('zork' -> '^ 1') }) at: 'root/A/Baz.class.st'.
	command := MrgWarnCommand on: directory.
	self assert: command run equals: 0.
	self assertEmpty: command messages
]

{ #category : 'tests' }
MrgGitCommandTest >> testWarnWhenTheAuthorRepairedTheMerge [
	"The result is what somebody committed."

	| command |
	self putRemovedMethodIn: #( 'root' ).
	self put: 'root=root<l>' expandMacros at: 'options'.
	self put: (self classNamed: 'Bar' methods: { ('a' -> '^ 1') }) at: 'root/A/Bar.class.st'.
	command := MrgWarnCommand on: directory.
	self assert: command run equals: 0.
	self assertEmpty: command messages
]

{ #category : 'accessing' }
MrgGitCommandTest >> textAt: aPath [

	^ (directory resolve: aPath) binaryReadStreamDo: [ :stream | stream upToEnd utf8Decoded ]
]

{ #category : 'helpers' }
MrgGitCommandTest >> warning [

	^ 'WARNING A/Bar.class.st:5: Bar>>#a calls #zork, and we removed Foo>>#zork from A/Foo.class.st'
]
