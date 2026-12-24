"
I say why `MrgCommitMerge` cannot merge a commit. Nothing was changed: neither the repository, nor the image.

```smalltalk
[ MrgCommitError signal: 'the image has changes that are not committed' ] on: MrgCommitError do: [ :error | error messageText ]
	"">>> 'the image has changes that are not committed'""
```
"
Class {
	#name : 'MrgCommitError',
	#superclass : 'Error',
	#category : 'TonelMerge-Iceberg',
	#package : 'TonelMerge-Iceberg'
}
