class_name ObjectiveMarks
extends CanvasLayer
## A badge over every point and over the hill, seen from anywhere and through
## anything, with how far it is. The one you stand in has none: how it goes is at
## the top of the screen then.
##
## badge() draws the same thing there.

const ABOVE := 3.1 ## metres over the floor
const SIZE := 0.017 ## radius as a share of the screen's height, close by
const FAR := 0.66 ## and this much of that from FAR_FROM metres on
const NEAR_FROM := 12.0
const FAR_FROM := 70.0
const SOLID := 0.9
## By the crosshair it lets you see what you are aiming at.
const FAINT := 0.28
const NOBODYS := Color(0.16, 0.17, 0.21)

var client: GameClient

var _canvas: Control


func _ready() -> void:
	layer = 4 # with the names, so a scope's black surround covers it
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_marks)
	add_child(_canvas)


func update() -> void:
	transform = get_viewport().get_stretch_transform().affine_inverse()
	_canvas.queue_redraw()


func _draw_marks() -> void:
	if client == null or not client.in_game or client.view == null or client.phase != Protocol.PHASE_PLAYING:
		return
	var cam := client.view.camera
	var to_pixels := get_viewport().get_stretch_transform()
	var screen := Vector2(get_window().size)
	var eye := cam.global_position
	for o in client.objectives:
		if client.state.alive and o.has(client.state.pos):
			continue
		var top := o.pos + Vector3(0.0, ABOVE, 0.0)
		if cam.is_position_behind(top):
			continue
		var at := (to_pixels * cam.unproject_position(top)).round()
		if at.x < -50.0 or at.y < -50.0 or at.x > screen.x + 50.0 or at.y > screen.y + 50.0:
			continue
		var away := eye.distance_to(o.pos)
		var r := maxf(screen.y * SIZE, 13.0) * lerpf(1.0, FAR, smoothstep(NEAR_FROM, FAR_FROM, away))
		var show := lerpf(FAINT, SOLID, smoothstep(r * 1.5, r * 4.0, at.distance_to(screen * 0.5)))
		badge(_canvas, at, r, o, show)
		_words(at + Vector2(0.0, r + maxf(screen.y * 0.014, 12.0)), "%d m" % roundi(away), maxi(roundi(screen.y * 0.0115), 10), show)


func _words(at: Vector2, text: String, size: int, show: float) -> void:
	var font := ThemeDB.fallback_font
	var from := (at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5, 0.0)).round()
	_canvas.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, 0.6 * show))
	_canvas.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, show))


## Its letter on a disc in its owner's colour. The ring is how far somebody has
## got with taking it, in their colour; it flashes white while both are in it.
static func badge(on: CanvasItem, at: Vector2, r: float, o: Objective, show := 1.0) -> void:
	var disc := NOBODYS if o.owner == Objective.NOBODY else NetConfig.TEAM_COLORS[o.owner].darkened(0.18)
	on.draw_circle(at, r + r * 0.24, Color(0.0, 0.0, 0.0, 0.42 * show), true, -1.0, true)
	on.draw_circle(at, r, Color(disc, show * (0.9 if o.owner != Objective.NOBODY else 0.78)), true, -1.0, true)
	var width := maxf(r * 0.17, 2.0)
	var rim := r - width * 0.5
	on.draw_arc(at, rim, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.3 * show), width, true)
	var now := Time.get_ticks_msec() / 1000.0
	if absf(o.hold) > 0.01:
		var whose := 0 if o.hold < 0.0 else 1
		var ring := NetConfig.TEAM_COLORS[whose].lightened(0.4)
		if whose != o.owner or absf(o.hold) < 1.0:
			on.draw_arc(at, rim, -PI * 0.5, -PI * 0.5 + TAU * absf(o.hold), 40, Color(ring, show), width, true)
		else:
			on.draw_arc(at, rim, 0.0, TAU, 40, Color(ring, show * 0.9), width, true)
	if o.contested():
		on.draw_arc(at, r + width * 0.8, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, show * (0.5 + 0.5 * sin(now * 9.0))), width, true)
	var font := UiKit.font(true, false)
	var size := roundi(r * 1.25)
	var wide := font.get_string_size(o.letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	on.draw_string(font, (at + Vector2(-wide * 0.5, size * 0.36)).round(), o.letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1.0, 1.0, 1.0, show))
