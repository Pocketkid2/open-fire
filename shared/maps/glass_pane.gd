class_name GlassPane
extends StaticBody3D
## One pane of glass: a window in a wall, or in a vehicle.
##
## Glass sits on a physics layer of its own, so it is in nobody's way: bots see
## through it, the navmesh ignores it, and players and bullets go straight
## through. What it does is break. The server decides when (a bullet, a thrown
## grenade, a blast close by, or somebody diving through it) and tells the
## clients; a broken pane stays broken until the next round. Because movement
## never depends on whether a pane is whole, breaking one can never put a
## client's prediction out.

## Physics layer 4.
const LAYER := 8

## What glass can be coloured with. All of it can be seen through: the last number
## is how much of the colour there is, from none to solid.
const CLEAR := Color(0.24, 0.51, 0.95, 0.33)
const GREY := Color(0.1, 0.13, 0.16, 0.5)
const SMOKED := Color(0.03, 0.035, 0.045, 0.72)
const GREEN := Color(0.2, 0.62, 0.42, 0.36)
const AMBER := Color(0.95, 0.6, 0.15, 0.42)
const RED := Color(0.85, 0.12, 0.12, 0.45)
const VIOLET := Color(0.5, 0.2, 0.8, 0.45)

## Position in MapBase.panes. Every copy of the game builds a map in the same
## order, so this number means the same pane to the server and every client.
var index := 0
## Metres: how wide, how high and how thick. The pane's own X runs along it, its Y
## up it and its Z through it.
var size := Vector3.ONE
## How far its upper corners are to the side of where a rectangle would have them,
## the one at -X and the one at +X. Few windows of a car are rectangles.
var lean := Vector2.ZERO
var tint := CLEAR
## Whether it fills an opening in a wall, and is not part of a vehicle or a shelter.
var in_wall := false
var broken := false

static var _shapes := {}


static func make(place: Transform3D, p_size: Vector3, p_tint := CLEAR, p_lean := Vector2.ZERO) -> GlassPane:
	var pane := GlassPane.new()
	pane.size = p_size
	pane.tint = p_tint
	pane.lean = p_lean
	pane.transform = place
	pane.collision_layer = LAYER
	pane.collision_mask = 0
	var key := [p_size, p_lean]
	if not _shapes.has(key):
		if p_lean == Vector2.ZERO:
			var shape := BoxShape3D.new()
			shape.size = p_size
			_shapes[key] = shape
		else:
			var points := PackedVector3Array()
			for i in 8:
				var x := 0.5 if i & 1 else -0.5
				var up := i & 2
				points.append(Vector3(x * p_size.x + ((p_lean.y if i & 1 else p_lean.x) if up else 0.0), p_size.y * (0.5 if up else -0.5), p_size.z * (0.5 if i & 4 else -0.5)))
			var shape := ConvexPolygonShape3D.new()
			shape.points = points
			_shapes[key] = shape
	var cs := CollisionShape3D.new()
	cs.shape = _shapes[key]
	pane.add_child(cs)
	return pane


## Unit vector through the glass.
func normal() -> Vector3:
	return basis.z


## Unit vector along the glass, sideways, and the one up it.
func along() -> Vector3:
	return basis.x


func up() -> Vector3:
	return basis.y


func width() -> float:
	return size.x


## As far as a bullet is concerned.
func thickness() -> float:
	return size.z


## The point of the pane nearest to `p`.
func nearest(p: Vector3) -> Vector3:
	var half := size * 0.5
	return transform * (transform.affine_inverse() * p).clamp(-half, half)


func set_broken(b: bool) -> void:
	broken = b
	collision_layer = 0 if b else LAYER
