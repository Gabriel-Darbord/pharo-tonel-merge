"
I run the examples in the comments of the classes of some packages. A subclass names the packages.

An example is a block of code between lines of three backquotes, the first with the word `smalltalk`. It ends with a comment that starts with `>>>` and holds what the example prints:

```smalltalk
3 + 4
	"">>> 7""
```
"
Class {
	#name : 'MrgCommentTestCase',
	#superclass : 'TestCase',
	#category : 'TextMerge-Tests-Support',
	#package : 'TextMerge-Tests',
	#tag : 'Support'
}

{ #category : 'testing' }
MrgCommentTestCase class >> isAbstract [

	^ self = MrgCommentTestCase
]

{ #category : 'private' }
MrgCommentTestCase >> answerOf: aString [

	| start |
	start := (aString findString: '">>> ') + 5.
	^ aString copyFrom: start to: (aString lastIndexOf: $") - 1
]

{ #category : 'private' }
MrgCommentTestCase >> exampleClasses [
	"A test says what it does in its methods."

	^ (self packageNames flatCollect: [ :name | (self class packageOrganizer packageNamed: name) definedClasses asArray ]) reject: [
		  :class | (class inheritsFrom: TestCase) or: [ class isTrait ] ]
]

{ #category : 'private' }
MrgCommentTestCase >> exampleOf: aClass [

	| comment start |
	comment := aClass comment withInternalLineEndings.
	start := comment findString: '```smalltalk'.
	start = 0 ifTrue: [ ^ nil ].
	start := start + '```smalltalk' size.
	^ comment copyFrom: start to: (comment findString: '```' startingAt: start) - 1
]

{ #category : 'accessing' }
MrgCommentTestCase >> packageNames [

	^ self subclassResponsibility
]

{ #category : 'tests' }
MrgCommentTestCase >> testExamples [

	self exampleClasses do: [ :class |
			| example |
			example := self exampleOf: class.
			self assert: example isNotNil description: [ class name , ' has no example in its comment' ].
			self assert: (self class compiler evaluate: example) printString equals: (self answerOf: example) ]
]
