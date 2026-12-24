# Merging from Git

The script `bin/tonel-merge` connects Git and Pharo. It gives the files to a
Pharo image, and the image merges them.

## Commands

| Command | What it does |
| --- | --- |
| `tonel-merge install --vm <pharo> --image <file.image>` | Copies the image in `local/`, loads the project in the copy, and prints the lines for the configuration of Git. |
| `tonel-merge check` | Merges a small class, to see that the image works. |
| `tonel-merge driver …` | Merges one file. Git calls it. |
| `tonel-merge resolve [--ours \| --theirs]` | Merges all the Tonel files of the merge that Git is doing. |

Run `install` again after you update your clone, or to use another version of
Pharo.

## The driver

Git calls a merge driver for each file that both sides changed. The driver is
used when two things are there:

- the configuration says how to call it: `merge.tonel.driver`;
- an attribute says for which files: `*.st merge=tonel`.

The driver follows `merge.conflictStyle`, the size of the markers, and the
names that Git gives to the sides. The markers are around one method, or around
one entry of the definition of the class, and not around pieces of two methods.

Git gives no strategy option to a driver. So `git merge -X ours` does not choose
a side for the files that the driver merges. Use `tonel-merge resolve --ours`
after the merge.

### What the driver cannot see

Git gives the driver three versions of one file, and nothing else. This is
enough for most merges. It is not when code goes from one file to another:

- one side moved a class to another package, or gave it another name, and the
  other side changed it. Git finds the new file when the two files look alike.
  When it does not, it says that a file was modified and deleted;
- one side moved a method to an extension, and the other side changed it. The
  driver sees a method that one side removed and the other changed;
- a method, or a class, that the two sides put in two different packages. Git
  calls no driver, because no file has two changes. The merge has the method
  twice, and there is no conflict.

## `resolve`

`resolve` reads all the Tonel files that a side changed, and merges them
together. Run it when Git stopped with conflicts:

```sh
git merge topic         # stops with conflicts
tonel-merge resolve     # resolves what it can, and says what is left
git diff                # look at the result
git commit
```

It works for a merge, a cherry-pick, a revert, and each step of a rebase. It
does not need the driver to be configured.

- It changes a file only when the file is as the merge of Git left it. If you
  changed a file by hand, `resolve` says so and leaves it as it is.
- It adds to the index what has no conflict. What is left stays a conflict for
  Git, and has markers in the file.
- `--ours` and `--theirs` take one side of what is left, and only of that.
- It never commits.

Its status is 0 when no conflict is left, 1 when there are some, and 2 when it
could not do its work. In the last case, it changed nothing.

A merge that is clean for Git can still have a method twice, or a method that
uses a variable that is no longer there. To have such a merge checked too, stop
before the commit:

```sh
git merge --no-commit topic
tonel-merge resolve
git commit
```

`resolve` needs Git 2.40 or later. With an older one, it leaves more files as they
are, because it cannot know what Git made of them. The driver works with older
versions.

## When something fails

The driver never stops a merge. The file is merged as text, as Git does it
without a driver, when:

- a version of the file is not Tonel, or is not understood. This is not an
  error: the driver says nothing more;
- the image is not there, does not start, or has an error;
- there is no place for temporary files;
- the merge takes too long. The limit is 30 seconds, or what
  `TONEL_MERGE_TIMEOUT` says.

Except in the first case, a message says what happened. It starts with
`tonel-merge:`, and Git shows it with its own messages.

## Settings

`install` writes the paths of the virtual machine and of the image in
`local/settings`. These variables of the environment come first:

| Variable | Meaning |
| --- | --- |
| `TONEL_MERGE_VM` | The program that runs the image |
| `TONEL_MERGE_IMAGE` | The image, with the group `Git` of the baseline loaded |
| `TONEL_MERGE_TIMEOUT` | The time limit, in seconds |

## Why there is no server

The driver starts an image for each file, and the image stops after it. The
other way is one image that stays there and answers each call. Both were
measured, on a laptop that was busy with other work:

| Merge | Driver, one image for each file | Git alone, then `resolve` |
| --- | --- | --- |
| 1 file | 0.15 to 0.2 s | 0.45 s |
| 10 files | 1.4 to 2.1 s | 1.1 s |
| 100 files | 15 to 19 s | 7 to 8 s |

The files count only when both sides changed them: Git merges the others by
itself, whatever the size of the repository.

An image starts in less than a tenth of a second. This is all that a server
could save for each file. In exchange, there would be a process to start, to
watch and to stop, and it could be of another version than the script. For a
merge of many files, one image does them all after the merge: this is
`resolve`. The two ways give the same files.

To use `resolve` alone, do not configure the driver.
