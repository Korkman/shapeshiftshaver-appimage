#! /bin/sh
# Runs the xdg-open of the host system with the environment from before AppRun.sh changed it
for var in PATH GTK_MODULES GTK_PATH GIO_MODULE_DIR GDK_PIXBUF_MODULE_FILE XDG_DATA_DIRS
do
	unset_var=y
	eval "[ -z \"\${HOST_$var+x}\" ] || { export $var=\"\$HOST_$var\"; unset HOST_$var; unset_var=n; }"
	[ "$unset_var" = n ] || [ "$var" = PATH ] || unset "$var"
done
unset LIBDECOR_PLUGIN_DIR
exec xdg-open "$@"
