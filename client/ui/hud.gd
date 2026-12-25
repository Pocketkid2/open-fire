class_name Hud
extends CanvasLayer
## In-game interface: crosshair, hit feedback, health, ammo, scores, kill feed,
## scoreboard, death and round banners, network stats and the pause menu.

signal leave_requested
signal resume_requested
signal quit_requested
signal loadout_chosen(loadout: PackedInt32Array)
signal team_chosen(team: int)
signal map_voted(choice: int) ## a place in MapDB.ballot()
signal mode_voted(choice: int) ## a GameMode

const FEED_LIFE := 6.5
const FEED_MAX := 6
const AWARD_LIFE := 3.2 ## seconds a line of points stays under the crosshair
const HOLD_LIFE := 1.6 ## the one for holding a point comes back every few seconds
const AWARD_MAX := 10 ## enough for two kills at once with all their bonuses
const BONUS_NAMES := {
	Protocol.AWARD_LONGSHOT: "Longshot",
	Protocol.AWARD_SNIPE: "Snipe",
	Protocol.AWARD_HEADSHOT: "Headshot",
	Protocol.AWARD_MELEE: "Melee",
	Protocol.AWARD_COLLATERAL: "Collateral",
	Protocol.AWARD_TAKEN: "Captured",
	Protocol.AWARD_DEFEND: "Defending",
}
## Awards that say whom they were about.
const AWARD_NAMES := {
	Protocol.AWARD_KILL: "Eliminated",
	Protocol.AWARD_ASSIST: "Assist",
	Protocol.AWARD_SPOT: "Spot bonus",
}
## Text by the crosshair is small and never in a team's colour: what sets one
## part of a line off from another is bold and italic.
const CROSSHAIR_TEXT := 8
const CROSSHAIR_SMALL := 7
const EXPOSED := Color(1.0, 0.94, 0.52)

var client: GameClient
var paused := false

var _root: Control
var _overlay: Overlay
var _vitals: Control
var _exposed: Label
var _health_bar: HealthBar
var _scores: Control
var objective_bar: ObjectiveBar
var _ammo: Label
var _reserve: Label
var _weapon: Label
var _grenades: Label
var _hung: Label # the other one of a gun and what is under it
var _status: Label
var _score_a: Label
var _score_b: Label
var _timer: Label
var _feed: VBoxContainer
var _killer_panel: PanelContainer
var _killer_name: Label
var _killer_info: Label
var _killer_health: Label
var _banner: Label
var _sub_banner: Label
var _board: PanelContainer
var _board_title: Label
var _board_sub: Label
var _board_mode: Label
var _board_votes: Label
var _board_grids: Array[GridContainer] = []
var _pause: PanelContainer
var resume_button: Button
var options: OptionsTabs
var _menu_title: Label
var team_buttons: Array[Button] = []
var _team_note: Label
var _team_refused := ""
var _team_refresh := 0.0
var map_vote: MapVote
var players_page: PlayersPage
var _vote_button: Button
var _vote_standing: Label
var _menu_between := false
var _prompt: Label
var _awards: VBoxContainer
var _note: Label
var _note_until := 0.0
var _banner_until := 0.0
var _clock := 0.0
var _board_refresh := 0.0
var _room := -1.0 ## kept free along the top for the stats bar
var _cover: ColorRect
var _curtain: ColorRect


func _ready() -> void:
	layer = 5
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiKit.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Nothing in here is for clicking but the menu, which turns this back on. A
	# button pressed over any of it, like the scoreboard, would be remembered as
	# held there and keep every click from the menu until it is let go.
	_root.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	add_child(_root)

	_overlay = Overlay.new()
	_overlay.hud = self
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_overlay)

	_curtain = ColorRect.new()
	_curtain.color = Color(0.04, 0.05, 0.07)
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.visible = false
	_root.add_child(_curtain)

	_build_scores()
	_build_vitals()
	_build_feed()
	_build_banners()
	_build_board()
	_build_pause()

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


## Hide the world but not the scores and menus, while there is another map
## behind them and nobody on it yet.
func curtain(down: bool) -> void:
	if down:
		_curtain.visible = true
		_curtain.modulate.a = 1.0
	elif _curtain.visible:
		var tw := create_tween()
		tw.tween_interval(0.1)
		tw.tween_property(_curtain, "modulate:a", 0.0, 0.3)
		tw.tween_callback(func() -> void: _curtain.visible = false)


# ---------------------------------------------------------------- layout

