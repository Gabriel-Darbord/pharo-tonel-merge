"
I test `MrgTextMerge` on small texts: what is merged, what is a conflict, and how a conflict is written.
"
Class {
	#name : 'MrgTextMergeTest',
	#superclass : 'TestCase',
	#category : 'TextMerge-Tests-Tests',
	#package : 'TextMerge-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
MrgTextMergeTest >> assert: aMerge gives: aString [

	self assert: aMerge contents equals: aString expandMacros
]

{ #category : 'private' }
MrgTextMergeTest >> mergeBase: base ours: ours theirs: theirs [
	"In the texts, <l> is a line feed."

	^ MrgTextMerge base: base expandMacros ours: ours expandMacros theirs: theirs expandMacros
]

{ #category : 'tests' }
MrgTextMergeTest >> testChangeOfOneSide [

	self assert: (self mergeBase: 'a<l>b<l>' ours: 'a<l>B<l>' theirs: 'a<l>b<l>') gives: 'a<l>B<l>'.
	self assert: (self mergeBase: 'a<l>b<l>' ours: 'a<l>b<l>' theirs: 'a<l>B<l>') gives: 'a<l>B<l>'
]

{ #category : 'tests' }
MrgTextMergeTest >> testChangesFarApart [

	| merge |
	merge := self mergeBase: 'a<l>b<l>c<l>' ours: 'A<l>b<l>c<l>' theirs: 'a<l>b<l>C<l>'.
	self assert: merge gives: 'A<l>b<l>C<l>'.
	self deny: merge hasConflicts
]

{ #category : 'tests' }
MrgTextMergeTest >> testChangesThatTouchAreAConflict [

	| merge |
	merge := self mergeBase: 'a<l>b<l>' ours: 'A<l>b<l>' theirs: 'a<l>B<l>'.
	self assert: merge conflictCount equals: 1.
	self assert: merge gives: '%<%<%<%<%<%<%<<l>A<l>b<l>=======<l>a<l>B<l>>>>>>>><l>'
]

{ #category : 'tests' }
MrgTextMergeTest >> testChoices [

	| merge |
	merge := self mergeBase: 'x<l>' ours: 'a<l>' theirs: 'b<l>'.
	self assert: merge hasConflicts.
	{
		(#ours -> 'a<l>').
		(#theirs -> 'b<l>').
		(#union -> 'a<l>b<l>') } do: [ :each |
			merge favor: each key.
			self deny: merge hasConflicts.
			self assert: merge gives: each value ].
	self
		should: [ merge favor: #other ]
		raise: Error
		whoseDescriptionIncludes: 'other'
		description: 'the choice is named'
]

{ #category : 'tests' }
MrgTextMergeTest >> testConflictLeavesOutTheLinesBothSidesHave [

	self
		assert: (self mergeBase: 'x<l>' ours: 'same<l>a<l>' theirs: 'same<l>b<l>')
		gives: 'same<l>%<%<%<%<%<%<%<<l>a<l>=======<l>b<l>>>>>>>><l>'
]

{ #category : 'tests' }
MrgTextMergeTest >> testMarkerSizeAndLabels [

	| merge |
	merge := self mergeBase: 'x<l>' ours: 'a<l>' theirs: 'b<l>'.
	merge markers: (MrgConflictMarkers new
			 size: 3;
			 oursLabel: 'HEAD';
			 theirsLabel: 'topic';
			 yourself).
	self assert: merge gives: '%<%<%< HEAD<l>a<l>===<l>b<l>>>> topic<l>'
]

{ #category : 'tests' }
MrgTextMergeTest >> testMarkersFollowTheLineEndsOfTheText [

	| merge |
	merge := self mergeBase: 'a<r><l>x<r><l>' ours: 'a<r><l>b<r><l>' theirs: 'a<r><l>c'.
	self assert: merge gives: 'a<r><l>%<%<%<%<%<%<%<<r><l>b<r><l>=======<r><l>c<r><l>>>>>>>><r><l>'
]

{ #category : 'tests' }
MrgTextMergeTest >> testRegionsGiveTheThreeTexts [

	| merge region |
	merge := self mergeBase: 'k<l>x<l>' ours: 'k<l>a<l>' theirs: 'k<l>b<l>c<l>'.
	region := merge conflicts first.
	self assert: (merge baseTextOf: region) equals: 'x' , String lf.
	self assert: (merge oursTextOf: region) equals: 'a' , String lf.
	self assert: (merge theirsTextOf: region) equals: 'b<l>c<l>' expandMacros
]

{ #category : 'tests' }
MrgTextMergeTest >> testSameChangeOnBothSides [

	self assert: (self mergeBase: 'a<l>b<l>' ours: 'a<l>B<l>' theirs: 'a<l>B<l>') gives: 'a<l>B<l>'
]

{ #category : 'tests' }
MrgTextMergeTest >> testStyleDiff3ShowsTheBase [

	| merge |
	merge := self mergeBase: 'x<l>' ours: 'same<l>a<l>' theirs: 'same<l>b<l>'.
	merge markers: (MrgConflictMarkers new
			 style: #diff3;
			 baseLabel: 'base';
			 yourself).
	self assert: merge gives: '%<%<%<%<%<%<%<<l>same<l>a<l>||||||| base<l>x<l>=======<l>same<l>b<l>>>>>>>><l>'
]

{ #category : 'tests' }
MrgTextMergeTest >> testStyleZdiff3LeavesOutTheLinesBothSidesHave [

	| merge |
	merge := self mergeBase: 'x<l>' ours: 'same<l>a<l>' theirs: 'same<l>b<l>'.
	merge markers: (MrgConflictMarkers new
			 style: #zdiff3;
			 yourself).
	self assert: merge gives: 'same<l>%<%<%<%<%<%<%<<l>a<l>|||||||<l>x<l>=======<l>b<l>>>>>>>><l>'
]

{ #category : 'tests' }
MrgTextMergeTest >> testUnknownStyle [

	self
		should: [ MrgConflictMarkers new style: #other ]
		raise: Error
		whoseDescriptionIncludes: 'other'
		description: 'the style is named'
]
