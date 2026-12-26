#! /bin/sh
# Starts the program, or runs one of the options added by this AppImage. package.sh replaces the @...@.
# Does not set LD_LIBRARY_PATH: the programs find the bundled libraries by their RUNPATH, and the programs of the host
# system which they start must not load them.
{
	set -eu
	
	HERE=$(dirname "$(readlink -f "$0")")
	NAME="@NAME@"
	PROGRAM="@PROGRAM@"
	ID="@ID@"
	APPIMAGE="${APPIMAGE:-$HERE/AppRun}"
	
	data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
	menu_file="$data_dir/applications/$ID.desktop"
	icon_file="$data_dir/icons/hicolor/256x256/apps/$ID.png"
	installed="$HOME/.local/bin/$NAME.AppImage"
	
	# question, default answer
	confirm() {
		printf '%s ' "$1"
		read -r reply || reply=n
		case "${reply:-$2}" in y|Y) return 0 ;; esac
		return 1
	}
	# path of the AppImage
	add_menu_item() {
		mkdir -p "${menu_file%/*}" "${icon_file%/*}"
		cp "$HERE/usr/share/icons/hicolor/256x256/apps/$ID.png" "$icon_file"
		# quoted for the shell-like syntax of Exec, then for sed
		quoted=$(printf '%s' "$1" | sed -e 's/[\\"`$]/\\&/g' -e 's/\\/\\\\/g' -e 's/%/%%/g' -e 's/[\\&|]/\\&/g')
		sed -e "s|^Exec=.*|Exec=\"$quoted\"|" "$HERE/usr/share/applications/$ID.desktop" > "$menu_file"
		echo "Added the menu item $menu_file"
	}
	remove_menu_item() {
		rm -f "$menu_file" "$icon_file"
		echo "Removed the menu item"
	}
	
	case "${1:-}" in
		--install)
			if [ "$APPIMAGE" != "$installed" ]
			then
				[ ! -e "$installed" ] || confirm "$installed exists. Replace it? (Y/n)" y || exit 2
				mkdir -p "${installed%/*}"
				# a running AppImage must not be changed, so replace the file instead of writing to it
				cp "$APPIMAGE" "$installed.new"
				chmod +x "$installed.new"
				mv -f "$installed.new" "$installed"
				echo "Installed $installed"
			fi
			add_menu_item "$installed"
			exit
			;;
		--uninstall)
			confirm "Remove the menu item and $installed? Your settings and disks are kept. (y/N)" n || exit 2
			remove_menu_item
			rm -f "$installed"
			echo "Removed $installed"
			exit
			;;
		--add-menu-item)
			add_menu_item "$APPIMAGE"
			exit
			;;
		--remove-menu-item)
			remove_menu_item
			exit
			;;
		--version)
			cat "$HERE/usr/share/doc/shapeshiftshaver-appimage/version"
			exit
			;;
		--help|-h)
			cat <<-HELP
				Options of the AppImage:
				  --install            copy it to ~/.local/bin and add a menu item
				  --uninstall          remove both
				  --add-menu-item      add a menu item for the AppImage where it is now
				  --remove-menu-item   remove the menu item
				  --version            show what the AppImage was built from
				  --appimage-help      more options, for example to extract it
				
			HELP
			;;
	esac
	
	# window decorations on Wayland desktops which do not draw them (GNOME)
	export LIBDECOR_PLUGIN_DIR="$HERE/usr/lib/libdecor/plugins-1"
	
	# The bundled GTK must not load modules of the host system, which need the host's own versions of the libraries.
	# The program starts xdg-open: bin-host/xdg-open sets these variables back first.
	for var in PATH GTK_MODULES GTK_PATH GIO_MODULE_DIR GDK_PIXBUF_MODULE_FILE XDG_DATA_DIRS
	do
		eval "[ -z \"\${$var+x}\" ] || export HOST_$var=\"\$$var\""
	done
	unset GTK_MODULES GTK_PATH
	export GIO_MODULE_DIR="$HERE/usr/lib/no-modules"
	export GDK_PIXBUF_MODULE_FILE="$HERE/usr/lib/no-modules/loaders.cache"
	# GTK stops the program if it cannot find out the file type of its own icons, so there is a database for systems without
	export XDG_DATA_DIRS="${XDG_DATA_DIRS:-/usr/local/share:/usr/share}:$HERE/usr/share"
	export PATH="$HERE/usr/lib/bin-host:$PATH"
	
	# Not with exec: on a restart of Mac OS, the program closes all files and starts itself again. The AppImage stays
	# mounted only as long as a process has the files open which it got from the AppImage runtime. This shell does.
	pid=""
	trap '[ -z "$pid" ] || kill -TERM "$pid" 2> /dev/null' TERM HUP
	trap '[ -z "$pid" ] || kill -INT "$pid" 2> /dev/null' INT
	# Input for a program in the background. Not number 3 to 8: the runtime has files open there, which must stay open.
	exec 9<&0
	"$HERE/usr/bin/$PROGRAM" "$@" <&9 9<&- &
	pid=$!
	exec 9<&-
	# a signal ends "wait" before the program has ended
	rc=0
	while :
	do
		wait "$pid" && rc=0 || rc=$?
		kill -0 "$pid" 2> /dev/null || break
	done
	exit "$rc"
}
