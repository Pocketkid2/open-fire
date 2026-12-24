class_name OptionsTabs
extends VBoxContainer
## Everything a player can choose, on one page per subject. The title screen and
## the menu of a match both have it. Every choice is saved and takes effect at
## once, so what is behind the menu shows it.

signal loadout_changed(loadout: PackedInt32Array)

const KEYS: Array = [
	["W A S D", "Move"], ["Shift", "Sprint"],
	["Space", "Jump, vault or climb"], ["C", "Crouch, or slide from a sprint"],
	["Z", "Lie down"], ["R", "Reload"],
	["Left mouse", "Fire"], ["Right mouse", "Aim"],
	["1  2  3  4", "Primary, sidearm, melee, grenade"], ["Wheel", "Next or previous weapon"],
	["F", "Quick melee, gun in hand"], ["G", "Grenade: hold, let go to throw"],
	["X", "Launcher or shotgun under the barrel"], ["E", "Swap for a gun on the ground"],
	["Q", "Spot enemies in view"],
	["Tab", "Scores"], ["F3", "Stats bar"],
	["Esc", "Menu"], ["F11", "Full screen"],
]

## Further pages, by title, after the ones every menu has. Set it before this
## enters the tree.
var extra := {}

var _titles: Array[String] = []
var _pages: Array[Control] = []
var _scroll: ScrollContainer


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	add_child(tabs)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_scroll)
	var stack := MarginContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("margin_right", 12)
	_scroll.add_child(stack)

	var loadout := LoadoutPanel.new()
	loadout.changed.connect(func(lo: PackedInt32Array) -> void: loadout_changed.emit(lo))
	var contents := {"Loadout": loadout, "Game": _game(), "Controls": _controls(), "Graphics": _graphics(), "Sound": _sound()}
	contents.merge(extra)
	for title: String in contents:
		var page: Control = contents[title]
		page.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		stack.add_child(page)
		_titles.append(title)
		_pages.append(page)
		var b := UiKit.toggle(title, func() -> bool: return page.visible, func(_on: bool) -> void: show_page(_pages.find(page)))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 34
		b.add_theme_font_size_override("font_size", 16)
		tabs.add_child(b)
	show_page(0)


func show_page(which: int) -> void:
	for i in _pages.size():
		_pages[i].visible = i == which
	_scroll.scroll_vertical = 0


## Show the page with this title.
func open(title: String) -> void:
	show_page(_titles.find(title))


func _game() -> Control:
	return UiKit.option_page([
		UiKit.option("Field of view", "How wide you see, in degrees. Wider shows more, narrower makes targets larger.",
			UiKit.slider(60.0, 110.0, 1.0, Settings.fov, func(v: float) -> void: Settings.fov = v, "%.0f°")),
		UiKit.option("View bob", "How much the view moves with each step. At 0 it stays level.",
			UiKit.slider(0.0, 2.0, 0.1, Settings.view_bob, func(v: float) -> void: Settings.view_bob = v, "%.1f")),
		UiKit.option("Auto-respawn", "Go back in by yourself after a death, or wait in this menu until you press Spawn.",
			UiKit.choice(["Off", "On"], func() -> int: return int(Settings.auto_respawn), func(i: int) -> void: Settings.auto_respawn = i == 1)),
		UiKit.option("Flash grenades", "What the screen turns when one blinds you. Black is easier on the eyes.",
			UiKit.choice(["White", "Black"], func() -> int: return int(Settings.dark_flash), func(i: int) -> void: Settings.dark_flash = i == 1)),
		UiKit.option("Stats bar", "Frame rate, frame times and connection numbers along the top of the screen. F3 switches it too.",
			UiKit.choice(["Off", "On"], func() -> int: return int(Settings.stats_bar), func(i: int) -> void: Settings.stats_bar = i == 1)),
	])


