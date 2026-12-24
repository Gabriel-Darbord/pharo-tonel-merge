"
I test what can only be seen with all the files of a package. My helpers write a file from its kind, its class and its methods.
"
Class {
	#name : 'MrgPackageMergeTest',
	#superclass : 'TestCase',
	#category : 'TonelMerge-Tests-Tests',
	#package : 'TonelMerge-Tests',
	#tag : 'Tests'
}

{ #category : 'helpers' }
MrgPackageMergeTest >> assertConflict: base with: ours and: theirs in: paths [
	"The paths of the files that have a conflict."

	{
		(self merge: base with: ours and: theirs).
		(self merge: base with: theirs and: ours) } do: [ :merge |
		self assert: (merge files select: [ :file | file hasConflicts ] thenCollect: [ :file | file path ]) equals: paths ]
]

{ #category : 'helpers' }
MrgPackageMergeTest >> assertMerge: base with: ours and: theirs gives: expected [
	"The result is the same when the sides change places."

	{
		(self merge: base with: ours and: theirs).
		(self merge: base with: theirs and: ours) } do: [ :merge |
			self assertEmpty: merge conflicts.
			self assert: merge contents equals: expected asDictionary ]
]

{ #category : 'helpers' }
MrgPackageMergeTest >> assertRenameOf: old changedTo: changed keeping: kept is: aBoolean [
	"They give the method another name, and have the old name in another file, with the body that is kept. We changed the body. The boolean says if this is a conflict."

	| base ours theirs |
	base := { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('helpText' -> old) })) }.
	ours := { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('helpText' -> changed) })) }.
	theirs := {
		          ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('description' -> old) })).
		          ('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('helpText' -> kept) })) }.
	{
		(self merge: base with: ours and: theirs).
		(self merge: base with: theirs and: ours) } do: [ :merge | self assert: kept -> merge hasConflicts equals: kept -> aBoolean ]
]

