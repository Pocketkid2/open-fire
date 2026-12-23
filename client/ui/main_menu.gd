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
	panel.offset_top = 24
	panel.offset_bottom = -24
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
	var tag := UiKit.label("Open-source movement shooter · build %s" % BuildInfo.id(), 14, UiKit.ACCENT)
	col.add_child(tag)
	col.add_child(_gap(8))

	col.add_child(UiKit.label("Callsign and team", 14, UiKit.MUTED))
	var who := HBoxContainer.new()
	who.add_theme_constant_override("separation", 8)
	col.add_child(who)
	_name = LineEdit.new()
	_name.text = Settings.player_name
	_name.max_length = 20
	_name.custom_minimum_size = Vector2(0, 40)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.text_changed.connect(func(t: String) -> void: Settings.player_name = t.strip_edges())
	who.add_child(_name)
	# Asked for on joining; the server gives it when a bot there can make room.
	var side := OptionButton.new()
	side.custom_minimum_size = Vector2(130, 40)
	side.add_item("Any team")
	for team_name in NetConfig.TEAM_NAMES:
		side.add_item(team_name)
	side.select(Settings.team + 1)
	side.item_selected.connect(func(i: int) -> void: Settings.team = i - 1)
	who.add_child(side)
	col.add_child(_gap(6))

	_buttons.append(UiKit.button("Quick play against bots", _on_quick, 380.0))
	col.add_child(_buttons[0])
	var maps := OptionButton.new()
	maps.custom_minimum_size = Vector2(380, 40)
	maps.fit_to_longest_item = false
	maps.clip_text = true
	var names: Array = MapDB.MAPS.keys()
	for i in names.size():
		maps.add_item(MapDB.title(names[i]))
		if names[i] == Settings.map:
			maps.select(i)
	maps.item_selected.connect(func(i: int) -> void: Settings.map = names[i])
	col.add_child(maps)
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

	var settings := HBoxContainer.new()
	var settings_label := UiKit.label("Settings", 14, UiKit.MUTED)
	settings_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.add_child(settings_label)
	settings.add_child(UiKit.switches())
	col.add_child(settings)
	col.add_child(UiKit.slider("Sensitivity", 0.1, 5.0, 0.05, Settings.sensitivity,
			func(v: float) -> void: Settings.sensitivity = v))
	col.add_child(UiKit.slider("Field of view", 60.0, 110.0, 1.0, Settings.fov,
			func(v: float) -> void: Settings.fov = v, "%.0f"))
	col.add_child(UiKit.slider("View bob", 0.0, 2.0, 0.1, Settings.view_bob,
			func(v: float) -> void: Settings.view_bob = v, "%.1f"))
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

	var hint := UiKit.label("WASD move · Shift sprint · C crouch, or slide from a sprint · Z lie down · Space jump, or vault and climb at a ledge · Left mouse fire · Right mouse aim · R reload · E swap for a gun on the ground · 1 / 2 switch gun · 3 knife · G grenade · Tab scores · F3 stats · Esc menu", 13, UiKit.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(380, 0)
	col.add_child(hint)

	# Weapons and attachments, on the right.
	var kit := PanelContainer.new()
	kit.anchor_left = 1.0
	kit.anchor_right = 1.0
	kit.offset_left = -48 - 470
	kit.offset_right = -48
	kit.offset_top = 24
	kit.anchor_bottom = 1.0
	kit.offset_bottom = -24
	kit.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, 10, 20))
	add_child(kit)
	# Scrolls if the window is too short to show it all.
	var kit_scroll := ScrollContainer.new()
	kit_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	kit.add_child(kit_scroll)
	var kit_col := VBoxContainer.new()
	kit_col.add_theme_constant_override("separation", 6)
	kit_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kit_scroll.add_child(kit_col)
	kit_col.add_child(UiKit.label("LOADOUT", 18))
	kit_col.add_child(LoadoutPanel.new())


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
