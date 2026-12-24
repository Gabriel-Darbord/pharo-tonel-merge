"
I find the methods that one side only gave another selector, so that a change of the other side can follow.

A file does not say that a method was renamed. I believe it when

- the side removed a method and added one with the very same body and the same arguments;
- no other method of that side was removed or added with this body;
- the body has some length: a method such as `^ nil` proves nothing.

```smalltalk
| texts files |
texts := #( 'one' 'two' ) collect: [ :each | 'Class { #name : #Foo }<l>Foo %>%> <1s> [<l><t>^ self theSumOfAllThings + self theOtherThings<l>]' expandMacrosWith: each ].
files := texts collect: [ :each | MrgTonelFile readFrom: each ].
((MrgRenameFinder from: files first to: files second) newMethodFor: files first methods first) selector
	"">>> #two""
```
"
Class {
	#name : 'MrgRenameFinder',
	#superclass : 'Object',
	#instVars : [
		'removed',
		'added'
	],
	#category : 'TonelMerge-Merging',
	#package : 'TonelMerge',
	#tag : 'Merging'
}

{ #category : 'instance creation' }
MrgRenameFinder class >> from: baseFile to: newFile [

	^ self new setFrom: baseFile methods to: newFile methods
]

{ #category : 'instance creation' }
MrgRenameFinder class >> fromMethods: baseMethods to: newMethods [

	^ self new setFrom: baseMethods to: newMethods
]

{ #category : 'testing' }
MrgRenameFinder >> hasSameArguments: aMethod as: anotherMethod [

	| one other |
	one := MrgMethodCode on: aMethod source.
	other := MrgMethodCode on: anotherMethod source.
	^ one isReadable and: [ other isReadable and: [ one argumentNames = other argumentNames ] ]
]

{ #category : 'testing' }
MrgRenameFinder >> is: aMethod like: anotherMethod [

	^ aMethod isMeta = anotherMethod isMeta and: [ aMethod body = anotherMethod body ]
]

{ #category : 'testing' }
MrgRenameFinder >> isLongEnough: aMethod [

	^ (aMethod body count: [ :character | character isSeparator not ]) >= self minimumLength
]

{ #category : 'accessing' }
MrgRenameFinder >> minimumLength [
	"How many characters that are not blank a body has at least, with its brackets."

	^ 40
]

{ #category : 'accessing' }
MrgRenameFinder >> newMethodFor: aMethod [
	"The method of the base under its new selector, or nil when nothing proves that there is one."

	| candidates |
	(self isLongEnough: aMethod) ifFalse: [ ^ nil ].
	(removed count: [ :method | self is: method like: aMethod ]) = 1 ifFalse: [ ^ nil ].
	candidates := added select: [ :method | self is: method like: aMethod ].
	^ (candidates size = 1 and: [ self hasSameArguments: candidates first as: aMethod ]) ifTrue: [ candidates first ]
]

{ #category : 'initialization' }
MrgRenameFinder >> setFrom: baseMethods to: newMethods [

	| baseKeys newKeys |
	baseKeys := baseMethods collect: [ :method | method key ] as: Set.
	newKeys := newMethods collect: [ :method | method key ] as: Set.
	removed := baseMethods reject: [ :method | newKeys includes: method key ].
	added := newMethods reject: [ :method | baseKeys includes: method key ]
]
