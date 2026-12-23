class_name MapVote
extends VBoxContainer
## The page of a match's menu where players choose the next map: a card for each
## one, with a picture, what it is like and how many want it.

signal chosen(choice: int)

const TITLE := "Next map"
const COLUMNS := 3
const PICTURE_HEIGHT := 132.0
## Of the frame round each card. It is lit on the one you voted for.
const EDGE := 3

## In the order of MapDB.ballot().
var cards: Array[Button] = []

var _note: Label
var _pictures: Array[TextureRect] = []
var _read := 0
var _counts: Array[Label] = []
var _yours: Array[Label] = []
var _here: Array[Label] = []


func _init() -> void:
	add_theme_constant_override("separation", 8)
	_note = UiKit.note("")
	add_child(_note)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	add_child(grid)
	var ballot := MapDB.ballot()
	for i in ballot.size():
		grid.add_child(_card(i, ballot[i]))


## The pictures are read when somebody first looks at the page, one a frame: the
## match goes on behind it.
func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	_pictures[_read].texture = MapDB.picture(MapDB.ballot()[_read])
	_read += 1
	set_process(_read < _pictures.size())


func _card(choice: int, map_name: String) -> Button:
	var card := Button.new()
	card.toggle_mode = true
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.pressed.connect(func() -> void: chosen.emit(choice))
	card.add_theme_stylebox_override("normal", UiKit.box(Color(0.17, 0.18, 0.22, 0.95), 5, EDGE))
	card.add_theme_stylebox_override("hover", UiKit.box(Color(0.33, 0.34, 0.4, 0.98), 5, EDGE))
	card.add_theme_stylebox_override("pressed", UiKit.box(UiKit.ACCENT.darkened(0.25), 5, EDGE))
	card.add_theme_stylebox_override("hover_pressed", UiKit.box(UiKit.ACCENT.darkened(0.1), 5, EDGE))
	cards.append(card)

	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	rows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, EDGE)
	card.add_child(rows)

	var picture := TextureRect.new()
	picture.custom_minimum_size.y = PICTURE_HEIGHT
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.clip_contents = true
	rows.add_child(picture)
	_pictures.append(picture)

	var strip := PanelContainer.new()
	var shade := UiKit.box(Color(0.03, 0.035, 0.05, 0.72), 0, 0)
	shade.content_margin_left = 7
	shade.content_margin_right = 7
	strip.add_theme_stylebox_override("panel", shade)
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	picture.add_child(strip)
	var words := HBoxContainer.new()
	strip.add_child(words)
	var title := UiKit.label(MapDB.short_title(map_name), 16)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(title)
	words.add_child(UiKit.label(MapDB.size_text(map_name), 12, UiKit.MUTED))

	_here.append(_mark("NOW PLAYING", UiKit.TEXT, Color(0.03, 0.035, 0.05, 0.75)))
	_here[choice].position = Vector2(6, 6)
	picture.add_child(_here[choice])
	var marks := HBoxContainer.new()
	marks.add_theme_constant_override("separation", 4)
	marks.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
	marks.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	picture.add_child(marks)
	_yours.append(_mark("YOUR VOTE", Color.WHITE, UiKit.ACCENT.darkened(0.25)))
	marks.add_child(_yours[choice])
	_counts.append(_mark("", UiKit.INK, UiKit.TEXT))
	marks.add_child(_counts[choice])

	var about := UiKit.note(MapDB.about(map_name))
	about.add_theme_color_override("font_color", UiKit.TEXT.darkened(0.12))
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_left", 7)
	room.add_theme_constant_override("margin_right", 5)
	room.add_theme_constant_override("margin_top", 3)
	room.add_theme_constant_override("margin_bottom", 3)
	room.add_child(about)
	rows.add_child(room)

	# The card is the button: nothing on it takes the mouse from it.
	for part: Control in rows.find_children("*", "Control", true, false):
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size.y = PICTURE_HEIGHT + 2.0 * EDGE + 42.0
	return card


static func _mark(text: String, color: Color, plate: Color) -> Label:
	var l := UiKit.chip(text, color)
	var look := l.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	look.bg_color = plate
	l.add_theme_stylebox_override("normal", look)
	l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	return l


## How the vote stands: `votes` in the order of the ballot, `mine` the place we
## voted for or -1, and the map being played.
func refresh(votes: PackedInt32Array, mine: int, playing: String, note: String) -> void:
	_note.text = note
	var ballot := MapDB.ballot()
	for i in ballot.size():
		var n := votes[i] if i < votes.size() else 0
		_counts[i].text = "%d VOTE%s" % [n, "" if n == 1 else "S"]
		_counts[i].visible = n > 0
		_yours[i].visible = i == mine
		_here[i].visible = ballot[i] == playing
		cards[i].set_pressed_no_signal(i == mine)
