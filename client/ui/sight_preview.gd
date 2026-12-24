class_name SightPreview
extends Control
## The sights of a gun as they look down the line of aim, close up: one still
## picture, drawn afresh only when another gun or sight is shown.

const SIZE := Vector2(220, 124)
const PAPER := Color(0.66, 0.72, 0.77)
## From the line of sight to the top of the picture, at the sight, in metres.
const SPAN_IRONS := 0.021
const SPAN_OPTIC := 0.036
const SPAN_LADDER := 0.05
const SCOPE_ZOOM := 1.7 ## how much larger than the picture a scope's own view is
## A picture this small needs heavier lines, and a dot that can be seen.
const LINES := 0.7
const DOT := 1.6

var _viewport: SubViewport
var _camera: Camera3D
var _gun: Node3D
var _def: WeaponDef
var _scope: Scope
var _lit := false # a sight with a dot in it


func _init() -> void:
	custom_minimum_size = SIZE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(_refresh)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = PAPER
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.9
	var world := WorldEnvironment.new()
	world.environment = env
	_viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	sun.light_energy = 1.3
	_viewport.add_child(sun)
	_camera = Camera3D.new()
	_camera.near = 0.03
	_camera.far = 5.0
	_viewport.add_child(_camera)
	_scope = Scope.new()
	_scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scope)


func show_def(def: WeaponDef) -> void:
	if _def == def:
		return
	_def = def
	if _gun != null:
		_gun.free()
	_gun = GunBuilder.build(def)
	_camera.add_child(_gun)
	GunBuilder.pose_ladder(_gun, 1.0)
	var eye := Viewmodel.eye_distance(def)
	_gun.position = Vector3(0.0, -float(_gun.get_meta("sight_height")), -eye)
	var irons := def.sight == null or def.sight.shape == GunBuilder.RING
	var away: float = eye - float(_gun.get_meta("sight_z"))
	_camera.fov = rad_to_deg(2.0 * atan((SPAN_LADDER if def.launches() else SPAN_IRONS if irons else SPAN_OPTIC) / away))
	_scope.sight = def.sight if not irons and def.sight.scope_overlay else null
	_scope.fov = def.ads_fov * Settings.fov / 80.0
	_scope.visible = _scope.sight != null
	_lit = not irons and not _scope.visible
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_refresh()


## Take the picture, with as many dots as it covers on the real screen.
func _refresh() -> void:
	if _def == null or not is_visible_in_tree():
		return
	_scope.size = size * SCOPE_ZOOM
	_scope.position = (size - _scope.size) * 0.5
	_scope.queue_redraw()
	_viewport.size = Vector2i((size * get_viewport().get_final_transform().get_scale()).max(Vector2(16.0, 9.0)))
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _draw() -> void:
	if _def == null:
		return
	if _scope.visible:
		draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	else:
		draw_texture_rect(_viewport.get_texture(), Rect2(Vector2.ZERO, size), false)
		if _lit:
			draw_circle(size * 0.5, DOT, GunBuilder.DOT, true, -1.0, true)


## What a scope shows in place of the gun.
class Scope:
	extends Control

	var sight: AttachmentDef
	var fov := 20.0

	func _draw() -> void:
		if sight != null:
			Hud.Overlay.draw_scope(self, 1.0, sight, fov, LINES)
