#! /bin/bash
# Used by release.yml.
#   release.sh check              decides whether a new release is needed. Writes the outputs "build"
#                                 and "sources" to $GITHUB_OUTPUT, or prints them.
#   release.sh notes NEW [ OLD ]  prints the release notes for the sources.txt NEW, compared to the previous one
# sources.txt is attached to the release and records what it was built from. compile can repeat the build with it.
# Reads FORCE=true (release even if nothing changed) and GITHUB_TOKEN (optional) from the environment.
set -euo pipefail

cd "$(dirname "$(readlink -f "$0")")/.."
REPO="${GITHUB_REPOSITORY:-Korkman/shapeshiftshaver-appimage}"
UPSTREAM="alollini/ShapeShiftShaver"

fail() { echo "::error::$*" >&2; exit 1; }
value() { sed -n "s/^$1=//p" "$2"; }

check() {
	local refs tag commit key tmp
	refs=$(git ls-remote --tags "https://github.com/$UPSTREAM")
	# the author's releases are the tags r81, r82, ... For annotated tags, the line with ^{} has the commit
	tag=$(sed -n 's#.*refs/tags/\(r[0-9]*\)$#\1#p' <<< "$refs" | sort -V | tail -n1)
	[ -n "$tag" ] || fail "$UPSTREAM has no release"
	commit=$(awk -v ref="refs/tags/$tag" '$2 == ref { c = $1 } $2 == ref "^{}" { c = $1; exit } END { print c }' <<< "$refs")
	# everything in this repository which affects the build
	key=$(git ls-files -s compile docker | sha256sum | cut -c1-16)

	tmp=$(mktemp -d)
	cat > "$tmp/new" <<-SOURCES
		SOURCE_REPO=https://github.com/$UPSTREAM
		SOURCE_TAG=$tag
		SOURCE_COMMIT=$commit
		BUILDER_REPO=https://github.com/$REPO
		BUILDER_COMMIT=$(git rev-parse HEAD)
		BUILD_KEY=$key
		SDL_VERSION=$(sed -n 's/.*--branch release-\([0-9.]*\) .*SDL.*/\1/p' docker/Dockerfile)
		UPDATE_INFO=gh-releases-zsync|${REPO%/*}|${REPO#*/}|continuous
	SOURCES
	curl -fsSL -o "$tmp/old" "https://github.com/$REPO/releases/download/continuous/sources.txt" || : > "$tmp/old"
	build=true
	if [ "$(value SOURCE_COMMIT "$tmp/old")" = "$commit" ] && [ "$(value BUILD_KEY "$tmp/old")" = "$key" ] && [ "${FORCE:-}" != true ]; then
		build=false
	fi
	echo "release needed: $build" >&2
	# the build uses the versions which are the latest ones now
	if [ "$build" = true ]; then
		docker/resolve-inputs.sh >> "$tmp/new"
	fi
	{
		echo "build=$build"
		echo "sources<<END_OF_SOURCES"
		cat "$tmp/new"
		echo "END_OF_SOURCES"
	} >> "${GITHUB_OUTPUT:-/dev/stdout}"
	rm -r "$tmp"
}

notes() {
	local new="$1" old="${2:-/dev/null}" tag tag_old commit builder builder_old
	tag=$(value SOURCE_TAG "$new"); tag_old=$(value SOURCE_TAG "$old")
	commit=$(value SOURCE_COMMIT "$new")
	builder=$(value BUILDER_COMMIT "$new"); builder_old=$(value BUILDER_COMMIT "$old")
	cat <<-NOTES
		This is an automated build of [ShapeShiftShaver $tag](https://github.com/$UPSTREAM/releases/tag/$tag) and its version of Basilisk II as AppImages for Linux, on 64-bit PCs (x86_64) and 64-bit ARM computers (aarch64, not tested on a real ARM computer yet). The author calls it a test release, so work on copies of your disk images. The [README](https://github.com/$REPO#readme) explains how to use it.

		| Download | Emulates |
		|---|---|
		| ShapeShiftShaver | PowerPC Mac with Mac OS 9.0.4 |
		| BasiliskII-SSS | 68k Mac with System 7 to Mac OS 8.1 |

		### Built from
		| | Version |
		|---|---|
		| ShapeShiftShaver | [$tag](https://github.com/$UPSTREAM/commit/$commit) |
		| This repository | [${builder:0:7}](https://github.com/$REPO/commit/$builder) |
		| SDL | $(value SDL_VERSION "$new") |
	NOTES
	if [ -n "$tag_old" ]; then
		echo
		echo "### Changes since the previous build"
		if [ "$tag_old" = "$tag" ]; then
			echo "- ShapeShiftShaver: none"
		else
			echo "- [ShapeShiftShaver](https://github.com/$UPSTREAM/compare/$tag_old...$tag)"
		fi
		if [ "$builder_old" = "$builder" ]; then
			echo "- This repository: none"
		else
			echo "- [This repository](https://github.com/$REPO/compare/$builder_old...$builder)"
		fi
	fi
	cat <<-NOTES

		### Checking a download
		\`SHA256SUMS\` contains the checksums. The AppImages and \`sources.txt\`, which lists the exact versions of everything used in the build, also have a signed attestation, which shows that they were built by this repository on GitHub. Check them with the [GitHub CLI](https://cli.github.com/):
		\`\`\`
		gh attestation verify ShapeShiftShaver-x86_64.AppImage -R $REPO
		\`\`\`
		[Repeating the build](https://github.com/$REPO/blob/$builder/BUILD.md#repeating-the-build-of-a-release) with \`sources.txt\` is meant to result in the same files.
	NOTES
}

case "${1:-}" in
	check) check ;;
	notes) shift; notes "$@" ;;
	*) echo "usage: release.sh check | notes NEW [ OLD ]" >&2; exit 2 ;;
esac
