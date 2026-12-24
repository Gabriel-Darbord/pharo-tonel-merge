#!/bin/sh
# Break the image that stays for the merge driver, in every way we know. Each time,
# the files must be what the driver makes without such an image, and in the end no
# process is left. The tool must be installed: see bin/tonel-merge.
#
#   check-staying-image.sh
#
# It takes some minutes, because it also waits for the images to end by themselves.
# On Windows, a script cannot make another program pause, nor press Ctrl-C for it,
# and there are other rights for files. What needs that is left out there.
set -u

# shellcheck source=scripts/repositories.sh
. "$(dirname "$0")/repositories.sh"

# A copy of the image has images that stay of its own: see `ask_server`.
settings=$home/local/settings
vm=${TONEL_MERGE_VM:-$(sed -n 's/^vm=//p' "$settings")}
image=${TONEL_MERGE_IMAGE:-$(sed -n 's/^image=//p' "$settings")}
cp "$image" "$place/copy.image"
cp "${image%.image}.changes" "$place/copy.changes"
cp "$(dirname "$image")"/*.sources "$place/" 2> /dev/null
TONEL_MERGE_VM=$vm
TONEL_MERGE_IMAGE=$place/copy.image
export TONEL_MERGE_VM TONEL_MERGE_IMAGE
server_of() { # program
	key=$(printf '%s\n%s' "$1" "$TONEL_MERGE_IMAGE" | cksum)
	echo "$home/local/server-${key%% *}"
}
server=$(server_of "$TONEL_MERGE_VM")
: > "$place/processes"
clean() {
	chmod 755 "$server" 2> /dev/null
	for program in half hangs hangs-to-stay child-hangs; do
		rm -rf "$(server_of "$place/$program")"
	done
	rm -rf "$place" "$server"
}
trap clean EXIT

now() {
	date +%s
}

# The process of the image that stays now. It is noted, to look for it at the end.
# The program can be a script that starts the image, as the one of get.pharo.org.
server_process() {
	{ read -r box < "$server/current" && read -r process < "$box/pid"; } 2> /dev/null || return 1
	while child=$(pgrep -P "$process" 2> /dev/null); do
		process=$child
	done
	echo "$process" >> "$place/processes"
	echo "$process"
}

is_running() {
	kill -0 "$1" 2> /dev/null || return 1
	case $(ps -o stat= -p "$1" 2> /dev/null) in Z*) return 1 ;; esac
}

waits_for() { # seconds, command
	end=$(($(now) + $1))
	shift
	until "$@"; do
		[ "$(now)" -lt "$end" ] || return 1
		sleep 0.01
	done
}

has_a_request() {
	for file in "$server"/*/*/options; do
		[ -f "$file" ] && [ ! -f "${file%options}status" ] && return
	done
	return 1
}

# Start a merge, and stop its image in the middle of a file. A small file can be
# ready before we see it, so we look again for the next one.
merge_until_the_middle() {
	git merge --no-commit theirs > "$place/output" 2>&1 &
	merge=$!
	process=$(server_process)
	if [ -n "$windows" ]; then
		is 'in the middle' yes "$(waits_for 20 has_a_request && echo yes)"
		return
	fi
	while waits_for 20 has_a_request && kill -STOP "$process"; do
		has_a_request && break
		kill -CONT "$process"
	done
	is 'in the middle' yes "$(has_a_request && echo yes)"
}

is_gone() {
	! is_running "$1"
}

# Forget what an earlier check left.
restart() {
	rm -rf "$server" 2> /dev/null
}

# A class that takes a second or more to merge, so that there is a middle.
big_class() { # name, body of the methods 1 to 1500 that a side changes, name of the new method
	awk -v name="$1" -v changed="$2" -v each="$3" -v added="$4" 'BEGIN {
		printf "Class {\n\t#name : \047%s\047,\n\t#superclass : \047Object\047,\n\t#category : \047A\047,\n\t#package : \047A\047\n}\n", name
		for (i = 1000; i < 4000; i++)
			printf "\n{ #category : \047all\047 }\n%s >> m%d [\n\n\t| a |\n\ta := %d.\n\ta := a + 1.\n\t^ a\n]\n", name, i, (i % 2 == each) ? changed : 0
		printf "\n{ #category : \047all\047 }\n%s >> %s [\n\n\t^ 1\n]\n", name, added
	}'
}
big_base() { big_class Big 0 0 zero | put Big.class.st; class Foo A a '^ 1' z '^ 1' | put Foo.class.st; }
big_ours() { big_class Big 1 0 zoo | put Big.class.st; class Foo A a '^ 1' b '^ 2' z '^ 1' | put Foo.class.st; }
big_theirs() { big_class Big 2 1 zork | put Big.class.st; class Foo A a '^ 1' c '^ 3' z '^ 1' | put Foo.class.st; }

