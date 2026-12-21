class_name CharacterModel
extends Node3D
## Third-person player figure: a chunky toy soldier made of rounded blocks,
## with a round head, a helmet and a jersey in the team colour. Every pose is
## computed from the player's state each frame (stride from distance travelled,
## lean from speed, crouch, slide, aim pitch) and the arms are solved to reach
## the gun, so there are no animation clips to author and nothing that can fall
## out of sync with the simulation. Heights follow the server's hitboxes.

const THIGH := 0.39
const SHIN := 0.39
const UPPER_ARM := 0.32
const FOREARM := 0.32
const SPINE_Y := 0.06 # above the hips
const HEAD_Y := 0.76 # above the spine
const SHOULDER_Y := 0.49 # above the spine
const SHOULDER_X := 0.325
const STRIDE := 1.9 # metres per full walk cycle
## How far the chest turns away from the gun side when shouldering a long gun.
const LONG_GUN_TWIST := -0.5

const SKIN_TONES: Array[Color] = [
	Color(0.8, 0.59, 0.43), Color(0.71, 0.5, 0.34), Color(0.61, 0.41, 0.27),
	Color(0.47, 0.31, 0.2), Color(0.33, 0.21, 0.14),
]

var team := 0
var look := 0
var weapon_id := -1

var _hips: Node3D
var _spine: Node3D
var _chest: Node3D
var _head: Node3D
var _aim_pivot: Node3D
var _gun_mount: Node3D
var _gun: Node3D
var _legs: Array[Node3D] = [] # [left thigh, right thigh]
var _shins: Array[Node3D] = []
var _arms: Array[Node3D] = [] # [left, right] upper arms
var _fores: Array[Node3D] = []
var _flash: MeshInstance3D
var _tag: Label3D

var _phase := 0.0
var _last_pos := Vector3.ZERO
var _has_last := false
var _dead_t := -1.0
var _flash_t := 0.0
var _lean := Vector2.ZERO
var _twist := 0.0
# Where the gun sits and where the hands go, set per weapon.
var _long_gun := true
var _mount_rest := Vector3(0.12, -0.06, -0.4)
var _grip := Vector3(0.0, -0.05, 0.03)
var _support := Vector3(-0.01, 0.0, 0.0)
var _support_want := 0.4 # metres ahead of the grip
var _support_min := 0.2

static var _mats := {}
static var _eye_mesh: SphereMesh


## `p_look` picks the skin tone; pass the player's id so everyone sees the same.
func _init(p_team := 0, p_look := 0) -> void:
	team = p_team
	look = p_look


static func skin_color(p_look: int) -> Color:
	return SKIN_TONES[posmod(p_look * 7919 + (p_look >> 4), SKIN_TONES.size())]


## Shared by the figure and by the first-person arms of the same player.
static func skin_material(p_look: int) -> StandardMaterial3D:
	var color := skin_color(p_look)
	var key := "skin|%s" % color.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	# Skin seen edge-on (a first-person forearm) would otherwise mirror the sky.
	m.metallic_specular = 0.08
	_mats[key] = m
	return m


