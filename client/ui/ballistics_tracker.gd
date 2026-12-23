class_name BallisticsTracker
extends CanvasLayer
## A sight that does the sums. While aiming down any gun's sights, a small green
## ring over each enemy in view marks where to put the crosshair for this gun's
## bullet to meet their head: up for the drop over that distance, and ahead for
## as far as they will have moved by the time it gets there. The ring has gaps
## where the lines of a crosshair run, so it lies around them.
##
## It is no part of the loadout and starts switched off. 6 and 9 pressed
## together turn it on and off (GameClient).

const GREEN := Color(0.25, 1.0, 0.42)
## Radius of the ring as a share of the screen's height, and never fewer pixels
## than this.
const RADIUS_SHARE := 0.0095
const RADIUS_MIN := 7.0
## How much of the ring each of its four gaps takes, in degrees.
const GAP := 34.0
## Seconds between looks at whether somebody is behind something.
const LOOK_EVERY := 0.08

static var on := false

var client: GameClient
## What was drawn last: pid -> where on the screen, in its own pixels.
var rings := {}

var _canvas: Control
## pid -> [when we look again, in msec, whether they were in view].
var _looks := {}


func _ready() -> void:
	layer = 4 # with the name tags, so a scope's black surround covers it
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_rings)
	add_child(_canvas)


## Where to aim from `eye` for a bullet to meet a head that is at `head` and
## moves at `vel`. `falling` is somebody in the air, whose path bends down.
static func aim_point(def: WeaponDef, eye: Vector3, head: Vector3, vel: Vector3, falling := false) -> Vector3:
	var at := head
	for i in 4:
		# A bullet flies straight at the point aimed at and falls away below it,
		# so the distance that counts is the one to that point.
		var metres := eye.distance_to(at)
		var t := def.flight_time(metres)
		at = head + vel * t
		if falling:
			at.y -= 0.5 * PlayerMotor.GRAVITY * t * t
		at.y += def.drop_at(metres)
	return at


func update() -> void:
	visible = on
	if on:
		# One unit here is one pixel on screen (see NameTags).
		transform = get_viewport().get_stretch_transform().affine_inverse()
		_canvas.queue_redraw()


func _draw_rings() -> void:
	rings.clear()
	if client == null or not client.in_game or client.view == null or client.state == null or not client.state.alive:
		return
	var st := client.state
	var def := st.def()
	var show := smoothstep(0.0, 0.6, st.aim_t)
	if show <= 0.0 or def.is_melee() or def.is_grenade():
		return
	var cam := client.view.camera
	var to_pixels := get_viewport().get_stretch_transform()
	var screen := Vector2(get_window().size)
	var radius := maxf(screen.y * RADIUS_SHARE, RADIUS_MIN)
	var eye := st.eye_pos()
	for p: ClientPlayer in client.players.values():
		if p.team == client.my_team or p.pid == client.my_pid or not p.alive or p.model == null or not p.model.visible:
			continue
		var head := p.pos + Vector3(0.0, Hitbox.head_y(p.crouch_t), 0.0)
		if cam.is_position_behind(head) or not _in_view(p, eye):
			continue
		var aim := aim_point(def, eye, head, p.vel, p.flags & (PlayerState.F_ON_FLOOR | PlayerState.F_MANTLING | PlayerState.F_CLIMBING) == 0)
		# The bullet leaves from the eye the game reckons with; the camera
		# glides between two of those. Only the direction matters.
		var at := to_pixels * cam.unproject_position(cam.global_position + (aim - eye))
		if not Rect2(Vector2.ZERO, screen).grow(radius).has_point(at):
			continue
		rings[p.pid] = at
		_ring(at, radius, show)


func _in_view(p: ClientPlayer, eye: Vector3) -> bool:
	var now := Time.get_ticks_msec()
	var look: Array = _looks.get(p.pid, [0, false])
	if now >= look[0]:
		look = [now + int(LOOK_EVERY * 1000.0), client.probe.sees(eye, p.pos, p.crouch_t, p.yaw, p.lie_tilt)]
		_looks[p.pid] = look
	return look[1]


func _ring(at: Vector2, radius: float, show: float) -> void:
	var line := maxf(radius * 0.2, 1.5)
	var half := deg_to_rad(GAP * 0.5)
	for quarter in 4:
		var from := quarter * PI * 0.5 + half
		var to := (quarter + 1) * PI * 0.5 - half
		_canvas.draw_arc(at, radius, from - 0.06, to + 0.06, 12, Color(0, 0, 0, 0.6 * show), line + 2.0, true)
	for quarter in 4:
		_canvas.draw_arc(at, radius, quarter * PI * 0.5 + half, (quarter + 1) * PI * 0.5 - half, 12, Color(GREEN, show), line, true)
