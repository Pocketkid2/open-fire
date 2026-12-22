class_name BuildInfo
extends RefCounted
## Which build of the game this is, so a client and a server can tell whether
## they are running the same one.
##
## The id looks like "0.3.0-3fa91c07": the project's version number, then a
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
## An exported build has no script sources to read. Run the project once with
## `-- --write-build-id` before exporting; that saves the id to build_id.txt,
## which is used whenever the sources are not there.

const DIRS: Array[String] = ["res://client", "res://content", "res://server", "res://shared"]
const FILES: Array[String] = ["res://main.gd", "res://main.tscn"]
const TYPES: Array[String] = ["gd", "tres", "tscn", "gdshader"]
const STAMP := "res://build_id.txt"

static var _id := ""


## The project's version number, as set in Project Settings.
static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0"))


## Version number and fingerprint together. Two copies of the game with the
## same id are the same game.
static func id() -> String:
	if _id == "":
		var mark := fingerprint()
		if mark == "":
			mark = FileAccess.get_file_as_string(STAMP).strip_edges().get_slice("-", 1) if FileAccess.file_exists(STAMP) else ""
		_id = "%s-%s" % [version(), mark if mark != "" else "unstamped"]
	return _id


## Eight hex digits that change whenever any file of the game does, or "" if
## the files cannot be read (an exported build).
static func fingerprint() -> String:
	var paths := files()
	if paths.is_empty():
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