func _build_scores() -> void:
	var rows := VBoxContainer.new()
	rows.set_anchors_preset(Control.PRESET_CENTER_TOP)
	rows.grow_horizontal = Control.GROW_DIRECTION_BOTH
	rows.position.y = 14
	rows.add_theme_constant_override("separation", 4)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(rows)
	_scores = rows
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(bar)
	_score_a = _score_chip(bar, 0)
	var mid := PanelContainer.new()
	mid.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, 5, 8))
	_timer = UiKit.label("10:00", 20)
	_timer.custom_minimum_size = Vector2(70, 0)
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_timer)
	bar.add_child(mid)
	_score_b = _score_chip(bar, 1)
	objective_bar = ObjectiveBar.new()
	objective_bar.client = client
	objective_bar.visible = false
	rows.add_child(objective_bar)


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
	_vitals = left
	# With room under it, so that it does not read as part of the health.
	_exposed = UiKit.label("You have been spotted", 20, EXPOSED)
	_exposed.custom_minimum_size.y = 42
	_exposed.visible = false
	left.add_child(_exposed)
	left.add_child(UiKit.label("HEALTH", 13, UiKit.MUTED))
	_health_bar = HealthBar.new()
	left.add_child(_health_bar)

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
	_grenades = UiKit.label("", 14, UiKit.MUTED)
	_grenades.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_grenades)
	_hung = UiKit.label("", 14, UiKit.MUTED)
	_hung.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_hung)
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
	_killer_health = UiKit.label("", 26)
	_killer_health.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_child(_killer_health)

	# Just under the crosshair: points just earned, the offer to take
	# ammunition, and what was taken.
	var low := VBoxContainer.new()
	low.set_anchors_preset(Control.PRESET_CENTER)
	low.grow_horizontal = Control.GROW_DIRECTION_BOTH
	low.position.y = 58
	low.alignment = BoxContainer.ALIGNMENT_BEGIN
	low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(low)
	_awards = VBoxContainer.new()
	_awards.add_theme_constant_override("separation", 0)
	_awards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	low.add_child(_awards)
	_prompt = UiKit.styled("", CROSSHAIR_TEXT + 1, UiKit.TEXT, true)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	low.add_child(_prompt)
	_note = UiKit.styled("", CROSSHAIR_TEXT + 1, UiKit.TEXT, false, true)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	low.add_child(_note)


func _build_board() -> void:
	_board = PanelContainer.new()
	_board.set_anchors_preset(Control.PRESET_CENTER)
	_board.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_board.grow_vertical = Control.GROW_DIRECTION_BOTH
	_board.visible = false
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_board)
	# Between rounds the result stands on the board, which would cover the banner.
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	_board.add_child(rows)
	_board_title = UiKit.label("", 30)
	_board_sub = UiKit.label("", 16, UiKit.MUTED)
	for l: Label in [_board_title, _board_sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(l)
	_board_mode = UiKit.label("", 15, UiKit.MUTED)
	_board_mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_board_mode)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 36)
	rows.add_child(cols)
	for team in 2:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 8)
		col.add_child(UiKit.label(NetConfig.TEAM_NAMES[team].to_upper(), 20, NetConfig.TEAM_COLORS[team].lightened(0.2)))
		var grid := GridContainer.new()
		grid.columns = 6
		grid.add_theme_constant_override("h_separation", 22)
		grid.add_theme_constant_override("v_separation", 5)
		col.add_child(grid)
		cols.add_child(col)
		_board_grids.append(grid)
	_board_votes = UiKit.label("", 15, UiKit.ACCENT)
	_board_votes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_board_votes)


