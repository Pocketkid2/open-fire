class_name Hud
extends CanvasLayer
## In-game interface: crosshair, hit feedback, health, ammo, scores, kill feed,
## scoreboard, death and round banners, network stats and the pause menu.

signal leave_requested
signal quit_requested
signal loadout_chosen(weapon_id: int)

const FEED_LIFE := 6.5
const FEED_MAX := 6

var client: GameClient
var paused := false

var _root: Control
var _overlay: Overlay
var _health: Label
var _ammo: Label
var _reserve: Label
var _weapon: Label
var _status: Label
var _score_a: Label
var _score_b: Label
var _timer: Label
var _feed: VBoxContainer
var _killer_panel: PanelContainer
var _killer_name: Label
var _killer_info: Label
var _killer_health: Label
var _killer_bar: ProgressBar
var _banner: Label
var _sub_banner: Label
var _net: Label
var _board: PanelContainer
var _board_grids: Array[GridContainer] = []
var _pause: PanelContainer
var _loadout_buttons: Array[Button] = []
var _banner_until := 0.0
var _clock := 0.0
var _board_refresh := 0.0
var _show_net := false
var _cover: ColorRect


func _ready() -> void:
	layer = 5
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiKit.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_overlay = Overlay.new()
	_overlay.hud = self
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_overlay)

	_build_scores()
	_build_vitals()
	_build_feed()
	_build_banners()
	_build_board()
	_build_pause()

	_net = UiKit.label("", 14, UiKit.MUTED)
	_net.position = Vector2(14, 12)
	_net.visible = false
	_root.add_child(_net)

	_cover = ColorRect.new()
	_cover.color = Color(0.04, 0.05, 0.07)
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.visible = false
	_root.add_child(_cover)


## Hide the view for `hold` seconds, then fade in. The client uses the hold to
## draw one of everything so shaders are compiled before play starts.
func cover(hold: float, fade := 0.3) -> void:
	_cover.visible = true
	_cover.modulate.a = 1.0
	_overlay.warm = true
	var tw := create_tween()
	tw.tween_interval(hold)
	tw.tween_callback(func() -> void: _overlay.warm = false)
	tw.tween_property(_cover, "modulate:a", 0.0, fade)
	tw.tween_callback(func() -> void: _cover.visible = false)


# ---------------------------------------------------------------- layout

func _build_scores() -> void:
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.position.y = 14
	bar.add_theme_constant_override("separation", 6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bar)
	_score_a = _score_chip(bar, 0)
	var mid := PanelContainer.new()
	mid.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, 5, 8))
	_timer = UiKit.label("10:00", 20)
	_timer.custom_minimum_size = Vector2(70, 0)
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_timer)
	bar.add_child(mid)
	_score_b = _score_chip(bar, 1)


func _score_chip(bar: HBoxContainer, team: int) -> Label:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UiKit.box(NetConfig.TEAM_COLORS[team].darkened(0.25), 5, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var name_label := UiKit.label(NetConfig.TEAM_NAMES[team].to_upper(), 14, Color(1, 1, 1, 0.85))
	var score := UiKit.label("0", 22)
	score.custom_minimum_size = Vector2(34, 0)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if team == 0:
		row.add_child(name_label)
		row.add_child(score)
	else:
		row.add_child(score)
		row.add_child(name_label)
	chip.add_child(row)
	bar.add_child(chip)
	return score


func _build_vitals() -> void:
	var left := VBoxContainer.new()
	left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left.grow_vertical = Control.GROW_DIRECTION_BEGIN
	left.position = Vector2(28, -26)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(left)
	left.add_child(UiKit.label("HEALTH", 13, UiKit.MUTED))
	_health = UiKit.label("100", 44)
	left.add_child(_health)

	var right := VBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.grow_vertical = Control.GROW_DIRECTION_BEGIN
	right.position = Vector2(-28, -26)
	right.alignment = BoxContainer.ALIGNMENT_END
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(right)
	_status = UiKit.label("", 14, UiKit.ACCENT)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_status)
	_weapon = UiKit.label("", 14, UiKit.MUTED)
	_weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_weapon)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	_ammo = UiKit.label("30", 44)
	_reserve = UiKit.label("/ 120", 22, UiKit.MUTED)
	_reserve.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(_ammo)
	row.add_child(_reserve)
	right.add_child(row)


