"
I look at the methods that are not in the same file in the three versions: a method of a class that became an extension, or an extension that moved to another package. `MrgPackageMerge` gives me the merges of its files, where such a method is removed from one file and added to another.

- One side moved the method and the other changed it: the change goes with the method.
- One side moved it and the other removed it: a conflict in the new file.
- Both sides put it in two files: a conflict in each, so that it is not there twice. One of them can be a method with a new name.
- One side moved it and also gave it another name in the old file, and the other changed it: a conflict in the new file. There is none when all the method in the new file does is to call the new name: then it is another method.

I change the merges of the files, and I answer nothing.

```smalltalk
| method ours theirs |
method := 'Extension { #name : #Foo }<l>Foo %>%> bar [<l><t>^ 1<l>]<l>' expandMacros.
ours := { ('A/Foo.extension.st' -> method) } asDictionary.
theirs := { ('B/Foo.extension.st' -> method) } asDictionary.
(MrgPackageMerge base: Dictionary new ours: ours theirs: theirs) conflicts collect: [ :each | each reason ]
	"">>> #('put in two files: A/Foo.extension.st and B/Foo.extension.st' 'put in two files: A/Foo.extension.st and B/Foo.extension.st')""
```
"
Class {
	#name : 'MrgMethodMoves',
	#superclass : 'Object',
	#instVars : [
		'places'
	],
	#category : 'TonelMerge-Files',
	#package : 'TonelMerge',
	#tag : 'Files'
}

{ #category : 'running' }
MrgMethodMoves class >> followIn: fileMerges [

	self new followIn: fileMerges
]

{ #category : 'private' }
MrgMethodMoves >> carry: aKey places: files [
	"Both sides have the method, and one side at least moved it. All the changes go in the new place. When they went to a method with a new name already, nobody knows which of the two gets them, unless the method in the new place only calls the one with the new name."

	| target merge old |
	old := files base tonel methodAt: aKey.
	target := files base == files ours
		          ifTrue: [ files theirs ]
		          ifFalse: [ files ours ].
	merge := MrgMethodMerge versions: (self versionsOf: aKey places: files).
	old newSelector ifNotNil: [ :selector |
			(self is: (target tonel methodAt: aKey) onlyACallOf: selector) ifTrue: [ ^ self ].
			merge becomeConflict: 'moved here, and also given another name in ' , files base path ].
	target tonel replace: (target tonel methodAt: aKey) with: merge.
	old outcome = #conflict ifFalse: [ ^ self ].
	old
		mergedInto: nil;
		becomeMerged: 'its change is in ' , target path.
	merge isConflict ifFalse: [ merge becomeMerged: 'one side changed it in ' , files base path , ', the other moved it here' ]
]

{ #category : 'private' }
MrgMethodMoves >> checkRemoval: aKey places: files [
	"One side does not have the method any more. When the other moved it, this is a conflict in the new place."

	| target merge |
	target := files ours ifNil: [ files theirs ].
	target == files base ifTrue: [ ^ self ].
	merge := MrgMethodMerge versions: (self versionsOf: aKey places: files).
	merge becomeConflict:
		(files ours ifNil: [ 'removed by us, moved by them from ' ] ifNotNil: [ 'moved by us, removed by them from ' ])
		, files base path.
	target tonel replace: (target tonel methodAt: aKey) with: merge
]

{ #category : 'private' }
MrgMethodMoves >> findPlacesIn: fileMerges [
	"For each method, the file it is in on each side. A side that has it twice was wrong before me: I leave this method alone."

	| found twice |
	found := Dictionary new.
	twice := Set new.
	self methodsIn: fileMerges do: [ :key :side :file |
			| sides |
			sides := found at: key ifAbsentPut: [ Dictionary new ].
			(sides includesKey: side) ifTrue: [ twice add: key ].
			sides at: side put: file ].
	twice do: [ :key | found removeKey: key ].
	places := found collect: [ :sides |
			          MrgTriple
				          base: (sides at: #base ifAbsent: [ nil ])
				          ours: (sides at: #ours ifAbsent: [ nil ])
				          theirs: (sides at: #theirs ifAbsent: [ nil ]) ]
]

{ #category : 'running' }
MrgMethodMoves >> follow: aKey places: files [

	(files hasBothSides and: [ files ours ~~ files theirs and: [ files base ~~ files ours and: [ files base ~~ files theirs ] ] ])
		ifTrue: [ ^ self separate: aKey places: files ].
	files base ifNil: [ ^ self ].
	(self isRenamed: aKey places: files) ifTrue: [ ^ self ].
	files hasBothSides ifFalse: [ ^ self checkRemoval: aKey places: files ].
	self carry: aKey places: files
]

{ #category : 'running' }
MrgMethodMoves >> followIn: fileMerges [

	self findPlacesIn: fileMerges.
	places keysAndValuesDo: [ :key :triple |
		((triple versions copyWithout: nil) as: IdentitySet) size > 1 ifTrue: [ self follow: key allButFirst places: triple ] ].
	MrgRenamedMoves followIn: places
]

{ #category : 'testing' }
MrgMethodMoves >> is: aMethodMerge onlyACallOf: aSelector [
	"Only one side has the method in this file."

	| method |
	method := aMethodMerge versions versions detect: [ :each | each isNotNil ].
	^ (MrgMethodCode on: method source) onlyCalls: aSelector
]

{ #category : 'testing' }
MrgMethodMoves >> isRenamed: aKey places: files [
	"Answer whether the method is not the old one in a new place: in its file, a side gave this name to a method that had another one. Then the merge of the file has a base for it, though the base has no such method there."

	^ files versions allButFirst anySatisfy: [ :file |
		  file isNotNil and: [ file ~~ files base and: [ (file tonel methodAt: aKey) versions base isNotNil ] ] ]
]

{ #category : 'private' }
MrgMethodMoves >> methodsIn: fileMerges do: aBlock [
	"Give the key of each method with its class, a side that has it, and the file. I ask the versions of the files, because the merge of a renamed method shows it in versions that do not have it."

	fileMerges select: [ :file | file tonel isNotNil ] thenDo: [ :file |
			#( base ours theirs ) do: [ :side |
					(file tonel files side: side) ifNotNil: [ :version |
						version methods do: [ :method | aBlock value: { file tonel name } , method key value: side value: file ] ] ] ]
]

{ #category : 'private' }
MrgMethodMoves >> separate: aKey places: files [

	files versions allButFirst do: [ :file |
		(file tonel methodAt: aKey) becomeConflict: 'put in two files: ' , files ours path , ' and ' , files theirs path ]
]

{ #category : 'private' }
MrgMethodMoves >> version: aSide of: aKey in: aFileMerge [

	^ aFileMerge ifNotNil: [ :file | (file tonel methodAt: aKey) versions side: aSide ]
]

{ #category : 'private' }
MrgMethodMoves >> versionsOf: aKey places: files [

	^ MrgTriple
		  base: (self version: #base of: aKey in: files base)
		  ours: (self version: #ours of: aKey in: files ours)
		  theirs: (self version: #theirs of: aKey in: files theirs)
]
