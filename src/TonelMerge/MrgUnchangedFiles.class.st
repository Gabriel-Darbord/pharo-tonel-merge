"
I am the Tonel files of a project that no side of a merge changed. They are not merged, but they say what a class inherits, and who else has a method with some selector. I read a file only when somebody needs it.

```smalltalk
| texts files |
texts := { ('A/Foo.class.st' -> 'Class { #name : #Foo }<l>Foo %>%> bar [ ^ self zork ]<l>' expandMacros) } asDictionary.
files := MrgUnchangedFiles paths: texts keys read: [ :path | texts at: path ].
{ (files textOfClass: 'Foo') = texts anyOne. files textOfClass: 'Bar'. (files filesWith: 'zork') first key }
	"">>> #(true nil 'A/Foo.class.st')""
```
"
Class {
	#name : 'MrgUnchangedFiles',
	#superclass : 'Object',
	#instVars : [
		'paths',
		'reader',
		'texts'
	],
	#category : 'TonelMerge-Files',
	#package : 'TonelMerge',
	#tag : 'Files'
}

{ #category : 'instance creation' }
MrgUnchangedFiles class >> paths: aCollection read: aBlock [
	"The block answers the text of the file at a path, or nil."

	^ self new setPaths: aCollection reader: aBlock
]

{ #category : 'accessing' }
MrgUnchangedFiles >> definitionOf: aName [
	"The definition of the class or the trait, or nil when I do not find it or cannot read it."

	^ (self textOfClass: aName) ifNotNil: [ :text |
			  [ (MrgTonelFile readFrom: text) definition ]
				  on: MrgTonelError
				  do: [ :error | nil ] ]
]

{ #category : 'accessing' }
MrgUnchangedFiles >> filesWith: aString [
	"The files with this text in them, each as path -> file. A file that I cannot read is left out."

	| found |
	found := OrderedCollection new.
	paths do: [ :path |
			(self textAt: path) ifNotNil: [ :text |
					(text includesSubstring: aString) ifTrue: [
							[ found add: path -> (MrgTonelFile readFrom: text) ]
								on: MrgTonelError
								do: [ :error | error return ] ] ] ].
	^ found
]

{ #category : 'accessing' }
MrgUnchangedFiles >> paths [

	^ paths
]

{ #category : 'initialization' }
MrgUnchangedFiles >> setPaths: aCollection reader: aBlock [

	paths := aCollection.
	reader := aBlock.
	texts := Dictionary new
]

{ #category : 'private' }
MrgUnchangedFiles >> textAt: aPath [
	"It can be nil: the file is no longer there."

	^ texts at: aPath ifAbsentPut: [ reader value: aPath ]
]

{ #category : 'accessing' }
MrgUnchangedFiles >> textOfClass: aName [
	"The file that defines the class or the trait, or nil."

	^ (MrgPackageFiles pathOfClass: aName in: paths) ifNotNil: [ :path | self textAt: path ]
]
