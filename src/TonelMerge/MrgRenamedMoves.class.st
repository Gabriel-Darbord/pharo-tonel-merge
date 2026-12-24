"
I look at the methods that a side gave another selector and also put in another file. `MrgTonelMerge` follows a new selector in one file, and `MrgMethodMoves` follows a method that keeps its selector. `MrgMethodMoves` uses me after its own work, and gives me the files that each method is in.

`MrgRenameFinder` says which method is the old one: the body and the arguments are the same, and no other method that the side removed from the class, or added to it, has this body.

- The other side changed the method where it was: the change goes with the method.
- The other side removed it, moved it or gave it a third name: a conflict in the new file.

I change the merges of the files, and I answer nothing.

```smalltalk
| method base ours theirs merge |
method := [ :kind :selector :number |
          '<1s> { #name : #Foo }<l>Foo %>%> <2s> [<l><t>^ self theSumOfAllThings<l><t><t>+ self theOtherThings<l><t><t>+ <3p><l>]<l>' expandMacrosWith: kind with: selector with: number ].
base := { ('A/Foo.extension.st' -> (method value: 'Extension' value: 'old' value: 1)) } asDictionary.
ours := { ('A/Foo.extension.st' -> (method value: 'Extension' value: 'old' value: 2)) } asDictionary.
theirs := { ('B/Foo.extension.st' -> (method value: 'Extension' value: 'new' value: 1)) } asDictionary.
merge := MrgPackageMerge base: base ours: ours theirs: theirs.
{ merge hasConflicts. merge contents keys. (merge contents at: 'B/Foo.extension.st') = (method value: 'Extension' value: 'new' value: 2) }
	"">>> #(false #('B/Foo.extension.st') true)""
```
"
Class {
	#name : 'MrgRenamedMoves',
	#superclass : 'Object',
	#instVars : [
		'places',
		'finders'
	],
	#category : 'TonelMerge-Files',
	#package : 'TonelMerge',
	#tag : 'Files'
}

{ #category : 'running' }
MrgRenamedMoves class >> followIn: places [
	"The places are a dictionary: from the name of a class with the key of a method to the three files that have the method."

	self new
		setPlaces: places;
		follow
]

{ #category : 'private' }
MrgRenamedMoves >> carry: aKey to: aMethod by: aSide [
	"When both sides have the new selector, or when it is in the old file, the method was merged already."

	| files newFiles newKey other |
	files := places at: aKey.
	newKey := { aKey first } , aMethod key.
	newFiles := places at: newKey.
	(newFiles hasBothSides or: [ (newFiles side: aSide) == files base ]) ifTrue: [ ^ self ].
	other := files side: (self otherThan: aSide).
	other == files base
		ifTrue: [ self carryChangeOf: aKey to: newKey by: aSide ]
		ifFalse: [ self checkRemoval: aKey newKey: newKey by: aSide ]
]

{ #category : 'private' }
MrgRenamedMoves >> carryChangeOf: aKey to: newKey by: aSide [

	| old target new merge |
	old := self mergeOf: aKey in: (places at: aKey) base.
	old hasOtherDeclaration ifTrue: [ ^ self ].
	target := (places at: newKey) side: aSide.
	new := self mergeOf: newKey in: target.
	merge := old renamedTo: (new versions side: aSide) by: aSide.
	merge isConflict ifFalse: [
			merge becomeMerged:
				'one side changed ' , old label , ' in ' , (places at: aKey) base path , ', the other gave it this name and moved it here' ].
	target tonel replace: new with: merge.
	old becomeRenamedTo: (merge versions side: aSide)
]

{ #category : 'private' }
MrgRenamedMoves >> checkRemoval: aKey newKey: newKey by: aSide [
	"The other side does not have the method in the old file any more."

	| files old target new merge |
	files := places at: aKey.
	old := self mergeOf: aKey in: files base.
	target := (places at: newKey) side: aSide.
	new := self mergeOf: newKey in: target.
	merge := old renamedTo: (new versions side: aSide) by: aSide.
	merge becomeConflict: (String streamContents: [ :stream |
				 stream
					 << (aSide = #ours
							  ifTrue: [ 'renamed and moved by us, ' ]
							  ifFalse: [ 'renamed and moved by them, ' ]);
					 << ((files side: (self otherThan: aSide)) ifNil: [ 'removed or renamed by ' ] ifNotNil: [ 'moved by ' ]);
					 << (aSide = #ours
							  ifTrue: [ 'them' ]
							  ifFalse: [ 'us' ]);
					 << ': it was ';
					 << old label;
					 << ' in ';
					 << files base path ]).
	target tonel replace: new with: merge
]

{ #category : 'private' }
MrgRenamedMoves >> finderFor: aClassName by: aSide [

	^ finders
		  at: {
				  aClassName.
				  aSide }
		  ifAbsentPut: [
				  MrgRenameFinder
					  fromMethods: (self methodsOf: aClassName onlyIn: #base notIn: aSide)
					  to: (self methodsOf: aClassName onlyIn: aSide notIn: #base) ]
]

{ #category : 'running' }
MrgRenamedMoves >> follow [

	#( ours theirs ) do: [ :side |
			places keys
				select: [ :key | (places at: key) in: [ :files | files base isNotNil and: [ (files side: side) isNil ] ] ]
				thenDo: [ :key | self follow: key by: side ] ]
]

{ #category : 'running' }
MrgRenamedMoves >> follow: aKey by: aSide [
	"The side does not have the method any more. Nothing is to do when the other side left the method as it was."

	| old |
	old := self mergeOf: aKey in: (places at: aKey) base.
	(old newSelector isNotNil or: [ old outcome = aSide ]) ifTrue: [ ^ self ].
	((self finderFor: aKey first by: aSide) newMethodFor: old versions base) ifNotNil: [ :method |
		self carry: aKey to: method by: aSide ]
]

{ #category : 'accessing' }
MrgRenamedMoves >> mergeOf: aKey in: aFileMerge [

	^ aFileMerge tonel methodAt: aKey allButFirst
]

{ #category : 'private' }
MrgRenamedMoves >> methodsOf: aClassName onlyIn: aSide notIn: anotherSide [
	"The methods of the class in all its files."

	| methods |
	methods := OrderedCollection new.
	places keysAndValuesDo: [ :key :files |
			(key first = aClassName and: [ (files side: aSide) isNotNil and: [ (files side: anotherSide) isNil ] ]) ifTrue: [
				methods add: ((self mergeOf: key in: (files side: aSide)) versions side: aSide) ] ].
	^ methods
]

{ #category : 'accessing' }
MrgRenamedMoves >> otherThan: aSide [

	^ aSide = #ours
		  ifTrue: [ #theirs ]
		  ifFalse: [ #ours ]
]

{ #category : 'initialization' }
MrgRenamedMoves >> setPlaces: aDictionary [

	places := aDictionary.
	finders := Dictionary new
]
