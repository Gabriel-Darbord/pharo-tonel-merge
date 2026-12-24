#!/bin/sh
# Merge branches in an image, with the window that Iceberg's menu opens, and ask Git
# what the new commit has. The tool must be installed: see bin/tonel-merge.
#
#   check-iceberg.sh
#
# The image is a copy of the one of the tool, with the group `Iceberg` loaded.
set -u

# shellcheck source=scripts/repositories.sh
. "$(dirname "$0")/repositories.sh"

settings=$home/local/settings
vm=${TONEL_MERGE_VM:-$(sed -n 's/^vm=//p' "$settings")}
image=${TONEL_MERGE_IMAGE:-$(sed -n 's/^image=//p' "$settings")}
mkdir "$place/image"
cp "$image" "$place/image/merge.image"
cp "${image%.image}.changes" "$place/image/merge.changes"
chmod u+w "$place/image/merge.changes"
cp "$(dirname "$image")"/*.sources "$place/image/" 2> /dev/null

evaluate() { # Pharo code, and options for `eval`
	code=$1
	shift
	(cd "$place/image" && "$vm" --headless merge.image --no-default-preferences eval "$@" "$code" < /dev/null) > "$place/answer" 2>&1
}

evaluate "Metacello new baseline: 'TonelMerge'; repository: 'tonel://$home/src'; load: 'Iceberg'" --save || {
	cat "$place/answer"
	exit 1
}

# Load the package of the repository, open the window for the merge of `theirs`,
# choose with it, and push its button.
merge_in_the_image() { # what to do with `window`, what to answer
	# The library of Iceberg does not read the settings of this script.
	git config user.name Test
	git config user.email test@example.org
	evaluate "| repository window |
		repository := IceRepositoryCreator new location: '$repository' asFileReference; createRepository.
		repository register.
		repository workingCopy loadAllPackages.
		window := MrgCommitMergePresenter on: (MrgCommitMerge of: (repository branchNamed: 'theirs') into: repository).
		$1
		window commitButton performAction.
		String streamContents: [ :stream | stream << window statusText << ' ' << ($2) asString ]"
}

project() {
	echo "{ 'srcDirectory' : 'src' }" > .project
	echo '{ #format : #tonel }' | put src/.properties
	echo "Package { #name : 'MrgCheck' }" | put src/MrgCheck/package.st
}

file=src/MrgCheck/MrgCheckFoo.class.st
foo() { class MrgCheckFoo MrgCheck "$@" | put "$file"; }

conflict_base() {
	project
	foo a '^ 1' b '^ 1' c '^ 1' d '^ 1'
	printf 'one\ntwo\nthree\nfour\n' > README.md
	echo old > old.txt
}
conflict_ours() {
	foo a '^ 2' b '^ 2' c '^ 1' d '^ 2'
	printf 'ONE\ntwo\nthree\nfour\n' > README.md
}
conflict_theirs() {
	foo a '^ 3' b '^ 3' c '^ 3' d '^ 1' e '^ 3'
	printf 'one\ntwo\nthree\nFOUR\n' > README.md
	class MrgCheckBar MrgCheck x '^ 3' | put src/MrgCheck/MrgCheckBar.class.st
	echo new | put 'été/new.txt'
	rm old.txt
}

begin 'conflicts'
branches conflict_base conflict_ours conflict_theirs
before=$(git rev-parse HEAD)
merge_in_the_image "
	window conflicts detail choose: #theirs.
	window conflicts table selectIndex: 2.
	window conflicts detail resultText: '
{ #category : ''all'' }
MrgCheckFoo >> b [

	^ 2 + 3
]
'; chooseWrittenText." "#( a b c d e ) collect: [ :each | (Smalltalk globals at: #MrgCheckFoo) new perform: each ]"
is 'answer of the image' "'Committed: $(git rev-parse --short=7 HEAD) #(3 5 3 2 3)'" "$(tail -1 "$place/answer")"
is 'branch' ours "$(git symbolic-ref --short HEAD)"
is 'parents' "$before $(git rev-parse theirs)" "$(git show -s --format=%P HEAD)"
is 'message' 'Merge theirs into ours' "$(git show -s --format=%B HEAD)"
is 'author' 'Test <test@example.org>' "$(git show -s --format='%an <%ae>' HEAD)"
is 'class' "$(class MrgCheckFoo MrgCheck a '^ 3' b '^ 2 + 3' c '^ 3' d '^ 2' e '^ 3')" "$(git show "HEAD:$file")"
is 'their class' "$(git show theirs:src/MrgCheck/MrgCheckBar.class.st)" "$(git show HEAD:src/MrgCheck/MrgCheckBar.class.st)"
is 'other file' "$(printf 'ONE\ntwo\nthree\nFOUR')" "$(git show HEAD:README.md)"
is 'their new file' new "$(git show 'HEAD:été/new.txt')"
is 'the file that they removed' '' "$(git ls-tree HEAD old.txt)"
is 'work tree' '' "$(git status --porcelain)"
git fsck --strict > "$place/output" 2>&1
is 'objects' 0 $?

begin 'a conflict without a choice'
branches conflict_base conflict_ours conflict_theirs
before=$(git rev-parse HEAD)
merge_in_the_image '' '#nothing'
is 'answer of the image' "'Not committed: there are conflicts still nothing'" "$(tail -1 "$place/answer")"
is 'commit' "$before" "$(git rev-parse HEAD)"
is 'work tree' '' "$(git status --porcelain)"

clean_base() {
	project
	foo a '^ 1' b '^ 1' z '^ 1'
}
clean_ours() { foo a '^ 1' b '^ 2' x '^ 2' z '^ 1'; }
clean_theirs() {
	foo a '^ 1' b '^ 1' y '^ 3' z '^ 1'
	class MrgCheckBar MrgCheck x '^ 3' | put src/MrgCheck/MrgCheckBar.class.st
}

begin 'the same as Git with the driver'
branches clean_base clean_ours clean_theirs
git checkout -q -b driver
git merge -q -m merge theirs > output 2>&1
rm output
git checkout -q ours
merge_in_the_image '' '#nothing'
has 'answer of the image' 'Committed: ' "$(tail -1 "$place/answer")"
is 'files' "$(git rev-parse 'driver^{tree}')" "$(git rev-parse 'HEAD^{tree}')"
is 'parents' "$(git show -s --format=%P driver)" "$(git show -s --format=%P HEAD)"

report