func _ready() -> void:
	var team_col := NetConfig.TEAM_COLORS[team]
	var jersey := _mat(team_col.darkened(0.08), 0.75)
	var helmet := _mat(team_col.darkened(0.42), 0.55)
	var trousers := _mat(Color(0.25, 0.26, 0.3).lerp(team_col.darkened(0.6), 0.25), 0.85)
	var dark := _mat(Color(0.13, 0.14, 0.16), 0.8)
	var skin := skin_material(look)

	_hips = Node3D.new()
	_hips.position.y = Hitbox.head_y(0.0) - SPINE_Y - HEAD_Y
	add_child(_hips)
	_part(_hips, RoundMesh.box(Vector3(0.48, 0.17, 0.25), 0.05, 1), Vector3(0.0, 0.01, 0.0), dark) # belt

	_spine = Node3D.new()
	_spine.position.y = SPINE_Y
	_hips.add_child(_spine)
	_chest = Node3D.new()
	_spine.add_child(_chest)
	_part(_chest, RoundMesh.box(Vector3(0.52, 0.63, 0.27), 0.07, 2), Vector3(0.0, 0.295, 0.0), jersey)
	_part(_spine, RoundMesh.cylinder(0.07, 0.1, 0.0, 0.0, 10, 1), Vector3(0.0, 0.61, 0.0), skin) # neck

	_head = Node3D.new()
	_head.position.y = HEAD_Y
	_spine.add_child(_head)
	_part(_head, RoundMesh.cylinder(0.15, 0.3, 0.075, 0.075, 16, 3), Vector3.ZERO, skin)
	_part(_head, RoundMesh.cylinder(0.164, 0.145, 0.1, 0.012, 16, 3), Vector3(0.0, 0.108, 0.0), helmet)
	_part(_head, RoundMesh.cylinder(0.174, 0.032, 0.014, 0.014, 16, 1), Vector3(0.0, 0.048, 0.0), helmet) # rim
	if _eye_mesh == null:
		_eye_mesh = SphereMesh.new()
		_eye_mesh.radius = 0.021
		_eye_mesh.height = 0.05
		_eye_mesh.radial_segments = 8
		_eye_mesh.rings = 4
	for side in [-1.0, 1.0]:
		var around: float = asin(0.052 / 0.15) * side
		var eye := _part(_head, _eye_mesh, Vector3(sin(around) * 0.148, -0.025, -cos(around) * 0.148), dark)
		eye.rotation.y = -around
		eye.scale.z = 0.35
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eye.visibility_range_end = 45.0 # too small to see past this

	# The gun turns with aim pitch; the arms hang from the chest and reach for it.
	_aim_pivot = Node3D.new()
	_aim_pivot.position.y = SHOULDER_Y
	_spine.add_child(_aim_pivot)
	_gun_mount = Node3D.new()
	_gun_mount.position = _mount_rest
	_aim_pivot.add_child(_gun_mount)
	for side in 2:
		var arm := Node3D.new()
		_spine.add_child(arm)
		_part(arm, RoundMesh.box(Vector3(0.14, UPPER_ARM + 0.11, 0.145), 0.05, 1), Vector3(0.0, -UPPER_ARM * 0.5 + 0.015, 0.0), jersey)
		var fore := Node3D.new()
		_spine.add_child(fore)
		_part(fore, RoundMesh.box(Vector3(0.125, FOREARM + 0.09, 0.13), 0.05, 1), Vector3(0.0, -FOREARM * 0.5 - 0.005, 0.0), skin)
		_arms.append(arm)
		_fores.append(fore)

	for side in [-1.0, 1.0]:
		var thigh := Node3D.new()
		thigh.position = Vector3(0.125 * side, 0.0, 0.0)
		_hips.add_child(thigh)
		_part(thigh, RoundMesh.box(Vector3(0.225, THIGH + 0.1, 0.23), 0.055, 1), Vector3(0.0, -THIGH * 0.5, 0.0), trousers)
		var shin := Node3D.new()
		shin.position = Vector3(0.0, -THIGH, 0.0)
		thigh.add_child(shin)
		_part(shin, RoundMesh.box(Vector3(0.215, SHIN + 0.04, 0.22), 0.055, 1), Vector3(0.0, -SHIN * 0.5 + 0.03, 0.0), trousers)
		_part(shin, RoundMesh.box(Vector3(0.23, 0.12, 0.31), 0.05, 1), Vector3(0.0, -SHIN + 0.06, -0.04), dark) # boot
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
	_pose_arms()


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
	var def := WeaponDB.get_def(id)
	_gun = GunBuilder.build(def)
	_gun_mount.add_child(_gun)
	var muzzle := _gun.get_node_or_null("Muzzle") as Node3D
	if muzzle:
		_flash.position = muzzle.position + Vector3(0.0, 0.0, -0.1)

	# Long guns sit with the butt against the chest and the other hand under
	# the fore-end; pistols are held out in front with both hands on the grip.
	_long_gun = def.stock_length > 0.0
	var body_front := def.body_size.z - 0.09
	if _long_gun:
		_mount_rest = Vector3(0.12, -0.06, -(0.09 + def.stock_length) - 0.07)
		_support = Vector3(-0.012, def.body_size.y * 0.1 - 0.035, 0.0)
		var tube := def.mag_dims.z > def.mag_dims.y * 2.0
		_support_min = 0.12 if tube else body_front * 0.42 + def.mag_dims.z * 0.5 + 0.07
		_support_want = body_front + (def.barrel_length * 0.22 if def.barrel_length > 0.2 else -0.06)
	else:
		_mount_rest = Vector3(0.03, -0.01, -0.54)
		_support = Vector3(-0.035, -0.075, 0.03)
		_support_min = 0.0
		_support_want = 0.0
	_gun_mount.position = _mount_rest
	_twist = LONG_GUN_TWIST if _long_gun else 0.0
	_pose_arms()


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
	var slide := c if sliding else 0.0
	var swing := clampf(speed / 5.0, 0.0, 1.3) * (0.0 if sliding or not on_floor else 1.0)
	var bob := absf(sin(_phase)) * 0.035 * swing * (1.0 - c)
	var sprinting := flags & PlayerState.F_SPRINTING != 0

	# Lean: the hips tip with speed and in a slide; the spine adds a share of
	# the aim pitch and bends forward into a crouch. Positive leans back.
	var hips_lean := -_lean.y * 0.5 + 0.5 * slide
	var spine_lean := clampf(pitch * 0.15, -0.2, 0.2) - _lean.y * 0.5 - 0.55 * slide - 0.3 * c * (1.0 - slide)
	# Whatever the lean, the hips go wherever keeps the head on the server's
	# head hitbox, so the head you see is the head you can hit.
	var up := SPINE_Y * cos(hips_lean) + HEAD_Y * cos(hips_lean + spine_lean)
	var back := SPINE_Y * sin(hips_lean) + HEAD_Y * sin(hips_lean + spine_lean)
	var hip_y := Hitbox.head_y(c) - up
	_hips.position = Vector3(0.0, hip_y - bob, clampf(-back, -0.26, 0.26))
	_hips.rotation = Vector3(hips_lean, 0.0, -_lean.x)

	# Crouching folds the legs by exactly enough to keep the feet on the
	# ground: shins slant back, thighs come forward to make up the height.
	var shin_back := c * 0.9
	var fold := acos(clampf((hip_y - SHIN * cos(shin_back)) / THIGH, -1.0, 1.0))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var s := sin(_phase + (PI if i == 1 else 0.0))
		var thigh_x := s * 0.62 * swing * (1.0 - 0.45 * c) + fold
		var knee := maxf(-s, 0.0) * 0.9 * swing + 0.08 * (1.0 - c) + fold + shin_back
		if mantling:
			thigh_x = 1.2 if i == 0 else 0.2
			knee = 1.4 if i == 0 else 0.3
		elif not on_floor and not sliding:
			thigh_x = lerpf(0.35 + 0.2 * side, thigh_x, c)
			knee = lerpf(0.7, knee, c)
		# Slide: one leg out along the ground, the other knee up.
		thigh_x = lerpf(thigh_x, 0.95 if i == 0 else 1.4, slide)
		knee = lerpf(knee, 0.15 if i == 0 else 1.7, slide)
		# The thighs hang from the hips, so take the hips' own tilt back out.
		_legs[i].rotation.x = thigh_x - hips_lean * (1.0 - slide)
		_shins[i].rotation.x = -knee

	# The gun and the head take the rest of the aim pitch.
	_spine.rotation = Vector3(spine_lean, 0.0, 0.0)
	_head.rotation.x = pitch * 0.5 - spine_lean - hips_lean
	_aim_pivot.rotation.x = pitch - spine_lean - hips_lean
	var carry := 0.0
	if sprinting:
		carry = 0.55 + sin(_phase * 2.0) * 0.06
	elif flags & PlayerState.F_RELOADING != 0:
		carry = 0.35
	_gun_mount.rotation = Vector3(-carry, carry * 0.9, 0.0)
	_gun_mount.position = _mount_rest + Vector3(-carry * 0.1, -carry * 0.12, carry * 0.08)
	var twist := LONG_GUN_TWIST * (0.4 if sprinting else 1.0) if _long_gun else 0.0
	_twist = lerpf(_twist, twist, minf(delta * 10.0, 1.0))
	_pose_arms()