{ #category : 'helpers' }
MrgPackageMergeTest >> class: aName in: aPackage methods: associations [

	^ self
		  class: aName
		  superclass: 'Object'
		  in: aPackage
		  methods: associations
]

{ #category : 'helpers' }
MrgPackageMergeTest >> class: aName superclass: superclassName in: aPackage methods: associations [

	^ ('Class {<l><t>#name : ''<1s>'',<l><t>#superclass : ''<2s>'',<l><t>#category : ''<3s>'',<l><t>#package : ''<3s>''<l>}<l>'
		   expandMacrosWith: aName
		   with: superclassName
		   with: aPackage) , (self methods: associations of: aName protocol: 'all')
]

{ #category : 'helpers' }
MrgPackageMergeTest >> class: aName superclass: superclassName variables: names methods: associations [

	^ ('Class {<l><t>#name : ''<1s>'',<l><t>#superclass : ''<2s>'',<l><t>#instVars : [<l><3s><l><t>],<l><t>#category : ''A'',<l><t>#package : ''A''<l>}<l>'
		   expandMacrosWith: aName
		   with: superclassName
		   with: (',<l>' expandMacros join: (names collect: [ :each | '<t><t>''<1s>''' expandMacrosWith: each ])))
	  , (self methods: associations of: aName protocol: 'all')
]

{ #category : 'helpers' }
MrgPackageMergeTest >> extensionOf: aName in: aPackage methods: associations [

	^ ('Extension { #name : ''<1s>'' }<l>' expandMacrosWith: aName) , (self methods: associations of: aName protocol: '*' , aPackage)
]

{ #category : 'helpers' }
MrgPackageMergeTest >> longMethods [
	"Enough code to know a class again under another name."

	^ {
		  ('area' -> '^ self width * self height + self border').
		  ('ratio' -> '^ self width / self height') }
]

{ #category : 'helpers' }
MrgPackageMergeTest >> merge: base with: ours and: theirs [
	"Each a list of path -> text."

	^ MrgPackageMerge base: base asDictionary ours: ours asDictionary theirs: theirs asDictionary
]

{ #category : 'helpers' }
MrgPackageMergeTest >> methods: associations of: aName protocol: aProtocol [

	^ String streamContents: [ :stream |
			  associations do: [ :each |
					  stream << ('<l>{ #category : ''<1s>'' }<l><2s> %>%> <3s> [<l><t><4s><l>]<l>'
						   expandMacrosWith: aProtocol
						   with: aName
						   with: each key
						   with: each value) ] ]
]

{ #category : 'tests - classes' }
MrgPackageMergeTest >> testAddClassInTwoPackages [

	self
		assertConflict: {  }
		with: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })) }
		and: { ('B/Foo.class.st' -> (self class: 'Foo' in: 'B' methods: {  })) }
		in: #( 'A/Foo.class.st' 'B/Foo.class.st' )
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testAddMethodAsExtensionAndInClass [

	self
		assertConflict: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })) }
		with: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ 0') })) }
		and: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 0') })) }
		in: #( 'A/Foo.class.st' 'B/Foo.extension.st' )
]

{ #category : 'tests - classes' }
MrgPackageMergeTest >> testAddTheSameClassWithoutMethods [

	| files |
	files := { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })) }.
	self
		assertMerge: {  }
		with: files
		and: files
		gives: files
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testExtensionBecomesMethodAndChanges [
	"The file of the extensions is empty then, and goes away."

	self
		assertMerge: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ 0') })) }
		with: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 0') })) }
		and: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ 1') })) }
		gives: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 1') })) }
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testMethodBecomesExtensionAndChanges [

	self
		assertMerge: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 0') })) }
		with: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ 0') })) }
		and: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 1') })) }
		gives: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ 1') })) }
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testMoveAndChangeTheSameLine [
	"There is one conflict, in the new file."

	self
		assertConflict: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 0') })) }
		with: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ 2') })) }
		and: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 1') })) }
		in: #( 'B/Foo.extension.st' )
]

{ #category : 'tests - classes' }
MrgPackageMergeTest >> testMoveClassToAnotherPackageAndChange [

	self
		assertMerge: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 0') })) }
		with: { ('B/Foo.class.st' -> (self class: 'Foo' in: 'B' methods: { ('m' -> '^ 0') })) }
		and: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {
					  ('m' -> '^ 1').
					  ('n' -> '^ 2') })) }
		gives: { ('B/Foo.class.st' -> (self class: 'Foo' in: 'B' methods: {
					  ('m' -> '^ 1').
					  ('n' -> '^ 2') })) }
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testMoveToTwoPackages [

	| base ours theirs merge |
	base := { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 0') })) }.
	ours := {
		        ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
		        ('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ 0') })) }.
	theirs := {
		          ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
		          ('C/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'C' methods: { ('m' -> '^ 0') })) }.
	self
		assertConflict: base
		with: ours
		and: theirs
		in: #( 'B/Foo.extension.st' 'C/Foo.extension.st' ).
	merge := self merge: base with: ours and: theirs.
	merge chooseAll: #theirs.
	self assert: merge contents equals: theirs asDictionary
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testMoveWhatTheOtherRemoved [

	self
		assertConflict: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 0') })) }
		with: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ 0') })) }
		and: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })) }
		in: #( 'B/Foo.extension.st' )
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testMovedMethodIsReported [

	| merge |
	merge := self
		         merge: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 0') })) }
		         with: {
				         ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				         ('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ 0') })) }
		         and: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 1') })) }.
	self assert: (merge merged collect: [ :each | (merge fileOf: each) path -> each reason ]) equals: {
			('A/Foo.class.st' -> 'its change is in B/Foo.extension.st').
			('B/Foo.extension.st' -> 'one side changed it in A/Foo.class.st, the other moved it here') }
]

