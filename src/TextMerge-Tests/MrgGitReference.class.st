"
I ask the `git` of this computer what it answers for texts, and compare with what the package answers. I make the texts at random, or take the ones I am given.

A triple is an array of three strings of bytes: base, ours and theirs.

```smalltalk
| reference |
reference := MrgGitReference seed: 42.
reference mergeDifferencesIn: (reference randomTriples: 2)
	"">>> an OrderedCollection()""
```

I answer what differs, as triples with the name of the variant, so an empty collection says that both agree. My files go into a directory of their own, which I delete.
"
Class {
	#name : 'MrgGitReference',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'random',
		'alphabet'
	],
	#category : 'TextMerge-Tests-Reference',
	#package : 'TextMerge-Tests',
	#tag : 'Reference'
}

{ #category : 'instance creation' }
MrgGitReference class >> seed: anInteger [
	"The same seed gives the same texts."

	^ self new setSeed: anInteger
]

{ #category : 'private - patching' }
MrgGitReference >> apply: aPatch to: aString [
	"Answer nil when the patch does not fit."

	^ [ aPatch filePatches inject: aString into: [ :text :each | each applyTo: text ] ]
		  on: MrgPatchError
		  do: [ nil ]
]

{ #category : 'private - patching' }
MrgGitReference >> isStricterOn: aPatch [
	"Git lets a last line without an end fit a line that has one. Here the hunk is refused."

	^ aPatch filePatches anySatisfy: [ :each |
		  each hunks anySatisfy: [ :hunk | hunk oldLines isNotEmpty and: [ (hunk oldLines last endsWith: String lf) not ] ] ]
]

{ #category : 'merging' }
MrgGitReference >> mergeDifferencesIn: triples [

	^ [
		  directory ensureCreateDirectory.
		  triples withIndexDo: [ :triple :index | self writeTriple: triple at: index ].
		  self runScript: self mergeScript.
		  self mergeDifferencesWithResultsOf: triples ] ensure: [ directory ensureDeleteAll ]
]

{ #category : 'private - merging' }
MrgGitReference >> mergeDifferencesWithResultsOf: triples [

	| differences |
	differences := OrderedCollection new.
	triples withIndexDo: [ :triple :index |
			self variants do: [ :variant |
					| merge file |
					merge := self mergeOf: triple variant: variant.
					file := directory / index asString / variant first.
					(merge contents = (self read: file) and: [
						 (merge conflictCount min: 127) = (self read: file parent / (variant first , '.status')) trimBoth asInteger ]) ifFalse: [
						differences add: triple -> variant first ] ] ].
	^ differences
]

{ #category : 'merging' }
MrgGitReference >> mergeOf: triple variant: variant [

	^ (MrgTextMerge base: triple first ours: triple second theirs: triple third)
		  markers: (MrgConflictMarkers new
				   style: variant third;
				   oursLabel: 'ours';
				   baseLabel: 'base';
				   theirsLabel: 'theirs';
				   yourself);
		  favor: variant fourth;
		  yourself
]

{ #category : 'private - merging' }
MrgGitReference >> mergeScript [

	^ String streamContents: [ :stream |
			  stream
				  << 'for triple in */; do cd "$triple"';
				  lf.
			  self variants do: [ :variant |
					  stream
						  << 'git -c merge.conflictStyle=merge merge-file -p -q ';
						  << variant second;
						  << ' -L ours -L base -L theirs ours base theirs > ';
						  << variant first;
						  << '; echo $? > ';
						  << variant first;
						  << '.status';
						  lf ].
			  stream
				  << 'cd ..; done';
				  lf ]
]

{ #category : 'patching' }
MrgGitReference >> patchDifferencesIn: triples [
	"For each triple, a patch from the base to our side made here is given to git apply, and one made by git diff is read, written and applied here. Then both are applied to their side, where a hunk can be elsewhere or not fit: the answers must be the same there too, but for one case. See isStricterOn:."

	^ [
		  directory ensureCreateDirectory.
		  triples withIndexDo: [ :triple :index |
				  self writeTriple: triple at: index.
				  self write: (self patchOf: triple) contents to: directory / index asString / 'patch' ].
		  self runScript: self patchScript.
		  self patchDifferencesWithResultsOf: triples ] ensure: [ directory ensureDeleteAll ]
]

{ #category : 'private - patching' }
MrgGitReference >> patchDifferencesWithResultsOf: triples [

	| differences |
	differences := OrderedCollection new.
	triples withIndexDo: [ :triple :index |
			| files gitText gitPatch |
			files := directory / index asString.
			gitText := self read: files / 'git.patch'.
			gitPatch := MrgPatch readFrom: gitText.
			gitPatch contents = gitText ifFalse: [ differences add: triple -> 'read and written' ].
			(self readOrNil: files / 'base.d' / 'file') = triple second ifFalse: [ differences add: triple -> 'applied by git' ].
			{
				(self patchOf: triple).
				gitPatch } with: #( 'd' 'g' ) do: [ :patch :extension |
					#( 'base' 'theirs' )
						with: {
								triple first.
								triple third }
						do: [ :name :text |
								| applied variant |
								variant := '{1}.{2}' format: {
										           name.
										           extension }.
								applied := self apply: patch to: text.
								(applied = (self readOrNil: files / variant / 'file') or: [ applied isNil and: [ self isStricterOn: patch ] ]) ifFalse: [
									differences add: triple -> variant ] ] ] ].
	^ differences
]

{ #category : 'private - patching' }
MrgGitReference >> patchOf: triple [

	^ MrgPatch from: { ('file' -> triple first) } asDictionary to: { ('file' -> triple second) } asDictionary
]

{ #category : 'private - patching' }
MrgGitReference >> patchScript [
	"Outside a repository, git apply takes any path under the current directory."

	^ 'GIT_CEILING_DIRECTORIES=$(dirname "$PWD"); export GIT_CEILING_DIRECTORIES
for triple in */; do cd "$triple"
mkdir a b; cp base a/file; cp ours b/file
git diff --no-index --no-prefix a/file b/file > git.patch
for side in base theirs; do
mkdir $side.d; cp $side $side.d/file
if test -s patch; then (cd $side.d && git apply --whitespace=nowarn ../patch) 2>> log || rm $side.d/file; fi
mkdir $side.g; cp $side $side.g/file
if test -s git.patch; then (cd $side.g && git apply --whitespace=nowarn ../git.patch) 2>> log || rm $side.g/file; fi
done
cd ..; done
'
]

{ #category : 'random texts' }
MrgGitReference >> randomEditOf: lines [

	| edited |
	edited := lines copy.
	(random nextInteger: 6) - 1 timesRepeat: [
			| position |
			position := random nextInteger: edited size + 1.
			(random nextInteger: 3) > 1 ifTrue: [
				((random nextInteger: 4) min: edited size - position + 1) timesRepeat: [ edited removeAt: position ] ].
			(random nextInteger: 3) > 1 ifTrue: [
				(self randomLines: (random nextInteger: 4)) do: [ :line | edited add: line beforeIndex: position ] ] ].
	^ edited
]

{ #category : 'random texts' }
MrgGitReference >> randomLine: anInteger [

	^ (random nextInteger: 4) = 1
		  ifTrue: [ #( '' ']' '}' '	' ) atRandom: random ]
		  ifFalse: [ 'line ' , anInteger asString ]
]

{ #category : 'random texts' }
MrgGitReference >> randomLines: anInteger [

	^ (1 to: anInteger) collect: [ :index | alphabet atRandom: random ] as: OrderedCollection
]

{ #category : 'random texts' }
MrgGitReference >> randomTriple [
	"The lines come from a small set, so many of them are equal: this is where the choices of an algorithm show."

	| lineEnd base |
	lineEnd := (random nextInteger: 6) = 1
		           ifTrue: [ String crlf ]
		           ifFalse: [ String lf ].
	alphabet := (1 to: (random nextInteger: 25)) collect: [ :index | (self randomLine: index) , lineEnd ].
	base := self randomLines: (random nextInteger: 41) - 1.
	^ {
		  base.
		  (self randomEditOf: base).
		  (self randomEditOf: base) } collect: [ :lines | self textOf: lines ]
]

{ #category : 'random texts' }
MrgGitReference >> randomTriples: anInteger [

	^ (1 to: anInteger) collect: [ :index | self randomTriple ]
]

{ #category : 'private - files' }
MrgGitReference >> read: aFileReference [

	^ (aFileReference binaryReadStreamDo: [ :stream | stream upToEnd ]) asString
]

{ #category : 'private - files' }
MrgGitReference >> readOrNil: aFileReference [

	^ aFileReference exists ifTrue: [ self read: aFileReference ]
]

{ #category : 'private - files' }
MrgGitReference >> runScript: aString [
	"The shell of Windows understands this command, too. No setting of the person who runs this counts."

	| script |
	script := directory / 'run.sh'.
	self
		write: 'cd "${0%run.sh}" && exec > run.log 2>&1
GIT_CONFIG_GLOBAL=/dev/null; GIT_CONFIG_SYSTEM=/dev/null; export GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM
' withUnixLineEndings , aString withUnixLineEndings
		to: script.
	LibC runCommand: ('sh "{1}"' format: { script fullName })
]

{ #category : 'initialization' }
MrgGitReference >> setSeed: anInteger [

	random := Random seed: anInteger.
	directory := FileReference newTempFilePrefix: 'mrg-git-' suffix: ''
]

{ #category : 'random texts' }
MrgGitReference >> textOf: lines [
	"Now and then the last line has no end."

	| text |
	text := String streamContents: [ :stream | lines do: [ :line | stream nextPutAll: line ] ].
	^ (text isNotEmpty and: [ (random nextInteger: 6) = 1 ])
		  ifTrue: [ text allButLast ]
		  ifFalse: [ text ]
]

{ #category : 'merging' }
MrgGitReference >> textOfMerge: triple [
	"What git merge-file makes of three texts, or nil when it has a conflict."

	^ [
		  directory ensureCreateDirectory.
		  self writeTriple: triple at: 1.
		  self runScript: 'cd 1 && git merge-file -p -q ours base theirs > merged || rm merged'.
		  self readOrNil: directory / '1' / 'merged' ] ensure: [ directory ensureDeleteAll ]
]

{ #category : 'merging' }
MrgGitReference >> variants [
	"For each variant: its name, the options of git merge-file, the style and the choice."

	^ {
		  { 'merge'. ''. #merge. nil }.
		  { 'diff3'. '--diff3'. #diff3. nil }.
		  { 'zdiff3'. '--zdiff3'. #zdiff3. nil }.
		  { 'takeOurs'. '--ours'. #merge. #ours }.
		  { 'takeTheirs'. '--theirs'. #merge. #theirs }.
		  { 'takeBoth'. '--union'. #merge. #union } }
]

{ #category : 'private - files' }
MrgGitReference >> write: aString to: aFileReference [

	aFileReference parent ensureCreateDirectory.
	aFileReference ensureDelete.
	aFileReference binaryWriteStreamDo: [ :stream | stream nextPutAll: aString asByteArray ]
]

{ #category : 'private - merging' }
MrgGitReference >> writeTriple: triple at: anInteger [

	#( 'base' 'ours' 'theirs' ) with: triple do: [ :name :text | self write: text to: directory / anInteger asString / name ]
]
