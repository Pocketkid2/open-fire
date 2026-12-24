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
CACHE=.godot/global_script_class_cache.cfg
# Sounds, pictures and fonts are kept in Git LFS. Cloned without it, there is only a
# line of text in place of each. Fetch them, and start the import over.
no_assets() { head -c 40 assets/logo/start.png | grep -q "git-lfs"; }
if no_assets; then
	echo "The sounds and pictures are missing. Fetching them with Git LFS..."
	git lfs install --local >/dev/null 2>&1 && git lfs pull
	if no_assets; then
		echo "That did not work, so the game will have no sound. Install Git LFS (https://git-lfs.com)," >&2
		echo "then run in this folder: git lfs install && git lfs pull" >&2
	else
		# What Godot made of the stand-ins.
		grep -rl --include='*.import' '^valid=false' assets | while read -r f; do git checkout -q -- "$f"; done
		rm -f "$CACHE"
	fi
fi
# Import on the first run, and again when scripts are newer than the last
# import (after a git pull, for example).
if [ ! -f "$CACHE" ] || [ -n "$(find . -path ./.godot -prune -o -name '*.gd' -newer "$CACHE" -print 2>/dev/null | head -n 1)" ]; then
	echo "Importing the project..."
	"$GODOT" --headless --path . --import >/dev/null 2>&1
	[ -f "$CACHE" ] && touch "$CACHE"
fi
export GODOT
