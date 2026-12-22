class_name StatsBar
extends CanvasLayer
## Live numbers in a strip along the top of the window, in the menus as well as
## in play: how fast frames come, what one costs the processor and the graphics
## card, and how the connection is doing. Off until asked for (F3, or the
## button in either menu); it measures nothing while it is off.

const HEIGHT := 20.0
const REFRESH := 0.5 ## seconds between new numbers, so they can be read
const LOOK_BACK := 5.0 ## seconds the worst frame and the 1% low cover
const NOT_KNOWN := "n/a"

## Key, caption, and the widest value to keep room for, so nothing moves about.
const ITEMS := [
	["fps", "FPS", "888"],
	["low", "1% low", "888"],
	["frame", "Frame", "88.8 ms"],
	["worst", "Worst", "888 ms"],
	["cpu", "CPU", "88.8 ms"],
	["physics", "Physics", "88.8 ms"],
	["gpu", "GPU", "88.8 ms"],
	["ping", "Ping", "888 ms"],
	["jitter", "Jitter", "88 ms"],
	["loss", "Loss", "88.8%"],
	["down", "In", "888 KB/s"],
	["up", "Out", "88 KB/s"],
	["updates", "Updates", "88/s"],
	["fixes", "Corrections", "888"],
	["draws", "Draws", "8888"],
	["triangles", "Triangles", "888k"],
	["memory", "RAM", "888 MB"],
	["video", "VRAM", "888 MB"],
]
const NETWORK := ["ping", "jitter", "loss", "down", "up", "updates", "fixes"]
## From the first number on a value turns orange, from the second red. For the
## frame rates it is the other way round: below them.
const LIMITS := {
	"fps": [50.0, 30.0],
	"low": [40.0, 20.0],
	"frame": [20.0, 33.4],
	"worst": [50.0, 100.0],
	"cpu": [16.7, 33.4],
	"physics": [10.0, 16.7],
	"gpu": [16.7, 33.4],
	"ping": [100.0, 200.0],
	"jitter": [20.0, 50.0],
	"loss": [1.0, 5.0],
}

## The match being played, or null in the menu.
var client: GameClient

var _panel: PanelContainer
var _values := {} # key -> Label
var _groups := {} # key -> the control holding caption and value
var _on := false
var _since := 0.0
# Every frame of the last LOOK_BACK seconds, in milliseconds.
var _recent := PackedFloat32Array()
var _last_frame := 0
# Added up since the numbers were last refreshed.
var _frames := 0
var _frame_sum := 0.0
var _physics_sum := 0.0
var _script_sum := 0.0
var _render_sum := 0.0
var _gpu_sum := 0.0
# When this frame's physics and the rest of its work began, in usec. 0 is not yet.
var _physics_from := 0
var _script_from := 0


func _ready() -> void:
	layer = 20
	_panel = PanelContainer.new()
	_panel.theme = UiKit.theme()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_panel.custom_minimum_size.y = HEIGHT
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := UiKit.box(UiKit.PANEL, 0, 0)
	_panel.add_theme_stylebox_override("panel", back)
	add_child(_panel)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(row)
	for item: Array in ITEMS:
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 3)
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.add_child(UiKit.label(item[1], 10, UiKit.MUTED))
		var value := UiKit.label("", 10)
		value.custom_minimum_size.x = ceilf(ThemeDB.fallback_font.get_string_size(item[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)
		pair.add_child(value)
		row.add_child(pair)
		_values[item[0]] = value
		_groups[item[0]] = pair
	_panel.visible = false


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("stats_bar"):
		Settings.stats_bar = not Settings.stats_bar
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if Settings.stats_bar != _on:
		_switch(Settings.stats_bar)
	if not _on:
		return
	_since += delta
	if _since >= REFRESH and _frames > 0:
		_since = 0.0
		show_numbers(_collect())


func _exit_tree() -> void:
	if _on:
		_switch(false)


func _switch(on: bool) -> void:
	_on = on
	_panel.visible = on
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), on)
	var tree := get_tree()
	if on:
		tree.physics_frame.connect(_physics_begins)
		tree.process_frame.connect(_script_begins)
		RenderingServer.frame_pre_draw.connect(_drawing_begins)
		_recent.clear()
		_last_frame = 0
		_since = 0.0
		_forget()
		show_numbers({})
	else:
		tree.physics_frame.disconnect(_physics_begins)
		tree.process_frame.disconnect(_script_begins)
		RenderingServer.frame_pre_draw.disconnect(_drawing_begins)


func visible_now() -> bool:
	return _panel.visible


func _forget() -> void:
	_frames = 0
	_frame_sum = 0.0
	_physics_sum = 0.0
	_script_sum = 0.0
	_render_sum = 0.0
	_gpu_sum = 0.0
	_physics_from = 0
	_script_from = 0


