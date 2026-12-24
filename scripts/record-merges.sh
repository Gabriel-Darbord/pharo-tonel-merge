#!/bin/sh
# Do the merges of a repository's history again, and keep what a merge driver
# of Git is given for each .st file.
#
#   record-merges.sh <clone> <revision> <output directory> [<number of merges>]
#
# With a number, only that many merges are done, spread over the history.
# The clone is only read, but for objects Git writes into it. For the merge M,
# the output directory gets:
#
#   M/<n>/base, ours, theirs   the three versions
#   M/<n>/git                  what Git's own merge of text makes of them
#   M/<n>/status               the number of conflicts in it
#   M/<n>/size                 the size of the markers: above 7, the merge is
#                              one between two common ancestors
#   M/<n>/path                 the path of the result
#   M/<n>/people               what was committed there; absent when nothing was
#   M/merge-tree               what git merge-tree said of the whole merge
set -eu

if [ "${1-}" = --driver ]; then
	shift
	number=1
	while ! mkdir "$RECORD_DIRECTORY/$number" 2>/dev/null; do number=$((number + 1)); done
	into=$RECORD_DIRECTORY/$number
	cp "$1" "$into/base"
	cp "$2" "$into/ours"
	cp "$3" "$into/theirs"
	printf '%s' "$4" > "$into/size"
	printf '%s' "$5" > "$into/path"
	status=0
	git merge-file --diff-algorithm=histogram --marker-size="$4" \
		-L ours -L base -L theirs "$2" "$1" "$3" 2>/dev/null || status=$?
	cp "$2" "$into/git"
	printf '%s' "$status" > "$into/status"
	exit "$status"
fi

clone=$1
revision=$2
output=$3
limit=${4-0}
script=$(cd "$(dirname "$0")" && pwd)/$(basename "$0")
mkdir -p "$output"
output=$(cd "$output" && pwd)
attributes=$output/attributes
printf '*.st merge=record\n' > "$attributes"

git -C "$clone" rev-list --merges --parents "$revision" > "$output/merges"
if [ "$limit" -gt 0 ]; then
	total=$(wc -l < "$output/merges")
	awk -v total="$total" -v limit="$limit" \
		'int(NR * limit / total) != int((NR - 1) * limit / total)' \
		"$output/merges" > "$output/merges.some"
	mv "$output/merges.some" "$output/merges"
fi

while read -r merge first second rest; do
	[ -z "$rest" ] || continue
	RECORD_DIRECTORY=$output/$merge
	export RECORD_DIRECTORY
	mkdir -p "$RECORD_DIRECTORY"
	git -C "$clone" -c core.attributesFile="$attributes" -c merge.conflictStyle=merge \
		-c "merge.record.driver=sh '$script' --driver %O %A %B %L %P" \
		merge-tree --write-tree --messages "$first" "$second" \
		> "$RECORD_DIRECTORY/merge-tree" 2>&1 < /dev/null || true
	for directory in "$RECORD_DIRECTORY"/*/; do
		[ -f "$directory/path" ] || continue
		git -C "$clone" cat-file blob "$merge:$(cat "$directory/path")" \
			> "$directory/people" 2>/dev/null || rm -f "$directory/people"
	done
done < "$output/merges"
