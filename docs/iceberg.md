# Merging from Iceberg

Load the group `Iceberg` of the baseline, which is in `default`. Open the window of
Iceberg, *Git Repositories Browser*. The menu of a repository has *Merge by
methods*.

1. Choose the branch to merge into the one that is checked out. It can also be a
   branch of a remote: fetch first.
2. A window shows the conflicts. Take a side for each, or edit the result and take
   it. The window also shows the warnings: what the merge breaks without a conflict.
3. Change the message if you want, and push *Commit*. The button works when no
   conflict is left.

Then:

- the new commit has both parents, first your branch, then the other one. Its author
  is the one that Git knows for this repository;
- your branch is at this commit, and the files on the disk have its content;
- the image has the merged code of the packages that were loaded.

Nothing changes before you push the button. To stop the merge, close the window.

[What is a conflict, and what is not](conflicts.md) lists the reasons of the
conflicts, and the warnings.

## When it refuses

You get a message, and nothing changes, when:

- the image or the files have changes that are not committed;
- the image does not have the commit of the branch. Iceberg shows such a repository
  with a warning, and its command *Repair* helps;
- no branch is checked out;
- the branch has the other commit already, or it has no commit of its own. In the
  second case there is nothing to merge: Iceberg can move the branch;
- both sides changed a file that is not text, such as a picture;
- the merge adds a file, and there is one with this name that Git does not know.

## How it uses Iceberg

Iceberg is not changed. Its own window for a merge can only choose a side for each
method, and it writes the files again from the objects, so it could not show this
merge.

The new commit is written with the Git library that Iceberg has. For Iceberg, it is
then a commit that comes after the branch, like one that it pulls: Iceberg moves the
branch, writes the files and loads the packages itself.

When two branches have several common ancestors, Git merges those first, and Iceberg's
library takes one of them. The result can then have a conflict that `git merge` does
not have.

## From code

```smalltalk
| repository merge |
repository := IceRepository registry detect: [ :each | each name = 'my-project' ].
merge := MrgCommitMerge of: (repository branchNamed: 'topic') into: repository.
merge conflicts do: [ :each | each choose: #theirs ].
merge warnings.
merge commitWithMessage: merge message
```

`merge openWithSpec` opens the window.
