#!/bin/sh
# Use the merge driver and the command `resolve` in real repositories, made for
# this in a temporary directory. The tool must be installed: see bin/tonel-merge.
#
#   check-git.sh
#
# Each check compares the files of the work tree with what they must be. When
# the tool fails, they must be what Git makes without it.
set -u

# shellcheck source=scripts/repositories.sh
. "$(dirname "$0")/repositories.sh"
cp "$GIT_CONFIG_GLOBAL" "$place/config.before"

# --- The driver

file='src/It'\''s é/Foo.class.st'
added_base() { class Foo A a '^ 1' z '^ 1' | put "$file"; }
added_ours() { class Foo A a '^ 1' b '^ 2' z '^ 1' | put "$file"; }
added_theirs() { class Foo A a '^ 1' c '^ 3' z '^ 1' | put "$file"; }
added=$(class Foo A a '^ 1' b '^ 2' c '^ 3' z '^ 1')

begin 'merge'
branches added_base added_ours added_theirs
git merge -q -m merge theirs > output 2>&1
is 'status' 0 $?
is 'messages' '' "$(grep -v '^Auto-merging' output)"
is 'file' "$added" "$(cat "$file")"

begin 'rebase'
branches added_base added_ours added_theirs
git rebase -q theirs > output 2>&1
is 'status' 0 $?
is 'file' "$added" "$(cat "$file")"

begin 'cherry-pick'
branches added_base added_ours added_theirs
git cherry-pick theirs > output 2>&1
is 'status' 0 $?
is 'file' "$added" "$(cat "$file")"

begin 'revert'
added_base
commit base
added_ours
commit ours
class Foo A a '^ 1' b '^ 2' c '^ 3' z '^ 1' | put "$file"
commit more
git revert --no-edit HEAD~1 > output 2>&1
is 'status' 0 $?
is 'file' "$(class Foo A a '^ 1' c '^ 3' z '^ 1')" "$(cat "$file")"

changed_base() { class Foo A a '^ 1' b '^ 1' | put Foo.class.st; }
changed_ours() { class Foo A a '^ 2' b '^ 1' c '^ 2' | put Foo.class.st; }
changed_theirs() { class Foo A a '^ 3' b '^ 1' d '^ 3' | put Foo.class.st; }

begin 'conflict'
branches changed_base changed_ours changed_theirs
git -c merge.conflictStyle=diff3 merge theirs > output 2>&1
is 'status' 1 $?
has 'message' 'CONFLICT Foo.class.st: Foo>>#a, changed on both sides' "$(cat output)"
is 'markers' '<<<<<<< |||||||  =======  >>>>>>>' "$(grep -E '^(<<<<<<<|\|\|\|\|\|\|\||=======|>>>>>>>)' Foo.class.st | cut -c 1-7 | tr '\n' ' ' | sed 's/ =/  =/;s/= /=  /;s/ $//')"
has 'names' '>>>>>>> theirs' "$(cat Foo.class.st)"
is 'other methods' 3 "$(grep -c -E '>> (b|c|d) ' Foo.class.st)"

begin 'a renamed method in two protocols'
long() { printf 'self doOneThing.\n\tself doAnotherThing.\n\t^ self theLastThing: %s' "$1"; }
renamed_base() { { class Foo A; protocol=private; methods old "$(long 1)"; } | put Foo.class.st; }
renamed_ours() { { class Foo A; protocol=accessing; methods new "$(long 1)"; } | put Foo.class.st; }
renamed_theirs() { { class Foo A; protocol=computing; methods old "$(long 2)"; } | put Foo.class.st; }
branches renamed_base renamed_ours renamed_theirs
git merge theirs > output 2>&1
is 'status' 1 $?
has 'message' 'CONFLICT Foo.class.st: Foo>>#new, put in two protocols' "$(cat output)"
is 'both versions' 2 "$(grep -c '>> new' Foo.class.st)"

begin 'two common ancestors'
added_base
commit base
git checkout -q -b theirs
class Foo A a '^ 1' m '^ 1' z '^ 1' | put "$file"
commit one
git checkout -q -b ours main
class Foo A a '^ 2' z '^ 1' | put "$file"
commit two
git merge -q -m crossed theirs > /dev/null
git checkout -q theirs
git merge -q -m crossed ours~1 > /dev/null
class Foo A a '^ 2' m '^ 1' t '^ 1' z '^ 1' | put "$file"
commit three
git checkout -q ours
class Foo A a '^ 2' m '^ 1' o '^ 1' z '^ 1' | put "$file"
commit four
is 'ancestors' 2 "$(git merge-base --all ours theirs | wc -l | tr -d ' ')"
git merge -q -m merge theirs > output 2>&1
is 'status' 0 $?
is 'file' "$(class Foo A a '^ 2' m '^ 1' o '^ 1' t '^ 1' z '^ 1')" "$(cat "$file")"

