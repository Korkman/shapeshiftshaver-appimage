#! /bin/bash
# Prints the time of the source commit for SOURCE_DATE_EPOCH, which replaces the current time in the build
git -C /usr/local/src/sss log -1 --format=%ct 2> /dev/null || date +%s
