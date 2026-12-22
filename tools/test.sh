#!/bin/sh
# Everything that can be checked without a person at the keyboard.
#
#   tools/test.sh           unit tests, then the hit-registration matrix
#   tools/test.sh quick     unit tests only
. "$(dirname "$0")/_common.sh"
echo "== unit tests"
# A script error stops one test without counting as a failed check, so show those too.
"$GODOT" --headless --path . --script tests/run_tests.gd 2>&1 | grep -E "FAIL|SCRIPT ERROR|passed, " | tail -20
[ "$1" = "quick" ] && exit 0
echo "== hit registration: lag(ms one way) jitter loss -> the CLIENT_STATS line shows shots and hits"
for case in "0 0 0" "30 0 0" "75 10 0.02" "150 20 0.05"; do
	echo "-- $case"
	SECS=15 sh tools/test_netcode.sh $case
done
echo "-- 75 10 0.02 with lag compensation off (hits should collapse)"
SECS=15 sh tools/test_netcode.sh 75 10 0.02 --no-lagcomp
