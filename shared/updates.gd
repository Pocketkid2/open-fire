class_name Updates
extends Node
## The game's side of boot/starter.gd, for copies that people download ready made.
## Those run whatever version they are told to, so nobody has to update by hand:
##
##   - a server looks for a new version every few minutes, and is started again with
##     it once nobody is there;
##   - somebody who joins a server with another version starts again with that one.
##
## With --no-update a server stays as it is. A copy run from the project's files does
## none of this: it is updated with git.

## How a server ends to be started again with the newest version. The starter knows
## this number too.
const UPDATE := 75
const HOME := "https://github.com/Pocketkid2/open-fire/releases"
## Seconds between two looks for a new version, and between two signs that the file
## this runs from is in use (the starter deletes old ones).
const LOOK_EVERY := 300.0
const SIGN_EVERY := 1800.0

## The server this is for, if any.
var server: GameServer

var _line: StreamPeerTCP
var _look_in := 0.0
var _sign_in := SIGN_EVERY
var _check_in := 0.0
var _asking := false
var _newer := ""


## Whether this is a ready-made copy.
static func packaged() -> bool:
	return starter() > 0


## The number of the starter that started this, or 0.
static func starter() -> int:
	return OS.get_environment("OPENFIRE_STARTER").to_int()


## The version that was asked for and could not be had, or "".
static func missing() -> String:
	return BuildInfo.tidy(OS.get_environment("OPENFIRE_NOTE")) if OS.get_environment("OPENFIRE_NOTE") != "" else ""


## Whether it looks like the id of a version somebody can get.
static func is_id(id: String) -> bool:
	return RegEx.create_from_string("^[0-9]{1,4}(\\.[0-9]{1,4}){1,3}-[0-9a-f]{8}\\z").search(id) != null


## The command line to join the server at `address` with version `id`: what is in
## `given`, but for what says which version to run and what to do.
static func rejoin_args(id: String, address: String, given: PackedStringArray, headless: bool) -> PackedStringArray:
	var out := PackedStringArray(["--headless", "--"] if headless else ["--"])
	for a in given:
		if not a.get_slice("=", 0) in ["--build", "--connect", "--quickplay", "--no-update"]:
			out.append(a)
	out.append_array(["--build=" + id, "--connect=" + address])
	return out


## What to say to somebody who cannot join a server because of its version.
static func sorry(theirs: String) -> String:
	return "This server has %s, and your game could not get that. Either you are offline, or it was never released: then whoever runs the server has to update it." % BuildInfo.text(theirs)


func _ready() -> void:
	var port := CmdArgs.get_int("watched")
	if port > 0:
		_line = StreamPeerTCP.new()
		_line.connect_to_host("127.0.0.1", port)
	_look_in = _every()


## Tests do not want to wait.
static func _every() -> float:
	var other := OS.get_environment("OPENFIRE_LOOK_EVERY").to_float()
	return other if other > 0.0 else LOOK_EVERY


func _process(delta: float) -> void:
	_sign_in -= delta
	if _sign_in <= 0.0:
		_sign_in = SIGN_EVERY
		var f := FileAccess.open("user://builds/%s.used" % BuildInfo.id(), FileAccess.WRITE)
		if f != null:
			f.store_string("{}")
	if _line == null:
		return
	_check_in -= delta
	if _check_in <= 0.0:
		_check_in = 0.5
		_line.poll()
		if not _line.get_status() in [StreamPeerTCP.STATUS_CONNECTING, StreamPeerTCP.STATUS_CONNECTED]:
			# The one who started it is gone, by Ctrl+C or otherwise.
			get_tree().quit()
			return
		if _newer != "" and server.transport.peer_count() == 0:
			print("Nobody is here. Updating to version %s." % _newer)
			get_tree().quit(UPDATE)
			return
	_look_in -= delta
	if _look_in <= 0.0 and not _asking and _newer == "" and not CmdArgs.has("no-update"):
		_look_in = _every()
		_look()


func _look() -> void:
	_asking = true
	var web := HTTPRequest.new()
	web.use_threads = true
	web.timeout = 20.0
	add_child(web)
	var home := OS.get_environment("OPENFIRE_UPDATES")
	if web.request((home if home != "" else HOME) + "/latest/download/update.json") == OK:
		var answer: Array = await web.request_completed
		if answer[0] == HTTPRequest.RESULT_SUCCESS and answer[1] == 200:
			_hear(JSON.parse_string((answer[3] as PackedByteArray).get_string_from_utf8()))
	web.queue_free()
	_asking = false


func _hear(news: Variant) -> void:
	if not (news is Dictionary and news.get("id") is String and is_id(news.id)) or news.id == BuildInfo.id():
		return
	if int(news.get("starter", 0)) > starter():
		Console.say("Version %s is out, but needs a new download: %s/latest" % [news.id, HOME], Console.YELLOW)
		_look_in = maxf(_look_in, 3600.0)
		return
	_newer = news.id
	if server.transport.peer_count() > 0:
		print("Version %s is out. This server gets it when nobody is here." % _newer)
