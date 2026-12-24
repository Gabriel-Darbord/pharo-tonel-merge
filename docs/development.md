# Working on this project

## The packages

| Package | What is in it |
| --- | --- |
| `TextMerge` | Diff, merge and patches of text |
| `TonelMerge` | Reading a Tonel file into pieces, and merging the pieces, the files and the packages |
| `TonelMerge-Git` | What `bin/tonel-merge` asks of the image |
| `TonelMerge-UI` | The pane of the inspector |
| `TonelMerge-Iceberg` | The merge of a branch in a repository of Iceberg, and its window |

Each has a package of tests, with the same name and `-Tests`.

The reader of Tonel is not the one of the package Tonel, because a merge needs
what that one leaves out: the blanks, the line ends, and the form of the
metadata. It keeps every byte. The parser of Tonel is the reference in the tests:
both must find the same methods.

Load everything, from a clone:

```smalltalk
Metacello new
	baseline: 'TonelMerge';
	repository: 'tonel:///path/to/pharo-tonel-merge/src';
	load: 'Tests'
```

## The checks

**The tests of the packages.** They need `git`. The examples in the comments of
the classes are tests too.

`MrgInvariantTest` merges random edits. It also merges every pair of edits of one
method: a new name, a new protocol, another line, or no method any more. Random
edits seldom put two of these on the same method. `MrgMethodMovesTest` does the
same with a method that can also go to another file.

**The tool with Git.** Install it, then:

```sh
scripts/check-git.sh
```

It makes repositories in a temporary directory, and does merges, rebases,
cherry-picks and reverts in them. It also breaks the tool in several ways, and
checks that the files are then as Git leaves them. With `TONEL_MERGE_STAY=0` it
checks the driver without an image that stays.

```sh
scripts/check-staying-image.sh
```

This one breaks the image that stays: it kills it in the middle of a file, removes
its directory, stops a rebase, and so on. Each time, the files must be what the
driver makes without such an image. Then it waits for all the images to end.

On Windows, it leaves out what the system does not have: to pause a process, to stop
a rebase with Ctrl-C, and to take away the right to write in a directory. The job
for Windows runs all the other checks, and the tests of the packages.

```sh
scripts/check-iceberg.sh
```

This one merges branches in an image, with the window that Iceberg's menu opens.
Then it asks Git for the parents of the commit, and for its files. A merge without a
conflict must give the same tree as Git with the driver.

**Real merges.** Two scripts do the merges of the history of a repository again,
and write down what each merge had to do. The clone gets a few new Git objects,
and nothing else:

```sh
git clone https://github.com/pharo-spec/NewTools
scripts/record-merges.sh NewTools dea2704 /tmp/records/files
scripts/record-trees.sh NewTools dea2704 /tmp/records/trees
```

A number at the end takes only that many merges, spread over the history. Then
`MrgRealMergesTest` does the merges, when `TONEL_MERGE_RECORDS` has the directory:

```sh
export TONEL_MERGE_RECORDS=/tmp/records
```

It checks that:

- each merge that is clean for Git gives the same bytes;
- each result has every change of both sides, and nothing else. `MrgMergeCheck`
  does this with the parser of Tonel, and with `git merge-file` for the methods
  that both sides changed. It does not use the code it checks;
- each method that was merged compiles;
- `MrgTextMerge` and `git merge-file` agree on each file.

`MrgHistoryReplay` compares the merges that had a conflict with what people
committed. `writeReportsIn:` writes a file for each difference. A difference is
not a fault: people also change other things in a merge, and they sometimes lose
a change. Someone has to look.

**Real warnings.** After a merge of the history, `tonel-merge warn <merge commit>`
says what is wrong in what people committed. The commits that come next show if a
warning is right: people repair the call, or put the method back.

These histories were done again completely:

| Repository | Revision |
| --- | --- |
| [NewTools](https://github.com/pharo-spec/NewTools) | `dea2704` |
| [Iceberg](https://github.com/pharo-vcs/iceberg) | `897ef1d` |
| [Roassal3](https://github.com/ObjectProfile/Roassal3) | `5da7e8d` |
| [Spec](https://github.com/pharo-spec/Spec) | `05c3d9f` |
