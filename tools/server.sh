#!/bin/sh
# Run a dedicated server. Players join with its address on UDP port 27565.
#
#   tools/server.sh                           10-player match, bots fill empty seats
#   tools/server.sh --port=27565 --bots=12 --skill=0.6 --max-players=16
#   tools/server.sh --map=crossdock --score-limit=75 --round-time=900
. "$(dirname "$0")/_common.sh"
case " $* " in
	*" --bots"*) exec "$GODOT" --headless --path . -- --server --stats "$@" ;;
esac
exec "$GODOT" --headless --path . -- --server --stats --bots=10 "$@"
