#!/bin/sh
# Start a match against bots straight away.
#
#   tools/play.sh                      10 players, medium bots
#   tools/play.sh --bots=16 --skill=0.8
#   tools/play.sh --menu               open the main menu instead
#   tools/play.sh --connect=192.168.1.20   join someone's server
. "$(dirname "$0")/_common.sh"
case " $* " in
	*" --menu "*) exec "$GODOT" --path . ;;
	*" --connect"*) exec "$GODOT" --path . -- "$@" ;;
esac
exec "$GODOT" --path . -- --quickplay "$@"
