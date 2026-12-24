#!/bin/sh
# Runs a server that people join with this computer's address, on UDP port 27565. It
# gets new versions by itself. Options go behind it: ./host-a-server.sh --help
exec "$(dirname "$0")/OpenFire" --headless -- --server --bots=16 "$@"