{ #category : 'tests - packages' }
MrgPackageMergeTest >> testPackageOfThisImage [

	| files changed merge |
	files := MrgPackageFiles ofPackageNamed: 'TextMerge'.
	self assert: (files includesKey: 'TextMerge/package.st').
	changed := files copy.
	changed at: 'TextMerge/MrgPatchError.class.st' put: (files at: 'TextMerge/MrgPatchError.class.st') , String lf.
	merge := MrgPackageMerge base: files ours: files theirs: changed.
	self assert: merge files size equals: 1.
	self assert: merge contents equals: changed
]

{ #category : 'tests - packages' }
MrgPackageMergeTest >> testReadDirectories [

	| root text |
	root := FileSystem memory root.
	text := self class: 'Foo' in: 'A' methods: {  }.
	(root / 'one' / 'src' / 'A') ensureCreateDirectory.
	root / 'one' / 'src' / 'A' / 'Foo.class.st' writeStreamDo: [ :stream | stream nextPutAll: text ].
	root / 'one' / 'src' / 'A' / 'readme.txt' writeStreamDo: [ :stream | stream nextPutAll: 'no' ].
	self
		assert: (MrgPackageMerge fromDirectories: root / 'none' ours: root / 'one' theirs: root / 'none') contents
		equals: { ('src/A/Foo.class.st' -> text) } asDictionary
]

{ #category : 'tests - classes' }
MrgPackageMergeTest >> testRemoveClassAndChangeIt [

	| base theirs merge |
	base := { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 0') })) }.
	theirs := { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 1') })) }.
	self
		assertConflict: base
		with: {  }
		and: theirs
		in: #( 'A/Foo.class.st' ).
	merge := self merge: base with: {  } and: theirs.
	self assert: merge contents equals: theirs asDictionary.
	merge chooseAll: #ours.
	self assertEmpty: merge contents
]

{ #category : 'tests - classes' }
MrgPackageMergeTest >> testRemoveClassThatTheOtherExtends [

	self
		assertConflict: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })) }
		with: {  }
		and: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ 0') })) }
		in: #( 'B/Foo.extension.st' )
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRemoveExtensionsAndChangeOne [

	self
		assertConflict: { ('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: {
					  ('m' -> '^ 0').
					  ('n' -> '^ 0') })) }
		with: {  }
		and: { ('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: {
					  ('m' -> '^ 1').
					  ('n' -> '^ 0') })) }
		in: #( 'B/Foo.extension.st' )
]

{ #category : 'tests - packages' }
MrgPackageMergeTest >> testRemovePackageWhereTheOtherAdds [

	| packageFile |
	packageFile := 'A/package.st' -> 'Package { #name : ''A'' }<l>' expandMacros.
	self
		assertConflict: {
				packageFile.
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })) }
		with: {  }
		and: {
				packageFile.
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				('A/New.class.st' -> (self class: 'New' in: 'A' methods: {  })) }
		in: #( 'A/package.st' )
]

{ #category : 'tests - classes' }
MrgPackageMergeTest >> testRenameClassAndChange [

	self
		assertMerge: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: self longMethods)) }
		with: { ('A/Bar.class.st' -> (self class: 'Bar' in: 'A' methods: self longMethods)) }
		and: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: self longMethods , { ('z' -> '^ 1') })) }
		gives: { ('A/Bar.class.st' -> (self class: 'Bar' in: 'A' methods: self longMethods , { ('z' -> '^ 1') })) }
]

{ #category : 'tests - classes' }
MrgPackageMergeTest >> testRenameClassInTwoWays [

	self
		assertConflict: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: self longMethods)) }
		with: { ('A/Bar.class.st' -> (self class: 'Bar' in: 'A' methods: self longMethods)) }
		and: { ('A/Zork.class.st' -> (self class: 'Zork' in: 'A' methods: self longMethods)) }
		in: #( 'A/Bar.class.st' 'A/Zork.class.st' )
]

{ #category : 'tests - classes' }
MrgPackageMergeTest >> testRenameClassThatTheOtherInheritsFrom [

	| merge base ours theirs |
	base := { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: self longMethods)) }.
	ours := { ('A/Bar.class.st' -> (self class: 'Bar' in: 'A' methods: self longMethods)) }.
	theirs := {
		          ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: self longMethods)).
		          ('A/Sub.class.st' -> (self
			            class: 'Sub'
			            superclass: 'Foo'
			            in: 'A'
			            methods: {  })) }.
	self
		assertConflict: base
		with: ours
		and: theirs
		in: #( 'A/Sub.class.st' ).
	merge := self merge: base with: ours and: theirs.
	self assert: merge conflicts first reason equals: 'needs the class Foo, which we removed or renamed'
]

