class_name PlayersPage
extends VBoxContainer
## The page of a match's menu that lists who is here. An admin sees how they shoot,
## can watch, kick and ban them, and let the banned back in. Anybody else can become
## one by typing the server's admin word.

const TITLE := "Players"
const REFRESH := 0.5
## A button that throws somebody out asks once more, for this many seconds.
const SURE := 3.0

var client: GameClient

var _refresh := 0.0
var _shown := "" ## what the rows were made for
var _list: GridContainer
var _bots: Label
var _pings: Dictionary = {} # pid -> Label
var _scores: Dictionary = {}
var _shots: Dictionary = {}
var _odd: Label
var _note: Label
var _ask: Control
var _word: LineEdit
var _banned: VBoxContainer


func _init() -> void:
	add_theme_constant_override("separation", 12)
	_list = GridContainer.new()
	_list.columns = 7
	_list.add_theme_constant_override("h_separation", 14)
	_list.add_theme_constant_override("v_separation", 6)
	add_child(_list)
	_bots = UiKit.note("")
	add_child(_bots)
	_odd = UiKit.label("", 15, UiKit.DANGER.lightened(0.35))
	_odd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_odd)
	_note = UiKit.label("", 15, UiKit.ACCENT)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_note)

	_word = LineEdit.new()
	_word.placeholder_text = "Admin word"
	_word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_word.text_submitted.connect(func(_text: String) -> void: _on_word())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(_word)
	row.add_child(UiKit.button("OK", _on_word, 0.0))
	_ask = UiKit.option("Is this your server?", "Its admin word lets you watch, kick and ban. It is in a file on the server's computer, which says where when it starts.", row, 330.0)
	add_child(_ask)

	_banned = VBoxContainer.new()
	_banned.add_theme_constant_override("separation", 6)
	add_child(_banned)


func _ready() -> void:
	_note.hide()
	_banned.hide()


func _process(delta: float) -> void:
	if client == null or not is_visible_in_tree():
		return
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = REFRESH
		refresh()


## The people here, one side after the other, and how many bots.
func refresh() -> void:
	var people: Array[ClientPlayer] = []
	var bots := 0
	for p: ClientPlayer in client.players.values():
		if p.is_bot:
			bots += 1
		elif p.known:
			people.append(p)
	people.sort_custom(func(a: ClientPlayer, b: ClientPlayer) -> bool:
		return a.team < b.team or a.team == b.team and a.name.naturalnocasecmp_to(b.name) < 0)
	var here := str(client.admin) + "|".join(people.map(func(p: ClientPlayer) -> String: return "%d %d %s" % [p.pid, p.team, p.name]))
	if here != _shown:
		_shown = here
		_make_rows(people)
	var odd := PackedStringArray()
	for p in people:
		_scores[p.pid].text = "%d / %d" % [p.kills, p.deaths]
		_pings[p.pid].text = "%d ms" % p.ping
		if client.admin and not p.shooting.is_empty() and p.shooting[0] > 0:
			_shots[p.pid].text = "%d%% / %d%%" % [p.shooting[1], p.shooting[2]]
			if p.shooting[3] != 0:
				odd.append("%s %s." % [p.name, AimRecord.words(p.shooting[3])])
	_odd.text = "\n".join(odd) + "\nThat can be skill or luck. Watch them before you decide."
	_odd.visible = not odd.is_empty()
	_bots.text = "" if bots == 0 else "And %d bot%s." % [bots, "" if bots == 1 else "s"]
	_bots.visible = bots > 0


func _make_rows(people: Array[ClientPlayer]) -> void:
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	_pings.clear()
	_scores.clear()
	_shots.clear()
	for head: String in ["Name", "Kills / deaths", "Ping", "Hits / heads" if client.admin else "", "", "", ""]:
		_list.add_child(UiKit.label(head, 13, UiKit.MUTED))
	for p in people:
		var who := UiKit.label(p.name + (" (you)" if p.pid == client.my_pid else ""), 17, NetConfig.TEAM_COLORS[p.team].lightened(0.35))
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		_list.add_child(who)
		_scores[p.pid] = UiKit.label("", 15)
		_list.add_child(_scores[p.pid])
		_pings[p.pid] = UiKit.label("", 15)
		_pings[p.pid].custom_minimum_size.x = 62
		_list.add_child(_pings[p.pid])
		_shots[p.pid] = UiKit.label("", 15)
		_list.add_child(_shots[p.pid])
		if client.admin and p.pid != client.my_pid:
			var pid := p.pid
			var watch := _small("Watch")
			watch.pressed.connect(func() -> void: client.watch(pid))
			_list.add_child(watch)
		else:
			_list.add_child(Control.new())
		for how: int in [Protocol.KICKED, Protocol.BANNED]:
			if client.admin and p.pid != client.my_pid:
				_list.add_child(_thrower(p, how))
			else:
				_list.add_child(Control.new())


static func _small(says: String) -> Button:
	var b := Button.new()
	b.text = says
	b.custom_minimum_size = Vector2(74, 30)
	b.add_theme_font_size_override("font_size", 14)
	UiKit.compact(b)
	return b


## A button to throw `p` out with. The first press only makes it ask.
func _thrower(p: ClientPlayer, how: int) -> Button:
	var says := "Ban" if how == Protocol.BANNED else "Kick"
	var b := _small(says)
	var pid := p.pid
	var named := p.name
	b.pressed.connect(func() -> void:
		if b.text == says:
			b.text = "Sure?"
			b.add_theme_color_override("font_color", UiKit.DANGER.lightened(0.35))
			var back := b.create_tween() # goes when the button does
			back.tween_interval(SURE)
			back.tween_callback(func() -> void:
				b.text = says
				b.remove_theme_color_override("font_color"))
		else:
			client.throw_out(pid, named, how))
	return b


func _on_word() -> void:
	if _word.text.strip_edges() != "":
		client.prove(_word.text)
	_word.text = ""


## What the server says about our being an admin, and whom it has banned.
func refresh_admin() -> void:
	_note.text = client.admin_note
	_note.visible = client.admin_note != ""
	_ask.visible = not client.admin
	for old in _banned.get_children():
		_banned.remove_child(old)
		old.queue_free()
	_banned.visible = client.admin and not client.bans.is_empty()
	if _banned.visible:
		_banned.add_child(UiKit.label("BANNED", 14, UiKit.MUTED))
	for ban: PackedStringArray in client.bans:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var who := UiKit.label(ban[1] if ban[1] != "" else "?", 16)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		row.add_child(who)
		row.add_child(UiKit.label("since %s" % ban[2] if ban[2] != "" else "", 14, UiKit.MUTED))
		var key := ban[0]
		var b := UiKit.button("Let back in", func() -> void: client.lift_ban(key), 0.0)
		b.custom_minimum_size.y = 30
		b.add_theme_font_size_override("font_size", 14)
		UiKit.compact(b)
		row.add_child(b)
		_banned.add_child(row)
	_shown = ""
	refresh()
