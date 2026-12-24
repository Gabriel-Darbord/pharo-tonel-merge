"
I am a key and its value in a `MrgTonelMapping`. My name is the key without its sharp sign, and my key text is all the characters before the value.

```smalltalk
| entry |
entry := (MrgTonelReader on: '{ #category : #accessing }') readValue items first.
{ entry name. entry keyText. entry value text }
	"">>> #('category' '#category : ' '#accessing')""
```
"
Class {
	#name : 'MrgTonelEntry',
	#superclass : 'MrgTonelItem',
	#instVars : [
		'name',
		'keyText'
	],
	#category : 'TonelMerge-Reading',
	#package : 'TonelMerge',
	#tag : 'Reading'
}

{ #category : 'accessing' }
MrgTonelEntry >> keyText [

	^ keyText
]

{ #category : 'accessing' }
MrgTonelEntry >> name [

	^ name
]

{ #category : 'accessing' }
MrgTonelEntry >> ownText [

	^ keyText , value text
]

{ #category : 'accessing' }
MrgTonelEntry >> plain [

	^ name -> value plain
]

{ #category : 'initialization' }
MrgTonelEntry >> setName: aString keyText: keyString [

	name := aString.
	keyText := keyString
]