{ #category : 'tests - classes' }
MrgPackageMergeTest >> testRenameClassWithItsExtensions [

	self
		assertMerge: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: self longMethods)).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ 0') })) }
		with: {
				('A/Bar.class.st' -> (self class: 'Bar' in: 'A' methods: self longMethods)).
				('B/Bar.extension.st' -> (self extensionOf: 'Bar' in: 'B' methods: { ('m' -> '^ 0') })) }
		and: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: self longMethods)).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ 1') })) }
		gives: {
				('A/Bar.class.st' -> (self class: 'Bar' in: 'A' methods: self longMethods)).
				('B/Bar.extension.st' -> (self extensionOf: 'Bar' in: 'B' methods: { ('m' -> '^ 1') })) }
]

{ #category : 'tests - classes' }
MrgPackageMergeTest >> testRenameClassWithTheNameOfAnother [
	"The other side has another class with the new name."

	self
		assertConflict: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: self longMethods)) }
		with: { ('A/Bar.class.st' -> (self class: 'Bar' in: 'A' methods: self longMethods)) }
		and: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: self longMethods , { ('z' -> '^ 1') })).
				('A/Bar.class.st' -> (self class: 'Bar' in: 'A' methods: { ('area' -> '^ 0') })) }
		in: #( 'A/Bar.class.st' 'A/Foo.class.st' )
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRenameMethodAndAddTheNewNameAsExtension [
	"We gave the method a new name. They changed its body, and added another method with this name in another file."

	| old changed |
	old := '^ self totalWidthWithMargins * self totalHeightWithMargins<l><t><t>+ self border' expandMacros.
	changed := old copyReplaceAll: 'border' with: 'padding'.
	self
		assertConflict: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> old) })) }
		with: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('surface' -> old) })) }
		and: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> changed) })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('surface' -> '^ 42') })) }
		in: #( 'A/Foo.class.st' 'B/Foo.extension.st' )
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRenameMethodAndCopyItAsExtension [
	"They have the old body twice: under a new name, and under the old name in another file. Nobody knows which one gets our change."

	| old changed |
	old := '^ self totalWidthWithMargins * self totalHeightWithMargins<l><t><t>+ self border' expandMacros.
	changed := old copyReplaceAll: 'border' with: 'padding'.
	self
		assertConflict: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> old) })) }
		with: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> changed) })) }
		and: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('surface' -> old) })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('area' -> old) })) }
		in: #( 'B/Foo.extension.st' )
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRenameMethodAndCopyItAsExtensionWithAnotherProtocol [
	"As above, but we changed the protocol too. An extension always has another one, and this must not hide that it has the old body."

	| old changed |
	old := '^ self totalWidthWithMargins * self totalHeightWithMargins<l><t><t>+ self border' expandMacros.
	changed := old copyReplaceAll: 'border' with: 'padding'.
	self
		assertConflict: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> old) })) }
		with: { ('A/Foo.class.st'
			 -> ((self class: 'Foo' in: 'A' methods: { ('area' -> changed) }) copyReplaceAll: '''all''' with: '''computing''')) }
		and: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('surface' -> old) })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('area' -> old) })) }
		in: #( 'B/Foo.extension.st' )
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRenameMethodAndDeprecateTheOldName [
	"The deprecated method is often in a package of its own."

	| old changed deprecation |
	old := '^ ''Choose the file to open, then press the button.'''.
	changed := '^ ''Choose a folder to open, then press the button.'''.
	deprecation := 'self deprecated: ''Use description'' transformWith: ''`@a helpText'' -> ''`@a description''. '.
	self
		assertRenameOf: old
		changedTo: changed
		keeping: deprecation , '^ self description'
		is: false.
	self
		assertRenameOf: old
		changedTo: changed
		keeping: deprecation , old
		is: true.
	self
		assertRenameOf: old
		changedTo: changed
		keeping: 'self border. ^ self description'
		is: true
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRenameMethodAndKeepTheOldNameAsExtension [
	"They gave the method a new name, and the old name is now an extension that calls it. We changed the body."

	| old changed |
	old := '^ self totalWidthWithMargins * self totalHeightWithMargins<l><t><t>+ self border' expandMacros.
	changed := old copyReplaceAll: 'border' with: 'padding'.
	self
		assertMerge: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> old) })) }
		with: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> changed) })) }
		and: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('surface' -> old) })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('area' -> '^ self surface') })) }
		gives: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('surface' -> changed) })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('area' -> '^ self surface') })) }
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRenameMethodAndMoveInTwoWays [
	"Two methods have the body in the new places: nobody knows which one is the old one."

	| old changed |
	old := '^ self width * self height + self border * self borderWidth'.
	changed := '^ self width * self height + self border * self thickness'.
	self
		assertConflict: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> old) })) }
		with: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> changed) })) }
		and: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: {
						  ('extent' -> old).
						  ('surface' -> old) })) }
		in: #( 'A/Foo.class.st' )
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRenameMethodAndMoveIsReported [

	| old merge |
	old := '^ self width * self height + self border * self borderWidth'.
	merge := self
		         merge: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> old) })) }
		         with: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> (old , ' + 1')) })) }
		         and: {
				         ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				         ('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('surface' -> old) })) }.
	self assert: (merge merged collect: [ :item | item label -> item reason ] as: Array) equals: {
			('Foo>>#area' -> 'its change is in Foo>>#surface, the new name of the method').
			('Foo>>#surface' -> 'one side changed Foo>>#area in A/Foo.class.st, the other gave it this name and moved it here') }
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRenameMethodAndMoveItAndChange [
	"In both directions."

	| old changed inClass inExtension |
	old := '^ self width * self height + self border * self borderWidth'.
	changed := '^ self width * self height + self border * self thickness'.
	inClass := [ :methods | 'A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: methods) ].
	inExtension := [ :methods | 'B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: methods) ].
	self
		assertMerge: { (inClass value: { ('area' -> old) }) }
		with: { (inClass value: { ('area' -> changed) }) }
		and: {
				(inClass value: {  }).
				(inExtension value: { ('surface' -> old) }) }
		gives: {
				(inClass value: {  }).
				(inExtension value: { ('surface' -> changed) }) }.
	self
		assertMerge: {
				(inClass value: {  }).
				(inExtension value: { ('area' -> old) }) }
		with: {
				(inClass value: {  }).
				(inExtension value: { ('area' -> changed) }) }
		and: { (inClass value: { ('surface' -> old) }) }
		gives: { (inClass value: { ('surface' -> changed) }) }
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRenameMethodAndMoveItAndChangeTheSameArgument [
	"Two names for the argument: the new declaration does not go with the changed body."

	| base ours theirs |
	base := self class: 'Foo' in: 'A' methods: { ('areaWith: border' -> '^ self width * self height + border * self borderWidth') }.
	ours := self class: 'Foo' in: 'A' methods: { ('areaWith: line' -> '^ self width * self height + line * self borderWidth') }.
	theirs := self
		          extensionOf: 'Foo'
		          in: 'B'
		          methods: { ('surfaceWith: border' -> '^ self width * self height + border * self borderWidth') }.
	self
		assertConflict: { ('A/Foo.class.st' -> base) }
		with: { ('A/Foo.class.st' -> ours) }
		and: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				('B/Foo.extension.st' -> theirs) }
		in: #( 'A/Foo.class.st' )
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRenameMethodAndMoveWhatTheOtherMoved [

	| old empty |
	old := '^ self width * self height + self border * self borderWidth'.
	empty := 'A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  }).
	self
		assertConflict: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> old) })) }
		with: {
				empty.
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('area' -> old) })) }
		and: {
				empty.
				('C/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'C' methods: { ('surface' -> old) })) }
		in: #( 'B/Foo.extension.st' 'C/Foo.extension.st' )
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRenameMethodAndMoveWhatTheOtherRemoved [

	| old |
	old := '^ self width * self height + self border * self borderWidth'.
	self
		assertConflict: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> old) })) }
		with: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })) }
		and: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('surface' -> old) })) }
		in: #( 'B/Foo.extension.st' )
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRenameMethodThatHasOnlyALiteral [
	"Such a method uses no name, so nothing but its text says that the two are the same."

	| old changed |
	old := '^ ''Choose the file to open, then press the button.'''.
	changed := '^ ''Choose a folder to open, then press the button.'''.
	{
		old.
		'^ ''Choose a file, then press the button.'''.
		(old , ' translated').
		'^ 42'.
		'^ self description , self border'.
		'^ self class description' } do: [ :kept |
			self
				assertRenameOf: old
				changedTo: changed
				keeping: kept
				is: true ].
	self
		assertRenameOf: old
		changedTo: changed
		keeping: '^ self description'
		is: false.
	self
		assertRenameOf: old
		changedTo: changed
		keeping: 'self description'
		is: false
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRenameMethodToTheNameOfAnExtension [
	"We removed an extension, and gave its name to another method, that they changed. This method does not come from the extension."

	| old changed |
	old := '^ self totalWidthWithMargins * self totalHeightWithMargins<l><t><t>+ self border' expandMacros.
	changed := old copyReplaceAll: 'border' with: 'padding'.
	self
		assertMerge: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> old) })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('surface' -> '^ self area') })) }
		with: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('surface' -> old) })) }
		and: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> changed) })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('surface' -> '^ self area') })) }
		gives: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('surface' -> changed) })) }
]

