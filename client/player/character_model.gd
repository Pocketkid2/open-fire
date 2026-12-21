class_name CharacterModel
extends Node3D
## Third-person player figure: a blocky soldier with a glowing visor in the
## team colour. Every pose is computed from the player's state each frame
## (stride from distance travelled, lean from speed, crouch, slide, aim pitch),
## so there are no animation clips to author and nothing that can fall out of
## sync with the simulation. Body proportions match the server's hitboxes.

const HIP_Y := 0.9
const THIGH := 0.44
const SHIN := 0.46
const SHOULDER_Y := 0.44 # above the hips
const STRIDE := 1.9 # metres per full walk cycle

var team := 0
var weapon_id := -1

var _hips: Node3D
var _spine: Node3D
var _head: Node3D
var _aim_pivot: Node3D
var _gun_mount: Node3D
var _gun: Node3D
var _legs: Array[Node3D] = [] # [left thigh, right thigh]
var _shins: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _flash: MeshInstance3D
var _tag: Label3D

var _phase := 0.0
var _last_pos := Vector3.ZERO
var _has_last := false
var _dead_t := -1.0
var _flash_t := 0.0
var _lean := Vector2.ZERO
var _visible_alive := true

static var _mats := {}


func _init(p_team := 0) -> void:
	team = p_team


func _ready() -> void:
	var team_col := NetConfig.TEAM_COLORS[team]
	var cloth := _mat(team_col.darkened(0.35).lerp(Color(0.3, 0.3, 0.32), 0.35), 0.85)
	var armor := _mat(team_col.darkened(0.1), 0.6)
	var dark := _mat(Color(0.16, 0.17, 0.19), 0.8)
	var visor := _glow(team_col.lightened(0.25))

	_hips = Node3D.new()
	_hips.position.y = HIP_Y
	add_child(_hips)
	_box(_hips, Vector3(0.0, 0.04, 0.0), Vector3(0.36, 0.18, 0.22), dark)

	_spine = Node3D.new()
	_spine.position.y = 0.1
	_hips.add_child(_spine)
	_box(_spine, Vector3(0.0, 0.2, 0.0), Vector3(0.42, 0.42, 0.24), cloth)
	_box(_spine, Vector3(0.0, 0.24, -0.02), Vector3(0.44, 0.3, 0.28), armor) # vest
	_box(_spine, Vector3(0.0, 0.2, 0.15), Vector3(0.3, 0.32, 0.1), dark) # pack

	_head = Node3D.new()
	_head.position.y = 0.6
	_spine.add_child(_head)
	_box(_head, Vector3(0.0, 0.0, 0.0), Vector3(0.24, 0.25, 0.26), dark)
	_box(_head, Vector3(0.0, 0.07, 0.0), Vector3(0.27, 0.13, 0.29), armor) # helmet
	var v := _box(_head, Vector3(0.0, -0.02, -0.132), Vector3(0.2, 0.05, 0.012), visor)
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Arms and gun pivot together at shoulder height so they follow aim pitch.
	_aim_pivot = Node3D.new()
	_aim_pivot.position.y = SHOULDER_Y - 0.1
	_spine.add_child(_aim_pivot)
	_gun_mount = Node3D.new()
	_gun_mount.position = Vector3(0.12, -0.02, -0.3)
	_aim_pivot.add_child(_gun_mount)
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.26 * side, 0.0, 0.0)
		_aim_pivot.add_child(arm)
		_box(arm, Vector3(0.0, -0.13, -0.02), Vector3(0.11, 0.3, 0.12), cloth)
		var fore := Node3D.new()
		fore.position = Vector3(0.0, -0.27, -0.02)
		arm.add_child(fore)
		_box(fore, Vector3(0.0, -0.13, 0.0), Vector3(0.095, 0.28, 0.1), dark)
		_arms.append(arm)
		# Right hand on the grip, left hand forward on the handguard.
		if side > 0.0:
			arm.rotation = Vector3(deg_to_rad(42.0), deg_to_rad(8.0), 0.0)
			fore.rotation = Vector3(deg_to_rad(68.0), 0.0, deg_to_rad(18.0))
		else:
			arm.rotation = Vector3(deg_to_rad(66.0), deg_to_rad(-34.0), 0.0)
			fore.rotation = Vector3(deg_to_rad(30.0), 0.0, deg_to_rad(-12.0))

	for side in [-1.0, 1.0]:
		var thigh := Node3D.new()
		thigh.position = Vector3(0.11 * side, 0.0, 0.0)
		_hips.add_child(thigh)
		_box(thigh, Vector3(0.0, -THIGH * 0.5, 0.0), Vector3(0.16, THIGH, 0.18), cloth)
		var shin := Node3D.new()
		shin.position = Vector3(0.0, -THIGH, 0.0)
		thigh.add_child(shin)
		_box(shin, Vector3(0.0, -SHIN * 0.5, 0.0), Vector3(0.14, SHIN, 0.16), dark)
		_box(shin, Vector3(0.0, -SHIN + 0.04, -0.05), Vector3(0.15, 0.08, 0.26), dark) # boot
		_legs.append(thigh)
		_shins.append(shin)

	_flash = MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.14, 0.14, 0.22)
	_flash.mesh = fm
	_flash.material_override = _glow(Color(1.0, 0.82, 0.45))
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.visible = false
	_gun_mount.add_child(_flash)

	_tag = Label3D.new()
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.fixed_size = true
	_tag.pixel_size = 0.0011
	_tag.font_size = 30
	_tag.outline_size = 8
	_tag.modulate = team_col.lightened(0.35)
	_tag.no_depth_test = true
	_tag.position.y = 2.05
	_tag.visible = false
	add_child(_tag)


