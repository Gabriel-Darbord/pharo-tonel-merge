#!/bin/sh
# Keep the Tonel files of the merges of a repository's history, with all the
# files that a side changed, so that the merge of packages can be tried on them.
#
#   record-trees.sh <clone> <revision> <output directory> [<number of merges>]
#
# With a number, only that many merges are tried, spread over the history.
# The clone is only read, but for objects Git writes into it. A merge is kept
# when both sides changed a Tonel file and there is one common ancestor. For
# the merge M, the output directory gets the changed files, by their path, in:
#
#   M/base, M/ours, M/theirs   the three versions
#   M/git                      what Git's own merge makes of them
#   M/people                   what was committed
#   M/status                   0 when Git had no conflict, in any file
set -eu

clone=$1
revision=$2
output=$3
limit=${4-0}
mkdir -p "$output"
output=$(cd "$output" && pwd)
GIT_INDEX_FILE=$output/index
export GIT_INDEX_FILE

changed() {
	git -C "$clone" diff --name-only --no-renames "$1" "$2" -- '*.st' ':(exclude)*.package/*'
}

extract() {
	git -C "$clone" read-tree "$1"
	mkdir -p "$output/$merge/$2"
	git -C "$clone" ls-files -- '*.st' > "$output/there"
	grep -Fxf "$output/paths" "$output/there" > "$output/wanted" || true
	git -C "$clone" -c core.autocrlf=false checkout-index -q --prefix="$output/$merge/$2/" --stdin \
		< "$output/wanted"
}

git -C "$clone" -c core.quotePath=false rev-list --merges --parents "$revision" > "$output/merges"
if [ "$limit" -gt 0 ]; then
	total=$(wc -l < "$output/merges")
	awk -v total="$total" -v limit="$limit" \
		'int(NR * limit / total) != int((NR - 1) * limit / total)' \
		"$output/merges" > "$output/merges.some"
	mv "$output/merges.some" "$output/merges"
fi
several=0
while read -r merge first second rest; do
	[ -z "$rest" ] || continue
	bases=$(git -C "$clone" merge-base --all "$first" "$second" || true)
	case $bases in
		'') continue ;;
		*' '* | *'
'*) several=$((several + 1)); continue ;;
	esac
	changed "$bases" "$first" > "$output/first"
	changed "$bases" "$second" > "$output/second"
	[ -s "$output/first" ] && [ -s "$output/second" ] || continue
	sort -u "$output/first" "$output/second" > "$output/paths"
	status=0
	git -C "$clone" merge-tree --write-tree --no-messages "$first" "$second" \
		> "$output/tree" 2>/dev/null || status=$?
	[ "$status" -le 1 ] || continue
	extract "$bases" base
	extract "$first" ours
	extract "$second" theirs
	extract "$(head -n 1 "$output/tree")" git
	extract "$merge" people
	printf '%s' "$status" > "$output/$merge/status"
done < "$output/merges"
rm -f "$output/index" "$output/first" "$output/second" "$output/paths" "$output/there" \
	"$output/wanted" "$output/tree"
echo "$several merges have several common ancestors, and are left out"