# What the driver makes without an image that stays.
expect() {
	TONEL_MERGE_STAY=0 git merge --no-commit theirs > "$place/expected.output" 2>&1
	expected_status=$?
	expected=$(cat ./*.st | cksum)
	expected_output=$(cat "$place/expected.output")
	git merge --abort
}

as_expected() { # status
	is 'status' "$expected_status" "$1"
	is 'files' "$expected" "$(cat ./*.st | cksum)"
	is 'output' "$expected_output" "$(cat "$place/output")"
}

begin 'several files, one image'
restart
branches big_base big_ours big_theirs
expect
git merge --no-commit theirs > "$place/output" 2>&1
as_expected $?
first=$(server_process)
is 'an image stays' yes "$(is_running "$first" && echo yes)"
git merge --abort
git merge --no-commit theirs > "$place/output" 2>&1
as_expected $?
is 'the same image' "$first" "$(server_process)"

# The rest uses this repository, and starts from our side.
again() {
	name=$1
	git merge --abort 2> /dev/null
	git reset -q --hard ours
}

again 'the reader of the output does not wait'
restart
start=$(now)
git merge --no-commit theirs 2>&1 | cat > "$place/output"
as_expected "$expected_status"
is 'time' yes "$([ $(($(now) - start)) -lt 30 ] && echo yes)"
server_process > /dev/null

again 'the image is killed in the middle of a file'
merge_until_the_middle
kill -9 "$process"
wait "$merge"
as_expected $?

again 'the image was killed between two merges'
server_process > /dev/null || { git merge --no-commit theirs > "$place/output" 2>&1; again "$name"; }
killed=$(server_process)
kill -9 "$killed"
git merge --no-commit theirs > "$place/output" 2>&1
as_expected $?
is 'another image' yes "$([ "$(server_process)" != "$killed" ] && echo yes)"

again 'the directory is removed in the middle of a file'
merge_until_the_middle
old=$process
rm -rf "$server" 2> /dev/null
[ -n "$windows" ] || kill -CONT "$old"
wait "$merge"
as_expected $?
is 'the image without a directory ends' yes "$(waits_for 40 is_gone "$old" && echo yes)"

# The driver runs two programs when the answer is there. It asks Git for the style of
# a conflict before it reads the result, and copies the result with `cat`. We put
# our own programs in their place.
again 'the answer is removed'
mkdir -p "$place/before" "$place/after"
cat > "$place/before/git" <<-END
	#!/bin/sh
	rm -rf '$server' 2> /dev/null
	exec '$(command -v git)' "\$@"
END
cat > "$place/after/cat" <<-END
	#!/bin/sh
	'$(command -v cat)' "\$@"
	status=\$?
	rm -rf '$server' 2> /dev/null
	exit \$status
END
chmod +x "$place/before/git" "$place/after/cat"
drive() { # directory, body of our method, directory of the programs
	mkdir -p "$1"
	class Foo A a '^ 1' z '^ 1' > "$1/base"
	class Foo A a "$2" b '^ 2' z '^ 1' > "$1/ours"
	class Foo A a '^ 3' c '^ 3' z '^ 1' > "$1/theirs"
	(
		# On Windows, a name with a `:` cannot be in the path.
		[ $# -lt 3 ] || PATH=$(cd "$3" && pwd):$PATH
		"$tool" driver "$1/base" "$1/ours" "$1/theirs" 7 Foo.class.st base ours theirs 2> "$1/messages"
		echo "status $?" >> "$1/messages"
	)
}
for body in '^ 1' '^ 2'; do
	for when in before after; do
		restart
		(TONEL_MERGE_STAY=0 && export TONEL_MERGE_STAY && drive "$place/drive-0" "$body")
		drive "$place/drive-1" "$body"
		is "an image stays, $body" yes "$(is_running "$(server_process)" && echo yes)"
		drive "$place/drive-2" "$body" "$place/$when"
		# Git is not asked when there is no conflict.
		[ "$when$body" = 'before^ 1' ] ||
			is "removed $when, $body" '' "$(ls -d "$server"/*/*/result 2> /dev/null)"
		for number in 1 2; do
			is "file $number, $when, $body" "$(cat "$place/drive-0/ours")" "$(cat "$place/drive-$number/ours")"
			is "messages $number, $when, $body" "$(cat "$place/drive-0/messages")" "$(cat "$place/drive-$number/messages")"
		done
	done
done
# The next part needs its own image.
restart

if [ -z "$windows" ]; then

again 'an image that does not answer'
git merge --no-commit theirs > "$place/output" 2>&1
again "$name"
stopped=$(server_process)
kill -STOP "$stopped"
start=$(now)
git merge --no-commit theirs > "$place/output" 2>&1
as_expected $?
is 'time' yes "$([ $(($(now) - start)) -lt 30 ] && echo yes)"
# Where the driver could not kill it, it goes on now.
kill -CONT "$stopped" 2> /dev/null
is 'it ends' yes "$(waits_for 40 is_gone "$stopped" && echo yes)"

# The clock went on while the image did not run.
again 'the computer slept'
restart
TONEL_MERGE_STAY=5
export TONEL_MERGE_STAY
git merge --no-commit theirs > "$place/output" 2>&1
again "$name"
slept=$(server_process)
kill -STOP "$slept"
sleep 7
kill -CONT "$slept"
git merge --no-commit theirs > "$place/output" 2>&1
as_expected $?
is 'the old image ends' yes "$(waits_for 20 is_gone "$slept" && echo yes)"
unset TONEL_MERGE_STAY

fi

again 'another image was installed'
restart
git merge --no-commit theirs > "$place/output" 2>&1
again "$name"
old=$(server_process)
cp "$TONEL_MERGE_IMAGE" "$place/new.image"
sleep 1
touch "$place/new.image"
mv "$place/new.image" "$TONEL_MERGE_IMAGE"
is 'the old image ends' yes "$(waits_for 20 is_gone "$old" && echo yes)"
git merge --no-commit theirs > "$place/output" 2>&1
as_expected $?
is 'another image' yes "$([ "$(server_process)" != "$old" ] && echo yes)"

if [ -z "$windows" ]; then

again 'no right to write'
restart
mkdir -p "$server"
chmod 500 "$server"
git merge --no-commit theirs > "$place/output" 2>&1
as_expected $?
[ "$(id -u)" = 0 ] || is 'no image stays' '' "$(server_process)"
chmod 755 "$server"

fi

# The program works for one file, and fails to stay.
again 'an image that cannot stay'
restart
cat > "$place/half" <<-END
	#!/bin/sh
	case "\$*" in *stayIn*) echo >> '$place/tried'; exit 1 ;; esac
	exec '$vm' "\$@"
