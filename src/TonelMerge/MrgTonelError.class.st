"
I say that a text is not a Tonel file as `MrgTonelReader` knows it, with the line where the reader stopped. Such a file is merged as text.

```smalltalk
[ MrgTonelFile readFrom: 'Object subclass: #Foo' ]
	on: MrgTonelError
	do: [ :error | error messageText ]
	"">>> 'Line 1: expected Class, Trait, Extension or Package'""
```
"
Class {
	#name : 'MrgTonelError',
	#superclass : 'Error',
	#category : 'TonelMerge-Reading',
	#package : 'TonelMerge',
	#tag : 'Reading'
}
