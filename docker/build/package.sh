#! /bin/bash
# Packs each program with its libraries as /output/NAME.AppImage.
# Reads PLATFORM and RELEASE_UPDATE_INFO from the environment.
set -eu
set -o pipefail

SRC=/usr/local/src/sss
LINUXDEPLOY=/opt/linuxdeploy
export SOURCE_DATE_EPOCH="$(/build/source-date.sh)"
RELEASE=$("$SRC/tools/ci/version.sh")
mkdir -p /output

# NAME PROGRAM ID ICON TITLE GENERIC_NAME COMMENT
package() {
	local name="$1" program="$2" id="$3" icon="$4" title="$5" generic="$6" comment="$7"
	local appdir="/build/$name.AppDir" doc file
	doc="$appdir/usr/share/doc/shapeshiftshaver-appimage"
	mkdir -p "$appdir/usr/bin" "$appdir/usr/lib/libdecor" "$appdir/usr/lib/bin-host" "$appdir/usr/lib/no-modules" "$doc" \
		"$appdir/usr/share/applications" "$appdir/usr/share/icons/hicolor/256x256/apps"

	# the program looks for its other files in its own directory
	for file in "/build/bin/$program"*; do
		install -m 755 -s "$file" "$appdir/usr/bin/"
	done
	cp "$SRC/BasiliskII/src/SDL/keycodes" "$SRC/BasiliskII/src/SDL/startup_default.wav" "$appdir/usr/bin/"

	mkdir "$appdir/usr/share/mime"
	cp /usr/share/mime/mime.cache "$appdir/usr/share/mime/"

	cp "$icon" "$appdir/usr/share/icons/hicolor/256x256/apps/$id.png"
	cat > "$appdir/usr/share/applications/$id.desktop" <<-DESKTOP
		[Desktop Entry]
		Type=Application
		Name=$title
		GenericName=$generic
		Comment=$comment
		Exec=$program
		Icon=$id
		Terminal=false
		Categories=System;Emulator;
	DESKTOP

	# libdecor and its plugin are loaded at runtime, see AppRun.sh
	cp -r /usr/local/lib/libdecor/plugins-1 "$appdir/usr/lib/libdecor/"

	# fribidi: linuxdeploy leaves it out, but desktops without GTK may not have it. harfbuzz is left out too, because it must
	# match the freetype of the system
	local executables=()
	for file in "$appdir/usr/bin/$program"*; do executables+=(--executable "$file"); done
	LD_LIBRARY_PATH=/usr/local/lib "$LINUXDEPLOY/AppRun" \
		--appdir "$appdir" \
		"${executables[@]}" \
		--desktop-file "$appdir/usr/share/applications/$id.desktop" \
		--icon-file "$appdir/usr/share/icons/hicolor/256x256/apps/$id.png" \
		--library /usr/local/lib/libdecor-0.so.0 \
		--library "$(ldconfig -p | sed -n 's/.*libfribidi\.so\.0 .*=> //p' | head -n1)" \
		--deploy-deps-only "$appdir/usr/lib/libdecor/plugins-1/libdecor-cairo.so"

	rm -f "$appdir/AppRun"
	sed -e "s/@NAME@/$name/; s/@PROGRAM@/$program/; s/@ID@/$id/" /build/AppRun.sh > "$appdir/AppRun"
	cp /build/xdg-open.sh "$appdir/usr/lib/bin-host/xdg-open"
	chmod 755 "$appdir/AppRun" "$appdir/usr/lib/bin-host/xdg-open"
	touch "$appdir/usr/lib/no-modules/loaders.cache"

	# licenses and versions
	cp "$SRC/SheepShaver/COPYING" "$doc/COPYING.macemu"
	cp /usr/local/src/libdecor/LICENSE "$doc/LICENSE.libdecor"
	cp /usr/local/src/sdl/LICENSE.txt "$doc/LICENSE.SDL2"
	{
		echo "$title: $RELEASE, $(git -C "$SRC" config --get remote.origin.url) $(git -C "$SRC" log -1 --format='%h (%cs)')"
		echo "AppImage: $(cat /build/version-builder)"
		echo "SDL $(sdl2-config --version), $(. /etc/os-release && echo "$PRETTY_NAME")"
	} > "$doc/version"

	# The same input results in the same file: all file times are the time of the source commit, and permissions do not
	# depend on the umask used for the checkout
	chmod -R u=rwX,go=rX "$appdir"
	find "$appdir" -exec touch --no-dereference --date="@$SOURCE_DATE_EPOCH" {} +

	# lets AppImage tools find updates (releases only)
	if [ -n "${RELEASE_UPDATE_INFO:-}" ]; then
		export LDAI_UPDATE_INFORMATION="$RELEASE_UPDATE_INFO|$name-$PLATFORM.AppImage.zsync"
	fi
	export LDAI_RUNTIME_FILE=/opt/appimage-runtime
	export LDAI_OUTPUT="/output/$name.AppImage"
	"$LINUXDEPLOY/usr/bin/linuxdeploy-plugin-appimage" --appdir "$appdir"
	touch --date="@$SOURCE_DATE_EPOCH" "/output/$name.AppImage"
}

package ShapeShiftShaver ShapeShiftShaver io.github.alollini.ShapeShiftShaver \
	"$SRC/tools/package/linux/shapeshiftshaver.png" \
	"ShapeShiftShaver" "Mac OS 9 emulator" "Mac OS 9.0.4 on an emulated PowerPC G4"
package BasiliskII-SSS BasiliskII io.github.alollini.BasiliskII-SSS \
	"$SRC/BasiliskII/dist/freedesktop/io.github.kanjitalk755.macemu.basilisk.png" \
	"Basilisk II (SSS)" "68k Macintosh emulator" "System 7 to Mac OS 8.1 on an emulated 68k Macintosh"