func _build_pause() -> void:
	_pause = PanelContainer.new()
	_pause.set_anchors_preset(Control.PRESET_CENTER)
	_pause.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pause.visible = false
	_pause.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_ENABLED
	_root.add_child(_pause)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 30)
	_pause.add_child(halves)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	halves.add_child(col)
	_menu_title = UiKit.label("PAUSED", 26)
	col.add_child(_menu_title)
	# The game has to take the mouse and the keys back, not just hide this.
	resume_button = UiKit.button("Resume", func() -> void: resume_requested.emit(), 360.0)
	col.add_child(resume_button)

	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 8)
	col.add_child(sides)
	for team in 2:
		var b := UiKit.button(NetConfig.TEAM_NAMES[team], func() -> void: _choose_team(team), 0.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		var paint := NetConfig.TEAM_COLORS[team]
		b.add_theme_stylebox_override("pressed", UiKit.box(paint.darkened(0.3), 5, 12))
		b.add_theme_color_override("font_color", paint.lightened(0.35))
		sides.add_child(b)
		team_buttons.append(b)
	_team_note = UiKit.label("", 13, UiKit.MUTED)
	_team_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_team_note.custom_minimum_size = Vector2(360, 0)
	col.add_child(_team_note)
	_build_vote(col)

	options = OptionsTabs.new()
	options.custom_minimum_size = Vector2(MainMenu.OPTIONS_WIDTH - 40.0, 646.0)
	options.loadout_changed.connect(func(lo: PackedInt32Array) -> void: loadout_chosen.emit(lo))
	players_page = PlayersPage.new()
	players_page.client = client
	options.extra = {MapVote.TITLE: map_vote, PlayersPage.TITLE: players_page}
	halves.add_child(options)

	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(space)
	col.add_child(UiKit.label(BuildInfo.text(), 13, UiKit.MUTED))
	var ways_out := HBoxContainer.new()
	ways_out.add_theme_constant_override("separation", 8)
	col.add_child(ways_out)
	ways_out.add_child(UiKit.button("Leave match", func() -> void: leave_requested.emit(), 0.0))
	ways_out.add_child(UiKit.button("Quit to desktop", func() -> void: quit_requested.emit(), 0.0))
	for b: Button in ways_out.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## The way to the page where the next map and mode are voted on, and how that
## stands.
func _build_vote(col: VBoxContainer) -> void:
	map_vote = MapVote.new()
	map_vote.chosen.connect(_vote)
	map_vote.mode_chosen.connect(_vote_mode)
	col.add_child(UiKit.label(MapVote.TITLE.to_upper(), 14, UiKit.MUTED))
	_vote_button = UiKit.button("", func() -> void: options.open(MapVote.TITLE), 0.0)
	col.add_child(_vote_button)
	_vote_standing = UiKit.note("")
	_vote_standing.custom_minimum_size.x = 360
	col.add_child(_vote_standing)


func _vote(choice: int) -> void:
	map_voted.emit(choice)
	refresh_votes()


func _vote_mode(choice: int) -> void:
	mode_voted.emit(choice)
	refresh_votes()


## "Drydock 2  ·  Vespers 1": whatever has votes, and the most wanted first.
static func _standing(votes: PackedInt32Array, titles: Array) -> String:
	var wanted := range(mini(votes.size(), titles.size())).filter(func(i: int) -> bool: return votes[i] > 0)
	wanted.sort_custom(func(a: int, b: int) -> bool: return votes[a] > votes[b] or votes[a] == votes[b] and a < b)
	return "  ·  ".join(wanted.map(func(i: int) -> String: return "%s %d" % [titles[i], votes[i]]))


## How the vote stands, in the menu and under the scores.
func refresh_votes() -> void:
	if client == null:
		return
	var ballot := MapDB.ballot()
	var names := ballot.map(MapDB.short_title)
	var both: Array = [_standing(client.mode_votes, GameMode.TITLES), _standing(client.votes, names)].filter(func(t: String) -> bool: return t != "")
	var votes := "   |   ".join(both)
	_board_votes.text = "Votes for the next round:  %s" % votes if votes != "" else "Vote for the next mode and map in the menu (Esc)"
	var mine: Array[String] = []
	if client.my_mode_vote >= 0:
		mine.append(GameMode.title(client.my_mode_vote))
	if client.my_vote >= 0:
		mine.append(names[client.my_vote])
	_vote_button.text = "Your vote: %s" % ", ".join(mine) if not mine.is_empty() else "Vote for mode and map"
	_vote_standing.text = "Votes:  %s" % votes if votes != "" else "No votes yet. Without any, both are picked at random."
	map_vote.refresh(client.votes, client.my_vote, client.map_name,
			"Press one to vote for it, and again to take that back. Ties, and what nobody votes on, are settled at random.")
	map_vote.refresh_modes(client.mode_votes, client.my_mode_vote, client.mode)


func _choose_team(team: int) -> void:
	_team_refused = ""
	if team != client.my_team:
		team_chosen.emit(team)
	refresh_team()


## What the server said to a request to change sides: "" when it was done.
func team_answer(refused: String) -> void:
	_team_refused = refused
	if refused != "":
		note(refused)
	refresh_team()


## The two team buttons in the pause menu: which side you are on, and whether
## the other one has room.
func refresh_team() -> void:
	_team_refresh = 0.5
	if client == null or not client.in_game:
		return
	var other := 1 - client.my_team
	var open := client.other_side_open()
	for team in 2:
		team_buttons[team].set_pressed_no_signal(team == client.my_team)
		team_buttons[team].disabled = team == other and not open
	if _team_refused != "":
		_team_note.text = _team_refused
	elif client.switched:
		_team_note.text = "You play for %s from your next spawn." % NetConfig.TEAM_NAMES[client.my_team]
	elif open:
		_team_note.text = "You are on %s. Press %s to change sides; a bot takes your place." % [NetConfig.TEAM_NAMES[client.my_team], NetConfig.TEAM_NAMES[other]]
	else:
		_team_note.text = "You are on %s. %s has no bot to trade places with." % [NetConfig.TEAM_NAMES[client.my_team], NetConfig.TEAM_NAMES[other]]


## The menu we joined to, or opened while out of the field, puts us in. Opened
## from inside the match it goes back there.
func _refresh_way_out() -> void:
	resume_button.text = resume_text()
	_menu_title.text = "PAUSED" if client.state.alive else "MENU"


## What the big button in the menu does right now.
func resume_text() -> String:
	if client == null or client.state.alive:
		return "Resume"
	var wait := client.respawn_at - _clock_now()
	# A hair less, or five seconds can come out as 5.0000001 and read 6.
	return "Spawn in %d" % ceili(wait - 0.001) if wait > 0.0 else "Spawn"


func set_paused(p: bool) -> void:
	paused = p
	_refresh_way_out()
	_pause.visible = p
	# Between rounds the menu opens on the vote, and in the next one no longer.
	var between := client != null and client.phase == Protocol.PHASE_INTERMISSION
	if p and between != _menu_between:
		_menu_between = between
		options.open(MapVote.TITLE if between else "Loadout")
	_team_refused = ""
	refresh_team()
	refresh_votes()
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
	var fitted := WeaponDB.mods_text(killer.mods_for(client.killed_with))
	var used := WeaponDB.get_def(client.killed_with)
	_killer_info.text = used.display_name + (" · headshot" if client.killed_headshot and not used.is_melee() else "") \
			+ (" · " + distance_text(client.killed_from) if client.killed_from > 0.0 else "") \
			+ ("\n" + fitted if fitted != "" else "")
	var health := killer.health if killer.alive else 0
	_killer_health.text = "" if health < 0 else ("%d HP" % health if health > 0 else "down")
	_killer_health.add_theme_color_override("font_color", UiKit.DANGER if health <= 35 else UiKit.TEXT)


## A short line under the crosshair, for a moment.
func note(text: String, seconds := 2.2) -> void:
	_note.text = text
	_note_until = _clock + seconds


## How far a bullet flew, as text. "" when it was not a bullet.
static func distance_text(metres: float) -> String:
	return "%d m" % maxi(Protocol.whole_metres(metres), 1) if metres > 0.0 else ""


## A line under the crosshair for points the server just gave us: who we
## eliminated, helped eliminate or had spotted, from how far and what it was worth, a line
## for each bonus it earned, and in small print what it added to the team's
## score or what holding a point goes on paying. Not with what: that is in our hands.
func award(reason: int, points: int, about: ClientPlayer, metres := 0.0) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if reason == Protocol.AWARD_TEAM:
		var team_name: String = NetConfig.TEAM_NAMES[client.my_team] if client else "Team"
		row.add_child(UiKit.styled("%s score +%d" % [team_name, points], CROSSHAIR_SMALL, UiKit.MUTED, false, true))
	elif reason == Protocol.AWARD_HOLD:
		row.add_child(UiKit.styled("Holding +%d" % points, CROSSHAIR_SMALL, UiKit.MUTED, false, true))
	elif BONUS_NAMES.has(reason):
		row.add_child(UiKit.label(BONUS_NAMES[reason], CROSSHAIR_TEXT))
		row.add_child(UiKit.styled("+%d" % points, CROSSHAIR_TEXT, UiKit.TEXT, false, true))
	else:
		# What happened plain, who and how far in bold, the points in italic.
		row.add_child(UiKit.label(AWARD_NAMES[reason], CROSSHAIR_TEXT))
		if about != null:
			row.add_child(UiKit.styled(about.label(), CROSSHAIR_TEXT, UiKit.TEXT, true))
		if metres > 0.0:
			row.add_child(UiKit.styled(distance_text(metres), CROSSHAIR_TEXT, UiKit.TEXT, true))
		row.add_child(UiKit.styled("+%d" % points, CROSSHAIR_TEXT, UiKit.TEXT, false, true))
	row.set_meta("born", _clock)
	row.set_meta("life", HOLD_LIFE if reason == Protocol.AWARD_HOLD else AWARD_LIFE)
	_awards.add_child(row)
	while _awards.get_child_count() > AWARD_MAX:
		var old := _awards.get_child(0)
		_awards.remove_child(old)
		old.queue_free()


func feed(killer: ClientPlayer, victim: ClientPlayer, weapon_id: int, headshot: bool, metres := 0.0) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	var involved := client != null and ((killer != null and killer.pid == client.my_pid) or victim.pid == client.my_pid)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL if involved else UiKit.PANEL_SOFT, 4, 6,
			UiKit.ACCENT if involved else Color(0, 0, 0, 0), 1 if involved else 0))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	if killer != null and killer.pid == victim.pid:
		row.add_child(UiKit.label("own " + WeaponDB.get_def(weapon_id).display_name.to_lower(), 13, UiKit.MUTED))
	elif killer != null:
		row.add_child(UiKit.label(killer.label(), 15, NetConfig.TEAM_COLORS[killer.team].lightened(0.25)))
		var def := WeaponDB.get_def(weapon_id)
		var how := def.display_name
		if headshot and not def.is_melee():
			how += " · headshot"
		if metres > 0.0:
			how += " · " + distance_text(metres)
		row.add_child(UiKit.label(how, 13, UiKit.MUTED))
	else:
		row.add_child(UiKit.label("fell", 13, UiKit.MUTED))
	row.add_child(UiKit.label(victim.label(), 15, NetConfig.TEAM_COLORS[victim.team].lightened(0.25)))
	panel.add_child(row)
	_into_feed(panel)


