#!/bin/sh
# Measure the merge of 1, 20 and 300 files that both sides changed.
#
#   measure.sh <tool>...
#
# A tool is a `bin/tonel-merge` that is installed. For each number of files, a
# repository is made in a temporary directory. The same merge is done with Git
# alone, then with each tool as the driver, and as `resolve` after Git. Each time
# is the median of several merges, in seconds.
set -eu

place=$(mktemp -d "${TMPDIR:-/tmp}/measure.XXXXXX")
place=$(cd "$place" && pwd -P)
trap 'rm -rf "$place"' EXIT
rounds=${ROUNDS:-5}
sizes=${SIZES:-1 20 300}

GIT_CONFIG_GLOBAL=$place/config
GIT_CONFIG_SYSTEM=/dev/null
export GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM
git config --global user.name Test
git config --global user.email test@example.org
git config --global init.defaultBranch main
git config --global gc.auto 0

# A class of 30 methods, about 200 lines. A side changes a method of its own, and
# adds one at the same place as the other side, which is a conflict for Git.
class() { # name, value of the method 5, value of the method 25, added methods
	printf "Class {\n\t#name : '%s',\n\t#superclass : 'Object',\n\t#instVars : [\n\t\t'items'\n\t],\n\t#category : 'Measure',\n\t#package : 'Measure'\n}\n" "$1"
	number=10
	while [ $number -lt 40 ]; do
		value=1
		[ $number -ne 15 ] || value=$2
		[ $number -ne 35 ] || value=$3
		printf "\n{ #category : 'accessing' }\n%s >> method%s [\n\n\t| sum |\n\tsum := items inject: %s into: [ :all :each | all + each size ].\n\t^ sum max: 100\n]\n" "$1" $number "$value"
		number=$((number + 1))
	done
	[ -z "$4" ] || printf "\n{ #category : 'accessing' }\n%s >> %s [\n\n\t^ items size\n]\n" "$1" "$4"
}

now() {
	perl -MTime::HiRes=time -e 'printf "%.3f\n", time'
}

median() {
	sort -n | awk '{ line[NR] = $1 } END { printf "%.2f", line[int((NR + 1) / 2)] }'
}

# Git does not know the driver `tonel` here, unless the command says what it is: it
# merges the lines. The commands are run in the repository after a new checkout of our side.
time_of() {
	round=0
	while [ $round -lt "$rounds" ]; do
		git merge --abort 2> /dev/null || true
		git reset -q --hard ours
		sync
		start=$(now)
		"$@" > "$place/output" 2>&1 || true
		end=$(now)
		awk -v start="$start" -v end="$end" 'BEGIN { printf "%.3f\n", end - start }'
		round=$((round + 1))
	done | median
}

with_driver() {
	git -c merge.tonel.driver="'$1' driver %O %A %B %L %P %S %X %Y" merge --no-commit theirs
}

then_resolve() {
	git merge --no-commit theirs || true
	"$1" resolve
}

for size in $sizes; do
	git init -q "$place/$size"
	cd "$place/$size"
	echo '*.st merge=tonel' > .gitattributes
	for version in main theirs ours; do
		[ $version = main ] || git checkout -q -b $version main
		file=1
		while [ $file -le "$size" ]; do
			case $version in
				main) class "Foo$file" 1 1 '' ;;
				ours) class "Foo$file" 2 1 zoo ;;
				theirs) class "Foo$file" 1 2 zork ;;
			esac > "Foo$file.class.st"
			file=$((file + 1))
		done
		git add -A
		git commit -q -m $version
	done
	printf '%s files, Git alone: %s\n' "$size" "$(time_of git merge --no-commit theirs)"
	for tool in "$@"; do
		printf '%s files, driver %s: %s\n' "$size" "$tool" "$(time_of with_driver "$tool")"
		grep '^CONFLICT\|tonel-merge:' "$place/output" | head -n 3
		printf '%s files, Git then resolve %s: %s\n' "$size" "$tool" "$(time_of then_resolve "$tool")"
		tail -n 1 "$place/output"
	done
done
