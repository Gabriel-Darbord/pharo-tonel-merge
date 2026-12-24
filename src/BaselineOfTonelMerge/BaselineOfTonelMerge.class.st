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
- `Git`: `Text`, the merge of Tonel files, and what the script `bin/tonel-merge` asks of the image.
- `default`: all but the tests.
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
				package: 'TonelMerge-Git' with: [ spec requires: 'TonelMerge' ];
				package: 'TextMerge-Tests' with: [ spec requires: 'TextMerge' ];
				package: 'TonelMerge-Tests' with: [ spec requires: #( 'TonelMerge' 'TextMerge-Tests' ) ];
				package: 'TonelMerge-Git-Tests' with: [ spec requires: #( 'TonelMerge-Git' 'TonelMerge-Tests' ) ].
			spec
				group: 'Text' with: #( 'TextMerge' );
				group: 'Git' with: #( 'Text' 'TonelMerge' 'TonelMerge-Git' );
				group: 'default' with: #( 'Git' );
				group: 'Tests' with: #( 'default' 'TextMerge-Tests' 'TonelMerge-Tests' 'TonelMerge-Git-Tests' ) ]
]