## A point or the hill has changed hands.
func objective_news(o: Objective, had: int) -> void:
	var by := o.owner if o.owner != Objective.NOBODY else had
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(UiKit.label(NetConfig.TEAM_NAMES[by], 15, NetConfig.TEAM_COLORS[by].lightened(0.25)))
	row.add_child(UiKit.label("took" if o.owner == by else "lost", 13, UiKit.MUTED))
	row.add_child(UiKit.styled(ObjectiveBar.title(o) if not o.hill else "the hill", 15, UiKit.TEXT, true))
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, 4, 6, NetConfig.TEAM_COLORS[by], 1))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	panel.add_child(row)
	_into_feed(panel)


func _into_feed(panel: Control) -> void:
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
	var def := st.def()

	_health_bar.show_health(st.health, UiKit.DANGER if st.health <= 35 else UiKit.TEXT, delta)
	var melee := def.is_melee()
	var frag := def.is_grenade()
	_ammo.text = "—" if melee else str(st.ammo())
	_ammo.add_theme_color_override("font_color", UiKit.DANGER if st.ammo() <= def.mag_size / 4 and not melee else UiKit.TEXT)
	_reserve.text = "" if melee or frag else "/ %d" % st.reserve()
	_weapon.text = def.display_name.to_upper() + (" · " + def.ammo.display_name.to_upper() if def.ammo != null else "")
	_grenades.text = "%s  %d" % [WeaponDB.get_def(st.nade).display_name.to_upper(), st.grenades]
	_grenades.modulate.a = 1.0 if st.grenades > 0 else 0.45
	var gun := st.held_def()
	var hung_left := st.ammo_u + st.reserve_u
	_hung.visible = gun.under != null
	if gun.under != null:
		_hung.text = "X   %s  %d" % ([gun.display_name.to_upper(), st.ammo_a] if st.under else [gun.under.display_name.to_upper(), hung_left])
		_hung.modulate.a = 1.0 if st.under or hung_left > 0 else 0.45
	if st.reload_left > 0.0:
		_status.text = "RELOADING"
	# With what hangs under it empty, the gun itself is on its way back.
	elif st.ammo() == 0 and st.reserve() == 0 and not frag and not st.under:
		# Point at whatever still has something in it.
		var other := 2 if st.slot == 0 else 1
		if (st.ammo_b + st.reserve_b if other == 2 else st.ammo_a + st.reserve_a) == 0:
			other = 3
		_status.text = "OUT OF AMMO — PRESS %s" % (str(other) if gun.under == null or hung_left == 0 else "X")
	else:
		_status.text = ""
	# Up for as long as the other side sees us marked.
	_exposed.modulate.a = move_toward(_exposed.modulate.a if _exposed.visible else 0.0, 1.0 if client.exposed else 0.0, delta * 5.0)
	_exposed.visible = _exposed.modulate.a > 0.0
	var vitals_visible := st.alive
	_vitals.visible = vitals_visible
	_ammo.get_parent().get_parent().visible = vitals_visible

	_score_a.text = str(client.scores[0])
	_score_b.text = str(client.scores[1])
	_timer.text = "%d:%02d" % [client.time_left / 60, client.time_left % 60]
	objective_bar.update()

	# Kill feed entries fade out and then go.
	for child in _feed.get_children():
		var age: float = _clock - float(child.get_meta("born"))
		if age > FEED_LIFE:
			child.queue_free()
		else:
			child.modulate.a = clampf((FEED_LIFE - age) / 1.0, 0.0, 1.0)

	for child in _awards.get_children():
		var left: float = float(child.get_meta("life")) - (_clock - float(child.get_meta("born")))
		if left < 0.0:
			child.queue_free()
		else:
			child.modulate.a = clampf(left / 0.6, 0.0, 1.0)

	# Centre text: the round result wins over the death notice.
	if client.phase == Protocol.PHASE_INTERMISSION:
		pass # set by banner() when the round ended
	elif not st.alive and not paused:
		var wait := maxf(client.respawn_at - _clock_now(), 0.0)
		_banner.text = "Eliminated by %s" % client.killed_by if client.killed_by != "" else "Eliminated"
		if client.switched:
			_banner.text = "You play for %s now" % NetConfig.TEAM_NAMES[client.my_team]
		elif client.sent_back or not client.entered:
			_banner.text = client.map.display_name
		var watched := client.watched()
		if watched != null:
			_banner.text = "Watching %s" % watched.name
			_sub_banner.text = "Space to play  ·  Esc for the menu"
		elif client.waiting_to_spawn():
			_sub_banner.text = "Space to spawn%s  ·  Esc for the menu" % (" in %d" % ceili(wait) if wait > 0.0 else "")
		else:
			_sub_banner.text = "Respawning in %d" % ceili(wait) if wait > 0.0 else ("Respawning" if client.entered else "Spawning")
		_banner_until = _clock + 0.1
	_show_killer(not st.alive and client.phase != Protocol.PHASE_INTERMISSION)
	if _clock > _banner_until:
		_banner.text = ""
		_sub_banner.text = ""

	var can_loot := st.alive and client.loot_drop != null and not paused
	_prompt.text = "[E]  Swap for %s" % client.loot_text() if can_loot else ""
	_prompt.visible = can_loot
	_note.visible = _clock < _note_until
	_note.modulate.a = clampf((_note_until - _clock) / 0.5, 0.0, 1.0)

	var between := client.phase == Protocol.PHASE_INTERMISSION
	_banner.get_parent().visible = not between
	_board_title.text = _banner.text
	_board_sub.text = _sub_banner.text
	_board_title.visible = between and _banner.text != ""
	_board_sub.visible = _board_title.visible
	_board_votes.visible = not _curtain.visible
	_board_mode.text = "%s on %s  ·  first to %d" % [GameMode.title(client.mode), client.map.display_name, client.limit]
	var show_board := Input.is_action_pressed("scoreboard") or between
	if show_board != _board.visible:
		_board.visible = show_board
		_board_refresh = 0.0
	if show_board:
		_board_refresh -= delta
		if _board_refresh <= 0.0:
			_board_refresh = 0.5
			_fill_board()

	if paused:
		_refresh_way_out()
		_team_refresh -= delta
		if _team_refresh <= 0.0:
			refresh_team()
			refresh_votes()

	var room := StatsBar.HEIGHT if Settings.stats_bar else 0.0
	if room != _room:
		_make_room(room)

	_overlay.tick(delta)
	_overlay.queue_redraw()


