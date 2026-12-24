# Make repositories in a temporary directory, and compare what a merge gives. The
# scripts that check the tool with Git read this file.
# shellcheck shell=sh

windows=
[ "${OS-}" != Windows_NT ] || windows=yes

full_path() { # a directory, with a name that an image on Windows knows too
	if [ -n "$windows" ]; then
		# shellcheck disable=SC3044
		(cd "$1" && pwd -W)
	else
		(cd "$1" && pwd -P)
	fi
}

home=$(full_path "$(dirname "$0")/..")
tool=$home/bin/tonel-merge
place=$(mktemp -d "${TMPDIR:-/tmp}/tonel-merge-check.XXXXXX")
place=$(full_path "$place")
trap 'rm -rf "$place"' EXIT
failures=0
checks=0

# No setting of the person who runs this counts.
GIT_CONFIG_GLOBAL=$place/config
GIT_CONFIG_SYSTEM=/dev/null
GIT_EDITOR=true
export GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM GIT_EDITOR
git config --global user.name Test
git config --global user.email test@example.org
git config --global init.defaultBranch main
git config --global merge.tonel.name 'Merge Pharo code by methods'
git config --global merge.tonel.driver "'$tool' driver %O %A %B %L %P %S %X %Y"

begin() {
	name=$1
	repository="$place/$(printf '%s' "$name" | tr ' ' '-')"
	git init -q "$repository"
	cd "$repository" || exit 1
	echo '*.st merge=tonel' > .gitattributes
	# Git for Windows says something else, and the library of Iceberg reads that.
	git config core.autocrlf false
}

is() { # what, expected, actual
	checks=$((checks + 1))
	[ "$2" = "$3" ] && return
	failures=$((failures + 1))
	printf 'FAILED %s: %s\n--- expected\n%s\n--- actual\n%s\n' "$name" "$1" "$2" "$3"
}

has() { # what, part, whole
	checks=$((checks + 1))
	case $3 in *"$2"*) return ;; esac
	failures=$((failures + 1))
	printf 'FAILED %s: %s\n--- expected a part\n%s\n--- actual\n%s\n' "$name" "$1" "$2" "$3"
}

commit() {
	git add -A
	git commit -q -m "$1"
}

# class <name> <package> [<selector> <body>]...
class() {
	printf "Class {\n\t#name : '%s',\n\t#superclass : 'Object',\n\t#category : '%s',\n\t#package : '%s'\n}\n" "$1" "$2" "$2"
	class_name=$1
	protocol=all
	shift 2
	methods "$@"
}

extension() {
	printf "Extension { #name : '%s' }\n" "$1"
	class_name=$1
	protocol="*$2"
	shift 2
	methods "$@"
}

methods() {
	while [ $# -gt 0 ]; do
		printf "\n{ #category : '%s' }\n%s >> %s [\n\n\t%s\n]\n" "$protocol" "$class_name" "$1" "$2"
		shift 2
	done
}

put() { # path, and the text comes from the input
	mkdir -p "$(dirname "$1")"
	cat > "$1"
}

# Two branches from one commit: `ours`, which is checked out, and `theirs`.
branches() { # functions that write the files of the three versions
	"$1"
	commit base
	git checkout -q -b theirs
	"$3"
	commit theirs
	git checkout -q -b ours main
	"$2"
	commit ours
}

report() {
	echo "$checks checks, $failures failures"
	[ "$failures" -eq 0 ]
}
