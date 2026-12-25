#!/bin/sh
# Runs a server that people join with this computer's address, on UDP port 27565. It
# gets new versions by itself. Closing this window stops it.
# Change the options at the end of the last line as you like: --help lists them all.
APP="Open Fire.app/Contents/MacOS/Open Fire"
HERE=$(dirname "$0")
[ -x "$HERE/$APP" ] || HERE=/Applications
exec "$HERE/$APP" --headless -- --server "$@"
