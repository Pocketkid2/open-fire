class_name MainMenu
extends Control
## Title screen: quick play against bots, join a server by address, settings.

signal quick_play(players: int, skill: float)
signal join_server(address: String)
signal quit_game

var _status: Label
var _name: LineEdit
var _address: LineEdit
var _buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()

	# Darken the left side so the panel reads against the live backdrop.
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.05, 0.07, 0.35)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.0
	panel.anchor_right = 0.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 48
	panel.offset_right = 48 + 450
	panel.offset_top = 36
	panel.offset_bottom = -36
	panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, 10, 26))
	add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	scroll.add_child(col)

	var title := UiKit.label("OPEN FIRE", 54)
	col.add_child(title)
	var tag := UiKit.label("Open-source movement shooter · v%s" % ProjectSettings.get_setting("application/config/version", "0.1"), 14, UiKit.ACCENT)
	col.add_child(tag)
	col.add_child(_gap(8))

	col.add_child(UiKit.label("Callsign", 14, UiKit.MUTED))
	_name = LineEdit.new()
	_name.text = Settings.player_name
	_name.max_length = 20
	_name.custom_minimum_size = Vector2(0, 40)
	_name.text_changed.connect(func(t: String) -> void: Settings.player_name = t.strip_edges())
	col.add_child(_name)
	col.add_child(_gap(6))

	_buttons.append(UiKit.button("Quick play against bots", _on_quick, 380.0))
	col.add_child(_buttons[0])
	col.add_child(UiKit.slider("Players", 2.0, 24.0, 1.0, float(Settings.bots),
			func(v: float) -> void: Settings.bots = int(v), "%.0f"))
	col.add_child(UiKit.slider("Bot skill", 0.0, 1.0, 0.05, Settings.bot_skill,
			func(v: float) -> void: Settings.bot_skill = v))
	col.add_child(_gap(6))

	col.add_child(UiKit.label("Join a server", 14, UiKit.MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_address = LineEdit.new()
	_address.text = Settings.last_address
	_address.placeholder_text = "host or host:port"
	_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_address.custom_minimum_size = Vector2(0, 40)
	_address.text_submitted.connect(func(_t: String) -> void: _on_join())
	row.add_child(_address)
	_buttons.append(UiKit.button("Join", _on_join, 96.0))
	row.add_child(_buttons[1])
	col.add_child(row)
	col.add_child(_gap(6))

	col.add_child(UiKit.label("Settings", 14, UiKit.MUTED))
	col.add_child(UiKit.slider("Sensitivity", 0.1, 5.0, 0.05, Settings.sensitivity,
			func(v: float) -> void: Settings.sensitivity = v))
	col.add_child(UiKit.slider("Field of view", 60.0, 110.0, 1.0, Settings.fov,
			func(v: float) -> void: Settings.fov = v, "%.0f"))
	col.add_child(UiKit.slider("Volume", 0.0, 1.0, 0.05, Settings.volume,
			func(v: float) -> void:
				Settings.volume = v
				Settings.apply_volume()))
	col.add_child(_gap(6))

	_status = UiKit.label("", 15, UiKit.ACCENT)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(380, 0)
	col.add_child(_status)
	_buttons.append(UiKit.button("Quit", func() -> void: quit_game.emit(), 380.0))
	col.add_child(_buttons[2])

	var hint := UiKit.label("WASD move · Shift sprint · C crouch, or slide from a sprint · Space jump, hold at a ledge to climb\nLeft mouse fire · Right mouse aim · R reload · 1 / 2 switch weapon · Tab scores · Esc menu", 13, UiKit.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_right = -24
	hint.offset_bottom = -18


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func set_status(text: String, busy := false) -> void:
	_status.text = text
	for b in _buttons:
		b.disabled = busy


func _commit() -> void:
	if Settings.player_name.is_empty():
		Settings.player_name = "Player"
	Settings.save_settings()


func _on_quick() -> void:
	_commit()
	quick_play.emit(Settings.bots, Settings.bot_skill)


func _on_join() -> void:
	var a := _address.text.strip_edges()
	if a.is_empty():
		set_status("Enter a server address first.")
		return
	Settings.last_address = a
	_commit()
	join_server.emit(a)
