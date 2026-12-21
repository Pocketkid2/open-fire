# Shared by the scripts in this folder. Finds Godot and makes sure the project
# has been imported once (Godot needs that to know the script classes).
cd "$(dirname "$0")/.." || exit 1
if [ -z "$GODOT" ]; then
	for candidate in godot godot4 /Applications/Godot.app/Contents/MacOS/Godot; do
		if command -v "$candidate" >/dev/null 2>&1; then GODOT="$candidate"; break; fi
	done
fi
if [ -z "$GODOT" ]; then
	echo "Godot 4.8 or newer was not found. Install it (https://godotengine.org/download)" >&2
	echo "or point the GODOT variable at the executable: GODOT=/path/to/godot $0" >&2
	exit 1
fi
# Import on the first run, and again when scripts are newer than the last
# import (after a git pull, for example).
CACHE=.godot/global_script_class_cache.cfg
if [ ! -f "$CACHE" ] || [ -n "$(find . -path ./.godot -prune -o -name '*.gd' -newer "$CACHE" -print 2>/dev/null | head -n 1)" ]; then
	echo "Importing the project..."
	"$GODOT" --headless --path . --import >/dev/null 2>&1
	[ -f "$CACHE" ] && touch "$CACHE"
fi
export GODOT
