# What is a conflict, and what is not

A wrong merge is much worse than a conflict. When the tool is not sure, it
leaves a conflict. This page says when.

## What is merged

- Methods are compared by their class, their side and their selector. Their
  place in the file does not count, so methods that were added at the same
  place are no conflict.
- When both sides changed one method, its lines are merged as Git merges them.
  The result is kept only when it is safe: see below.
- The protocol of a method and its source are merged apart. One side can move
  the method to another protocol while the other changes its source.
- The definition of the class is merged entry by entry: the superclass, the
  package, the tag, and so on. The variables, the traits and the other lists are
  merged by their names.
- The comment of the class is merged by lines.
- When one side only gave a method another selector, a change of the other side
  goes to the method with the new selector. The driver knows only the methods
  of one file: see below for the others.

`resolve` and `MrgPackageMerge` see more than one file. For them, also:

- a class that one side moved or renamed, and that the other changed, is
  merged in its new file. The two classes are the same one when at least half of
  the lines of their methods are the same, and when no other class looks like
  them;
- a method that one side moved to another file, as an extension or back, is
  merged in its new file;
- a method that one side moved to another file and also gave another selector is
  merged in its new file, with its new selector. The proof is the body: it is the
  same, it is not very short, and no other method of the class has it.

The order of the methods is the one of the side that changed it. What both sides
added at the same place comes in the order of Git: ours, then theirs.

## What is a conflict

### In a method

- Both sides changed the same lines, or lines that touch.
- One side removed the method, and the other changed it.
- Both sides added it, with two sources. This is a conflict even when only
  blanks differ.
- Both sides put it in two different protocols. This counts for a method that has
  a new selector too.
- One side gave it another selector, and the other removed it or gave it a third
  one. Each new method is in conflict.
- The lines go together, but the method would not be safe. It is safe when:
  - it can be read, and still has the same selector;
  - every name that is not defined in the method was used in the same way by one
    of the sides. For example, one side renames a temporary variable, and the
    other adds a line with the old name: this is a conflict;
  - no temporary variable or argument hides a name that a side used for
    something else;
  - no statement comes after a `^`, where it would never run.

### In the definition

- Both sides changed one entry in two ways.
- Both sides removed the same variable, and each added another one. They may
  have given it two names.
- One side removed a variable, and the other uses it in a method it changed or
  added. The driver sees only the methods in the file of the class. For the others,
  see below.
- One side changed the kind of the class, for example from a class to a trait,
  and the other changed the definition.
- The package, the category and the tag of the result would not agree with one
  another.
- Both sides added the class, with two definitions.

### Between files

Only `resolve` and `MrgPackageMerge` see these:

- both sides put a method, or a class, in two different places. This counts too
  when one side gave its name to a method that had another one;
- one side moved a method, and the other removed it;
- one side moved a method and gave it another selector, and the other removed it,
  moved it to a third file, or gave it a third selector;
- one side removed a class, and the other added a subclass or an extension of
  it;
- one side removed a package, and the other changed it;
- one side removed a variable, and the other uses it in an extension of the class
  or in a subclass. There is no conflict when a class above still has a variable
  with this name, because it may only have moved. Superclasses that no side changed
  are read from the work tree. `MrgPackageMerge` knows them only when you give it
  their files too;
- one side gave a method another selector, and also put the old method in another
  file, and the other changed its source or its protocol. There is no conflict
  when all the method in the other file does is to call the new name with the same
  arguments, as in `helpText ^ self description`: then it is another method. It can
  also say first that it is deprecated.

Git stops before the commit only when a file has a conflict. When the driver has
none, the merge is committed and none of this is checked. To check it, stop the
merge yourself, or look for warnings after it: see [the page about Git](git.md).

### When the tool does not follow

The tool believes in a new name only when there is a proof. Without one, it sees
something that was removed, and something that was added. When the other side
changed it, there is a conflict:

- a method that has another selector and another body, or a very short body;
- a class that has another name, and few lines in common with the old one.

## What is merged as text

A file that is not understood is merged by lines, as Git does it:

- a file that is not Tonel;
- a file with a mistake, such as a method that is there twice, or markers of an
  older merge;
- a class to which each side gave another name.

## What is only a warning

Some merges have no conflict, and are wrong: each side is right alone, and the two
together are not. `resolve`, `warn` and `MrgPackageMerge>>#warnings` name the two
places:

```text
WARNING A/Bar.class.st:11: Bar>>#b calls #zork, and we removed Foo>>#zork from A/Foo.class.st
```

One side removed or renamed something, and the other added or changed a method that
uses it. It can be:

- a method;
- a class, which the other side uses in a method, extends, or inherits from;
- a variable of an instance or of a class.

A warning changes no file. For `resolve`, a class that is missing for a subclass or
an extension, and a variable, are conflicts, as above. So these two are only
warnings when you look at a merge that is committed.

There is a warning only for what the merge itself broke, and only when this is
certain enough. There is none when:

- the use was there on the side that removed the thing, or that side still uses it
  somewhere. It was wrong before, or it is right for a reason that the tool does
  not see;
- somebody still has the method. For a message to `self`, `self class` or a class,
  this is a class above, or a subclass. For a message to `super`, it is only a class
  above. For any other message, it is any class of the project or of the Pharo image
  that merges;
- a class above is not in the project nor in the image that merges. For a message
  to `self`, any class that has the method is then enough;
- the class is in the image that merges, or a class above still has the variable;
- a file is in conflict there, or cannot be read.

So a call to a method with a common name, such as `value`, gives no warning. Neither
does a symbol, as in `perform: #zork`.

## What nobody tells you

The tool looks at the names inside a method, and not at what the program does. As
with Git, these merges have no conflict and no warning, and may be wrong:

- one side changes what a method does, and the other relies on how it was;
- one side gives a method another selector and also changes its body, and the
  other removes it. The new method is kept.

Run your tests after a merge.

## Where the result is not the one of Git

When Git has no conflict, the result is nearly always the same, byte for byte.
In the merges of the four repositories that were done again (see
[Working on this project](development.md)), it was different in these cases:

- two methods were added at the same place, and come in another order;
- both sides moved one method to two different files. Git keeps both, so the
  method is there twice. Here it is a conflict;
- one side added a `^` before the last statement of a method, and the other
  added a statement after it. Git puts both together. Here it is a conflict;
- one side removed a variable, and the other added subclasses that use it. Git
  puts both together, and the new methods use a variable that is not there. Here
  `resolve` leaves a conflict.