func _build_feed() -> void:
	_feed = VBoxContainer.new()
	_feed.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_feed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_feed.position = Vector2(-20, 16)
	_feed.alignment = BoxContainer.ALIGNMENT_BEGIN
	_feed.add_theme_constant_override("separation", 4)
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_feed)


func _build_banners() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.position.y = -150
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(box)
	_banner = UiKit.label("", 34)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_banner)
	_sub_banner = UiKit.label("", 18, UiKit.MUTED)
	_sub_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_sub_banner)

	# Shown while watching whoever eliminated you: who, with what, and how
	# much health they have left. Sits low so it stays clear of the figure.
	_killer_panel = PanelContainer.new()
	_killer_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_killer_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_killer_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_killer_panel.position.y = -36
	_killer_panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, 6, 14))
	_killer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_killer_panel.visible = false
	_root.add_child(_killer_panel)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_killer_panel.add_child(info)
	_killer_name = UiKit.label("", 22)
	_killer_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_child(_killer_name)
	_killer_info = UiKit.label("", 16, UiKit.MUTED)
	_killer_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_child(_killer_info)
	var health_row := HBoxContainer.new()
	health_row.alignment = BoxContainer.ALIGNMENT_CENTER
	health_row.add_theme_constant_override("separation", 10)
	health_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(health_row)
	_killer_bar = ProgressBar.new()
	_killer_bar.custom_minimum_size = Vector2(240, 10)
	_killer_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_killer_bar.max_value = 100.0
	_killer_bar.show_percentage = false
	_killer_bar.add_theme_stylebox_override("background", UiKit.box(Color(1, 1, 1, 0.12), 3, 0))
	_killer_bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.TEXT, 3, 0))
	_killer_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_row.add_child(_killer_bar)
	_killer_health = UiKit.label("", 18)
	_killer_health.custom_minimum_size = Vector2(70, 0)
	health_row.add_child(_killer_health)


func _build_board() -> void:
	_board = PanelContainer.new()
	_board.set_anchors_preset(Control.PRESET_CENTER)
	_board.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_board.grow_vertical = Control.GROW_DIRECTION_BOTH
	_board.visible = false
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_board)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 36)
	_board.add_child(cols)
	for team in 2:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 8)
		col.add_child(UiKit.label(NetConfig.TEAM_NAMES[team].to_upper(), 20, NetConfig.TEAM_COLORS[team].lightened(0.2)))
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 22)
		grid.add_theme_constant_override("v_separation", 5)
		col.add_child(grid)
		cols.add_child(col)
		_board_grids.append(grid)


func _build_pause() -> void:
	_pause = PanelContainer.new()
	_pause.set_anchors_preset(Control.PRESET_CENTER)
	_pause.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pause.visible = false
	_root.add_child(_pause)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_pause.add_child(col)
	col.add_child(UiKit.label("PAUSED", 26))
	col.add_child(UiKit.button("Resume", func() -> void: set_paused(false), 360.0))

	col.add_child(UiKit.label("Primary weapon (from next spawn)", 14, UiKit.MUTED))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	for id in WeaponDB.primaries:
		var def := WeaponDB.get_def(id)
		var b := UiKit.button(def.display_name, func() -> void: _choose(id), 176.0)
		b.toggle_mode = true
		b.set_meta("weapon", id)
		grid.add_child(b)
		_loadout_buttons.append(b)

	col.add_child(UiKit.slider("Sensitivity", 0.1, 5.0, 0.05, Settings.sensitivity,
			func(v: float) -> void: Settings.sensitivity = v))
	col.add_child(UiKit.slider("Field of view", 60.0, 110.0, 1.0, Settings.fov,
			func(v: float) -> void: Settings.fov = v, "%.0f"))
	col.add_child(UiKit.slider("Volume", 0.0, 1.0, 0.05, Settings.volume,
			func(v: float) -> void:
				Settings.volume = v
				Settings.apply_volume()))
	col.add_child(UiKit.button("Leave match", func() -> void: leave_requested.emit(), 360.0))
	col.add_child(UiKit.button("Quit to desktop", func() -> void: quit_requested.emit(), 360.0))
	col.add_child(UiKit.label("WASD move · Shift sprint · C crouch / slide · Space jump / climb\nLMB fire · RMB aim · R reload · 1 / 2 weapons · Tab scores · F3 net", 13, UiKit.MUTED))


