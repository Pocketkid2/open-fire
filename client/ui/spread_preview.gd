class_name SpreadPreview
extends Control
## Where the shots of a gun land on somebody ten metres away, from the hip and
## aimed: for a gun with one bullet a number of shots, for a shotgun the pellets
## of one shell. It asks the simulation, so this is what the gun does in the game.
##
## Every gun is drawn to the same scale. The ring is as far as shots stray from
## somebody standing still, the dashed one from somebody walking, and the grey
## one is the same gun with nothing fitted.

const SIZE := Vector2(236, 112)
const GAP := 6.0
const METRES := 10.0
const PER_METRE := 39.0 ## pixels
const SHOTS := 26
const HINT := "Where shots land on somebody 10 m away.
Ring: how far they stray while you stand still.
Dashed: while you walk.
Grey: without the attachments."
const PLATE := Color(1, 1, 1, 0.05)
const FIGURE := Color(1, 1, 1, 0.13)
const BARE := Color(0.62, 0.64, 0.68, 0.75)
## Somebody standing there, from the point aimed at, in metres: [middle, size].
const BODY: Array = [[Vector2(0.0, -0.32), Vector2(0.24, 0.28)], [Vector2(0.0, 0.14), Vector2(0.5, 0.6)], [Vector2(-0.125, 0.86), Vector2(0.2, 0.8)], [Vector2(0.125, 0.86), Vector2(0.2, 0.8)]]

var _def: WeaponDef
var _base: WeaponDef


func _init() -> void:
	custom_minimum_size = SIZE
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	tooltip_text = HINT


## `def` is the gun as fitted and `base` the same with nothing on it.
func show_def(def: WeaponDef, base: WeaponDef) -> void:
	_def = def
	_base = base
	queue_redraw()


## How far from the middle a shot can land, sideways and up, in metres.
static func reach(def: WeaponDef, aimed: bool, walking := false) -> Vector2:
	return tan(deg_to_rad(cone(def, aimed, walking))) * METRES * Vector2(def.spread_wide, def.spread_tall)


## The same as the angle the game uses.
static func cone(def: WeaponDef, aimed: bool, walking := false) -> float:
	var st := PlayerState.new()
	st.on_floor = true
	st.aim_t = 1.0 if aimed else 0.0
	if walking:
		st.vel.x = PlayerMotor.WALK_SPEED * def.move_mult * (def.ads_move_mult if aimed else 1.0)
	return WeaponSim.spread_degrees(st, def)


## Where shots land, in metres from the point aimed at, y down.
static func hits(def: WeaponDef, aimed: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var angle := deg_to_rad(cone(def, aimed))
	var pellets := def.pellets > 1
	for i in (def.pellets if pellets else SHOTS):
		var dir := DetRng.cone(0.0, 0.0, angle, DetRng.hash3(4, 0 if pellets else i, i if pellets else 0), def.spread_wide, def.spread_tall, pellets)
		out.append(Vector2(dir.x, -dir.y) / -dir.z * METRES)
	return out


## How large the pattern is, in words short enough to stand under it.
static func size_text(def: WeaponDef, aimed: bool) -> String:
	var across := reach(def, aimed) * 200.0
	if across.x < 1.0:
		return "dead on"
	if is_equal_approx(across.x, across.y):
		return "%d cm" % roundi(across.x)
	return "%d × %d cm" % [roundi(across.x), roundi(across.y)]


func _draw() -> void:
	if _def == null:
		return
	var plate := Vector2((size.x - GAP) * 0.5, size.y)
	for i in 2:
		_draw_plate(Rect2(Vector2(i * (plate.x + GAP), 0.0), plate), i == 1)


func _draw_plate(at: Rect2, aimed: bool) -> void:
	draw_style_box(UiKit.box(PLATE, 4, 0), at)
	var middle := at.position + Vector2(at.size.x * 0.5, 50.0)
	for part: Array in BODY:
		var box := Rect2(middle + (part[0] - part[1] * 0.5) * PER_METRE, part[1] * PER_METRE)
		draw_rect(box, FIGURE)
	var now := reach(_def, aimed)
	var bare := reach(_base, aimed)
	if not now.is_equal_approx(bare):
		_ring(at, middle, bare, BARE, false)
	_ring(at, middle, reach(_def, aimed, true), Color(UiKit.ACCENT, 0.6), true)
	_ring(at, middle, now, UiKit.ACCENT, false)
	for hit in hits(_def, aimed):
		var p := middle + hit * PER_METRE
		if at.has_point(p):
			draw_circle(p, 1.7 if _def.pellets > 1 else 1.3, UiKit.TEXT, true, -1.0, true)
	var font := get_theme_default_font()
	draw_string(font, at.position + Vector2(6, 13), "AIMED" if aimed else "HIP", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.MUTED)
	draw_string(font, at.position + Vector2(6, 13), size_text(_def, aimed), HORIZONTAL_ALIGNMENT_RIGHT, at.size.x - 12, 10, UiKit.TEXT)


## An ellipse, as much of it as is on the plate.
func _ring(at: Rect2, middle: Vector2, metres: Vector2, color: Color, dashed: bool) -> void:
	var r := metres * PER_METRE
	if maxf(r.x, r.y) < 2.0:
		return
	var steps := 48
	for i in steps:
		if dashed and i % 2 == 1:
			continue
		var a := middle + Vector2.from_angle(TAU * i / steps) * r
		var b := middle + Vector2.from_angle(TAU * (i + 1) / steps) * r
		if at.has_point(a) and at.has_point(b):
			draw_line(a, b, color, 1.2, true)
