"
I run the examples in the comments of `TonelMerge-Iceberg`.
"
Class {
	#name : 'MrgIcebergCommentTest',
	#superclass : 'MrgCommentTestCase',
	#category : 'TonelMerge-Iceberg-Tests',
	#package : 'TonelMerge-Iceberg-Tests'
}

{ #category : 'private' }
MrgIcebergCommentTest >> exampleClasses [
	"An example that needs a repository has no answer: the other tests do the same in a repository of their own."

	^ super exampleClasses select: [ :class | (self exampleOf: class) includesSubstring: '">>> ' ]
]

{ #category : 'accessing' }
MrgIcebergCommentTest >> packageNames [

	^ #( 'TonelMerge-Iceberg' )
]
