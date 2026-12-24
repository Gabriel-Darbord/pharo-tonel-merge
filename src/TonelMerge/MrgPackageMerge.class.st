"
I merge three versions of the files of a package, or of several packages. I see more than a merge of each file alone:

- a class that one side renamed or moved to another package, and that the other side changed;
- a method that became an extension, or that moved to another package;
- a class that both sides put in two packages, extensions of a class that is no longer there, a superclass that is no longer there;
- a method that uses a variable which the other side removed from a class above it.

A version is a dictionary, from the path of a file to its text. The files that are not the same in the three versions are needed. The others can tell me the superclass of a class that no side changed.

```smalltalk
| file base ours theirs merge |
file := [ :kind :body | ('<1s> { #name : #Foo }<l>{ #category : #all }<l>Foo %>%> bar [<l><t>^ <2s><l>]<l>' expandMacrosWith: kind with: body) ].
base := { ('A/Foo.class.st' -> (file value: 'Class' value: '1')) } asDictionary.
ours := {
	('A/Foo.class.st' -> 'Class { #name : #Foo }<l>' expandMacros).
	('B/Foo.extension.st' -> (file value: 'Extension' value: '1')) } asDictionary.
theirs := { ('A/Foo.class.st' -> (file value: 'Class' value: '2')) } asDictionary.
merge := MrgPackageMerge base: base ours: ours theirs: theirs.
{ merge hasConflicts. (merge contents at: 'B/Foo.extension.st') = (file value: 'Extension' value: '2') }
	"">>> #(false true)""
```

Ask me for:

- `conflicts`: what is left to choose, each a `MrgMergeItem` with its three sides;
- `merged`: what comes from both sides, each a `MrgMergeItem` too;
- `files`: a `MrgFileMerge` for each file that a side changed;
- `contents`: the merged files, as a version.

`fromDirectories:ours:theirs:` reads the versions from the disk, and `MrgPackageFiles` makes one from a package of this image.
"
Class {
	#name : 'MrgPackageMerge',
	#superclass : 'Object',
	#instVars : [
		'versions',
		'files',
		'markers',
		'apart',
		'finder'
	],
	#category : 'TonelMerge-Files',
	#package : 'TonelMerge',
	#tag : 'Files'
}