## Move what is at the top of the screen down for the stats bar, or back up.
func _make_room(room: float) -> void:
	_room = room
	for entry: Array in [[_scores, 14.0 + room * 0.6], [_feed, 16.0 + room * 0.6], [_board, room * 0.4]]:
		var c: Control = entry[0]
		c.offset_top = entry[1]
		c.offset_bottom = entry[1]


func _clock_now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _fill_board() -> void:
	# Two full teams of sixteen need closer lines to fit.
	var tight := client.players.size() > 20
	for team in 2:
		var grid := _board_grids[team]
		grid.add_theme_constant_override("v_separation", 1 if tight else 5)
		for child in grid.get_children():
			grid.remove_child(child)
			child.queue_free()
		for title: String in ["Player", "Score", "K", "D", "K/D", "Ping"]:
			grid.add_child(UiKit.label(title, 13, UiKit.MUTED))
		var list: Array[ClientPlayer] = []
		for p: ClientPlayer in client.players.values():
			if p.team == team:
				list.append(p)
		list.sort_custom(func(a: ClientPlayer, b: ClientPlayer) -> bool:
			return a.score > b.score if a.score != b.score else a.kills > b.kills)
		for p in list:
			var mine := p.pid == client.my_pid
			var color := UiKit.ACCENT if mine else UiKit.TEXT
			var name_label := UiKit.label(p.label(), 16, color)
			name_label.custom_minimum_size = Vector2(200, 0)
			grid.add_child(name_label)
			grid.add_child(UiKit.label(str(p.score), 16, color))
			grid.add_child(UiKit.label(str(p.kills), 16, color))
			grid.add_child(UiKit.label(str(p.deaths), 16, color))
			# Kills per death; with no deaths yet, simply the kills.
			grid.add_child(UiKit.label("%.2f" % (float(p.kills) / maxi(p.deaths, 1)), 16, color))
			grid.add_child(UiKit.label("bot" if p.is_bot else str(p.ping), 14, UiKit.MUTED))


