# Text: diff, merge and patches

The package `TextMerge` works on any text and needs no other package. Load it
with the group `Text` of the baseline.

A text is a string of characters or of bytes. A line ends with a line feed. A
string from the image has carriage returns instead: send it
`withUnixLineEndings` first.

## Diff

```smalltalk
| diff |
diff := MrgLineDiff fromText: 'a<l>b<l>c<l>' expandMacros toText: 'a<l>c<l>' expandMacros.
diff changes "one change: the line 2 was removed"
```

## Merge

```smalltalk
| merge |
merge := MrgTextMerge
	base: 'a<l>b<l>c<l>d<l>' expandMacros
	ours: 'A<l>b<l>c<l>d<l>' expandMacros
	theirs: 'a<l>b<l>c<l>D<l>' expandMacros.
merge hasConflicts. "false"
merge contents lines "#('A' 'b' 'c' 'D')"
```

- `markers:` takes a `MrgConflictMarkers`: the style, the labels, and the size of
  the markers. The styles are `#merge`, `#diff3` and `#zdiff3`, as in Git.
- `favor:` takes `#ours`, `#theirs` or `#union`. No conflict is left then.

## Patches

`MrgPatch` reads and writes the format of `git diff`. `git apply` takes what it
writes, and it applies what `git diff` writes.

```smalltalk
| old new patch |
old := { ('a.txt' -> 'one') } asDictionary.
new := { ('a.txt' -> 'two'). ('b.txt' -> 'three') } asDictionary.
patch := MrgPatch from: old to: new.
(patch applyTo: old) = new "true"
```

It does not know binary patches, nor the combined patches of a merge.

## The same results as Git

`git merge-file` is the reference: the merge has the same bytes and the same
number of conflicts, in each style and with each choice. The tests compare both
on random texts, and on files of real merges.

The algorithm is the one of Eugene Myers (*An O(ND) Difference Algorithm and Its
Variations*, 1986), as in Git. Git also moves groups of changed lines, and puts
frequent lines aside. These rules decide where the conflicts are, so they are
followed here too. They were written again in Pharo: no code comes from Git.

Three differences are known:

- **Very large changes.** Git stops looking for the shortest diff when it costs
  too much. This package always finds it, so the two can put the same lines
  together in another way. Both results are right. With
  `--diff-algorithm=minimal`, Git gives the same bytes as here.
- **`git merge` is not `git merge-file`.** `git merge` uses another algorithm by
  default, `histogram`. It can put the lines together in another way. When the
  driver has to merge a file as text, it asks Git to do it with `histogram`.
- **A last line without a line feed, in a patch.** `git apply` lets it fit a line
  that has one. This package refuses the patch.