{ #category : 'tests - methods' }
MrgPackageMergeTest >> testRenameMethodToTheSameNameInTwoFiles [

	| old |
	old := '^ self totalWidthWithMargins * self totalHeightWithMargins<l><t><t>+ self border' expandMacros.
	self
		assertConflict: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('area' -> old) })) }
		with: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('surface' -> old) })) }
		and: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: #(  ))).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('surface' -> '^ 42') })) }
		in: #( 'A/Foo.class.st' 'B/Foo.extension.st' )
]

{ #category : 'tests - classes' }
MrgPackageMergeTest >> testRenameSmallClassIsNotSeen [

	self
		assertConflict: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 0') })) }
		with: { ('A/Bar.class.st' -> (self class: 'Bar' in: 'A' methods: { ('m' -> '^ 0') })) }
		and: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: { ('m' -> '^ 1') })) }
		in: #( 'A/Foo.class.st' )
]

{ #category : 'tests - classes' }
MrgPackageMergeTest >> testSuperclassInAFileThatIsNotUnderstood [
	"We have the superclass, in a file with a method twice. They added a subclass."

	| foo |
	foo := self class: 'Foo' in: 'A' methods: { ('m' -> '^ 0') }.
	self
		assertMerge: { ('A/Foo.class.st' -> foo) }
		with: { ('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {
					  ('m' -> '^ 0').
					  ('m' -> '^ 0') })) }
		and: {
				('A/Foo.class.st' -> foo).
				('A/Sub.class.st' -> (self
					  class: 'Sub'
					  superclass: 'Foo'
					  in: 'A'
					  methods: {  })) }
		gives: {
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {
						  ('m' -> '^ 0').
						  ('m' -> '^ 0') })).
				('A/Sub.class.st' -> (self
					  class: 'Sub'
					  superclass: 'Foo'
					  in: 'A'
					  methods: {  })) }
]

