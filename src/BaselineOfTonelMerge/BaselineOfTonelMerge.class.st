"
I say how to load the project:

```smalltalk
Metacello new
	baseline: 'TonelMerge';
	repository: 'github://Gabriel-Darbord/pharo-tonel-merge:main/src';
	load
```

My groups are:

- `Text`: the diff, the merge and the patches of text, without anything about Tonel.
- `default`: `Text` and the merge of Tonel files.
- `Tests`: the tests, with what they load.
"
Class {
	#name : 'BaselineOfTonelMerge',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfTonelMerge',
	#package : 'BaselineOfTonelMerge'
}

{ #category : 'baselines' }
BaselineOfTonelMerge >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec
				package: 'TextMerge';
				package: 'TonelMerge' with: [ spec requires: 'TextMerge' ];
				package: 'TextMerge-Tests' with: [ spec requires: 'TextMerge' ];
				package: 'TonelMerge-Tests' with: [ spec requires: #( 'TonelMerge' 'TextMerge-Tests' ) ].
			spec
				group: 'Text' with: #( 'TextMerge' );
				group: 'default' with: #( 'Text' 'TonelMerge' );
				group: 'Tests' with: #( 'default' 'TextMerge-Tests' 'TonelMerge-Tests' ) ]
]
