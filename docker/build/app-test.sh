#! /bin/bash
# Tests the finished AppImages. Does not open a window or start Mac OS.
# usage: app-test.sh DIRECTORY
set -eu

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
OUTPUT=$(realpath "$1")
PASSED=0
FAILED=0
result() { # NAME EXPECTED ACTUAL
	if [ "$2" = "$3" ]; then
		PASSED=$((PASSED + 1))
	else
		FAILED=$((FAILED + 1))
		printf 'FAILED %s: %s\n  expected: %s\n  actual:   %s\n' "$name" "$1" "$2" "$3"
	fi
}
has() { grep -qF -- "$2" <<< "$1" && echo yes || echo no; }

export SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy
unset XDG_DATA_DIRS XDG_DATA_HOME XDG_CONFIG_HOME DISPLAY WAYLAND_DISPLAY LD_LIBRARY_PATH

test_app() { # NAME PROGRAM ID EXECUTABLES
	local name="$1" program="$2" id="$3" executables="$4"
	local dir="$T/$name" app file libs menu out
	app="$dir/squashfs-root"
	mkdir -p "$dir/dir with \$pecial & chars"
	export HOME="$dir/home"
	mkdir -p "$HOME"
	cd "$dir"
	"$OUTPUT/$name.AppImage" --appimage-extract > /dev/null

	### the programs and their libraries
	result "programs" "$executables" "$(cd "$app/usr/bin" && find . -type f -perm -u+x -printf '%f\n' | sort | xargs)"
	for file in $executables; do
		libs=$(ldd "$app/usr/bin/$file" | sed 's#/bin/\.\./lib/#/lib/#')
		result "no missing libraries for $file" "" "$(grep 'not found' <<< "$libs" || true)"
		result "SDL is bundled for $file" yes "$(has "$libs" "=> $app/usr/lib/libSDL2-2.0.so.0")"
		result "fribidi is bundled for $file" yes "$(has "$libs" "=> $app/usr/lib/libfribidi.so.0")"
		result "GTK is bundled for $file" yes "$(has "$libs" "=> $app/usr/lib/libgtk-3.so.0")"
	done
	result "libdecor plugin" "" "$(ldd "$app"/usr/lib/libdecor/plugins-1/*.so | grep 'not found' || true)"
	result "no build paths" "" "$(ldd "$app/usr/bin/$program" | grep /usr/local || true)"
	result "files next to the program" yes "$([ -s "$app/usr/bin/keycodes" ] && [ -s "$app/usr/bin/startup_default.wav" ] && echo yes)"

	### the environment for programs of the host system
	mkdir "$dir/host-bin"
	printf '#! /bin/sh\necho "$1 $GTK_MODULES ${GDK_PIXBUF_MODULE_FILE:-unset} ${GIO_MODULE_DIR-unset} ${XDG_DATA_DIRS-unset} $PATH"\n' > "$dir/host-bin/xdg-open"
	chmod +x "$dir/host-bin/xdg-open"
	# AppRun with xdg-open in the place of the program
	cp "$app/AppRun" "$dir/AppRun.saved"
	sed -i 's#^\t"$HERE/usr/bin/$PROGRAM"#\txdg-open#' "$app/AppRun"
	result "xdg-open gets the environment of the host" "file x-module unset unset unset $dir/host-bin:$PATH" \
		"$(PATH="$dir/host-bin:$PATH" GTK_MODULES=x-module "$app/AppRun" file)"
	# exit code and input
	sed -i 's#^\txdg-open#\tsh -c "read -r x; exit \\$x"#' "$app/AppRun"
	result "exit code and input" 7 "$(echo 7 | "$app/AppRun" > /dev/null && echo 0 || echo $?)"
	cp "$dir/AppRun.saved" "$app/AppRun"

	### options
	run() { APPIMAGE="$dir/dir with \$pecial & chars/$name.AppImage" "$app/AppRun" "$@" 2>&1 || echo "exit $?"; }
	cp "$OUTPUT/$name.AppImage" "$dir/dir with \$pecial & chars/$name.AppImage"
	out=$(run --help)
	result "help of the AppImage" yes "$(has "$out" --add-menu-item)"
	result "help of the program" yes "$(has "$out" --display)"
	result "version" yes "$(has "$(run --version)" "AppImage: ")"
	menu="$HOME/.local/share/applications/$id.desktop"
	run --add-menu-item > /dev/null
	result "menu item is valid" "" "$(desktop-file-validate "$menu" 2>&1 | grep -i error || true)"
	result "menu item starts the AppImage" 'Exec="'"$dir"'/dir with \\$pecial & chars/'"$name"'.AppImage"' "$(grep ^Exec= "$menu")"
	run --remove-menu-item > /dev/null
	result "menu item removed" "" "$(find "$HOME/.local" -type f)"
	run --install > /dev/null
	file="$HOME/.local/bin/$name.AppImage"
	result "installed" yes "$(cmp -s "$OUTPUT/$name.AppImage" "$file" && [ -x "$file" ] && echo yes)"
	result "menu item starts the installed AppImage" "Exec=\"$file\"" "$(grep ^Exec= "$menu")"
	echo y | run --uninstall > /dev/null
	result "uninstalled" "" "$(find "$HOME/.local" -type f)"
}

if [ "$PLATFORM" = x86_64 ]; then
	test_app ShapeShiftShaver ShapeShiftShaver io.github.alollini.ShapeShiftShaver "ShapeShiftShaver ShapeShiftShaver-nozero"
else
	test_app ShapeShiftShaver ShapeShiftShaver io.github.alollini.ShapeShiftShaver ShapeShiftShaver
fi
test_app BasiliskII-SSS BasiliskII io.github.alollini.BasiliskII-SSS BasiliskII

echo "App test: $((PASSED + FAILED)) checks, $FAILED failed"
[ "$FAILED" = 0 ]