{ #category : 'tests - packages' }
MrgPackageMergeTest >> testUnchangedFilesAreKept [

	| other |
	other := 'A/Other.class.st' -> 'whatever it is'.
	self
		assertMerge: { other }
		with: {
				other.
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })) }
		and: {
				other.
				('A/Bar.class.st' -> (self class: 'Bar' in: 'A' methods: {  })) }
		gives: {
				other.
				('A/Foo.class.st' -> (self class: 'Foo' in: 'A' methods: {  })).
				('A/Bar.class.st' -> (self class: 'Bar' in: 'A' methods: {  })) }
]

{ #category : 'tests - variables' }
MrgPackageMergeTest >> testUseRemovedVariableInANewSubclass [

	| foo merge |
	foo := 'A/Foo.class.st' -> (self
		        class: 'Foo'
		        superclass: 'Object'
		        variables: #( 'x' 'y' )
		        methods: {  }).
	self
		assertConflict: { foo }
		with: { ('A/Foo.class.st' -> (self
				  class: 'Foo'
				  superclass: 'Object'
				  variables: #( 'y' )
				  methods: {  })) }
		and: {
				foo.
				('A/Bar.class.st' -> (self
					  class: 'Bar'
					  superclass: 'Foo'
					  in: 'A'
					  methods: { ('m' -> '^ x') })) }
		in: #( 'A/Bar.class.st' ).
	merge := self
		         merge: { foo }
		         with: { ('A/Foo.class.st' -> (self
				           class: 'Foo'
				           superclass: 'Object'
				           variables: #( 'y' )
				           methods: {  })) }
		         and: {
				         foo.
				         ('A/Bar.class.st' -> (self
					           class: 'Bar'
					           superclass: 'Foo'
					           in: 'A'
					           methods: { ('m' -> '^ x') })) }.
	self assert: merge conflicts first reason equals: 'Bar>>#m uses the variable x, which the other side removed'
]

{ #category : 'tests - variables' }
MrgPackageMergeTest >> testUseRemovedVariableInAnExtension [

	| foo |
	foo := 'A/Foo.class.st' -> (self
		        class: 'Foo'
		        superclass: 'Object'
		        variables: #( 'x' 'y' )
		        methods: {  }).
	self
		assertConflict: {
				foo.
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ 0') })) }
		with: {
				('A/Foo.class.st' -> (self
					  class: 'Foo'
					  superclass: 'Object'
					  variables: #( 'y' )
					  methods: {  })).
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ 0') })) }
		and: {
				foo.
				('B/Foo.extension.st' -> (self extensionOf: 'Foo' in: 'B' methods: { ('m' -> '^ x') })) }
		in: #( 'B/Foo.extension.st' )
]

{ #category : 'tests - variables' }
MrgPackageMergeTest >> testUseRemovedVariableThroughAnUnchangedClass [
	"Foo <- Middle <- Bar, and no side changed Middle."

	| foo middle bar |
	foo := 'A/Foo.class.st' -> (self
		        class: 'Foo'
		        superclass: 'Object'
		        variables: #( 'x' 'y' )
		        methods: {  }).
	middle := 'A/Middle.class.st' -> (self
		           class: 'Middle'
		           superclass: 'Foo'
		           in: 'A'
		           methods: {  }).
	bar := [ :body |
		       'A/Bar.class.st' -> (self
			        class: 'Bar'
			        superclass: 'Middle'
			        in: 'A'
			        methods: { ('m' -> body) }) ].
	self
		assertConflict: {
				foo.
				middle.
				(bar value: '^ 0') }
		with: {
				('A/Foo.class.st' -> (self
					  class: 'Foo'
					  superclass: 'Object'
					  variables: #( 'y' )
					  methods: {  })).
				middle.
				(bar value: '^ 0') }
		and: {
				foo.
				middle.
				(bar value: '^ x') }
		in: #( 'A/Bar.class.st' )
]

{ #category : 'tests - variables' }
MrgPackageMergeTest >> testUseVariableOfAnotherClassWithTheSameName [

	| foo bar |
	foo := [ :names |
		       'A/Foo.class.st' -> (self
			        class: 'Foo'
			        superclass: 'Object'
			        variables: names
			        methods: {  }) ].
	bar := [ :body |
		       'A/Bar.class.st' -> (self
			        class: 'Bar'
			        superclass: 'Object'
			        variables: #( 'x' )
			        methods: { ('m' -> body) }) ].
	self
		assertMerge: {
				(foo value: #( 'x' 'y' )).
				(bar value: '^ 0') }
		with: {
				(foo value: #( 'y' )).
				(bar value: '^ 0') }
		and: {
				(foo value: #( 'x' 'y' )).
				(bar value: '^ x') }
		gives: {
				(foo value: #( 'y' )).
				(bar value: '^ x') }
]

{ #category : 'tests - variables' }
MrgPackageMergeTest >> testUseVariableThatMovedToTheSubclass [
	"We moved the variable from Foo to Bar, and they use it in Bar."

	| foo bar |
	foo := [ :names |
		       'A/Foo.class.st' -> (self
			        class: 'Foo'
			        superclass: 'Object'
			        variables: names
			        methods: {  }) ].
	bar := [ :names :body |
		       'A/Bar.class.st' -> (self
			        class: 'Bar'
			        superclass: 'Foo'
			        variables: names
			        methods: { ('m' -> body) }) ].
	self
		assertMerge: {
				(foo value: #( 'x' 'y' )).
				(bar value: #( 'z' ) value: '^ 0') }
		with: {
				(foo value: #( 'y' )).
				(bar value: #( 'x' 'z' ) value: '^ 0') }
		and: {
				(foo value: #( 'x' 'y' )).
				(bar value: #( 'z' ) value: '^ x') }
		gives: {
				(foo value: #( 'y' )).
				(bar value: #( 'x' 'z' ) value: '^ x') }
]
