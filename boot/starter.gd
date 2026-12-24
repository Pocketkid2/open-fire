extends Control
## What people download and start: it gets the newest version of the game and runs it.
##
## A download is Godot with this scene and one copy of the game in it, packed as
## game.pck. GitHub keeps the same file for every version (see
## .github/workflows/release.yml), next to an update.json that says which it is:
##
##   {"id": "0.54.0-3fa91c07", "made": 1766600000, "starter": 1,
##    "size": 9336504, "sha256": "..."}
##
## The ones it has got are in DIR. With no answer from GitHub it runs the newest of
## those, or the one it came with. A server or somebody joining one can ask for a
## certain version with --build=<id>.
##
## Started with --server, it stays, runs the server as another process and starts it
## again with the newest version when that ends with UPDATE. See shared/updates.gd for
## the game's side of all this.
##
## Copies of this are out there for as long as people keep them, whatever they run, so
## it uses nothing of the game, and little should ever have to change here.

## Raise this when something here changes.
const NUMBER := 1
## The oldest starter that can run this version of the game. Raise it to NUMBER when
## the game needs a newer Godot or other project settings, which are in the download
## and not in game.pck. People with an older one are then asked to download it again.
const NEEDED := 1
## The project settings that go with NUMBER (a unit test says when they change).
const SETTINGS := "81daf3e6"

const HOME := "https://github.com/Pocketkid2/open-fire/releases"
const DIR := "user://builds"
const LATEST := DIR + "/latest.json"
const OWN := "res://game.json"
const OWN_PACK := "res://game.pck"
const SCENE := "res://main.tscn"

## How a server ends to be started again with the newest version.
const UPDATE := 75
## Seconds to wait for GitHub to say what is new, and for anything more of a download.
const PATIENCE := 8.0
const STALLED := 20.0
## Of the versions nobody has used for so many seconds, only the newest few are kept.
const KEEP := 3
const KEEP_FOR := 6 * 3600
## A server that breaks down is started again after a while, unless it does so this
## many times in a row within a minute.
const TRIES := 3
const REST := 5.0

var _status: Label
var _bar: ProgressBar
var _buttons: HBoxContainer
var _web: HTTPRequest
var _size := 0
var _got := 0
var _got_at := 0
var _skipped := false
## Why it is not the version that was asked for, for the game to say.
var _note := ""

signal _answered(yes: bool)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	if _option("server") != null and _option("build") == null and _option("help") == null:
		_watch()
		return
	if DisplayServer.get_name() != "headless":
		_lay_out()
	var build := await _choose(_text("build"))
	if build.is_empty():
		_say("The game could not be unpacked. Is the disk full?")
		if DisplayServer.get_name() == "headless":
			get_tree().quit(1)
		return
	_run(build)


# ------------------------------------------------------------- which version

## What update.json says about the version to run, which is in DIR by then, or nothing.
func _choose(want: String) -> Dictionary:
	if want != "":
		var there := _known(want)
		if there.is_empty():
			there = await _get_build(await _ask("%s/download/v%s/update.json" % [_home(), want]) if is_id(want) else {}, want)
		if not there.is_empty():
			return there
		_note = want
	var best := _best()
	if _option("no-update") != null:
		return best
	_say("Looking for updates…")
	var news := await _ask(_home() + "/latest/download/update.json")
	if news.is_empty():
		print("No answer about updates. Starting version %s." % best.get("id", "?"))
		return best
	if int(news.starter) > NUMBER:
		return best if await _outdated(news, not best.is_empty()) else {}
	var newest := _known(news.id, news.sha256)
	if newest.is_empty():
		newest = await _get_build(news)
	if newest.is_empty():
		return best
	_write(LATEST, newest)
	return newest


## The newest of what is here: the last one GitHub called the newest, or the one that
## came with the download, unpacked.
func _best() -> Dictionary:
	var last := check(_read(LATEST))
	if not last.is_empty():
		last = _known(last.id, last.sha256)
	var own := check(_read(OWN))
	if own.is_empty() or (not last.is_empty() and int(last.made) >= int(own.made)):
		return last
	if _known(own.id, own.sha256).is_empty():
		var part := _part(own.id)
		var from := FileAccess.open(OWN_PACK, FileAccess.READ)
		var to := FileAccess.open(part, FileAccess.WRITE)
		if from == null or to == null:
			return last
		to.store_buffer(from.get_buffer(from.get_length()))
		to.close()
		if not _keep(part, own):
			return last
	return own


## What is known about version `id` if all of it is here, or nothing.
static func _known(id: String, sha256 := "") -> Dictionary:
	if not is_id(id):
		return {}
	var about := check(_read(_file(id, "json")))
	if about.is_empty() or about.id != id or (sha256 != "" and about.sha256 != sha256):
		return {}
	return about if FileAccess.get_sha256(_file(id, "pck")) == about.sha256 else {}


