"
I run the examples in the comments of `TextMerge` and its tests. For instance:

```smalltalk
MrgTextMergeCommentTest new packageNames
	"">>> #('TextMerge' 'TextMerge-Tests')""
```
"
Class {
	#name : 'MrgTextMergeCommentTest',
	#superclass : 'MrgCommentTestCase',
	#category : 'TextMerge-Tests-Tests',
	#package : 'TextMerge-Tests',
	#tag : 'Tests'
}

{ #category : 'accessing' }
MrgTextMergeCommentTest >> packageNames [

	^ #( 'TextMerge' 'TextMerge-Tests' )
]
