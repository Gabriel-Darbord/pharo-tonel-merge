"
I do the merges of real repositories again. I read the directory that `scripts/record-merges.sh` wrote from the history of a repository, and I compare my result for each Tonel file with the one of Git and with what people committed.

```smalltalk
(MrgHistoryReplay on: FileSystem memory root) run summary isEmpty
	"">>> true""
```

On a real one:

```smalltalk
(MrgHistoryReplay on: '/some/directory' asFileReference) run summary
```

The summary counts the files by what Git said and what I say. `recordsWhere:` gives the files to look at.
"
Class {
	#name : 'MrgHistoryReplay',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'records'
	],
	#category : 'TonelMerge-Tests-Support',
	#package : 'TonelMerge-Tests',
	#tag : 'Support'
}

{ #category : 'instance creation' }
MrgHistoryReplay class >> on: aFileReference [

	^ self new setDirectory: aFileReference
]

{ #category : 'accessing' }
MrgHistoryReplay >> directory [

	^ directory
]

{ #category : 'accessing' }
MrgHistoryReplay >> records [

	^ records
]

{ #category : 'accessing' }
MrgHistoryReplay >> recordsWhere: verdict [

	^ records select: [ :record | record verdict = verdict ]
]

{ #category : 'running' }
MrgHistoryReplay >> run [
	"Read all the records. A record merges its file when somebody asks for its verdict."

	records := OrderedCollection new.
	directory directories do: [ :merge |
			merge directories do: [ :file |
					| record |
					record := MrgHistoryRecord readFrom: file.
					record isTonel ifTrue: [ records add: record ] ] ]
]

{ #category : 'initialization' }
MrgHistoryReplay >> setDirectory: aFileReference [

	directory := aFileReference.
	records := #(  )
]

{ #category : 'accessing' }
MrgHistoryReplay >> summary [
	"How many files have each verdict."

	| counts |
	counts := records inject: Bag new into: [ :bag :record |
			          bag
				          add: record verdict;
				          yourself ].
	^ (counts asSet asArray sort: [ :one :other | one printString < other printString ]) collect: [ :verdict |
		  verdict -> (counts occurrencesOf: verdict) ]
]

{ #category : 'reporting' }
MrgHistoryReplay >> writeReportsIn: aFileReference [
	"Write one file for each record that a person should look at, in a directory for each verdict."

	records reject: [ :record | record verdict = #( clean same ) ] thenDo: [ :record |
			| file |
			file := aFileReference / ('-' join: record verdict) / (record name , '.diff').
			file parent ensureCreateDirectory.
			file ensureDelete.
			file binaryWriteStreamDo: [ :stream | stream nextPutAll: record report asByteArray ] ]
]