## Downloads the version that `news` is about and returns that, or nothing.
func _get_build(news: Dictionary, want := "") -> Dictionary:
	if news.is_empty() or (want != "" and news.id != want) or int(news.starter) > NUMBER:
		return {}
	_say("Getting version %s…" % str(news.id).get_slice("-", 0))
	var part := _part(news.id)
	_size = int(news.size)
	_got = 0
	_got_at = Time.get_ticks_msec()
	_skipped = false
	_web = _request(0.0)
	_web.download_file = part
	if _web.request("%s/download/v%s/game.pck" % [_home(), news.id]) == OK:
		_offer("Play without updating" if want == "" else "Cancel", func() -> void: _skipped = true)
		# Not the signal, because giving up does not send it.
		var done := []
		_web.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void: done.append([result, code]))
		while done.is_empty() and not _skipped and Time.get_ticks_msec() - _got_at < STALLED * 1000.0:
			await get_tree().process_frame
		_clear_offers()
		if done.is_empty():
			_web.cancel_request()
	_web.queue_free()
	_web = null
	if _bar:
		_bar.visible = false
	if _keep(part, news):
		return news
	print("Version %s could not be downloaded." % news.id)
	return {}


## Makes a finished download one of the versions that are here, if it is what it should be.
func _keep(part: String, about: Dictionary) -> bool:
	var right: bool = FileAccess.file_exists(part) and FileAccess.get_sha256(part) == about.sha256
	if right:
		if FileAccess.file_exists(_file(about.id, "pck")):
			DirAccess.remove_absolute(_file(about.id, "pck"))
		right = DirAccess.rename_absolute(part, _file(about.id, "pck")) == OK and _write(_file(about.id, "json"), about)
	if FileAccess.file_exists(part):
		DirAccess.remove_absolute(part)
	return right


## Deletes versions that nothing has used for a while.
func _tidy(but: String) -> void:
	var now := Time.get_unix_time_from_system()
	var old := []
	for f in DirAccess.get_files_at(DIR):
		var path := DIR.path_join(f)
		if f.ends_with(".part") and now - FileAccess.get_modified_time(path) > KEEP_FOR:
			DirAccess.remove_absolute(path)
		elif f.ends_with(".pck") and f != but + ".pck":
			var used := _file(f.get_basename(), "used")
			old.append([FileAccess.get_modified_time(used if FileAccess.file_exists(used) else path), f.get_basename()])
	old.sort()
	old.reverse()
	for i in range(KEEP, old.size()):
		if now - old[i][0] > KEEP_FOR:
			for ending: String in ["pck", "json", "used"]:
				if FileAccess.file_exists(_file(old[i][1], ending)):
					DirAccess.remove_absolute(_file(old[i][1], ending))


func _run(build: Dictionary) -> void:
	if not ProjectSettings.load_resource_pack(_file(build.id, "pck"), true):
		DirAccess.remove_absolute(_file(build.id, "pck"))
		_say("Version %s does not open. Start the game again to get it once more." % build.id)
		if DisplayServer.get_name() == "headless":
			get_tree().quit(1)
		return
	_say("Starting…")
	_write(_file(build.id, "used"), {})
	_tidy(build.id)
	OS.set_environment("OPENFIRE_STARTER", str(NUMBER))
	OS.set_environment("OPENFIRE_NOTE", _note)
	get_tree().change_scene_to_file.call_deferred(SCENE)


# ---------------------------------------------------------------- servers

## Runs the server as another process, and starts it again when it ends to be updated.
## It is connected to this one, and stops when that breaks off.
func _watch() -> void:
	Engine.max_fps = 10
	var line := TCPServer.new()
	line.listen(0, "127.0.0.1")
	var ends: Array[StreamPeerTCP] = []
	var short := 0
	while true:
		var build := await _choose("")
		if build.is_empty():
			print("The game could not be unpacked. Is the disk full?")
			get_tree().quit(1)
			return
		_tidy(build.id)
		var args := PackedStringArray(["--headless", "--"])
		args.append_array(OS.get_cmdline_user_args())
		args.append_array(["--build=" + str(build.id), "--watched=%d" % line.get_local_port()])
		var began := Time.get_ticks_msec()
		var pid := OS.create_process(OS.get_executable_path(), args)
		while pid > 0 and OS.is_process_running(pid):
			while line.is_connection_available():
				ends.append(line.take_connection())
			await get_tree().create_timer(0.2).timeout
		ends.clear()
		var code := OS.get_process_exit_code(pid) if pid > 0 else 1
		if code == 0:
			get_tree().quit()
			return
		if code == UPDATE:
			continue
		short = short + 1 if Time.get_ticks_msec() - began < 60000 else 1
		if short >= TRIES:
			print("The server ended with code %d again. Giving up." % code)
			get_tree().quit(code if code > 0 else 1)
			return
		print("The server ended with code %d. Starting it again." % code)
		await get_tree().create_timer(REST).timeout