## Everything that is drawn rather than laid out: crosshair, hit marker,
## damage direction and the hurt vignette.
class Overlay:
	extends Control

	const LOB_MARKS: Array[int] = [25, 50, 75] ## metres

	var hud: Hud
	var hit_t := 0.0
	var hit_color := Color.WHITE
	var hit_size := 1.0
	var hurts: Array = [] # [world position, seconds left]
	var flash := 0.0
	var _gap := 10.0
	var _ledge := 0.0
	## While true, every kind of shape this control ever draws is drawn (behind
	## the join fade), so none of them compiles a shader mid-fight.
	var warm := false

	func tick(delta: float) -> void:
		hit_t = maxf(hit_t - delta, 0.0)
		flash = maxf(flash - delta * 1.4, 0.0)
		_ledge = move_toward(_ledge, 1.0 if hud.client.ledge_ahead else 0.0, delta * 8.0)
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
			draw_polyline(PackedVector2Array([c, c + Vector2(6, 4), c + Vector2(12, 0)]), faint, 1.7, true)

		# In smoke there is only smoke, and after a flash nothing at all for a while.
		var all := Rect2(Vector2.ZERO, size)
		var smoke := client.in_smoke()
		if smoke > 0.01:
			draw_rect(all, Color(ZoneLook.daylight(client.map) * 0.82, smoke * 0.97))
		var blind := client.blinded()
		if blind > 0.0:
			draw_rect(all, Color(Color.BLACK if Settings.dark_flash else Color.WHITE, blind))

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

		if client.watched() != null:
			draw_circle(c, 2.5, Color(0, 0, 0, 0.6), true, -1.0, true)
			draw_circle(c, 1.5, Color.WHITE, true, -1.0, true)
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

		# A live grenade close by: a marker where it is, or at the edge of the
		# screen towards it, redder the nearer it gets.
		if client.view:
			var cam := client.view.camera
			for entry: Array in client.grenades.values():
				var g: Grenade = entry[0]
				var d := g.pos.distance_to(cam.global_position)
				if d > 12.0 or WeaponDB.get_def(g.weapon).effect == WeaponDef.EFFECT_SMOKE:
					continue
				var at: Vector2
				var local := cam.global_transform.affine_inverse() * g.pos
				if local.z < -0.1:
					at = cam.unproject_position(g.pos)
				else:
					# Behind: push it out to the side it is on.
					at = c + Vector2(local.x, -local.y).normalized() * size.length()
				# Kept clear of the health and ammunition corners.
				var margin := 46.0
				at = Vector2(clampf(at.x, margin, size.x - margin), clampf(at.y, margin + 40.0, size.y - 150.0))
				var danger := clampf(1.0 - d / 12.0, 0.0, 1.0)
				var tint := Color(1.0, lerpf(0.85, 0.2, danger), lerpf(0.4, 0.15, danger), 0.55 + 0.4 * danger)
				draw_arc(at, 15.0, 0.0, TAU, 20, Color(0, 0, 0, 0.5), 5.0, true)
				draw_arc(at, 15.0, 0.0, TAU, 20, tint, 2.5, true)
				draw_line(at + Vector2(0, -7), at + Vector2(0, 2), tint, 3.0)
				draw_circle(at + Vector2(0, 7), 1.8, tint)

		# Through a scope: black outside the lens, fine cross-hairs inside it.
		var scope: float = client.view.viewmodel.scope_t if client.view else 0.0
		if scope > 0.01:
			draw_scope(self, scope, st.def().sight, client.view.camera.fov)

		# Crosshair: the gap is the real bullet spread at this moment.
		var def := st.def()
		var spread := WeaponSim.spread_degrees(st, def)
		var fov := deg_to_rad(client.view.camera.fov) if client.view else deg_to_rad(80.0)
		var want := tan(deg_to_rad(spread)) / tan(fov * 0.5) * size.y * 0.5 + 4.0
		_gap = lerpf(_gap, want, 0.35)
		var cross_a := (1.0 - st.aim_t) * (1.0 - st.sprint_t * 0.75)
		if def.is_melee() or def.is_grenade():
			cross_a = 0.0 # the dot is enough for a knife
		if st.reload_left > 0.0 or st.mantle_left > 0.0:
			cross_a *= 0.3
		if cross_a > 0.02:
			var col := Color(1, 1, 1, 0.9 * cross_a)
			var shade := Color(0, 0, 0, 0.5 * cross_a)
			var len := 9.0
			for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				# A flattened pattern (a duckbill choke) flattens the crosshair with it.
				var gap := (_gap - 4.0) * (def.spread_wide if dir.y == 0.0 else def.spread_tall) + 4.0
				var a0 := c + dir * gap
				var a1 := c + dir * (gap + len)
				draw_line(a0 - dir, a1 + dir, shade, 4.0)
				draw_line(a0, a1, col, 2.0)
		# The centre dot fades out as the sights come up: from there they are the
		# point of aim.
		var dot := 1.0 - st.aim_t
		if dot > 0.02:
			draw_circle(c, 2.6, Color(0, 0, 0, 0.45 * dot))
			draw_circle(c, 1.6, Color(1, 1, 1, 0.95 * dot))

		if def.launches() and st.reload_left <= 0.0:
			_draw_lob(c, def, fov, 1.0 - st.sprint_t)

		# A small arrow over the crosshair: jump here goes over or up.
		if _ledge > 0.01 and scope < 0.5:
			var clear := (_gap - 4.0) * def.spread_tall + 4.0 + 9.0 if cross_a > 0.02 else 10.0
			var at := c + Vector2(0.0, -clear - 12.0 - 3.0 * _ledge)
			var fade := _ledge * (1.0 - 0.6 * st.aim_t)
			var chevron := PackedVector2Array([at + Vector2(-6.0, 4.0), at, at + Vector2(6.0, 4.0)])
			draw_polyline(chevron, Color(0, 0, 0, 0.4 * fade), 3.6, true)
			draw_polyline(chevron, Color(1, 1, 1, 0.75 * fade), 1.7, true)

		if hit_t > 0.0:
			var a := clampf(hit_t / 0.18, 0.0, 1.0)
			var grow := (1.0 - hit_t / 0.28) * 5.0
			var col := Color(hit_color.r, hit_color.g, hit_color.b, a)
			for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var n := d.normalized()
				draw_line(c + n * (9.0 + grow) * hit_size, c + n * (19.0 + grow) * hit_size, Color(0, 0, 0, a * 0.5), 5.0)
				draw_line(c + n * (9.0 + grow) * hit_size, c + n * (19.0 + grow) * hit_size, col, 2.5)


	## Where to hold with a launcher: what is at one of these marks, and level
	## with whoever fires, is as many metres away as it says.
	func _draw_lob(c: Vector2, def: WeaponDef, fov: float, strength: float) -> void:
		if strength < 0.05:
			return
		var font := get_theme_default_font()
		var col := Color(1, 1, 1, 0.8 * strength)
		var shade := Color(0, 0, 0, 0.5 * strength)
		var scale := size.y * 0.5 / tan(fov * 0.5)
		for i in LOB_MARKS.size():
			var y := c.y + Grenade.lob(def, LOB_MARKS[i]) * scale
			var half := 11.0 - 2.5 * i
			draw_line(Vector2(c.x - half - 1.0, y), Vector2(c.x + half + 1.0, y), shade, 4.0)
			draw_line(Vector2(c.x - half, y), Vector2(c.x + half, y), col, 2.0)
			draw_string_outline(font, Vector2(c.x + 17.0, y + 4.0), str(LOB_MARKS[i]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, 3, shade)
			draw_string(font, Vector2(c.x + 17.0, y + 4.0), str(LOB_MARKS[i]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, col)


	## The view through a scope over the whole of `on`: everything outside a round
	## lens is black. The loadout screen shows it as well.
	static func draw_scope(on: Control, strength: float, sight: AttachmentDef, fov: float, thin := 1.0) -> void:
		var size := on.size
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.46
		var far := size.length()
		var black := Color(0, 0, 0, strength)
		const SEGS := 48
		for i in SEGS:
			var d0 := Vector2.from_angle(TAU * i / SEGS)
			var d1 := Vector2.from_angle(TAU * (i + 1) / SEGS)
			on.draw_colored_polygon(PackedVector2Array([c + d0 * r, c + d1 * r, c + d1 * far, c + d0 * far]), black)
		on.draw_arc(c, r, 0.0, TAU, 64, Color(0, 0, 0, strength), 5.0 * thin, true)
		var line := Color(0, 0, 0, 0.85 * strength)
		var gap := 7.0 * thin
		for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			on.draw_line(c + dir * gap, c + dir * r * 0.32, line, 1.5 * thin)
			on.draw_line(c + dir * r * 0.32, c + dir * r, line, 4.0 * thin)
		# Where a bullet will have dropped to, at the view's zoom of this moment.
		var per_tangent := size.y * 0.5 / tan(deg_to_rad(fov) * 0.5)
		for mark in sight.drop_marks() if sight != null else PackedVector2Array():
			var at := c + Vector2(0.0, mark.x * per_tangent)
			var half := Vector2(mark.y * r * 0.5, 0.0)
			on.draw_line(at - half, at + half, line, 1.5 * thin, true)
		on.draw_circle(c, 0.9 * thin, Color(1.0, 0.1, 0.06, strength), true, -1.0, true)


## Health as a bar with the number in it. The number is dark where the bar is
## full and in the bar's own colour where it is not, so it can be read at any
## health. What a hit took stays behind for a moment, so it can be seen how much
## it was.
class HealthBar extends Control:
	const LINGER := 0.35 ## seconds before what was lost starts to go
	const DRAIN := 0.9 ## of the whole bar, a second
	const SIZE := Vector2(280, 40)
	const INSET := 12.0 ## from the left end of the bar to the number

	var share := 1.0
	var trail := 1.0
	var _color := UiKit.TEXT
	var _hold := 0.0
	var _number: Label
	var _full := Control.new() ## as wide as the full part, and cuts off what is not on it
	var _number_on_full: Label

	func _init() -> void:
		custom_minimum_size = SIZE
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_number = _digits(UiKit.TEXT)
		add_child(_number)
		_full.clip_contents = true
		_full.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_full)
		_number_on_full = _digits(UiKit.INK)
		_full.add_child(_number_on_full)

	func _digits(color: Color) -> Label:
		var l := UiKit.label("", 30, color)
		l.add_theme_font_override("font", UiKit.font(true, false))
		l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		l.position = Vector2(INSET, 0.0)
		l.size = Vector2(SIZE.x - INSET, SIZE.y)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		return l

	func show_health(health: int, color: Color, delta: float) -> void:
		var before := [share, trail, _color]
		var to := clampf(float(health) / PlayerState.MAX_HEALTH, 0.0, 1.0)
		_number.text = str(maxi(health, 0))
		_number_on_full.text = _number.text
		_number.add_theme_color_override("font_color", color)
		_full.size = Vector2(_width(to), SIZE.y)
		if to < share:
			_hold = LINGER
		share = to
		_color = color
		_hold -= delta
		if _hold <= 0.0:
			trail -= DRAIN * delta
		trail = maxf(trail, share)
		if before != [share, trail, _color]:
			queue_redraw()

	func _draw() -> void:
		_strip(1.0, UiKit.PANEL)
		if trail > share:
			_strip(trail, Color(UiKit.ACCENT, 0.75))
		_strip(share, _color)

	func _strip(part: float, color: Color) -> void:
		if part > 0.0:
			draw_style_box(UiKit.box(color, 5, 0), Rect2(0.0, 0.0, _width(part), SIZE.y))

	func _width(part: float) -> float:
		return maxf(SIZE.x * part, 4.0) if part > 0.0 else 0.0
