class_name ObjectiveBar
extends VBoxContainer
## Under the scores: a badge for each point or for the hill, and how it goes with
## the one you are standing in.

const RADIUS := 17.0
const APART := 50.0
const LINE := Vector2(190.0, 5.0)

var client: GameClient

var _badges := Control.new()
var _words: Label
var _line := Control.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 2)
	_badges.custom_minimum_size.y = RADIUS * 2.0 + 10.0
	_badges.draw.connect(_draw_badges)
	_words = UiKit.styled("", 14, UiKit.TEXT, true)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.custom_minimum_size = LINE
	_line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_line.draw.connect(_draw_line)
	for part: Control in [_badges, _words, _line]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)


## The one the player stands in, or null.
func here() -> Objective:
	if client == null or not client.state.alive:
		return null
	for o in client.objectives:
		if o.has(client.state.pos):
			return o
	return null


func update() -> void:
	visible = not client.objectives.is_empty()
	if not visible:
		return
	var o := here()
	_words.visible = o != null
	_line.visible = o != null
	if o != null:
		_words.text = say(o, client.my_team)
	_badges.queue_redraw()
	_line.queue_redraw()


## What is going on in `o`, to somebody of `team` who is in it.
static func say(o: Objective, team: int) -> String:
	var name := title(o)
	if o.contested():
		return "%s IS CONTESTED" % name.to_upper()
	if o.owner == team:
		return "%s IS YOURS" % name.to_upper() if absf(o.hold) >= 1.0 else "SECURING %s" % name.to_upper()
	return "%s %s" % ["TAKING" if o.owner == Objective.NOBODY else "CLEARING", name.to_upper()]


static func title(o: Objective) -> String:
	return "The hill" if o.hill else "Point %s" % o.letter


func _draw_badges() -> void:
	var n := client.objectives.size()
	for i in n:
		var at := Vector2(_badges.size.x * 0.5 + (i - (n - 1) * 0.5) * APART, RADIUS + 5.0)
		ObjectiveMarks.badge(_badges, at, RADIUS, client.objectives[i])


## From the left for whoever is getting it.
func _draw_line() -> void:
	var o := here()
	if o == null:
		return
	_line.draw_rect(Rect2(Vector2.ZERO, LINE), Color(0.0, 0.0, 0.0, 0.55))
	if absf(o.hold) > 0.0:
		var whose := 0 if o.hold < 0.0 else 1
		_line.draw_rect(Rect2(Vector2.ZERO, Vector2(LINE.x * absf(o.hold), LINE.y)), NetConfig.TEAM_COLORS[whose].lightened(0.2))