{ #category : 'instance creation' }
MrgPackageMerge class >> base: baseTexts ours: oursTexts theirs: theirsTexts [
	"Three dictionaries, from the path of a file to its text."

	^ self new setVersions: (MrgTriple base: baseTexts ours: oursTexts theirs: theirsTexts)
]

{ #category : 'instance creation' }
MrgPackageMerge class >> fromDirectories: baseDirectory ours: oursDirectory theirs: theirsDirectory [

	^ self
		  base: (MrgPackageFiles inDirectory: baseDirectory)
		  ours: (MrgPackageFiles inDirectory: oursDirectory)
		  theirs: (MrgPackageFiles inDirectory: theirsDirectory)
]

{ #category : 'instance creation' }
MrgPackageMerge class >> fromDirectories: baseDirectory ours: oursDirectory theirs: theirsDirectory unchanged: aBlock [
	"The directories have only the files that a side changed. The block answers the text of the file that defines another class, from its name, or nil."

	^ self new
		  setFinder: aBlock;
		  setVersions: (MrgTriple
				   base: (MrgPackageFiles inDirectory: baseDirectory)
				   ours: (MrgPackageFiles inDirectory: oursDirectory)
				   theirs: (MrgPackageFiles inDirectory: theirsDirectory));
		  yourself
]

{ #category : 'merging' }
MrgPackageMerge >> addFileWithPaths: paths [

	| texts |
	texts := MrgTriple
		         base: (paths base ifNotNil: [ :path | versions base at: path ])
		         ours: (paths ours ifNotNil: [ :path | versions ours at: path ])
		         theirs: (paths theirs ifNotNil: [ :path | versions theirs at: path ]).
	files add: (MrgFileMerge paths: paths texts: texts)
]

{ #category : 'testing' }
MrgPackageMerge >> canFollow: paths [
	"Not when both sides gave the file another path, and not when the other side has another file there."

	(apart includes: paths) ifTrue: [ ^ false ].
	paths ours = paths theirs ifTrue: [ ^ true ].
	(paths ours isNotNil and: [ paths ours ~= paths base and: [ versions theirs includesKey: paths ours ] ]) ifTrue: [ ^ false ].
	^ (paths theirs isNotNil and: [ paths theirs ~= paths base and: [ versions ours includesKey: paths theirs ] ]) not
]

{ #category : 'private' }
MrgPackageMerge >> changedPaths [

	| paths |
	paths := Set new.
	versions versions do: [ :texts | paths addAll: texts keys ].
	^ paths reject: [ :path | self isUnchanged: path ]
]

{ #category : 'checking' }
MrgPackageMerge >> checkClassesInTwoFiles [
	"Each side has the class in one file, and the merge has it in two."

	| classes |
	classes := Dictionary new.
	files do: [ :file |
			file definition ifNotNil: [ :definition |
				definition isClassOrTrait ifTrue: [ (classes at: definition name ifAbsentPut: [ OrderedCollection new ]) add: file ] ] ].
	classes keysAndValuesDo: [ :name :places |
			(places size > 1 and: [ #( ours theirs ) allSatisfy: [ :side | places anySatisfy: [ :file | (file texts side: side) isNil ] ] ])
				ifTrue: [ places do: [ :file | file becomeConflict: 'the class ' , name , ' is in ' , places size asString , ' files' ] ] ]
]

{ #category : 'checking' }
MrgPackageMerge >> checkFilesApart [

	apart do: [ :paths |
			files
				select: [ :file | file path = paths ours or: [ file path = paths theirs ] ]
				thenDo: [ :file | file becomeConflict: 'both sides renamed or moved ' , paths base ] ]
]

{ #category : 'checking' }
MrgPackageMerge >> checkMissingClasses: aSide [
	"The side removed or renamed classes. When only the other side has a file that needs one, the file cannot be loaded."

	| missing |
	missing := (self classNamesOf: #base) difference: (self classNamesOf: aSide).
	missing ifEmpty: [ ^ self ].
	files do: [ :file |
			| before |
			before := self neededNamesIn: (file definitionOf: aSide).
			(self neededNamesIn: file definition)
				detect: [ :name | (missing includes: name) and: [ (before includes: name) not ] ]
				ifFound: [ :name | self file: file needs: name removedBy: aSide ] ]
]

{ #category : 'checking' }
MrgPackageMerge >> checkPackageFiles [
	"One side removed the package. The files that only the other side has now need it."

	files select: [ :file | (file path endsWith: 'package.st') and: [ file isRemoved ] ] thenDo: [ :packageFile |
			| directory remover |
			directory := packageFile path allButLast: 'package.st' size.
			remover := packageFile texts ours ifNil: [ #ours ] ifNotNil: [ #theirs ].
			files
				detect: [ :file | (file path beginsWith: directory) and: [ file isRemoved not and: [ (file texts side: remover) isNil ] ] ]
				ifFound: [ :file | packageFile becomeConflict: 'one side removed the package, and the other has ' , file path ] ]
]

{ #category : 'choosing' }
MrgPackageMerge >> chooseAll: aSide [

	files do: [ :file | file chooseAll: aSide ]
]

{ #category : 'private' }
MrgPackageMerge >> classNamesOf: aSide [
	"The classes and traits that the side has in the files that changed. When I cannot read its version of a file, I believe it has the class of another version."

	| definitions |
	definitions := files
		               select: [ :file | (file texts side: aSide) isNotNil ]
		               thenCollect: [ :file | (file definitionOf: aSide) ifNil: [ file definitionOf: #base ] ].
	^ (definitions select: [ :each | each isNotNil and: [ each isClassOrTrait ] ]) collect: [ :each | each name ] as: Set
]

{ #category : 'accessing' }
MrgPackageMerge >> conflicts [

	^ files flatCollect: [ :file | file conflicts ]
]

{ #category : 'accessing' }
MrgPackageMerge >> contents [
	"The merged files, from their path to their text, with markers around the conflicts."

	| texts |
	texts := Dictionary new.
	versions ours keysAndValuesDo: [ :path :text | (self isUnchanged: path) ifTrue: [ texts at: path put: text ] ].
	files do: [ :file | file contents ifNotNil: [ :text | texts at: file path put: text ] ].
	^ texts
]

{ #category : 'private' }
MrgPackageMerge >> file: aFileMerge needs: aName removedBy: aSide [

	| who |
	aFileMerge hasConflicts ifTrue: [ ^ self ].
	who := aSide = #ours
		       ifTrue: [ 'we' ]
		       ifFalse: [ 'they' ].
	aFileMerge becomeConflict: ('needs the class <1s>, which <2s> removed or renamed' expandMacrosWith: aName with: who)
]

{ #category : 'accessing' }
MrgPackageMerge >> fileOf: anItem [
	"The merge of the file that this conflict or this merged thing is in."

	^ files detect: [ :file | file pieces identityIncludes: anItem ]
]

{ #category : 'accessing' }
MrgPackageMerge >> files [
	"A merge for each file that is not the same in the three versions, in the order of their paths."

	^ files
]

{ #category : 'testing' }
MrgPackageMerge >> hasConflicts [

	^ files anySatisfy: [ :file | file hasConflicts ]
]

{ #category : 'initialization' }
MrgPackageMerge >> initialize [

	super initialize.
	markers := MrgConflictMarkers new.
	finder := [ :className | self unchangedTextOf: className ]
]

{ #category : 'testing' }
MrgPackageMerge >> isUnchanged: aPath [

	^ (self textsAt: aPath) outcome = #unchanged
]

{ #category : 'accessing' }
MrgPackageMerge >> markers: aConflictMarkers [

	markers := aConflictMarkers.
	files do: [ :file | file markers: aConflictMarkers ]
]

{ #category : 'merging' }
MrgPackageMerge >> mergeFiles [
	"First the files whose path changed, then each path that is left."

	| left |
	left := self changedPaths.
	files := OrderedCollection new.
	self renamedPaths do: [ :paths |
			paths versions do: [ :path | left remove: path ifAbsent: [ ] ].
			self addFileWithPaths: paths ].
	left do: [ :path | self addFileWithPaths: ((self textsAt: path) collect: [ :text | path ]) ].
	files := files asArray sort: [ :one :other | one path <= other path ]
]

{ #category : 'accessing' }
MrgPackageMerge >> merged [
	"What is neither ours nor theirs, but was made from both."

	^ files flatCollect: [ :file | file pieces select: [ :piece | piece isMerged ] ]
]

{ #category : 'private' }
MrgPackageMerge >> neededNamesIn: aDefinition [

	aDefinition ifNil: [ ^ #(  ) ].
	^ aDefinition isExtension
		  ifTrue: [ { aDefinition name } ]
		  ifFalse: [ aDefinition neededNames ]
]

{ #category : 'private' }
MrgPackageMerge >> pairsOf: aSide [

	^ (MrgClassMatcher from: versions base to: (versions side: aSide)) pairs
]

{ #category : 'private' }
MrgPackageMerge >> pathOf: aPath in: texts pairs: pairs [
	"The path is nil when the side has no such file any more."

	^ pairs at: aPath ifAbsent: [ (texts includesKey: aPath) ifTrue: [ aPath ] ]
]

{ #category : 'merging' }
MrgPackageMerge >> renamedPaths [
	"The three paths of each file that a side has under another path. When both sides gave it another one, I leave the files apart, and note it."

	| ours theirs all |
	ours := self pairsOf: #ours.
	theirs := self pairsOf: #theirs.
	all := (ours keys , theirs keys) asSet collect: [ :path |
			       MrgTriple
				       base: path
				       ours: (self pathOf: path in: versions ours pairs: ours)
				       theirs: (self pathOf: path in: versions theirs pairs: theirs) ].
	apart := all select: [ :paths | paths hasBothSides and: [ paths outcome = #conflict ] ].
	^ all select: [ :paths | self canFollow: paths ]
]

{ #category : 'initialization' }
MrgPackageMerge >> setFinder: aBlock [

	finder := aBlock
]

{ #category : 'initialization' }
MrgPackageMerge >> setVersions: aTriple [

	versions := aTriple.
	self mergeFiles.
	MrgMethodMoves followIn: files.
	self checkFilesApart.
	self checkClassesInTwoFiles.
	self checkMissingClasses: #ours.
	self checkMissingClasses: #theirs.
	MrgRemovedVariables checkIn: self.
	self checkPackageFiles
]

{ #category : 'private' }
MrgPackageMerge >> textsAt: aPath [

	^ versions collect: [ :texts | texts at: aPath ifAbsent: [ nil ] ]
]

{ #category : 'accessing' }
MrgPackageMerge >> unchangedDefinitionOf: aName [
	"The definition of a class or a trait whose file no side changed, or nil when I do not find it or cannot read it."

	^ (finder value: aName) ifNotNil: [ :text |
			  [ (MrgTonelFile readFrom: text) definition ]
				  on: MrgTonelError
				  do: [ :error | nil ] ]
]

{ #category : 'private' }
MrgPackageMerge >> unchangedTextOf: aName [

	^ (MrgPackageFiles pathOfClass: aName in: versions ours keys) ifNotNil: [ :path |
		  (self isUnchanged: path) ifTrue: [ versions ours at: path ] ]
]

{ #category : 'accessing' }
MrgPackageMerge >> versions [
	"The three versions, each a dictionary from the path of a file to its text."

	^ versions
]
