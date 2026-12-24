# Changelog

## Unreleased

- A merge driver for Git: `git merge`, `git rebase`, `git cherry-pick` and
  `git revert` merge Tonel files by methods.
- The driver uses one image for the files of a merge, and of the merges that come
  soon after. It ends by itself after a minute.
- `tonel-merge resolve` merges all the Tonel files of a merge together, and
  follows a class or a method that went to another file, also when the method has
  another name there.
- `tonel-merge resolve`, and `tonel-merge warn` after a commit, warn about a
  method that uses what the other side removed or renamed: a method, a class or a
  variable.
- `tonel-merge install` prepares a Pharo image, and says how to configure Git.
- `MrgTonelMerge` and `MrgPackageMerge` do the same merges from Pharo.
- A pane of the inspector shows the conflicts of a merge, and lets you choose.
- *Merge by methods*, in the menu of a repository in Iceberg, merges a branch. You
  choose for each conflict in a window, and it commits with both parents and loads
  the result.
- `MrgTextMerge`, `MrgLineDiff` and `MrgPatch` merge, compare and patch text,
  with the results of Git.
- Pharo 13, 14 and 15 are supported, on macOS, Linux and Windows.
