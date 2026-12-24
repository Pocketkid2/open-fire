#!/bin/sh
# What goes through what: works out docs/WALLBANG.md from the numbers in
# shared/sim/surface.gd and content/weapons, fires at everything on the Range, and
# runs the tests. Run it after changing any of them.
#
#   tools/wallbang.sh
#   tools/wallbang.sh --toughness=wood:0.2,metal:1      try others without changing
#                                                       the file; prints it instead
. "$(dirname "$0")/_common.sh"
exec "$GODOT" --headless --path . --script tools/wallbang.gd -- "$@"
