# pharo-tonel-merge

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/Pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-tonel-merge/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-tonel-merge/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)

Merge Pharo code by methods instead of lines, from Git or from Pharo.

Git merges the lines of a Tonel file. When two branches each add a method at
the same place of a class, Git sees a conflict. This project reads the file as
a class with methods, so there is none:

```smalltalk
| base ours theirs merge |
base := 'Class { #name : #Foo }
'.
ours := base , '
Foo >> bar [
	^ 1
]
'.
theirs := base , '
Foo >> zork [
	^ 2
]
'.
merge := MrgTonelMerge base: base ours: ours theirs: theirs.
merge hasConflicts. "false"
merge contents "the class with both methods"
```

It gives you:

- a **merge driver**, so that `git merge`, `git rebase`, `git cherry-pick` and
  `git revert` merge `.st` files by methods;
- a **command**, `tonel-merge resolve`, that sees all the files of a merge. It
  follows a class or a method that went to another file, and warns when one side
  uses what the other removed;
- a **command in Iceberg**, *Merge by methods*, that merges a branch in the image.
  You choose for each conflict, and it commits and loads the result;
- a **library** for Pharo tools, with a pane of the inspector to choose a side
  for each conflict;
- the merge, the diff and the patches of **plain text**, with the results of
  Git, in a package that needs nothing else.

What no side touched keeps its bytes. When the tool is not sure, it leaves a
conflict. When it fails, for any reason, the file is merged as Git alone would.

## Install it for Git

You need Git, a Pharo 13, 14 or 15 image, and its virtual machine. On macOS or
Linux, or on Windows in *Git Bash*, the shell of Git for Windows:

```sh
git clone https://github.com/Gabriel-Darbord/pharo-tonel-merge.git
pharo-tonel-merge/bin/tonel-merge install --vm /path/to/pharo --image /path/to/Pharo.image
```

The image is copied: yours does not change. The command ends with the lines to
give to Git. It does not change your configuration by itself. On Windows, the
virtual machine is `PharoConsole.exe`: see [On Windows](docs/git.md#on-windows).

**For all your repositories**, tell Git once what the driver is, with the
lines that `install` printed:

```sh
git config --global merge.tonel.name 'Merge Pharo code by methods'
git config --global merge.tonel.driver "'/path/to/pharo-tonel-merge/bin/tonel-merge' driver %O %A %B %L %P %S %X %Y"
```

Then say which files use it. For every repository of yours, write
`*.st merge=tonel` in `~/.config/git/attributes`.

**For one repository**, use `git config` without `--global`, and write the same
line in the `.gitattributes` of the repository. You can commit this file: Git
merges as before for people who do not have the driver.

[Merging from Git](docs/git.md) has the commands, what happens when something
fails, and how long it takes.

## Load it in an image

```smalltalk
Metacello new
	baseline: 'TonelMerge';
	repository: 'github://Gabriel-Darbord/pharo-tonel-merge:main/src';
	load
```

The menu of a repository in Iceberg then has *Merge by methods*. Choose a branch,
choose for each conflict, and push *Commit*.

[Merging from Iceberg](docs/iceberg.md) says what happens then, and [Merging from
Pharo](docs/library.md) shows the objects behind it.

## What it does not do

- It does not find every wrong merge. When one side removes a method and the
  other adds a call to it, both are kept, and there is a warning only when no other
  class has such a method.
- It does not merge FileTree, nor files that are not Tonel. They are merged as
  text.
- In Git it never commits, and it does not load the result in an image. Only the
  window for Iceberg does this, when you push its button.

## And Iceberg?

Iceberg merges by methods too, in the image: it compares each side with the
common version, and puts the two lists of changes together. Its command, *Merge
to current*, stays beside the one of this project. They differ in three ways:

- Iceberg merges two commits, from the image. Here, Git can call the merge as
  well, so a rebase, a cherry-pick and a merge in a terminal have it.
- For Iceberg, a method that both sides changed is a conflict, and you choose
  one of the two sides. Here, the lines of the method are merged when the
  result is safe.
- Iceberg writes the files again from the objects. Here, what no side touched
  keeps its bytes.

Neither Iceberg nor Tonel is changed.

## Documentation

- [Merging from Git](docs/git.md)
- [What is a conflict, and what is not](docs/conflicts.md)
- [Merging from Iceberg](docs/iceberg.md)
- [Merging from Pharo](docs/library.md)
- [Text: diff, merge and patches](docs/text.md)
- [Working on this project](docs/development.md)
- [Changelog](CHANGELOG.md)

## License

[MIT](LICENSE)
