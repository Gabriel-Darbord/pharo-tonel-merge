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
| `tonel-merge warn [<merge commit>]` | Says what looks wrong in a merge that is committed. |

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

`resolve` looks for [warnings](conflicts.md#what-is-only-a-warning) when the merge
is ready. When this takes too long or fails, a message says so, and you have the
merge without the warnings.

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

## `warn`

A merge can be clean and wrong: one side removes a method, and the other adds a call
to it. `resolve` says so when it runs. The driver cannot: it sees one file, and the
call is often in another one. When nothing stopped the merge, ask after it:

```sh
git merge topic
tonel-merge warn
```

It looks at the last commit, or at the merge commit that you name. It prints a line
for each place, and changes nothing. [What is only a
warning](conflicts.md#what-is-only-a-warning) says what it looks for. Its status is
0 when there is nothing to say, 1 when there is a warning, and 2 when it could not
do its work.

To have this after each merge, put these lines in `.git/hooks/post-merge`, and make
the file executable:

```sh
#!/bin/sh
git rev-parse -q --verify HEAD^2 > /dev/null || exit 0
exec /path/to/pharo-tonel-merge/bin/tonel-merge warn
```

Git shows the warnings with its own messages. The merge is done before the hook
runs, so the hook cannot stop it. Git does not run it when you commit a merge that
had conflicts: `resolve` gives the warnings then.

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
| `TONEL_MERGE_STAY` | How long an image stays after its last file, in seconds. 60 when it is not given, and 0 for no such image |

## The image that stays

To start an image takes much longer than to merge a file. So the driver starts
one for the first file, and this image also merges the next ones: those of the
same merge, and of the merges that come soon after. You do not start it, and you
do not stop it.

It ends by itself:

- when it had nothing to do for a minute, or for the time that `TONEL_MERGE_STAY`
  says. The time when the computer sleeps counts;
- when `install` made another image;
- when its directory is no longer there.

The script and the image write files for each other, in a new directory of
`local/server` that only you can open. There is no socket, and nothing listens on
the network. Two merges at the same time use the same image, one file after the
other. When you use another image or virtual machine with the variables above, it
has an image of its own.

When something is wrong with the image that stays, the driver starts an image for
this file alone. This is so when it was killed, when it does not answer, or when
you cannot write in `local/`. The next file starts a new image that stays. An
image that is not ready after ten seconds is stopped. When one cannot even start,
the driver does not try again for ten minutes.

`TONEL_MERGE_STAY=0` is the way without it: one image for each file.

## On Windows

Use *Git Bash*, the shell of Git for Windows, to run `install` and the other
commands. Git itself can be called from any terminal: it runs the driver with this
shell.

Give `PharoConsole.exe` to `--vm`, and not `Pharo.exe`:

```sh
bin/tonel-merge install --vm 'C:\Pharo\vm\PharoConsole.exe' --image 'C:\Pharo\Pharo.image'
```

On Windows, two images cannot have the same file of changes open at the same time,
unless it is read-only. `install` makes the one of its copy read-only. When you give
an image of your own with `TONEL_MERGE_IMAGE`, do it yourself:
`chmod a-w Pharo.changes`.

## How long it takes

These are the seconds for a whole `git merge`, on a laptop that was busy with
other work. Both sides changed each file: Git merges the others by itself,
whatever the size of the repository.

| Merge | Git alone | Driver | Driver, one image for each file | Git alone, then `resolve` |
| --- | --- | --- | --- | --- |
| 1 file | 0.04 | 0.08 | 0.22 | 0.5 |
| 20 files | 0.04 | 0.7 | 3.6 | 1.5 |
| 300 files | 0.3 | 10 | 53 | 15 |

The first file of a merge can also wait for the image to start, which takes about
0.2 seconds. The merge of one file takes 2 or 3 milliseconds in the image. Most of
the rest is the time that Git needs to start the script.

`scripts/measure.sh` measures this on your computer.

To use `resolve` alone, do not configure the driver.