END
chmod +x "$place/half"
TONEL_MERGE_VM=$place/half git merge --no-commit theirs > "$place/output" 2>&1
as_expected $?
is 'it is tried once' 1 "$(grep -c '' "$place/tried")"

# The program never comes to the work of the image: first only for the image that stays,
# and then always.
cat > "$place/hangs" <<-END
	#!/bin/sh
	echo \$\$ >> '$place/hanging'
	exec sleep 3600
END
cat > "$place/hangs-to-stay" <<-END
	#!/bin/sh
	case "\$*" in *stayIn*) exec '$place/hangs' ;; esac
	exec '$vm' "\$@"
END
# As the script of get.pharo.org: the image is a child of it.
cat > "$place/child-hangs" <<-END
	#!/bin/sh
	case "\$*" in *stayIn*) '$place/hangs'; exit ;; esac
	exec '$vm' "\$@"
END
chmod +x "$place/hangs" "$place/hangs-to-stay" "$place/child-hangs"
none_hangs() {
	while read -r process; do
		is_gone "$process" || return 1
	done < "$place/hanging"
}
for program in hangs-to-stay child-hangs; do
	# Without this program, the children of a process are not known.
	[ $program = hangs-to-stay ] || command -v pgrep > /dev/null || continue
	again "an image that hangs when it starts, $program"
	: > "$place/hanging"
	start=$(now)
	TONEL_MERGE_VM=$place/$program git merge --no-commit theirs > "$place/output" 2>&1
	as_expected $?
	is 'time' yes "$([ $(($(now) - start)) -lt 40 ] && echo yes)"
	is 'it is tried once' 1 "$(grep -c '' "$place/hanging")"
	is 'it is killed' yes "$(waits_for 5 none_hangs && echo yes)"
