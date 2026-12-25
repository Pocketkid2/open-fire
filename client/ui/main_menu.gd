class_name MainMenu
extends Control
## Title screen: play against bots, join a server by address, and all the settings.

signal quick_play(players: int, skill: float, damage: float)
signal join_server(address: String, password: String)
signal quit_game

const OPTIONS_WIDTH := 800.0
const TITLE := "res://assets/logo/title.png"
const TITLE_HEIGHT := 88.0

var options: OptionsTabs
var _status: Label
var _scroll: ScrollContainer
var _name: LineEdit
var _address: LineEdit
var _password: LineEdit
var _about_address: Label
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
	col.add_theme_constant_override("separation", 6)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	_panel(0.0, 20.0, 424.0).add_child(scroll)
	_scroll = scroll

	var logo := TextureRect.new()
	logo.texture = load(TITLE)
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.custom_minimum_size.y = TITLE_HEIGHT
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The version goes beside it, level with the letters, on two lines.
	var version := UiKit.label(BuildInfo.text().replace(" (", "\n").trim_suffix(")"), 13, UiKit.ACCENT)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var head := HBoxContainer.new()
	head.add_child(logo)
	head.add_child(version)
	col.add_child(head)

	_heading(col, "You")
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

	_heading(col, "Play against bots")
	var maps := OptionButton.new()
	maps.fit_to_longest_item = false
	maps.clip_text = true
	var names: Array[String] = [""]
	names.append_array(MapDB.ballot())
	for i in names.size():
		maps.add_item("Any map" if names[i] == "" else MapDB.title(names[i]))
		if names[i] == Settings.map:
			maps.select(i)
	maps.item_selected.connect(func(i: int) -> void: Settings.map = names[i])
	_slim(maps)
	var modes := OptionButton.new()
	modes.add_item("Any mode")
	for title in GameMode.TITLES:
		modes.add_item(title)
	modes.select(GameMode.NAMES.find(Settings.mode) + 1)
	modes.item_selected.connect(func(i: int) -> void: Settings.mode = GameMode.NAMES[i - 1] if i > 0 else "")
	_slim(modes)
	col.add_child(_pair(maps, modes))
	col.add_child(UiKit.option("Players", "On both sides, with you",
			UiKit.slider(2.0, float(NetConfig.MAX_PLAYERS), 1.0, float(Settings.bots), func(v: float) -> void: Settings.bots = int(v), "%.0f"), 190.0))
	col.add_child(UiKit.option("Bot skill", "0 is easy, 1 is hard",
			UiKit.slider(0.0, 1.0, 0.05, Settings.bot_skill, func(v: float) -> void: Settings.bot_skill = v), 190.0))
	col.add_child(UiKit.option("Damage", "For testing. 1 is normal",
			UiKit.slider(GameServer.DAMAGE_LEAST, GameServer.DAMAGE_MOST, 0.05, Settings.damage, func(v: float) -> void: Settings.damage = v, "×%.2f"), 190.0))
	_buttons.append(UiKit.button("Play", _on_quick, 0.0))
	col.add_child(_buttons[0])

	_about_address = _heading(col, "Join a server", "Its address, with :port if it is not on %d." % NetConfig.DEFAULT_PORT)
	_address = LineEdit.new()
	_address.text = Settings.last_address
	_address.placeholder_text = "host or host:port"
	_address.text_submitted.connect(func(_t: String) -> void: _on_join())
	_buttons.append(UiKit.button("Join", _on_join, 0.0))
	col.add_child(_pair(_address, _buttons[1]))
	# Only there for a server that has asked for it.
	_password = LineEdit.new()
	_password.placeholder_text = "Password"
	_password.secret = true
	_password.visible = false
	_password.text_submitted.connect(func(_t: String) -> void: _on_join())
	_slim(_password)
	col.add_child(_password)
	_address.text_changed.connect(func(_t: String) -> void:
		_password.visible = false
		_password.clear()
		_about_address.visible = true)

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
	_panel(1.0, -20.0 - OPTIONS_WIDTH, OPTIONS_WIDTH).add_child(options)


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


## Returns the line below it, if there is one.
func _heading(col: VBoxContainer, title: String, about := "") -> Label:
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	col.add_child(gap)
	col.add_child(UiKit.label(title, 18))
	if about == "":
		return null
	var line := UiKit.note(about)
	col.add_child(line)
	return line


## Two controls side by side, the second one narrow.
func _pair(wide: Control, narrow: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	wide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	narrow.custom_minimum_size.x = 140
	for each: Control in [wide, narrow]:
		_slim(each)
		row.add_child(each)
	return row


func _slim(each: Control) -> void:
	each.custom_minimum_size.y = 36
	each.add_theme_font_size_override("font_size", 16)
	if each is Button:
		UiKit.compact(each, 10)
		return
	for state in ["normal", "focus"]:
		var look: StyleBoxFlat = theme.get_stylebox(state, "LineEdit").duplicate()
		look.content_margin_top = 3
		look.content_margin_bottom = 3
		each.add_theme_stylebox_override(state, look)


func set_status(text: String, busy := false) -> void:
	_status.text = text
	for b in _buttons:
		b.disabled = busy
	# In a small window a long message goes past the end of the panel. It takes a
	# frame or two to be laid out.
	for i in 3:
		await get_tree().process_frame
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value) if text != "" else 0


## The server at `address` wants a password.
func ask_password(address: String) -> void:
	if _address.text.strip_edges() != address and _address.text.strip_edges() + ":%d" % NetConfig.DEFAULT_PORT != address:
		_address.text = address
	# In place of the line about addresses: there is no room for both.
	_password.visible = true
	_about_address.visible = false
	_password.select_all()
	_password.grab_focus()


func _commit() -> void:
	if Settings.player_name.is_empty():
		Settings.player_name = "Player"
	Settings.save_settings()


func _on_quick() -> void:
	_commit()
	quick_play.emit(Settings.bots, Settings.bot_skill, Settings.damage)


func _on_join() -> void:
	var a := _address.text.strip_edges()
	if a.is_empty():
		set_status("Enter a server address first.")
		return
	Settings.last_address = a
	_commit()
	join_server.emit(a, _password.text)
