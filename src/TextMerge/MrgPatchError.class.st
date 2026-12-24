"
I say that a patch cannot be read, or that it does not fit the text it is applied to.

```smalltalk
[ MrgPatch readFrom: 'diff --cc file<l>' expandMacros ]
	on: MrgPatchError
	do: [ :error | error messageText ]
	"">>> 'A combined patch cannot be applied: diff --cc file'""
```
"
Class {
	#name : 'MrgPatchError',
	#superclass : 'Error',
	#category : 'TextMerge-Patch',
	#package : 'TextMerge',
	#tag : 'Patch'
}
