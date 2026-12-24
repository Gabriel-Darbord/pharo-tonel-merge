"
I am the Tonel files of a project that no side of a merge changed. They are not merged, but they say what a class inherits, and who else has a method with some selector. A project can have thousands of them, so I read a file only when somebody needs it, and I keep what I found.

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
		'texts',
		'files',
		'filesByString',
		'pathsByName'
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

	^ (self pathOfClass: aName) ifNotNil: [ :path | (self fileAt: path) ifNotNil: [ :file | file definition ] ]
]

{ #category : 'private' }
MrgUnchangedFiles >> fileAt: aPath [
	"It is nil when the file is no longer there, or cannot be read."

	^ files at: aPath ifAbsentPut: [
			  (self textAt: aPath) ifNotNil: [ :text |
					  [ MrgTonelFile readFrom: text ]
						  on: MrgTonelError
						  do: [ :error | nil ] ] ]
]

{ #category : 'accessing' }
MrgUnchangedFiles >> filesWith: aString [
	"The files with this text in them, each as path -> file. A file that I cannot read is left out."

	^ filesByString at: aString ifAbsentPut: [ self findFilesWith: aString ]
]

{ #category : 'private' }
MrgUnchangedFiles >> findFilesWith: aString [

	| found |
	found := OrderedCollection new.
	paths do: [ :path |
			(self textAt: path) ifNotNil: [ :text |
				(text includesSubstring: aString) ifTrue: [ (self fileAt: path) ifNotNil: [ :file | found add: path -> file ] ] ] ].
	^ found
]

{ #category : 'private' }
MrgUnchangedFiles >> pathOfClass: aName [
	"Tonel names the file as the class."

	| names |
	names := self pathsByName.
	^ names at: aName , '.class.st' ifAbsent: [ names at: aName , '.trait.st' ifAbsent: [ nil ] ]
]

{ #category : 'accessing' }
MrgUnchangedFiles >> paths [

	^ paths
]

{ #category : 'private' }
MrgUnchangedFiles >> pathsByName [

	^ pathsByName ifNil: [
			  pathsByName := Dictionary new.
			  paths do: [ :path | pathsByName at: (path copyAfterLast: $/) ifAbsentPut: path ].
			  "A file that is in no package is the last choice. For it, the name above is empty."
			  paths reject: [ :path | path includes: $/ ] thenDo: [ :path | pathsByName at: path ifAbsentPut: path ].
			  pathsByName ]
]

{ #category : 'initialization' }
MrgUnchangedFiles >> setPaths: aCollection reader: aBlock [

	paths := aCollection.
	reader := aBlock.
	texts := Dictionary new.
	files := Dictionary new.
	filesByString := Dictionary new
]

{ #category : 'private' }
MrgUnchangedFiles >> textAt: aPath [
	"It can be nil: the file is no longer there."

	^ texts at: aPath ifAbsentPut: [ reader value: aPath ]
]

{ #category : 'accessing' }
MrgUnchangedFiles >> textOfClass: aName [
	"The file that defines the class or the trait, or nil."

	^ (self pathOfClass: aName) ifNotNil: [ :path | self textAt: path ]
]
