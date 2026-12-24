"
I am a part of a Tonel file: the comment of the class, its definition, or a method. The pieces of a file, written one after the other, give the bytes of the file.

My lead is the empty lines before me. My trail is the end of my last line. What is between is my own, and it starts at the start of a line in the files that Tonel writes.

```smalltalk
| method |
method := (MrgTonelFile readFrom: 'Class { #name : #Foo }<l><l>{ #category : #a }<l>Foo %>%> bar [<l>]<l>' expandMacros) methods first.
{ method lead size. method trail size. method ownText lines }
	"">>> #(1 1 #('{ #category : #a }' 'Foo >> bar [' ']'))""
```
"
Class {
	#name : 'MrgTonelPiece',
	#superclass : 'Object',
	#instVars : [
		'lead',
		'trail'
	],
	#category : 'TonelMerge-Reading',
	#package : 'TonelMerge',
	#tag : 'Reading'
}

{ #category : 'accessing' }
MrgTonelPiece >> contents [

	^ String streamContents: [ :stream | self writeOn: stream ]
]

{ #category : 'initialization' }
MrgTonelPiece >> initialize [

	super initialize.
	lead := ''.
	trail := ''
]

{ #category : 'accessing' }
MrgTonelPiece >> lead [

	^ lead
]

{ #category : 'accessing' }
MrgTonelPiece >> lead: aString [

	lead := aString
]

{ #category : 'accessing' }
MrgTonelPiece >> lines [
	"The text with the end of its last line."

	^ self ownText , trail
]

{ #category : 'accessing' }
MrgTonelPiece >> ownText [
	"The text without the empty lines before and the end of the last line."

	^ String streamContents: [ :stream | self writeOwnTextOn: stream ]
]

{ #category : 'accessing' }
MrgTonelPiece >> trail [

	^ trail
]

{ #category : 'accessing' }
MrgTonelPiece >> trail: aString [

	trail := aString
]

{ #category : 'writing' }
MrgTonelPiece >> writeOn: aStream [

	aStream nextPutAll: lead.
	self writeOwnTextOn: aStream.
	aStream nextPutAll: trail
]

{ #category : 'writing' }
MrgTonelPiece >> writeOwnTextOn: aStream [

	self subclassResponsibility
]