# ------------------------------------------------------------- measuring
# A frame is any physics ticks that are due, then everything else the scripts
# do, then drawing. Waiting for the screen comes after that and is nobody's work.

func _physics_begins() -> void:
	if _physics_from == 0:
		_physics_from = Time.get_ticks_usec()


func _script_begins() -> void:
	var now := Time.get_ticks_usec()
	_script_from = now
	if _physics_from > 0:
		_physics_sum += (now - _physics_from) / 1000.0
		_physics_from = 0
	if _last_frame > 0:
		var ms := (now - _last_frame) / 1000.0
		_recent.append(ms)
		_frame_sum += ms
		_frames += 1
	_last_frame = now


func _drawing_begins() -> void:
	if _script_from > 0:
		_script_sum += (Time.get_ticks_usec() - _script_from) / 1000.0
		_script_from = 0
	# What drawing took is known a frame or two later. These are the latest.
	var view := get_viewport().get_viewport_rid()
	_render_sum += RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()
	_gpu_sum += RenderingServer.viewport_get_measured_render_time_gpu(view)


## Everything as plain numbers since the last time it was asked. What cannot be
## known here is left out.
func _collect() -> Dictionary:
	_recent = _last_seconds(_recent, LOOK_BACK)
	var n := float(_frames)
	var out := {
		"fps": 1000.0 * n / maxf(_frame_sum, 0.001),
		"low": one_percent_low(_recent),
		"frame": _frame_sum / n,
		"worst": Array(_recent).max(),
		"cpu": (_physics_sum + _script_sum + _render_sum) / n,
		"physics": _physics_sum / n,
		"draws": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"triangles": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"video": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
	}
	# Some drivers cannot say (macOS never does) and exported builds do not count memory.
	if _gpu_sum > 0.0:
		out["gpu"] = _gpu_sum / n
	var memory := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	if memory > 0.0:
		out["memory"] = memory
	if is_instance_valid(client) and client.in_game:
		out.merge(client.connection_stats())
	_forget()
	return out


## The frames at the end of `ms` that make up the last `seconds`.
static func _last_seconds(ms: PackedFloat32Array, seconds: float) -> PackedFloat32Array:
	var left := seconds * 1000.0
	var i := ms.size()
	while i > 0 and left > 0.0:
		i -= 1
		left -= ms[i]
	return ms.slice(i)


## The frame rate over the slowest hundredth of these frames.
static func one_percent_low(ms: PackedFloat32Array) -> float:
	if ms.is_empty():
		return 0.0
	var sorted := ms.duplicate()
	sorted.sort()
	var n := maxi(ms.size() / 100, 1)
	var sum := 0.0
	for i in n:
		sum += sorted[sorted.size() - 1 - i]
	return 1000.0 * n / maxf(sum, 0.001)


# --------------------------------------------------------------- showing

## Fill the bar in. Anything missing shows as not known, and the network part
## is not there at all without a match.
func show_numbers(now: Dictionary) -> void:
	for item: Array in ITEMS:
		var key: String = item[0]
		var value: Label = _values[key]
		_groups[key].visible = now.has(key) or not NETWORK.has(key)
		value.text = text_for(key, now[key]) if now.has(key) else ("" if now.is_empty() else NOT_KNOWN)
		value.add_theme_color_override("font_color", color_for(key, now[key]) if now.has(key) else UiKit.MUTED)


static func text_for(key: String, v: float) -> String:
	match key:
		"frame", "cpu", "physics", "gpu":
			return "%.1f ms" % v
		"worst", "ping", "jitter":
			return "%d ms" % roundi(v)
		"loss":
			return "%.1f%%" % v
		"down", "up":
			return "%.0f KB/s" % v
		"updates":
			return "%d/s" % roundi(v)
		"triangles":
			return "%dk" % roundi(v / 1000.0)
		"memory", "video":
			return "%d MB" % roundi(v)
	return str(roundi(v))


static func color_for(key: String, v: float) -> Color:
	if not LIMITS.has(key):
		return UiKit.TEXT
	var warn: float = LIMITS[key][0]
	var bad: float = LIMITS[key][1]
	if warn > bad: # a frame rate: more is better
		v = -v
		warn = -warn
		bad = -bad
	return UiKit.DANGER if v >= bad else (UiKit.ACCENT if v >= warn else UiKit.TEXT)


## A button for a menu, lit while the bar is on, whichever way it was switched.
class Toggle extends Button:
	func _init() -> void:
		text = "Stats bar (F3)"
		toggle_mode = true
		UiKit.compact(self)
		add_theme_font_size_override("font_size", 13)
		toggled.connect(func(on: bool) -> void: Settings.stats_bar = on)

	func _process(_delta: float) -> void:
		set_pressed_no_signal(Settings.stats_bar)