## Show a name tag (used for teammates so they are never mistaken for targets).
func set_tag(text: String, shown: bool) -> void:
	if _tag:
		_tag.text = text
		_tag.visible = shown


func set_weapon(id: int) -> void:
	if id == weapon_id or _gun_mount == null:
		return
	weapon_id = id
	if _gun:
		_gun.queue_free()
	_gun = GunBuilder.build(WeaponDB.get_def(id))
	_gun_mount.add_child(_gun)
	var muzzle := _gun.get_node_or_null("Muzzle") as Node3D
	if muzzle:
		_flash.position = muzzle.position + Vector3(0.0, 0.0, -0.1)


func muzzle_position() -> Vector3:
	if _gun:
		var muzzle := _gun.get_node_or_null("Muzzle") as Node3D
		if muzzle:
			return muzzle.global_position
	return global_position + Vector3(0.0, 1.3, 0.0)


func flash() -> void:
	_flash_t = 0.05
	_flash.visible = true
	_flash.rotation.z = randf() * TAU


func play_death() -> void:
	if _dead_t < 0.0:
		_dead_t = 0.0


## Pose the figure for this frame.
func apply(delta: float, pos: Vector3, vel: Vector3, yaw: float, pitch: float, flags: int, crouch_t: float, alive: bool) -> void:
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			_flash.visible = false

	if not alive:
		if not _has_last and _dead_t < 0.0:
			# Never seen alive (joined mid-death): nothing to show yet.
			visible = false
			return
		if _dead_t < 0.0:
			_dead_t = 0.0
		_dead_t += delta
		# Topple backwards, lie there, then sink away.
		var fall := clampf(_dead_t / 0.45, 0.0, 1.0)
		fall = fall * fall
		rotation = Vector3(deg_to_rad(88.0) * fall, rotation.y, 0.0)
		position.y = _last_pos.y + 0.12 * fall - maxf(_dead_t - 2.2, 0.0) * 0.6
		visible = _dead_t < 3.4
		_tag.visible = false
		return
	if _dead_t >= 0.0:
		_dead_t = -1.0
		rotation = Vector3.ZERO
		_has_last = false
	visible = true

	global_position = pos
	rotation = Vector3(0.0, yaw, 0.0)

	# Velocity in the figure's own frame: x = right, y = forward.
	var basis_y := Basis(Vector3.UP, yaw)
	var local := Vector2(vel.dot(basis_y.x), vel.dot(-basis_y.z))
	var speed := local.length()
	var on_floor := flags & PlayerState.F_ON_FLOOR != 0
	var sliding := flags & PlayerState.F_SLIDING != 0
	var mantling := flags & PlayerState.F_MANTLING != 0

	if _has_last and on_floor and not sliding:
		var travelled := Vector2(pos.x - _last_pos.x, pos.z - _last_pos.z).length()
		_phase = fmod(_phase + travelled / STRIDE * TAU * (1.0 if local.y >= -0.5 else -1.0), TAU)
	_last_pos = pos
	_has_last = true

	_lean = _lean.lerp(Vector2(clampf(local.x * 0.03, -0.2, 0.2), clampf(local.y * 0.022, -0.15, 0.22)), minf(delta * 9.0, 1.0))

	var c := crouch_t
	var swing := clampf(speed / 5.0, 0.0, 1.3) * (0.0 if sliding or not on_floor else 1.0)
	# Hips drop as the knees bend.
	var bob := absf(sin(_phase)) * 0.035 * swing
	_hips.position.y = HIP_Y - c * 0.36 - bob - (0.25 if sliding else 0.0)
	_hips.rotation = Vector3(-_lean.y * 0.5 + (0.5 if sliding else 0.0), 0.0, -_lean.x)

	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var s := sin(_phase + (PI if i == 1 else 0.0))
		var thigh_x := s * 0.62 * swing
		var knee := maxf(-s, 0.0) * 0.9 * swing + 0.08
		# Crouch: thighs forward, shins folded back.
		thigh_x += c * 1.15
		knee += c * 1.9
		if sliding:
			thigh_x = 1.35 if i == 0 else 0.75
			knee = 0.25 if i == 0 else 1.5
		elif mantling:
			thigh_x = 1.2 if i == 0 else 0.2
			knee = 1.4 if i == 0 else 0.3
		elif not on_floor:
			thigh_x = 0.35 + 0.2 * side
			knee = 0.7
		_legs[i].rotation.x = thigh_x
		_shins[i].rotation.x = -knee

	# The torso takes part of the aim pitch, the arms and gun take the rest.
	_spine.rotation = Vector3(pitch * 0.35 - _lean.y * 0.5 - (0.55 if sliding else 0.0) + c * 0.18, 0.0, 0.0)
	_head.rotation.x = pitch * 0.4
	_aim_pivot.rotation.x = pitch * 0.65
	var sprinting := flags & PlayerState.F_SPRINTING != 0
	var carry := 0.0
	if sprinting:
		carry = 0.55 + sin(_phase * 2.0) * 0.06
	elif flags & PlayerState.F_RELOADING != 0:
		carry = 0.35
	_gun_mount.rotation = Vector3(-carry, carry * 0.9, 0.0)
	_gun_mount.position = Vector3(0.12 - carry * 0.1, -0.02 - carry * 0.12, -0.3 + carry * 0.08)


func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var key := "%s|%.2f" % [color.to_html(), roughness]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	_mats[key] = m
	return m


static func _glow(color: Color) -> StandardMaterial3D:
	var key := "g|%s" % color.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[key] = m
	return m