# ----------------------------------------------------------- what people see

func _lay_out() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.anchor_top = 0.82
	col.anchor_left = 0.2
	col.anchor_right = 0.8
	col.add_theme_constant_override("separation", 12)
	add_child(col)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 20)
	_status.add_theme_color_override("font_color", Color(0.95, 0.94, 0.9))
	col.add_child(_status)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.visible = false
	_bar.max_value = 1.0
	_bar.custom_minimum_size = Vector2(420, 8)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for look: Array in [["background", Color(1, 1, 1, 0.14)], ["fill", Color(0.96, 0.4, 0.13)]]:
		var box := StyleBoxFlat.new()
		box.bg_color = look[1]
		box.set_corner_radius_all(4)
		_bar.add_theme_stylebox_override(look[0], box)
	col.add_child(_bar)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 12)
	col.add_child(_buttons)


func _process(_delta: float) -> void:
	if _web == null:
		return
	var got := _web.get_downloaded_bytes()
	if got != _got:
		_got = got
		_got_at = Time.get_ticks_msec()
	if _bar and _size > 0:
		_bar.visible = true
		_bar.value = float(got) / _size


func _say(text: String) -> void:
	print(text)
	if _status:
		_status.text = text


func _offer(text: String, act: Callable) -> void:
	if _buttons == null:
		return
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(220, 38)
	for look: Array in [["normal", 0.12], ["hover", 0.22], ["pressed", 0.3], ["focus", 0.0]]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1, 1, 1, look[1])
		box.set_corner_radius_all(6)
		box.set_content_margin_all(8)
		b.add_theme_stylebox_override(look[0], box)
	b.pressed.connect(act)
	_buttons.add_child(b)


func _clear_offers() -> void:
	if _buttons:
		for b in _buttons.get_children():
			b.queue_free()


## Tells people that this very program is too old for the newest version. Returns true
## to play what is here, which is all a server can do.
func _outdated(news: Dictionary, can_play: bool) -> bool:
	_say("Version %s needs a new download of the game: %s/latest" % [str(news.id).get_slice("-", 0), HOME])
	if _buttons == null:
		return can_play
	_status.text = "Version %s is out, and it needs a new download.\nReplace this copy of Open Fire with it. Your settings stay." % str(news.id).get_slice("-", 0)
	_offer("Get it", func() -> void: OS.shell_open(HOME + "/latest"))
	if can_play:
		_offer("Play the old version", func() -> void: _answered.emit(true))
	var yes: bool = await _answered
	_clear_offers()
	return yes


# ------------------------------------------------------------------ helpers

## Where the versions are. The tests have some of their own.
static func _home() -> String:
	var other := OS.get_environment("OPENFIRE_UPDATES")
	return other if other != "" else HOME


func _request(patience: float) -> HTTPRequest:
	var web := HTTPRequest.new()
	web.use_threads = true
	web.timeout = patience
	add_child(web)
	return web


## What an update.json on the internet says, or nothing.
func _ask(url: String) -> Dictionary:
	var web := _request(PATIENCE)
	var out := {}
	if web.request(url) == OK:
		var answer: Array = await web.request_completed
		if answer[0] == HTTPRequest.RESULT_SUCCESS and answer[1] == 200:
			out = check(JSON.parse_string((answer[3] as PackedByteArray).get_string_from_utf8()))
	web.queue_free()
	return out


## `about` if it is what an update.json should be, or nothing. The id becomes part of
## file names.
static func check(about: Variant) -> Dictionary:
	if not about is Dictionary:
		return {}
	for key: String in ["made", "starter", "size"]:
		if not (about.get(key) is float or about.get(key) is int):
			return {}
	if not (about.get("id") is String and is_id(about.id) and about.get("sha256") is String):
		return {}
	return about if about.sha256.length() == 64 and about.sha256.is_valid_hex_number() and about.size > 0 else {}


## Whether it looks like "0.54.0-3fa91c07".
static func is_id(id: String) -> bool:
	return RegEx.create_from_string("^[0-9]{1,4}(\\.[0-9]{1,4}){1,3}-[0-9a-f]{8}\\z").search(id) != null


static func _file(id: String, ending: String) -> String:
	return "%s/%s.%s" % [DIR, id, ending]


## Where a download goes until it is all there, apart from that of another copy.
static func _part(id: String) -> String:
	return "%s/%s.%d.part" % [DIR, id, OS.get_process_id()]


static func _read(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null


static func _write(path: String, about: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	return f != null and f.store_string(JSON.stringify(about))


## The option --name from after the bare "--": its text, "" without one, or null.
static func _option(option: String) -> Variant:
	for a in OS.get_cmdline_user_args():
		if a == "--" + option:
			return ""
		if a.begins_with("--%s=" % option):
			return a.get_slice("=", 1)
	return null


static func _text(option: String) -> String:
	var it: Variant = _option(option)
	return it if it is String else ""