# --- The driver when the tool cannot work: the files are the ones of Git

text_base() { printf 'one\ntwo\nthree\n' | put Foo.class.st; }
text_ours() { printf 'one\n2\nthree\n' | put Foo.class.st; }
text_theirs() { printf 'one\nII\nthree\n' | put Foo.class.st; }

# Merge without the driver, then with it, and compare.
as_git() {
	branches "$@"
	mv .gitattributes "$place/attributes"
	git -c merge.conflictStyle=diff3 merge theirs > /dev/null 2>&1
	expected_status=$?
	expected=$(cat Foo.class.st)
	git merge --abort 2> /dev/null
	mv "$place/attributes" .gitattributes
	git checkout -q .gitattributes
	git -c merge.conflictStyle=diff3 merge theirs > output 2>&1
	is 'status' "$expected_status" $?
	is 'file' "$expected" "$(cat Foo.class.st)"
}

begin 'not Tonel'
as_git text_base text_ours text_theirs
has 'message' 'was not understood' "$(cat output)"

begin 'no image'
TONEL_MERGE_IMAGE=$place/none.image
export TONEL_MERGE_IMAGE
as_git changed_base changed_ours changed_theirs
has 'message' 'there is no image' "$(cat output)"
unset TONEL_MERGE_IMAGE

# The image that stays needs no temporary directory.
begin 'no temporary directory'
stay=${TONEL_MERGE_STAY-}
TONEL_MERGE_STAY=0
export TONEL_MERGE_STAY
real_directory=${TMPDIR-}
TMPDIR=$place/none
export TMPDIR
as_git changed_base changed_ours changed_theirs
has 'message' 'cannot make a temporary directory' "$(cat output)"
if [ -n "$real_directory" ]; then TMPDIR=$real_directory; else unset TMPDIR; fi
if [ -n "$stay" ]; then TONEL_MERGE_STAY=$stay; else unset TONEL_MERGE_STAY; fi

begin 'an image that crashes'
printf '#!/bin/sh\necho broken >&2\nkill -SEGV $$\n' > "$place/crash"
chmod +x "$place/crash"
TONEL_MERGE_VM=$place/crash
export TONEL_MERGE_VM
as_git changed_base changed_ours changed_theirs
has 'message' 'the Pharo image failed' "$(cat output)"

# The script waits ten seconds more than the image: here, one second in all.
begin 'an image that does not end'
printf '#!/bin/sh\nexec sleep 1000\n' > "$place/crash"
TONEL_MERGE_TIMEOUT=-9
export TONEL_MERGE_TIMEOUT
as_git changed_base changed_ours changed_theirs
has 'message' 'the Pharo image failed' "$(cat output)"
unset TONEL_MERGE_VM TONEL_MERGE_TIMEOUT

begin 'a merge that takes too long'
TONEL_MERGE_TIMEOUT=0
export TONEL_MERGE_TIMEOUT
as_git changed_base changed_ours changed_theirs
has 'message' 'took too long' "$(cat output)"
unset TONEL_MERGE_TIMEOUT

# --- The command for what goes from one file to another

moved_base() { class Foo A a '^ 1' b '^ 1' | put A/Foo.class.st; }
moved_ours() {
	class Foo A b '^ 1' | put A/Foo.class.st
	extension Foo B a '^ 1' | put B/Foo.extension.st
}
moved_theirs() { class Foo A a '^ 2' b '^ 1' | put A/Foo.class.st; }

begin 'resolve a method that became an extension'
branches moved_base moved_ours moved_theirs
git merge theirs > output 2>&1
is 'status of Git' 1 $?
before=$(git rev-parse HEAD)
"$tool" resolve > output 2>&1
is 'status' 0 $?
is 'class' "$(class Foo A b '^ 1')" "$(cat A/Foo.class.st)"
is 'extension' "$(extension Foo B a '^ 2')" "$(cat B/Foo.extension.st)"
is 'unmerged' '' "$(git ls-files -u)"
is 'no commit' "$before" "$(git rev-parse HEAD)"
rm output
git commit -q -m merge
is 'commit' '' "$(git status --short)"

# The class loses a variable on one side. The other uses it in a new subclass of a
# subclass that nobody changed, so that only the work tree says what is above.
variable_base() {
	class Foo A | sed "s/#superclass : 'Object',/&\\
	#instVars : [\\
		'x',\\
		'y'\\
	],/" | put A/Foo.class.st
	class Middle A | sed 's/Object/Foo/' | put A/Middle.class.st
}
variable_ours() {
	variable_base
	grep -v "'x'," A/Foo.class.st > new
	mv new A/Foo.class.st
}
variable_theirs() {
	variable_base
	class Bar A m '^ x' | sed 's/Object/Middle/' | put A/Bar.class.st
}

