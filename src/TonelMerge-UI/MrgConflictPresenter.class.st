"
I show one conflict: what the base and the two sides have, and the result. A person chooses a side with a button, or writes the result and accepts it. I tell the `MrgMergeItem`, and nobody else: the files do not change.

The result has the markers of the conflict until something is chosen. A text that still has markers, or that is not the method it should be, is refused with a message.

```smalltalk
| texts merge presenter |
texts := #( '1' '2' '3' ) collect: [ :each | 'Class { #name : #Foo }<l>Foo %>%> bar [ ^ <1s> ]' expandMacrosWith: each ].
merge := MrgTonelMerge base: texts first ours: texts second theirs: texts third.
presenter := MrgConflictPresenter new.
presenter item: merge conflicts first.
presenter choose: #theirs.
{ merge hasConflicts. presenter resultText }
	"">>> #(false 'Foo >> bar [ ^ 3 ]')""
```
"
Class {
	#name : 'MrgConflictPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'item',
		'title',
		'versions',
		'result',
		'message',
		'buttons',
		'whenChosen'
	],
	#category : 'TonelMerge-UI',
	#package : 'TonelMerge-UI'
}

{ #category : 'initialization' }
MrgConflictPresenter >> buttonsLayout [

	| row |
	row := SpBoxLayout newLeftToRight
		       spacing: 5;
		       yourself.
	buttons do: [ :button | row add: button expand: false ].
	^ row
]

{ #category : 'private' }
MrgConflictPresenter >> bytesOf: aString [
	"The text for the file: the other way round of `shown:`."

	| text |
	text := aString withLineEndings: self lineEnd.
	^ self isUtf8
		  ifTrue: [ text utf8Encoded asString ]
		  ifFalse: [ text ]
]

{ #category : 'private' }
MrgConflictPresenter >> choiceChanged [

	self refresh.
	whenChosen value
]

{ #category : 'choosing' }
MrgConflictPresenter >> choose: aSide [

	item choose: aSide.
	self choiceChanged
]

{ #category : 'choosing' }
MrgConflictPresenter >> chooseWrittenText [
	"Take the text of the result, as somebody wrote it. When it cannot be the merged piece, say why."

	| text |
	text := self bytesOf: result text asString.
	(self hasMarkers: text) ifTrue: [ ^ message label: 'The result has the markers of the conflict still.' ].
	[ item chooseText: text ]
		on: MrgTonelError
		do: [ :error | ^ message label: error messageText ].
	self choiceChanged
]

{ #category : 'initialization' }
MrgConflictPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 5;
		  add: title expand: false;
		  add: (SpPanedLayout newTopToBottom
				   add: self versionsLayout;
				   add: (self layoutOf: result named: 'Result');
				   yourself);
		  add: message expand: false;
		  add: self buttonsLayout expand: false;
		  yourself
]

{ #category : 'private' }
MrgConflictPresenter >> hasMarkers: aString [

	^ aString lines anySatisfy: [ :line | line beginsWith: (String new: 7 withAll: $<) ]
]

{ #category : 'initialization' }
MrgConflictPresenter >> initialize [

	whenChosen := [ ].
	super initialize
]

{ #category : 'initialization' }
MrgConflictPresenter >> initializePresenters [

	title := self newLabel.
	message := self newLabel.
	versions := MrgTriple base: self newReadOnlyText ours: self newReadOnlyText theirs: self newReadOnlyText.
	result := self newText.
	buttons := {
		           (self newButtonLabeled: 'Take ours' do: [ self choose: #ours ]).
		           (self newButtonLabeled: 'Take base' do: [ self choose: #base ]).
		           (self newButtonLabeled: 'Take theirs' do: [ self choose: #theirs ]).
		           (self newButtonLabeled: 'Take result' do: [ self chooseWrittenText ]).
		           (self newButtonLabeled: 'Undo' do: [ self undoChoice ]) }
]

{ #category : 'private' }
MrgConflictPresenter >> isUtf8 [
	"A file in another encoding is shown as it is, byte by byte."

	^ #( base ours theirs ) allSatisfy: [ :side |
			  [
				  (item textOf: side) asByteArray utf8Decoded.
				  true ]
				  on: ZnCharacterEncodingError
				  do: [ :error | false ] ]
]

{ #category : 'accessing' }
MrgConflictPresenter >> item [

	^ item
]

{ #category : 'accessing' }
MrgConflictPresenter >> item: aMergeItem [
	"Show this conflict, or nothing when it is nil."

	item := aMergeItem.
	self refresh
]

{ #category : 'initialization' }
MrgConflictPresenter >> layoutOf: aPresenter named: aString [

	^ SpBoxLayout newTopToBottom
		  add: aString expand: false;
		  add: aPresenter;
		  yourself
]

{ #category : 'private' }
MrgConflictPresenter >> lineEnd [

	^ (#( ours theirs ) anySatisfy: [ :side | (item textOf: side) includesSubstring: String crlf ])
		  ifTrue: [ String crlf ]
		  ifFalse: [ String lf ]
]

{ #category : 'private' }
MrgConflictPresenter >> markers [

	^ MrgConflictMarkers new
		  oursLabel: 'ours';
		  theirsLabel: 'theirs';
		  yourself
]

{ #category : 'accessing' }
MrgConflictPresenter >> messageText [

	^ message label
]

{ #category : 'initialization' }
MrgConflictPresenter >> newButtonLabeled: aString do: aBlock [

	^ self newButton
		  label: aString;
		  action: aBlock;
		  yourself
]

{ #category : 'initialization' }
MrgConflictPresenter >> newReadOnlyText [

	^ self newText
		  beNotEditable;
		  yourself
]

{ #category : 'private' }
MrgConflictPresenter >> refresh [

	message label: ''.
	buttons do: [ :button | button enabled: item isNotNil ].
	item ifNil: [
			title label: 'No conflict is selected.'.
			versions versions , { result } do: [ :each | each text: '' ].
			^ self ].
	title label: item label , ': ' , item reason.
	#( base ours theirs ) do: [ :side | (versions side: side) text: (self shown: (item textOf: side)) ].
	result text: (self shown: (item contentsWith: self markers lineEnd: String lf))
]

{ #category : 'accessing' }
MrgConflictPresenter >> resultText [

	^ result text asString
]

{ #category : 'accessing' }
MrgConflictPresenter >> resultText: aString [

	result text: aString
]

{ #category : 'private' }
MrgConflictPresenter >> shown: aString [
	"The merge has bytes, with the ends of line of the file."

	| text |
	text := aString ifNil: [ '' ].
	^ (self isUtf8
		   ifTrue: [ text asByteArray utf8Decoded ]
		   ifFalse: [ text ]) withInternalLineEndings
]

{ #category : 'accessing' }
MrgConflictPresenter >> textOf: aSide [
	"What is shown for the side."

	^ (versions side: aSide) text asString
]

{ #category : 'choosing' }
MrgConflictPresenter >> undoChoice [

	item undoChoice.
	self choiceChanged
]

{ #category : 'initialization' }
MrgConflictPresenter >> updatePresenter [

	self refresh
]

{ #category : 'initialization' }
MrgConflictPresenter >> versionsLayout [

	^ SpBoxLayout newLeftToRight
		  spacing: 5;
		  add: (self layoutOf: versions ours named: 'Ours');
		  add: (self layoutOf: versions base named: 'Base');
		  add: (self layoutOf: versions theirs named: 'Theirs');
		  yourself
]

{ #category : 'events' }
MrgConflictPresenter >> whenChosenDo: aBlock [

	whenChosen := aBlock
]
