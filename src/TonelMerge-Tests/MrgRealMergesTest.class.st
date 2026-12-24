"
I do merges of a real repository again. The scripts write them in a directory first:

```
scripts/record-merges.sh <clone> <revision> /some/directory/files 200
scripts/record-trees.sh <clone> <revision> /some/directory/trees 200
```

The variable `TONEL_MERGE_RECORDS` of the environment gives me this directory. Without it, my tests are skipped.

A fault is a merge without conflict for Git that is not the same here, or a result that `MrgMergeCheck` finds wrong. In an image:

```smalltalk
MrgRealMergesTest new filesIn: '/some/directory/files' asFileReference
```

This answers the records that have faults, with their faults.
"
Class {
	#name : 'MrgRealMergesTest',
	#superclass : 'TestCase',
	#category : 'TonelMerge-Tests-Tests',
	#package : 'TonelMerge-Tests',
	#tag : 'Tests'
}

{ #category : 'accessing' }
MrgRealMergesTest >> defaultTimeLimit [

	^ 1 hour
]

{ #category : 'helpers' }
MrgRealMergesTest >> directory: aString [

	^ (Smalltalk os environment at: 'TONEL_MERGE_RECORDS' ifAbsent: [ self skip: 'There are no merges of a real repository' ])
		  asFileReference / aString
]

{ #category : 'helpers' }
MrgRealMergesTest >> faultsOf: records [

	| faults |
	self denyEmpty: records.
	faults := OrderedCollection new.
	records do: [ :record | record copy faults ifNotEmpty: [ :found | faults add: record name -> found asArray ] ].
	^ faults
]

{ #category : 'helpers' }
MrgRealMergesTest >> filesIn: aFileReference [

	^ self faultsOf: (self recordsIn: aFileReference)
]

{ #category : 'helpers' }
MrgRealMergesTest >> recordsIn: aFileReference [

	^ (MrgHistoryReplay on: aFileReference)
		  run;
		  records
]

{ #category : 'tests' }
MrgRealMergesTest >> testFiles [

	self assertEmpty: (self filesIn: (self directory: 'files'))
]

{ #category : 'tests' }
MrgRealMergesTest >> testPackages [

	self assertEmpty: (self faultsOf: (MrgTreeRecord recordsIn: (self directory: 'trees')))
]

{ #category : 'tests' }
MrgRealMergesTest >> testTexts [
	"The same files, merged as lines by git merge-file and by MrgTextMerge."

	| triples |
	triples := (self recordsIn: (self directory: 'files')) collect: [ :record |
			           {
				           record versions base.
				           record versions ours.
				           record versions theirs } ].
	self assertEmpty: ((MrgGitReference seed: 1) mergeDifferencesIn: triples)
]
