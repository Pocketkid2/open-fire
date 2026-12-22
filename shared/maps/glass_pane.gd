class_name GlassPane
extends StaticBody3D
## One pane of window glass.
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

## Position in MapBase.panes. Every copy of the game builds a map in the same
## order, so this number means the same pane to the server and every client.
var index := 0
## Metres. One of x and z is the thickness, the other the width.
var size := Vector3.ONE
var broken := false

static var _shapes := {}


static func make(center: Vector3, p_size: Vector3) -> GlassPane:
	var pane := GlassPane.new()
	pane.size = p_size
	pane.position = center
	pane.collision_layer = LAYER
	pane.collision_mask = 0
	if not _shapes.has(p_size):
		var shape := BoxShape3D.new()
		shape.size = p_size
		_shapes[p_size] = shape
	var cs := CollisionShape3D.new()
	cs.shape = _shapes[p_size]
	pane.add_child(cs)
	return pane


## Unit vector through the glass.
func normal() -> Vector3:
	return Vector3.RIGHT if size.x < size.z else Vector3.BACK


## Unit vector along the glass, sideways.
func along() -> Vector3:
	return Vector3.BACK if size.x < size.z else Vector3.RIGHT


func width() -> float:
	return maxf(size.x, size.z)


## The point of the pane nearest to `p`.
func nearest(p: Vector3) -> Vector3:
	var half := size * 0.5
	return p.clamp(position - half, position + half)


func set_broken(b: bool) -> void:
	broken = b
	collision_layer = 0 if b else LAYER
