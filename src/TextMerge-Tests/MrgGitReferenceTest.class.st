"
I compare the merges and the patches with the ones of the `git` of this computer, on texts made at random. See `MrgGitReference`.
"
Class {
	#name : 'MrgGitReferenceTest',
	#superclass : 'TestCase',
	#category : 'TextMerge-Tests-Tests',
	#package : 'TextMerge-Tests',
	#tag : 'Tests'
}

{ #category : 'accessing' }
MrgGitReferenceTest >> defaultTimeLimit [
	"Git is started several times for each text."

	^ 5 minutes
]

{ #category : 'private' }
MrgGitReferenceTest >> reference [
	"Always the same texts, so that a failure can be seen again."

	^ MrgGitReference seed: 20261223
]

{ #category : 'tests' }
MrgGitReferenceTest >> testMergesAreTheOnesOfGit [

	| reference |
	reference := self reference.
	self assertEmpty: (reference mergeDifferencesIn: (reference randomTriples: 100))
]

{ #category : 'tests' }
MrgGitReferenceTest >> testPatchesAreTheOnesOfGit [

	| reference |
	reference := self reference.
	self assertEmpty: (reference patchDifferencesIn: (reference randomTriples: 100))
]
