class_name NameTags
extends CanvasLayer
## Names over teammates' heads, so they are never mistaken for targets, and in
## red over the enemies our side has spotted. Close by it is their name; further
## away, where letters would come out too small to read, it is a dot instead, and
## one fades into the other. A line under an enemy's is full while somebody has
## them in view and runs out as the mark wears off.
##
## The text is drawn straight onto the screen's own pixels, at a whole number
## of pixels high and starting on a whole pixel, whatever size the window is.
## Letters this small are only clean that way: shrunk with the 3D view or
## stretched with the rest of the interface they shimmer.

## Metres at which a name starts turning into a dot, and is one.
const NAME_FADE := 24.0
const NAME_GONE := 28.0
## Letter height as a share of the screen's, and never fewer pixels than this.
const TEXT_SHARE := 0.0056
const TEXT_MIN := 9
const DOT_SHARE := 0.0017
const DOT_MIN := 1.6
const MATE := Color.WHITE
const SPOTTED := Color(1.0, 0.31, 0.24)
## The line under an enemy's: how much of the mark is left. In pixels for a
## screen a thousand high, and never fewer than two high.
const LINE := Vector2(24.0, 2.0)
const ABOVE_HEAD := 0.42 ## metres from the middle of the head

var client: GameClient

var _canvas: Control


func _ready() -> void:
	layer = 4 # under the HUD, so a scope's black surround covers it
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_tags)
	add_child(_canvas)


## How much of a name (x) and of a dot (y) to show at `distance` metres.
## `zoom` is 1 normally and less when aiming brings things closer.
static func blend(distance: float, zoom := 1.0) -> Vector2:
	var dot := smoothstep(NAME_FADE, NAME_GONE, distance * zoom)
	return Vector2(1.0 - dot, dot)


static func text_size(screen_height: float) -> int:
	return maxi(roundi(screen_height * TEXT_SHARE), TEXT_MIN)


func update() -> void:
	# Undo the interface's stretching: one unit here is one pixel on screen.
	transform = get_viewport().get_stretch_transform().affine_inverse()
	_canvas.queue_redraw()


func _draw_tags() -> void:
	if client == null or not client.in_game or client.view == null:
		return
	var cam := client.view.camera
	var to_pixels := get_viewport().get_stretch_transform()
	var screen := Vector2(get_window().size)
	var font := ThemeDB.fallback_font
	var size := text_size(screen.y)
	var radius := maxf(screen.y * DOT_SHARE, DOT_MIN)
	var eye := cam.global_position
	var zoom := tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(Settings.fov) * 0.5)
	# Watching somebody, an admin sees where everybody is: whoever keeps aiming at
	# people behind walls sees them there too.
	var watched := client.watched()
	for p: ClientPlayer in client.players.values():
		var mate := p.team == (watched.team if watched != null else client.my_team)
		if not (mate or watched != null or client.spotted.has(p.pid)) or p == watched or p.pid == client.my_pid or not p.alive or p.model == null or not p.model.visible:
			continue
		var head := p.pos + Vector3(0.0, Hitbox.head_y(p.crouch_t) + ABOVE_HEAD, 0.0)
		if cam.is_position_behind(head):
			continue
		var at := to_pixels * cam.unproject_position(head)
		if at.x < -200.0 or at.y < -50.0 or at.x > screen.x + 200.0 or at.y > screen.y + 50.0:
			continue
		var paint := MATE if mate else SPOTTED
		var show := blend(eye.distance_to(head), zoom)
		if show.x > 0.01:
			var text := p.label()
			var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			var from := Vector2(roundf(at.x - width * 0.5), roundf(at.y))
			# Drawn at the font's own pixel size, not the interface's.
			_canvas.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(0, 0, 0, 0.55 * show.x),
					TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, 1.0)
			_canvas.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(paint, show.x),
					TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, 1.0)
		if show.y > 0.01:
			_canvas.draw_circle(at, radius + 1.2, Color(0, 0, 0, 0.5 * show.y), true, -1.0, true)
			_canvas.draw_circle(at, radius, Color(paint, show.y), true, -1.0, true)
		if not mate and watched == null:
			var full := Vector2(roundf(LINE.x * maxf(screen.y / 1000.0, 1.0)), maxf(roundf(LINE.y * screen.y / 1000.0), 2.0))
			var from := (at + Vector2(-full.x * 0.5, lerpf(4.0, radius + 3.0, show.y))).round()
			_canvas.draw_rect(Rect2(from - Vector2.ONE, full + Vector2(2.0, 2.0)), Color(0, 0, 0, 0.55))
			_canvas.draw_rect(Rect2(from, Vector2(roundf(full.x * client.mark_left(p.pid)), full.y)), paint)
