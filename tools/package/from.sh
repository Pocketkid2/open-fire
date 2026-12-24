#!/bin/sh
# What the last commit has of everything that ends up in a download, as a short number.
# The build id leaves out sounds and pictures; this does not.
git ls-tree -r HEAD -- main.gd main.tscn project.godot assets boot client content server shared \
	tools/package.sh tools/package .github/workflows/release.yml | git hash-object --stdin | cut -c 1-12
