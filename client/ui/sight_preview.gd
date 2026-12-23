class_name SightPreview
extends Control
## What a gun looks like with the sights up, on a small range of its own: the
## real first-person gun, at the zoom it has in a match, with the picture of the
## scope over it if it has one. The sights come up again whenever another gun or
## attachment is shown, as fast as they do with that one. A click shows it large.

const SIZE := Vector2(220, 124)
const LARGE := 0.88 ## of the screen's height
const RAISE_AFTER := 0.3 ## seconds with the gun at the hip first
## Where the figures stand: metres to the right, metres off. The first is the one
## in the sights; the rest are close beside it, so that a scope has them in view too.
const FIGURES: Array[Vector2] = [Vector2(0.0, 40.0), Vector2(-4.2, 12.0), Vector2(3.6, 100.0), Vector2(-5.4, 200.0)]
const EYE := 1.62

var _viewport: SubViewport
var _camera: Camera3D
var _gun: Viewmodel
var _state := PlayerState.new()
var _def: WeaponDef
var _t := 0.0
var _screen: Screen
var _cover: CanvasLayer # with the large one, while that is up
var _large: Screen


func _init() -> void:
	custom_minimum_size = SIZE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tooltip_text = "What you see when you aim. Click to look at it larger."
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_screen = Screen.new(self)
	_screen.small = true
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)


func show_def(def: WeaponDef) -> void:
	if _def == def:
		return
	_def = def
	_t = 0.0
	_state.wpn_a = def.id
	_state.mods_a = def.mods
	_state.aim_t = 0.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		enlarge()


func _input(event: InputEvent) -> void:
	if _cover != null and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_shrink()


## Over everything else, until the next click or Esc.
func enlarge() -> void:
	if _cover != null:
		return
	_cover = CanvasLayer.new()
	_cover.layer = 60
	add_child(_cover)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.04, 0.8)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			shade.accept_event()
			_shrink())
	_cover.add_child(shade)
	_large = Screen.new(self)
	shade.add_child(_large)
	_t = 0.0


func _shrink() -> void:
	_cover.queue_free()
	_cover = null
	_large = null


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _def == null:
		if _cover != null:
			_shrink()
		return
	if _viewport == null:
		_build()
	var on := _screen
	if _large != null:
		on = _large
		var whole := get_viewport_rect().size
		_large.size = Vector2(whole.y * LARGE * SIZE.aspect(), whole.y * LARGE)
		_large.position = (whole - _large.size) * 0.5
	# As many dots as it covers on the real screen.
	_viewport.size = Vector2i((on.size * get_viewport().get_final_transform().get_scale()).max(Vector2(16.0, 9.0)))
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

	delta = minf(delta, 0.05)
	_t += delta
	if _t < RAISE_AFTER:
		_state.aim_t = 0.0
	else:
		_state.aim_t = minf(_state.aim_t + delta / _def.ads_time, 1.0)
	var fov := ViewRig.fov_at(_def, _state.aim_t)
	_camera.fov = fov
	# A hand is never quite still. As little of the picture moves with any sight.
	var sway := deg_to_rad(fov) * 0.006
	_camera.rotation = Vector3(sin(_t * 1.3) * sway, sin(_t * 0.83) * sway * 1.4, 0.0)
	_gun.update(delta, _state, Vector2.ZERO, Vector3.ZERO)
	on.queue_redraw()


## The range, when it is looked at for the first time.
func _build() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.47, 0.64, 0.83)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.74, 0.79, 0.88)
	env.ambient_light_energy = 0.5
	var world := WorldEnvironment.new()
	world.environment = env
	_viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	sun.light_energy = 0.95
	sun.light_color = Color(1.0, 0.95, 0.86)
	_viewport.add_child(sun)

	var ground := Color(0.33, 0.37, 0.31)
	_box(Vector3(0.0, -0.5, -140.0), Vector3(160.0, 1.0, 320.0), ground)
	_box(Vector3(0.0, 0.01, -100.0), Vector3(3.0, 0.02, 200.0), Color(0.45, 0.45, 0.43))
	_box(Vector3(0.0, 4.5, -232.0), Vector3(160.0, 9.0, 4.0), Color(0.45, 0.41, 0.34))
	_box(Vector3(-34.0, 6.5, -252.0), Vector3(50.0, 13.0, 4.0), Color(0.25, 0.35, 0.3))
	_box(Vector3(38.0, 8.0, -262.0), Vector3(70.0, 16.0, 4.0), Color(0.22, 0.31, 0.3))
	for spot: Array in [[-9.0, 24.0, 0], [10.5, 30.0, 1], [-13.0, 58.0, 2], [12.5, 74.0, 0], [-15.0, 120.0, 1], [17.0, 150.0, 2]]:
		_box(Vector3(spot[0], 1.3, -spot[1]), Vector3(5.0, 2.6, 6.0), [Color(0.25, 0.47, 0.5), Color(0.8, 0.53, 0.2), Color(0.33, 0.36, 0.53)][spot[2]])
	for at in FIGURES:
		var figure := CharacterModel.new(1)
		_viewport.add_child(figure)
		figure.set_weapon(WeaponDB.primaries[0])
		for i in 2:
			figure.apply(1.0 / 60.0, Vector3(at.x, 0.0, -at.y), Vector3.ZERO, PI, 0.0, PlayerState.F_ALIVE | PlayerState.F_ON_FLOOR, 0.0, true)
		var how_far := Label3D.new()
		how_far.text = "%d m" % roundi(at.y)
		how_far.font_size = 64
		how_far.pixel_size = 0.0032 + at.y * 0.00006 # those far off have to be read as well
		how_far.modulate = Color(0.13, 0.15, 0.18)
		how_far.outline_size = 0
		# Over the head, but at the feet of the one behind the cross-hairs.
		how_far.position = Vector3(at.x, 2.05 + at.y * 0.004, -at.y) if at.x != 0.0 else Vector3(at.x + 1.1, 0.35, -at.y)
		_viewport.add_child(how_far)

	_camera = Camera3D.new()
	_camera.near = 0.03
	_camera.far = 400.0
	_camera.position = Vector3(0.0, EYE, 0.0)
	_viewport.add_child(_camera)
	_gun = Viewmodel.new()
	_camera.add_child(_gun)
	_state.alive = true
	_state.on_floor = true


func _box(at: Vector3, size: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	mi.material_override = mat
	mi.position = at
	_viewport.add_child(mi)


## The picture, small in the panel or large over everything.
class Screen:
	extends Control

	var small := false
	var _of: SightPreview

	func _init(of: SightPreview) -> void:
		_of = of
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if _of._viewport == null:
			return
		draw_texture_rect(_of._viewport.get_texture(), Rect2(Vector2.ZERO, size), false)
		if _of._gun.scope_t > 0.01:
			Hud.Overlay.draw_scope(self, _of._gun.scope_t, _of._def.sight, _of._camera.fov, size.y / 720.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.12), false, 1.0)
		if not small:
			return
		# Two arrows into the corners: there is a larger one.
		var at := Vector2(size.x - 13.0, 13.0)
		draw_rect(Rect2(at - Vector2(9.0, 9.0), Vector2(18.0, 18.0)), Color(0.04, 0.05, 0.07, 0.6))
		for way: float in [1.0, -1.0]:
			var tip := at + Vector2(5.0, -5.0) * way
			for line: Array in [[at + Vector2(1.0, -1.0) * way, tip], [tip + Vector2(-4.0, 0.0) * way, tip], [tip + Vector2(0.0, 4.0) * way, tip]]:
				draw_line(line[0], line[1], UiKit.TEXT, 1.4, true)