begin 'resolve a removed variable'
branches variable_base variable_ours variable_theirs
git merge --no-commit theirs > output 2>&1
is 'status of Git' 0 $?
"$tool" resolve > output 2>&1
is 'status' 1 $?
has 'message' 'Bar>>#m uses the variable x, which the other side removed' "$(cat output)"
is 'unmerged' 'A/Bar.class.st' "$(git diff --name-only --diff-filter=U)"

# One side gives a method another name. The driver sees one file at a time, and has
# no conflict.
begin 'resolve a new name that is in two files'
name_ours() { class Foo A new "$(long 1)" | put A/Foo.class.st; }
name_theirs() {
	class Foo A old "$(long 2)" | put A/Foo.class.st
	extension Foo B new '^ 42' | put B/Foo.extension.st
}
name_base() { class Foo A old "$(long 1)" | put A/Foo.class.st; }
branches name_base name_ours name_theirs
git merge --no-commit theirs > output 2>&1
is 'status of Git' 0 $?
"$tool" resolve > output 2>&1
is 'status' 1 $?
has 'message' 'Foo>>#new, put in two files' "$(cat output)"
is 'unmerged' 'A/Foo.class.st B/Foo.extension.st' "$(git diff --name-only --diff-filter=U | tr '\n' ' ' | sed 's/ $//')"

begin 'resolve a method that has a new name and is also elsewhere'
copy_ours() {
	name_ours
	extension Foo B old "$(long 1)" | put B/Foo.extension.st
}
copy_theirs() { { class Foo A; protocol=computing; methods old "$(long 2)"; } | put A/Foo.class.st; }
branches name_base copy_ours copy_theirs
git merge --no-commit theirs > output 2>&1
is 'status of Git' 0 $?
"$tool" resolve > output 2>&1
is 'status' 1 $?
has 'message' 'Foo>>#old, moved here, and also given another name' "$(cat output)"
is 'unmerged' 'B/Foo.extension.st' "$(git diff --name-only --diff-filter=U)"

begin 'resolve a method that has only a string, a new name, and is also elsewhere'
string_base() { class Foo A old "^ 'Choose the file to open, then press the button.'" | put A/Foo.class.st; }
string_ours() {
	class Foo A new "^ 'Choose the file to open, then press the button.'" | put A/Foo.class.st
	extension Foo B old "^ 'Choose the file to open, then press the button.'" | put B/Foo.extension.st
}
string_theirs() { class Foo A old "^ 'Choose a folder to open, then press the button.'" | put A/Foo.class.st; }
branches string_base string_ours string_theirs
git merge --no-commit theirs > output 2>&1
is 'status of Git' 0 $?
"$tool" resolve > output 2>&1
is 'status' 1 $?
is 'unmerged' 'B/Foo.extension.st' "$(git diff --name-only --diff-filter=U)"

begin 'resolve in a rebase'
branches moved_base moved_theirs moved_ours
git rebase theirs > output 2>&1
is 'status of Git' 1 $?
"$tool" resolve > output 2>&1
is 'status' 0 $?
is 'extension' "$(extension Foo B a '^ 2')" "$(cat B/Foo.extension.st)"
rm output
git rebase --continue > /dev/null 2>&1
is 'rebase' 0 $?

begin 'resolve in a cherry-pick'
branches moved_base moved_ours moved_theirs
git cherry-pick theirs > output 2>&1
"$tool" resolve > output 2>&1
is 'status' 0 $?
is 'extension' "$(extension Foo B a '^ 2')" "$(cat B/Foo.extension.st)"

begin 'resolve in a revert'
moved_theirs
commit base
moved_base
commit changed
moved_ours
commit moved
git revert --no-edit HEAD~1 > output 2>&1
is 'status of Git' 1 $?
"$tool" resolve > output 2>&1
is 'status' 0 $?
is 'extension' "$(extension Foo B a '^ 2')" "$(cat B/Foo.extension.st)"

begin 'resolve with a conflict'
branches moved_base moved_ours moved_theirs
class Foo A b '^ 1' | put A/Foo.class.st
extension Foo B a '^ 3' | put B/Foo.extension.st
commit again
git merge theirs > output 2>&1
"$tool" resolve > output 2>&1
is 'status' 1 $?
has 'message' 'CONFLICT B/Foo.extension.st: Foo>>#a' "$(cat output)"
is 'unmerged' 'B/Foo.extension.st' "$(git diff --name-only --diff-filter=U)"
is 'versions with the extension' 2 "$(git ls-files -u | cut -d ' ' -f 3 | cut -c 1)"
is 'class' "$(class Foo A b '^ 1')" "$(cat A/Foo.class.st)"
"$tool" resolve --theirs > output 2>&1
is 'status with a side' 0 $?
is 'extension' "$(extension Foo B a '^ 2')" "$(cat B/Foo.extension.st)"

