#! /bin/bash
# Runs a part of the author's own tests with the compiler of this build: the processor emulation must give the results
# of a real Power Mac G4, with the interpreter and with the JIT compiler. See .github/workflows/build.yml in the source.
set -eu
set -o pipefail

SRC=/usr/local/src/sss
if [ "$PLATFORM" = aarch64 ]; then
	exec "$SRC/tools/ports/arm64_gate.sh"
fi

"$SRC/tools/nozero/run.sh" /build/src-ShapeShiftShaver-nozero/SheepShaver/src/Unix

G4="../probe/results/G4-7455-867MHz-MDD-MacOS-9.2.2-native-probe1.4.txt"
# the JIT compiler of ShapeShiftShaver, then the one of ShapeShiftShaver-nozero
for config in config_jit config_jit_macops; do
	dir="/tmp/test-$config"
	cp -a "$SRC" "$dir"
	cd "$dir/tools/kprobe"
	JIT=1 KCFG="$config" ./build.sh ../../SheepShaver/src "$dir/out"
	"$dir/out/test_smc"
	"$dir/out/test_fpjit" 20000
	"$dir/out/test_intjit" 50000
	KP_JIT_THRESHOLD=2 KP_REPS=4 "$dir/out/test_intjit" 10000 2
	"$dir/out/probe_kpx" range > "$dir/jit.txt"
	python3 ../probe/compare.py "$G4" "$dir/jit.txt" -o "$dir/report.txt" > /dev/null
	line=$(grep '^different' "$dir/report.txt")
	echo "$config: $line"
	[[ "$line" == "different: 0 RESULT VALUES, 0 status flags only, 0 "* ]] || { echo "FAILED: not the results of the G4"; exit 1; }
done
