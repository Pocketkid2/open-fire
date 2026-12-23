class_name MainMenu
extends Control
## Title screen: play against bots, join a server by address, and all the settings.

signal quick_play(players: int, skill: float)
signal join_server(address: String)
signal quit_game
## Another time of day was picked for quick play.
signal time_picked

const OPTIONS_WIDTH := 640.0

var options: OptionsTabs
var _status: Label
var _name: LineEdit
var _address: LineEdit
var _buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()

	# Darken the picture a little so the panels read against it.
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.05, 0.07, 0.35)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	# On the left, a match to play.
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	_panel(0.0, 40.0, 440.0).add_child(scroll)

	col.add_child(UiKit.label("OPEN FIRE", 36))
	col.add_child(UiKit.label("Open-source movement shooter · build %s" % BuildInfo.id(), 13, UiKit.ACCENT))

	_heading(col, "You", "The name others see, and the side you would like.")
	_name = LineEdit.new()
	_name.text = Settings.player_name
	_name.max_length = 20
	_name.text_changed.connect(func(t: String) -> void: Settings.player_name = t.strip_edges())
	var side := OptionButton.new()
	side.add_item("Any team")
	for team_name in NetConfig.TEAM_NAMES:
		side.add_item(team_name)
	side.select(Settings.team + 1)
	side.item_selected.connect(func(i: int) -> void: Settings.team = i - 1)
	col.add_child(_pair(_name, side))

	_heading(col, "Play against bots", "A match on this computer: where, and when.")
	var maps := OptionButton.new()
	maps.fit_to_longest_item = false
	maps.clip_text = true
	var names: Array = MapDB.MAPS.keys()
	for i in names.size():
		maps.add_item(MapDB.title(names[i]))
		if names[i] == Settings.map:
			maps.select(i)
	maps.item_selected.connect(func(i: int) -> void: Settings.map = names[i])
	col.add_child(_pair(maps, _time_picker()))
	col.add_child(UiKit.option("Players", "On both sides, with you",
			UiKit.slider(2.0, 24.0, 1.0, float(Settings.bots), func(v: float) -> void: Settings.bots = int(v), "%.0f"), 190.0))
	col.add_child(UiKit.option("Bot skill", "0 is easy, 1 is hard",
			UiKit.slider(0.0, 1.0, 0.05, Settings.bot_skill, func(v: float) -> void: Settings.bot_skill = v), 190.0))
	_buttons.append(UiKit.button("Play", _on_quick, 0.0))
	col.add_child(_buttons[0])

	_heading(col, "Join a server", "Its address, with :port if it is not on %d." % NetConfig.DEFAULT_PORT)
	_address = LineEdit.new()
	_address.text = Settings.last_address
	_address.placeholder_text = "host or host:port"
	_address.text_submitted.connect(func(_t: String) -> void: _on_join())
	_buttons.append(UiKit.button("Join", _on_join, 0.0))
	col.add_child(_pair(_address, _buttons[1]))

	_status = UiKit.label("", 15, UiKit.ACCENT)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_status)
	_buttons.append(UiKit.button("Quit", func() -> void: quit_game.emit(), 0.0))
	col.add_child(_buttons[2])
	for b in _buttons:
		b.custom_minimum_size.y = 38
		UiKit.compact(b)

	# On the right, guns and settings.
	options = OptionsTabs.new()
	_panel(1.0, -40.0 - OPTIONS_WIDTH, OPTIONS_WIDTH).add_child(options)


## A panel from top to bottom, `x` from the side `anchor` stands for.
func _panel(anchor: float, x: float, width: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.anchor_left = anchor
	panel.anchor_right = anchor
	panel.anchor_bottom = 1.0
	panel.offset_left = x
	panel.offset_right = x + width
	panel.offset_top = 16
	panel.offset_bottom = -16
	panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, 10, 20))
	add_child(panel)
	return panel


func _heading(col: VBoxContainer, title: String, about: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	col.add_child(gap)
	col.add_child(UiKit.label(title, 18))
	col.add_child(UiKit.note(about))


## Two controls side by side, the second one narrow.
func _pair(wide: Control, narrow: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	wide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	narrow.custom_minimum_size.x = 140
	for each: Control in [wide, narrow]:
		each.custom_minimum_size.y = 36
		each.add_theme_font_size_override("font_size", 16)
		if each is Button:
			UiKit.compact(each, 10)
		else:
			for state in ["normal", "focus"]:
				var look: StyleBoxFlat = theme.get_stylebox(state, "LineEdit").duplicate()
				look.content_margin_top = 3
				look.content_margin_bottom = 3
				each.add_theme_stylebox_override(state, look)
	row.add_child(wide)
	row.add_child(narrow)
	return row


func _time_picker() -> OptionButton:
	var times: Array[String] = [""]
	times.append_array(DayClock.NAMED.keys())
	times.append(Settings.MOVING)
	var picker := OptionButton.new()
	picker.fit_to_longest_item = false
	picker.clip_text = true
	picker.tooltip_text = "Time of day. Moving: a whole day passes in %d minutes." % DayClock.QUICK_PLAY_MINUTES
	for i in times.size():
		picker.add_item("Usual time" if times[i] == "" else times[i].capitalize())
		if times[i] == Settings.time_of_day:
			picker.select(i)
	picker.item_selected.connect(func(i: int) -> void:
		Settings.time_of_day = times[i]
		time_picked.emit())
	return picker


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