func _controls() -> Control:
	var page := UiKit.option_page([
		UiKit.option("Mouse sensitivity", "How far the view turns as you move the mouse. Aiming turns slower the more a sight magnifies.",
			UiKit.slider(0.1, 5.0, 0.05, Settings.sensitivity, func(v: float) -> void: Settings.sensitivity = v)),
		UiKit.option("Crouch", "Hold the key to stay down, or press it once to go down and once more to get up.",
			UiKit.choice(["Hold", "Toggle"], func() -> int: return int(Settings.crouch_toggle), func(i: int) -> void: Settings.crouch_toggle = i == 1)),
		UiKit.option("Lie down", "The same for lying down.",
			UiKit.choice(["Hold", "Toggle"], func() -> int: return int(Settings.prone_toggle), func(i: int) -> void: Settings.prone_toggle = i == 1)),
		UiKit.option("Scroll wheel", "What it changes between: your two guns, those and your melee weapon, or grenades as well.",
			UiKit.choice(["Guns", "+ Melee", "+ Grenade"], func() -> int: return Settings.wheel_slots - 2, func(i: int) -> void: Settings.wheel_slots = i + 2)),
	])
	var keys := GridContainer.new()
	keys.columns = 4
	keys.add_theme_constant_override("h_separation", 12)
	keys.add_theme_constant_override("v_separation", 7)
	for pair: Array in KEYS:
		var key := UiKit.label(pair[0], 14)
		key.custom_minimum_size.x = 84
		keys.add_child(key)
		var what := UiKit.label(pair[1], 14, UiKit.MUTED)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		keys.add_child(what)
	page.add_child(keys)
	return page


func _graphics() -> Control:
	var names: Array = Graphics.PRESETS.keys()
	var scale := UiKit.slider(Graphics.LEAST_SCALE * 100.0, 100.0, 5.0, Settings.render_scale * 100.0,
			func(v: float) -> void: _set_graphics("render_scale", v / 100.0), "%.0f%%")
	return UiKit.option_page([
		UiKit.option("Quality", "Sets the four below together. High is how the maps were made to look.",
			UiKit.choice(names, func() -> int: return names.find(Graphics.preset()), func(i: int) -> void:
				Graphics.use_preset(names[i])
				(scale.get_child(0) as HSlider).value = Settings.render_scale * 100.0
				Graphics.apply(get_tree()))),
		UiKit.option("Shadows", "Cast by the sun or the moon. Lower levels are coarser and end closer to you.",
			UiKit.choice(Graphics.SHADOW_LEVELS, func() -> int: return Settings.shadows, func(i: int) -> void: _set_graphics("shadows", i))),
		UiKit.option("Ambient occlusion", "Darkens corners and the foot of walls. For graphics chips with power to spare.",
			UiKit.choice(Graphics.OCCLUSION_LEVELS, func() -> int: return Settings.occlusion, func(i: int) -> void: _set_graphics("occlusion", i))),
		UiKit.option("Anti-aliasing", "Smooths the jagged edges of walls and guns.",
			UiKit.choice(Graphics.SMOOTHING_LEVELS, func() -> int: return Settings.smoothing, func(i: int) -> void: _set_graphics("smoothing", i))),
		UiKit.option("Render scale", "Draws the world with fewer pixels. Try this first on a slow graphics chip.", scale),
		UiKit.option("Frame limit", "The most frames drawn in a second. A limit keeps a laptop cooler and quieter.",
			UiKit.choice(Graphics.FRAME_LIMITS.map(func(n: int) -> String: return str(n) if n > 0 else "None"),
				func() -> int: return Graphics.FRAME_LIMITS.find(Settings.frame_limit), func(i: int) -> void: _set_graphics("frame_limit", Graphics.FRAME_LIMITS[i]))),
		UiKit.option("V-sync", "Keeps the picture from tearing. Off answers the mouse a little sooner.",
			UiKit.choice(["Off", "On"], func() -> int: return int(Settings.vsync), func(i: int) -> void: _set_graphics("vsync", i == 1))),
	])


func _set_graphics(what: StringName, to: Variant) -> void:
	(Settings as GDScript).set(what, to)
	Graphics.apply(get_tree())


func _sound() -> Control:
	return UiKit.option_page([
		UiKit.option("Volume", "How loud everything is. At 0 the game is silent.",
			UiKit.slider(0.0, 100.0, 5.0, Settings.volume * 100.0, func(v: float) -> void:
				Settings.volume = v / 100.0
				Settings.apply_volume(), "%.0f%%")),
	])