## Turn the chest and bend both arms so the hands land on the gun.
func _pose_arms() -> void:
	if _arms.is_empty():
		return
	_chest.rotation.y = _twist
	var turn := Basis(Vector3.UP, _twist)
	var gun := _aim_pivot.transform * _gun_mount.transform
	var left := turn * Vector3(-SHOULDER_X, SHOULDER_Y, 0.0)
	var right := turn * Vector3(SHOULDER_X, SHOULDER_Y, 0.0)
	_reach(1, right, gun * _grip, Vector3(0.3, -1.0, 0.3))

	# The other hand goes as far forward under the gun as the arm reaches.
	var origin := gun * _support
	var along := gun.basis * Vector3.FORWARD
	var rel := origin - left
	var b := along.dot(rel)
	var limit := (UPPER_ARM + FOREARM) * 0.96
	var disc := b * b - (rel.length_squared() - limit * limit)
	var far := -b + sqrt(disc) if disc > 0.0 else _support_min
	_reach(0, left, origin + along * clampf(far, _support_min, maxf(_support_want, _support_min)), Vector3(-0.3, -1.0, 0.2))


## Two-bone reach: put the hand at `target`, bending the elbow towards `pole`.
func _reach(i: int, shoulder: Vector3, target: Vector3, pole: Vector3) -> void:
	var to := target - shoulder
	var dist := clampf(to.length(), 0.05, UPPER_ARM + FOREARM - 0.004)
	var dir := to.normalized() if to.length_squared() > 0.000001 else Vector3.DOWN
	var along := (UPPER_ARM * UPPER_ARM - FOREARM * FOREARM + dist * dist) / (2.0 * dist)
	var out := sqrt(maxf(UPPER_ARM * UPPER_ARM - along * along, 0.0))
	var bend := pole - dir * pole.dot(dir)
	bend = bend.normalized() if bend.length_squared() > 0.000001 else Vector3.BACK
	var elbow := shoulder + dir * along + bend * out
	var hinge := dir.cross(bend).normalized() # the axis the elbow bends around
	_arms[i].transform = Transform3D(_limb_basis(elbow - shoulder, hinge), shoulder)
	_fores[i].transform = Transform3D(_limb_basis(shoulder + dir * dist - elbow, hinge), elbow)


## A basis whose -Y runs along `down`, keeping X on the given hinge axis.
static func _limb_basis(down: Vector3, hinge: Vector3) -> Basis:
	var y := -down.normalized()
	var z := hinge.cross(y).normalized()
	return Basis(y.cross(z), y, z)


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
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