func _choose(id: int) -> void:
	mark_loadout(id)
	loadout_chosen.emit(id)


func mark_loadout(id: int) -> void:
	for b in _loadout_buttons:
		b.set_pressed_no_signal(b.get_meta("weapon") == id)


func set_paused(p: bool) -> void:
	paused = p
	_pause.visible = p
	if not p:
		Settings.save_settings()


# ---------------------------------------------------------------- events

func hit_marker(headshot: bool, killed: bool) -> void:
	_overlay.hit_t = 0.28
	_overlay.hit_color = UiKit.DANGER if killed else (Color(1.0, 0.86, 0.3) if headshot else Color.WHITE)
	_overlay.hit_size = 1.35 if killed else 1.0


func damage_from(world_pos: Vector3, amount: int) -> void:
	_overlay.hurts.append([world_pos, 1.3])
	_overlay.flash = minf(_overlay.flash + amount / 60.0, 0.6)


## Who eliminated the local player, with what, and their health right now.
func _show_killer(dead: bool) -> void:
	var killer: ClientPlayer = client.players.get(client.killer_pid) if dead else null
	_killer_panel.visible = killer != null
	if killer == null:
		return
	_killer_name.text = killer.label()
	_killer_name.add_theme_color_override("font_color", NetConfig.TEAM_COLORS[killer.team].lightened(0.3))
	_killer_info.text = WeaponDB.get_def(client.killed_with).display_name + (" · headshot" if client.killed_headshot else "")
	var health := killer.health if killer.alive else 0
	_killer_bar.value = health
	_killer_health.text = "%d HP" % health if health > 0 else "down"
	_killer_health.add_theme_color_override("font_color", UiKit.DANGER if health <= 35 else UiKit.TEXT)


func feed(killer: ClientPlayer, victim: ClientPlayer, weapon_id: int, headshot: bool) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	var involved := client != null and ((killer != null and killer.pid == client.my_pid) or victim.pid == client.my_pid)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL if involved else UiKit.PANEL_SOFT, 4, 6,
			UiKit.ACCENT if involved else Color(0, 0, 0, 0), 1 if involved else 0))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	if killer != null:
		row.add_child(UiKit.label(killer.label(), 15, NetConfig.TEAM_COLORS[killer.team].lightened(0.25)))
		var how := WeaponDB.get_def(weapon_id).display_name
		if headshot:
			how += " · headshot"
		row.add_child(UiKit.label(how, 13, UiKit.MUTED))
	else:
		row.add_child(UiKit.label("fell", 13, UiKit.MUTED))
	row.add_child(UiKit.label(victim.label(), 15, NetConfig.TEAM_COLORS[victim.team].lightened(0.25)))
	panel.add_child(row)
	panel.set_meta("born", _clock)
	_feed.add_child(panel)
	while _feed.get_child_count() > FEED_MAX:
		var old := _feed.get_child(0)
		_feed.remove_child(old)
		old.queue_free()


func banner(text: String, sub := "", seconds := 3.0) -> void:
	_banner.text = text
	_sub_banner.text = sub
	_banner_until = _clock + seconds


# ---------------------------------------------------------------- per frame

