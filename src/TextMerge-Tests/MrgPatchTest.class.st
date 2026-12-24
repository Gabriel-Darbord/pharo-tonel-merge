"
I test the reading, the writing and the applying of patches, on small files.
"
Class {
	#name : 'MrgPatchTest',
	#superclass : 'TestCase',
	#category : 'TextMerge-Tests-Tests',
	#package : 'TextMerge-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
MrgPatchTest >> numberedLines: anInteger [

	^ String streamContents: [ :stream |
			  1 to: anInteger do: [ :each |
					  stream
						  print: each;
						  lf ] ]
]

{ #category : 'tests' }
MrgPatchTest >> testCreatedAndDeletedFiles [

	| old new patch |
	old := {
		       ('gone' -> 'a<l>' expandMacros).
		       ('kept' -> 'k') } asDictionary.
	new := {
		       ('new' -> 'b<l>' expandMacros).
		       ('kept' -> 'k').
		       ('empty' -> '') } asDictionary.
	patch := MrgPatch readFrom: (MrgPatch from: old to: new) contents.
	self assert: (patch filePatches collect: #newPath as: Array) equals: #( 'empty' nil 'new' ).
	self assert: (patch filePatches collect: #oldPath as: Array) equals: #( nil 'gone' nil ).
	self assert: (patch applyTo: old) equals: new.
	self assert: (old includesKey: 'gone').
	self should: [ patch applyTo: new ] raise: MrgPatchError
]

{ #category : 'tests' }
MrgPatchTest >> testHunkFindsItsLinesFurtherDown [

	| text patch |
	text := self numberedLines: 30.
	patch := MrgFilePatch path: 'f' from: text to: (text copyReplaceAll: '15' with: 'x').
	self
		assert: (patch applyTo: 'new<l>new<l>' expandMacros , text)
		equals: 'new<l>new<l>' expandMacros , (text copyReplaceAll: '15' with: 'x')
]

{ #category : 'tests' }
MrgPatchTest >> testHunkThatDoesNotFit [

	| patch |
	patch := MrgFilePatch path: 'f' from: 'a<l>b<l>' expandMacros to: 'a<l>c<l>' expandMacros.
	self
		should: [ patch applyTo: 'a<l>x<l>' expandMacros ]
		raise: MrgPatchError
		whoseDescriptionIncludes: 'f, line 1'
		description: 'the file and the line are named'
]

{ #category : 'tests' }
MrgPatchTest >> testHunksShareTheirContextWhenTheyAreNear [

	| text |
	text := self numberedLines: 30.
	self
		assert:
		(MrgFilePatch path: 'f' from: text to: ((text copyReplaceAll: '10' with: 'x') copyReplaceAll: '17' with: 'y')) hunks size
		equals: 1.
	self
		assert:
		(MrgFilePatch path: 'f' from: text to: ((text copyReplaceAll: '10' with: 'x') copyReplaceAll: '18' with: 'y')) hunks size
		equals: 2
]

{ #category : 'tests' }
MrgPatchTest >> testLastLineWithoutEnd [

	| patch |
	patch := MrgFilePatch path: 'f' from: 'a' to: 'a<l>' expandMacros.
	self assert: patch hunks first contents equals: '@@ -1 +1 @@<l>-a<l>\ No newline at end of file<l>+a<l>' expandMacros.
	self assert: ((MrgPatch readFrom: patch contents) filePatches first applyTo: 'a') equals: 'a<l>' expandMacros
]

{ #category : 'tests' }
MrgPatchTest >> testPathsWithSpacesAndOtherCharacters [

	#( 'a b' 'say "hi"' 'back\slash' 'dir/file' ) , {
		'tab<t>x' expandMacros.
		('caf' , #[ 195 169 ] asString) } do: [ :path |
			| patch |
			patch := MrgPatch readFrom: (MrgFilePatch path: path from: 'a' to: 'b') contents.
			self assert: patch filePatches first oldPath equals: path.
			patch := MrgPatch readFrom: (MrgFilePatch path: path from: nil to: '') contents.
			self assert: patch filePatches first newPath equals: path ]
]

{ #category : 'tests' }
MrgPatchTest >> testRefusedPatches [

	#( 'diff --cc f<l>' 'diff --git a/f b/f<l>index 1..2<l>GIT binary patch<l>'
	   'diff --git a/f b/f<l>Binary files a/f and b/f differ<l>' '--- a/f<l>+++ b/f<l>@@ -1,2 +1 @@<l>-a<l>'
	   '--- a/f<l>+++ b/f<l>@@ -x +1 @@<l>-a<l>' '--- a/f<l>+++ b/f<l>@@ -1 +1 @@<l>*a<l>' ) do: [ :text |
		self should: [ MrgPatch readFrom: text expandMacros ] raise: MrgPatchError ]
]

{ #category : 'tests' }
MrgPatchTest >> testRename [

	| patch files |
	patch := MrgPatch readFrom:
		         'diff --git a/x y b/z<l>similarity index 80%<l>rename from x y<l>rename to z<l>--- a/x y<t><l>+++ b/z<l>@@ -1 +1 @@<l>-a<l>+b<l>'
			         expandMacros.
	files := { ('x y' -> 'a<l>' expandMacros) } asDictionary.
	self assert: (patch applyTo: files) equals: { ('z' -> 'b<l>' expandMacros) } asDictionary
]

{ #category : 'tests' }
MrgPatchTest >> testTextBeforeThePatchIsLeftOut [

	| patch |
	patch := (MrgFilePatch path: 'f' from: 'a' to: 'b') contents.
	self assert: (MrgPatch readFrom: 'From: someone<l>--- not a file<l><l>' expandMacros , patch) contents equals: patch
]
