# Merging from Pharo

Load the groups of the baseline that you need:

| Group | What is in it |
| --- | --- |
| `Text` | The diff, the merge and the patches of text |
| `Git` | `Text`, the merge of Tonel files, and what the script needs |
| `UI` | `Text`, the merge of Tonel files, and the pane of the inspector |
| `Iceberg` | `UI`, and the merge of a branch in [Iceberg](iceberg.md) |
| `default` | `Git` and `Iceberg` |
| `Tests` | Everything, with the tests |

```smalltalk
Metacello new
	baseline: 'TonelMerge';
	repository: 'github://Gabriel-Darbord/pharo-tonel-merge:main/src';
	load: 'UI'
```

The comment of each class has an example.

## One file

`MrgTonelMerge` merges three versions of a file. Here both sides changed one
method:

```smalltalk
| file merge conflict |
file := [ :body | 'Class { #name : #Foo }<l><l>Foo %>%> bar [<l><t>^ <1s><l>]<l>' expandMacrosWith: body ].
merge := MrgTonelMerge base: (file value: '1') ours: (file value: '2') theirs: (file value: '3').
merge hasConflicts. "true"
merge contents. "the file, with markers"
conflict := merge conflicts first.
conflict label. "Foo>>#bar"
conflict reason. "changed on both sides"
conflict choose: #theirs.
merge hasConflicts. "false"
merge contents = (file value: '3') "true"
```

A conflict takes `choose:` with `#ours`, `#theirs` or `#base`, or `chooseText:`
with a text of yours. `undoChoice` makes it a conflict again. `chooseAll:` takes
one side for all that is left.

`MrgTonelMerge` signals a `MrgTonelError` for a text that is not Tonel.
`MrgFileMerge` never does: it merges such a text by lines, and its `refusal` says
why.

## Packages

`MrgPackageMerge` merges all the files of one or more packages, and sees what
goes from one file to another. A version is a dictionary, from the path of each
file to its text:

```smalltalk
| class base ours theirs merge |
class := [ :name :body |
	'Class { #name : #<1s> }<l><l>{ #category : #all }<l><1s> %>%> area [<l><t>"The surface, with the border."<l><t>^ self width * self height + <2s><l>]<l>'
		expandMacrosWith: name with: body ].
base := { ('A/Box.class.st' -> (class value: 'Box' value: 'self border')) } asDictionary.
ours := { ('B/Box.class.st' -> (class value: 'Box' value: 'self border')) } asDictionary.
theirs := { ('A/Box.class.st' -> (class value: 'Box' value: 'self frame')) } asDictionary.
merge := MrgPackageMerge base: base ours: ours theirs: theirs.
merge hasConflicts. "false"
merge contents keys. "#('B/Box.class.st')"
(merge contents at: 'B/Box.class.st') = (class value: 'Box' value: 'self frame') "true"
```

- `MrgPackageMerge class>>#fromDirectories:ours:theirs:` reads three directories.
- `MrgPackageFiles class>>#ofPackageNamed:` makes a version from a package that is
  loaded in the image.
- `conflicts` are the pieces to choose, `merged` the ones that come from both
  sides, and `files` has a `MrgFileMerge` for each file that a side changed.

- `warnings` are what is wrong without being a conflict, for example a call to a
  method that the other side removed. Each is a `MrgWarning`, whose `text` names the
  two places. They can change when you choose for a conflict.

When the versions have only the files that a side changed, give the others with
`MrgPackageMerge class>>#versions:unchanged:`. They are read only when the merge
needs one, to know what is above a class or who has a method.

The texts hold bytes, with one character for each byte, as they are on the disk.

## The pane

Inspect a `MrgPackageMerge`, a `MrgFileMerge` or a `MrgTonelMerge` that has
conflicts. The pane "Conflicts" shows:

- the list of the conflicts, with the reason of each;
- the three sides of the selected one, with what changed in each;
- the result, which you can edit.

The buttons take one side, or the edited result, and take a choice back. The
merge you inspect has your choices: ask it for its `contents`.

[What is a conflict, and what is not](conflicts.md) lists the reasons.