func update(delta: float) -> void:
	_clock += delta
	if client == null or not client.in_game:
		return
	var st := client.state
	var def := WeaponDB.get_def(st.weapon_id())

	_health.text = str(maxi(st.health, 0))
	_health.add_theme_color_override("font_color", UiKit.DANGER if st.health <= 35 else UiKit.TEXT)
	_ammo.text = str(st.ammo())
	_ammo.add_theme_color_override("font_color", UiKit.DANGER if st.ammo() <= def.mag_size / 4 else UiKit.TEXT)
	_reserve.text = "/ %d" % st.reserve()
	_weapon.text = def.display_name.to_upper()
	if st.reload_left > 0.0:
		_status.text = "RELOADING"
	elif st.ammo() == 0 and st.reserve() == 0:
		_status.text = "OUT OF AMMO — PRESS %d" % (2 if st.slot == 0 else 1)
	else:
		_status.text = ""
	var vitals_visible := st.alive
	_health.get_parent().visible = vitals_visible
	_ammo.get_parent().get_parent().visible = vitals_visible

	_score_a.text = str(client.scores[0])
	_score_b.text = str(client.scores[1])
	_timer.text = "%d:%02d" % [client.time_left / 60, client.time_left % 60]

	# Kill feed entries fade out and then go.
	for child in _feed.get_children():
		var age: float = _clock - float(child.get_meta("born"))
		if age > FEED_LIFE:
			child.queue_free()
		else:
			child.modulate.a = clampf((FEED_LIFE - age) / 1.0, 0.0, 1.0)

	# Centre text: the round result wins over the death notice.
	if client.phase == Protocol.PHASE_INTERMISSION:
		pass # set by banner() when the round ended
	elif not st.alive:
		var wait := maxf(client.respawn_at - _clock_now(), 0.0)
		_banner.text = "Eliminated by %s" % client.killed_by if client.killed_by != "" else "Eliminated"
		_sub_banner.text = "Respawning in %d" % ceili(wait) if wait > 0.0 else "Respawning"
		_banner_until = _clock + 0.1
	_show_killer(not st.alive and client.phase != Protocol.PHASE_INTERMISSION)
	if _clock > _banner_until:
		_banner.text = ""
		_sub_banner.text = ""

	var show_board := Input.is_action_pressed("scoreboard") or client.phase == Protocol.PHASE_INTERMISSION
	if show_board != _board.visible:
		_board.visible = show_board
		_board_refresh = 0.0
	if show_board:
		_board_refresh -= delta
		if _board_refresh <= 0.0:
			_board_refresh = 0.5
			_fill_board()

	if Input.is_action_just_pressed("net_stats"):
		_show_net = not _show_net
		_net.visible = _show_net
	if _show_net:
		_net.text = client.debug_text()

	_overlay.tick(delta)
	_overlay.queue_redraw()


func _clock_now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _fill_board() -> void:
	for team in 2:
		var grid := _board_grids[team]
		for child in grid.get_children():
			grid.remove_child(child)
			child.queue_free()
		for title: String in ["Player", "K", "D", "Ping"]:
			grid.add_child(UiKit.label(title, 13, UiKit.MUTED))
		var list: Array[ClientPlayer] = []
		for p: ClientPlayer in client.players.values():
			if p.team == team:
				list.append(p)
		list.sort_custom(func(a: ClientPlayer, b: ClientPlayer) -> bool: return a.kills > b.kills)
		for p in list:
			var mine := p.pid == client.my_pid
			var color := UiKit.ACCENT if mine else UiKit.TEXT
			var name_label := UiKit.label(p.label(), 16, color)
			name_label.custom_minimum_size = Vector2(210, 0)
			grid.add_child(name_label)
			grid.add_child(UiKit.label(str(p.kills), 16, color))
			grid.add_child(UiKit.label(str(p.deaths), 16, color))
			grid.add_child(UiKit.label("bot" if p.is_bot else str(p.ping), 14, UiKit.MUTED))