begin 'resolve leaves what somebody edited'
branches moved_base moved_ours moved_theirs
git merge theirs > output 2>&1
echo mine > A/Foo.class.st
"$tool" resolve > output 2>&1
is 'status' 1 $?
is 'class' mine "$(cat A/Foo.class.st)"
has 'message' 'A/Foo.class.st was changed after the merge' "$(cat output)"

begin 'resolve when Git does nothing'
added_base
commit base
"$tool" resolve > output 2>&1
is 'status' 2 $?
has 'message' 'Git is not in a merge' "$(cat output)"

# One side renames a method and moves it to another file, and the other changes it.
away_base() { class Foo A a '^ 1' old "$(long 1)" | put A/Foo.class.st; }
away_ours() {
	class Foo A a '^ 1' | put A/Foo.class.st
	extension Foo B new "$(long 1)" | put B/Foo.extension.st
}
away_theirs() { class Foo A a '^ 1' old "$(long 2)" | put A/Foo.class.st; }

begin 'resolve follows a method with another name in another file'
branches away_base away_ours away_theirs
git merge theirs > output 2>&1
is 'status of the merge' 1 $?
"$tool" resolve > output 2>&1
is 'status' 0 $?
is 'class' "$(class Foo A a '^ 1')" "$(cat A/Foo.class.st)"
is 'extension' "$(extension Foo B new "$(long 2)")" "$(cat B/Foo.extension.st)"

# --- Merges that are clean and wrong

wrong_base() {
	class Foo A a '^ self zork' zork '^ 1' | put A/Foo.class.st
	class Bar A b '^ 1' | put A/Bar.class.st
	class Baz A c '^ 1' | put A/Baz.class.st
}
wrong_ours() {
	wrong_base
	class Foo A a '^ 1' | put A/Foo.class.st
}
wrong_theirs() {
	wrong_base
	class Bar A b '^ Foo new zork' | put A/Bar.class.st
}
# The same, but another class has the method.
right_theirs() {
	wrong_theirs
	class Baz A c '^ 1' zork '^ 2' | put A/Baz.class.st
}
expected='WARNING A/Bar.class.st:11: Bar>>#b calls #zork, and we removed Foo>>#zork from A/Foo.class.st'

begin 'warn after a merge'
branches wrong_base wrong_ours wrong_theirs
git merge theirs > output 2>&1
is 'status of the merge' 0 $?
"$tool" warn > output 2>&1
is 'status' 1 $?
is 'message' "$expected" "$(cat output)"
is 'line' '	^ Foo new zork' "$(sed -n 11p A/Bar.class.st)"
rm output
is 'work tree' '' "$(git status --porcelain)"
mkdir -p D
(cd D && "$tool" warn HEAD) > output 2>&1
is 'status in a directory' 1 $?
"$tool" warn ours~1 > output 2>&1
is 'status without a merge' 2 $?
has 'message without a merge' 'is not a merge of two sides' "$(cat output)"

begin 'warn when all is right'
branches wrong_base wrong_ours right_theirs
git merge theirs > output 2>&1
"$tool" warn > output 2>&1
is 'status' 0 $?
is 'message' 'tonel-merge: no warning' "$(cat output)"

begin 'warn from a hook'
branches wrong_base wrong_ours wrong_theirs
mkdir -p .git/hooks
cat > .git/hooks/post-merge <<-END
	#!/bin/sh
	git rev-parse -q --verify HEAD^2 > /dev/null || exit 0
	exec '$tool' warn
END
chmod +x .git/hooks/post-merge
git merge theirs > output 2>&1
is 'status of the merge' 0 $?
has 'message' "$expected" "$(cat output)"
git checkout -q -b behind HEAD^1
git merge ours > output 2>&1
is 'status without a merge commit' 0 $?
is 'no message' '' "$(grep tonel-merge: output)"

begin 'resolve warns before the commit'
branches wrong_base wrong_ours wrong_theirs
git merge --no-commit theirs > output 2>&1
"$tool" resolve > output 2>&1
is 'status' 0 $?
has 'message' "$expected" "$(cat output)"
has 'result' 'no conflict is left' "$(cat output)"

begin 'configuration'
is 'configuration' "$(cat "$place/config.before")" "$(cat "$GIT_CONFIG_GLOBAL")"

report