done
again 'an image that always hangs'
: > "$place/hanging"
start=$(now)
(
	TONEL_MERGE_VM=$place/hangs
	TONEL_MERGE_TIMEOUT=2
	export TONEL_MERGE_VM TONEL_MERGE_TIMEOUT
	drive "$place/drive-3" '^ 1'
)
# Ten seconds for the image to start, two for the merge, and some for a slow computer.
is 'time' yes "$([ $(($(now) - start)) -lt 20 ] && echo yes)"
is 'merged as text' yes "$(grep -q 'is merged as text' "$place/drive-3/messages" && echo yes)"
is 'both are killed' '2 yes' "$(grep -c '' "$place/hanging") $(waits_for 5 none_hangs && echo yes)"

again 'two merges at once'
restart
cp -R . ../other
git merge --no-commit theirs > "$place/output" 2>&1 &
one=$!
(cd ../other && git merge --no-commit theirs > "$place/other.output" 2>&1) &
other=$!
wait "$one"
as_expected $?
wait "$other"
as_expected $?
is 'files of the other' "$expected" "$(cat ../other/*.st | cksum)"
server_process > /dev/null

# --- A rebase that the user stops

begin 'a rebase of 50 commits'
restart
number=1
file_with() { # number of methods of ours, of theirs
	set -- "$(seq 1 "$1" | awk '{ printf "o%02d x ", $1 }')" "$(seq 1 "$2" | awk '{ printf "t%02d x ", $1 }')"
	# shellcheck disable=SC2086
	class Foo A a 1 $1 $2 z 1 | put Foo.class.st
}
file_with 0 0
commit base
git checkout -q -b theirs
file_with 0 1
commit theirs
git checkout -q -b ours main
while [ $number -le 50 ]; do
	file_with $number 0
	commit "ours $number"
	number=$((number + 1))
done
before=$(git rev-parse ours)
result=$(file_with 50 1; cat Foo.class.st)
git checkout -q Foo.class.st
if [ -z "$windows" ]; then
	# A key of the terminal reaches Git and all that it started. What a script runs in
	# the background does not get this signal, so Perl starts Git.
	perl -e 'setpgrp; $SIG{INT} = "DEFAULT"; exec @ARGV' git rebase theirs > "$place/output" 2>&1 &
	rebase=$!
	is_at_commit_10() {
		{ read -r at < .git/rebase-merge/msgnum; } 2> /dev/null && [ "$at" -ge 10 ]
	}
	waits_for 60 is_at_commit_10
	kill -INT "-$rebase"
	wait "$rebase" 2> /dev/null
	server_process > /dev/null
	is 'it was stopped' yes "$([ -d .git/rebase-merge ] && echo yes)"
	rm -f .git/index.lock
	git rebase --abort
	is 'our commit' "$before" "$(git rev-parse HEAD)"
	# Git itself leaves the three files that it made for the driver.
	is 'nothing is left' '' "$(git status --short | grep -v '^?? \.merge_file_')"
	rm -f .merge_file_*
fi
git rebase theirs > "$place/output" 2>&1
is 'status' 0 $?
is 'file' "$result" "$(cat Foo.class.st)"
is 'commits' 51 "$(git rev-list --count main..HEAD)"
server_process > /dev/null

# --- In the end

name='no process is left'
start=$(now)
sort -u "$place/processes" > "$place/all"
all_gone() {
	while read -r process; do
		is_gone "$process" || return 1
	done < "$place/all"
}
is 'after ten minutes at most' yes "$(waits_for 600 all_gone && echo yes)"
echo "$(grep -c '' "$place/all") images stayed, and the last one ended after $(($(now) - start)) seconds"
is 'their directories' '' "$(ls -d "$server"/*/ 2> /dev/null)"
report