## Everything that is drawn rather than laid out: crosshair, hit marker,
## damage direction and the hurt vignette.
class Overlay:
	extends Control

	var hud: Hud
	var hit_t := 0.0
	var hit_color := Color.WHITE
	var hit_size := 1.0
	var hurts: Array = [] # [world position, seconds left]
	var flash := 0.0
	var _gap := 10.0
	## While true, every kind of shape this control ever draws is drawn (behind
	## the join fade), so none of them compiles a shader mid-fight.
	var warm := false

	func tick(delta: float) -> void:
		hit_t = maxf(hit_t - delta, 0.0)
		flash = maxf(flash - delta * 1.4, 0.0)
		var i := 0
		while i < hurts.size():
			hurts[i][1] -= delta
			if hurts[i][1] <= 0.0:
				hurts.remove_at(i)
			else:
				i += 1

	func _draw() -> void:
		var client := hud.client
		if client == null or not client.in_game:
			return
		var st := client.state
		var c := size * 0.5
		if warm:
			var faint := Color(1, 1, 1, 0.02)
			draw_rect(Rect2(c, Vector2(4, 4)), faint)
			draw_arc(c, 118.0, 0.0, 0.6, 14, faint, 7.0, true)
			draw_line(c, c + Vector2(9, 9), faint, 2.5)
			draw_circle(c, 2.6, faint)

		# Hurt vignette: stronger the lower your health, with a pulse on each hit.
		var low := 1.0 - clampf(st.health / 60.0, 0.0, 1.0)
		var edge := clampf(low * 0.42 + flash, 0.0, 0.75) if st.alive else 0.0
		if edge > 0.01:
			var bands := 14
			var depth := minf(size.x, size.y) * 0.22
			for b in bands:
				var f := 1.0 - float(b) / bands
				var a := edge * f * f * 0.5
				var inset := depth * float(b) / bands
				var col := Color(0.75, 0.08, 0.05, a)
				var step := depth / bands + 1.0
				draw_rect(Rect2(0, inset, size.x, step), col)
				draw_rect(Rect2(0, size.y - inset - step, size.x, step), col)
				draw_rect(Rect2(inset, 0, step, size.y), col)
				draw_rect(Rect2(size.x - inset - step, 0, step, size.y), col)

		if not st.alive:
			return

		# Damage direction: an arc on the side the shot came from.
		var yaw := client.input.view_yaw()
		for h in hurts:
			var to: Vector3 = h[0] - st.pos
			var ang := atan2(-to.x, -to.z) - yaw # 0 = straight ahead
			var screen_ang := -ang - PI * 0.5
			var a := clampf(h[1] / 0.5, 0.0, 1.0) * 0.85
			draw_arc(c, 118.0, screen_ang - 0.3, screen_ang + 0.3, 14, Color(0.95, 0.2, 0.14, a), 7.0, true)

		# Crosshair: the gap is the real bullet spread at this moment.
		var def := WeaponDB.get_def(st.weapon_id())
		var spread := WeaponSim.spread_degrees(st, def)
		var fov := deg_to_rad(client.view.camera.fov) if client.view else deg_to_rad(80.0)
		var want := tan(deg_to_rad(spread)) / tan(fov * 0.5) * size.y * 0.5 + 4.0
		_gap = lerpf(_gap, want, 0.35)
		var cross_a := (1.0 - st.aim_t) * (1.0 - st.sprint_t * 0.75)
		if st.reload_left > 0.0 or st.mantle_left > 0.0:
			cross_a *= 0.3
		if cross_a > 0.02:
			var col := Color(1, 1, 1, 0.9 * cross_a)
			var shade := Color(0, 0, 0, 0.5 * cross_a)
			var len := 9.0
			for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				var a0 := c + dir * _gap
				var a1 := c + dir * (_gap + len)
				draw_line(a0 - dir, a1 + dir, shade, 4.0)
				draw_line(a0, a1, col, 2.0)
		# A centre dot stays on while aiming, so there is always a point of aim.
		draw_circle(c, 2.6, Color(0, 0, 0, 0.45))
		draw_circle(c, 1.6, Color(1, 1, 1, 0.95))

		if hit_t > 0.0:
			var a := clampf(hit_t / 0.18, 0.0, 1.0)
			var grow := (1.0 - hit_t / 0.28) * 5.0
			var col := Color(hit_color.r, hit_color.g, hit_color.b, a)
			for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var n := d.normalized()
				draw_line(c + n * (9.0 + grow) * hit_size, c + n * (19.0 + grow) * hit_size, Color(0, 0, 0, a * 0.5), 5.0)
				draw_line(c + n * (9.0 + grow) * hit_size, c + n * (19.0 + grow) * hit_size, col, 2.5)
