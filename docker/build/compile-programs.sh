#! /bin/bash
# Compiles the programs into /build/bin, the same way as .github/workflows/build.yml in the source does.
# Each one is built from its own copy of the source, at the same time.
set -eu
set -o pipefail

SRC=/usr/local/src/sss
export SOURCE_DATE_EPOCH="$(/build/source-date.sh)"
mkdir -p /build/bin

# NAME DIRECTORY PROGRAM [ CONFIGURE_OPTION ... ]
build() {
	local name="$1" dir="$2" program="$3"
	shift 3
	cp -a "$SRC" "/build/src-$name"
	cd "/build/src-$name/$dir/src/Unix"
	./autogen.sh --with-gtk=gtk3 "$@" > "/tmp/$name.log" 2>&1
	make -j "$(nproc)" >> "/tmp/$name.log" 2>&1
	cp "$program" "/build/bin/$name"
}
check() { # NAME LINE: fail if a feature is missing which is silently left out otherwise
	grep -E "$2" "/tmp/$1.log" || { echo "FAILED configure of $1: $2"; exit 1; }
}

jobs=()
build ShapeShiftShaver SheepShaver ShapeShiftShaver & jobs+=($!)
build BasiliskII BasiliskII BasiliskII & jobs+=($!)
if [ "$PLATFORM" = x86_64 ]; then
	# The engine for computers where programs cannot use memory address 0, which is the default of Linux.
	# ShapeShiftShaver starts it by itself when needed. Not needed on ARM.
	build ShapeShiftShaver-nozero SheepShaver ShapeShiftShaver --enable-nozero & jobs+=($!)
fi
failed=n
for job in "${jobs[@]}"; do wait "$job" || failed=y; done
if [ "$failed" = y ]; then grep -nE -A3 "error|undefined|Error [0-9]" /tmp/*.log | head -n 60; tail -n 15 /tmp/*.log; exit 1; fi

for name in ShapeShiftShaver $([ "$PLATFORM" != x86_64 ] || echo ShapeShiftShaver-nozero); do
	check "$name" '^GTK user interface .* GTK3'
	check "$name" '^Enable JIT compiler .* yes'
done
check BasiliskII '^GTK user interface .* GTK3'
[ "$PLATFORM" != x86_64 ] || grep -x '#define SSS_NOZERO 1' /build/src-ShapeShiftShaver-nozero/SheepShaver/src/Unix/config.h
ls -l /build/bin
