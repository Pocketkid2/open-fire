#!/bin/sh
# Hit-registration and prediction test.
#
# PRIMARY="Bramble Shotgun" ATTACH="Slugs" picks the gun and what is fitted to it.
#
# Starts a headless server on the Range map with strafing target dummies, then
# connects a self-playing marksman client that stands still and shoots at them.
# Run it at several simulated latencies; the hit rate should stay high because
# the server rewinds targets to where the shooter saw them.
#
#   tools/test_netcode.sh [one-way-lag-ms] [jitter-ms] [loss 0..1] [extra server flags]
#   tools/test_netcode.sh 60 10 0.02
#   tools/test_netcode.sh 60 10 0.02 --no-lagcomp     # shows what lag compensation is worth
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-godot}"
LAG="${1:-0}"; JIT="${2:-0}"; LOSS="${3:-0}"; EXTRA="${4:-}"
PORT=$((27900 + $$ % 90))
SECS="${SECS:-25}"
LOG="$(mktemp -d)"
"$GODOT" --headless --path . -- --server --port=$PORT --map=range --mode=deathmatch --bots=7 --bot-mode="${BOT_MODE:-strafe}" --bot-team=1 \
	--net-lag=$LAG --net-jitter=$JIT --net-loss=$LOSS --duration=$((SECS + 6)) $EXTRA > "$LOG/server.log" 2>&1 &
SERVER=$!
sleep 2
"$GODOT" --headless --path . -- --connect=127.0.0.1:$PORT --autopilot=range --name=Marksman --primary="${PRIMARY:-Kestrel Carbine}" --attach="${ATTACH:-}" \
	--net-lag=$LAG --net-jitter=$JIT --net-loss=$LOSS --duration=$SECS > "$LOG/client.log" 2>&1
grep -E "CLIENT_STATS|CLIENT_ERROR|ERROR" "$LOG/client.log" | head -5
kill $SERVER 2>/dev/null
wait $SERVER 2>/dev/null
grep -E "SCRIPT ERROR|ERROR" "$LOG/server.log" | head -5
rm -rf "$LOG"
