class_name BuildInfo
extends RefCounted
## Which build of the game this is, so a client and a server can tell whether
## they are running the same one.
##
## The id looks like "0.4.1-3fa91c07": the project's version number, then a
## fingerprint of every script, scene, shader and definition the running game
## is made of. Change one line of one weapon file and the fingerprint changes.
## A server only lets in clients whose id equals its own (see
## GameServer._on_hello), so nobody plays against a server whose rules differ
## from the ones their own copy predicts with, and nobody tests a fix against
## a copy that does not have it yet.
##
## Not covered, on purpose: sounds and other binary assets (a missing
## recording only changes what you hear), settings (they live outside the
## project), tests/ and tools/ (not part of the running game).
##
## A packed copy has no script sources to read. tools/package.sh saves the id to
## build_id.txt before it packs one, with `-- --write-build-id`, and that is used
## whenever the sources are not there.

const DIRS: Array[String] = ["res://client", "res://content", "res://server", "res://shared"]
const FILES: Array[String] = ["res://main.gd", "res://main.tscn"]
const TYPES: Array[String] = ["gd", "tres", "tscn", "gdshader"]
const STAMP := "res://build_id.txt"

static var _id := ""


## The project's version number, as set in Project Settings.
static func version() -> String:
	return id().get_slice("-", 0)


## Version number and fingerprint together. Two copies of the game with the
## same id are the same game.
static func id() -> String:
	if _id == "":
		var mark := fingerprint()
		if mark != "":
			_id = "%s-%s" % [ProjectSettings.get_setting("application/config/version", "0"), mark]
		else:
			# Not the project settings, which are those of the starter (boot/starter.gd).
			_id = FileAccess.get_file_as_string(STAMP).strip_edges() if FileAccess.file_exists(STAMP) else "0-unstamped"
	return _id


## The same for people to read: "Version 0.4.1 (build 3fa91c07)".
static func text(of := "") -> String:
	var it := of if of != "" else id()
	return "Version %s (build %s)" % [it.get_slice("-", 0), it.get_slice("-", 1)] if it.contains("-") else "Version " + it


## What to tell somebody with the copy `theirs` who tries to join a server with
## the copy `ours`: what each of them has, and which of them is to be updated.
static func refusal(ours: String, theirs: String) -> String:
	var out := "This server and your game are not the same.\nThe server has: %s\nYou have: %s\n" % [text(ours), text(theirs)]
	match _newer(ours.get_slice("-", 0), theirs.get_slice("-", 0)):
		1:
			return out + "Yours is older. Close it, run \"git pull\" and \"godot --headless --path . --import\" in its folder and start it again. The icon the Windows installer makes does all that by itself."
		-1:
			return out + "Yours is newer. Whoever runs the server has to update it with \"git pull\" and start it again."
	return out + "They have the same number but not the same files, so one of them was changed or is only half updated. In its folder \"git status\" lists what was changed."


## The same for whoever runs the server.
static func refusal_note(ours: String, theirs: String, who: String) -> String:
	var whose: String = {1: "the client is out of date", -1: "this server is out of date"}.get(
			_newer(ours.get_slice("-", 0), theirs.get_slice("-", 0)), "same number, but one of them was changed or is only half updated")
	return "WARNING: %s could not join, %s\n  client: %s\n  server: %s" % [who if who != "" else "somebody", whose, text(theirs), text(ours)]


## 1 if version `a` is newer than `b`, -1 if it is older, or 0.
static func _newer(a: String, b: String) -> int:
	var x := a.split(".")
	var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var by := (x[i].to_int() if i < x.size() else 0) - (y[i].to_int() if i < y.size() else 0)
		if by != 0:
			return signi(by)
	return 0


## Eight hex digits that change whenever any file of the game does, or "" if
## the files cannot be read (a packed copy, which still has the shaders).
static func fingerprint() -> String:
	var paths := files()
	if not paths.has(FILES[0]):
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for path in paths:
		var text := FileAccess.get_file_as_string(path)
		if text == "":
			return ""
		# Line endings differ between checkouts; the game does not.
		ctx.update(("%s\n%s\n" % [path, text.replace("\r", "")]).to_utf8_buffer())
	return ctx.finish().hex_encode().left(8)


## Every file the fingerprint covers, in a fixed order.
static func files() -> Array[String]:
	var out: Array[String] = []
	for dir in DIRS:
		_collect(dir, out)
	for f in FILES:
		if FileAccess.file_exists(f):
			out.append(f)
	out.sort()
	return out


## A build id received from somebody else, made safe to print and send back:
## the characters an id can contain and nothing else.
static func tidy(theirs: String) -> String:
	var out := ""
	for c in theirs.left(40):
		if (c >= "0" and c <= "9") or (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or c in ".-_+":
			out += c
	return out if out != "" else "unknown"


static func write_stamp() -> Error:
	var f := FileAccess.open(STAMP, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_line(id())
	return OK


static func _collect(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if TYPES.has(f.get_extension()):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(d), out)
