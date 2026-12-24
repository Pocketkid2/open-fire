class_name SpentCases
extends Node3D
## Empty cases: out of the side of a gun, down to the floor, a hop or two, and then
## they lie there for a while.
##
## Each kind of case is one MultiMesh, so however many lie about they cost one draw
## call, and one that has come to rest costs nothing more. They only have to look
## right: where the floor is and how far off the next wall is gets asked once, as a
## case leaves the gun.

const MOST := 48 ## of each kind; for one more the oldest goes
const LIES := 9.0 ## seconds from leaving the gun until it is gone
const GOES := 0.3 ## of those for shrinking away at the end
const GRAVITY := 9.8
const SEEN_FROM := 24.0 ## metres: other players' are not worth it from further off
## How one is thrown, along the gun's own axes (right, up, back), and what it turns
## by, a second. Each a little differently.
const PUSH := Vector3(2.3, 1.55, 0.5)
const SPIN := Vector3(4.0, 17.0, 5.0)

var probe: MoveProbe
var on := true ## nothing to be seen without a screen

var _kinds := {} # mesh -> [MultiMeshInstance3D, Array of Spent]
var _later: Array = [] # [seconds left, weapon, what knows where its port is]
var _rng := RandomNumberGenerator.new()


## One of them.
class Spent:
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var turned := Basis.IDENTITY
	var spin := Vector3.ZERO
	var ground := -INF ## how low its middle can get
	var room := INF ## metres to go until it meets a wall
	var age := 0.0
	var hops := 0
	var still := false

	func step(delta: float) -> void:
		vel.y -= GRAVITY * delta
		pos += vel * delta
		room -= Vector2(vel.x, vel.z).length() * delta
		if room < 0.0:
			vel = Vector3(vel.x * -0.3, vel.y, vel.z * -0.3)
			room = INF
		turned = Basis(spin.normalized(), spin.length() * delta) * turned
		if pos.y > ground or vel.y >= 0.0:
			return
		pos.y = ground
		if hops == 2 or vel.y > -0.8:
			# On its side, the way it was pointing.
			still = true
			var along := Vector3(turned.z.x, 0.0, turned.z.z)
			turned = Basis.looking_at(along.normalized() if along.length() > 0.05 else Vector3.RIGHT)
			return
		hops += 1
		vel = Vector3(vel.x * 0.45, vel.y * -0.33, vel.z * 0.45)
		spin *= 0.6

	func at() -> Transform3D:
		return Transform3D(turned.scaled(Vector3.ONE * clampf((LIES - age) / GOES, 0.0, 1.0)), pos)


## `def` throws one out at `port`, with its holder moving at `vel`.
func throw(def: WeaponDef, port: Transform3D, vel := Vector3.ZERO) -> void:
	var mesh := GunBuilder.spent_case(def) if on else null
	if mesh == null:
		return
	if not _kinds.has(mesh):
		_kinds[mesh] = [_many(mesh), []]
	var all: Array = _kinds[mesh][1]
	if all.size() >= MOST:
		var oldest := 0
		for i in all.size():
			if all[i].age > all[oldest].age:
				oldest = i
		_remove(mesh, oldest)
	var gun := port.basis.orthonormalized()
	var c := Spent.new()
	c.pos = port.origin
	c.vel = vel + gun * (PUSH * Vector3(_rng.randf_range(0.8, 1.2), _rng.randf_range(0.75, 1.2), _rng.randf_range(-0.2, 1.8)))
	c.turned = gun
	c.spin = gun * (SPIN * Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(0.6, 1.3), _rng.randf_range(-1.0, 1.0)))
	_look_ahead(c, mesh.get_aabb().size.x * 0.5)
	all.append(c)
	_show(mesh)
	_place(mesh, all.size() - 1)


## The same for somebody else's gun, if one can see it from here. A bolt or a pump
## takes a moment to be worked. `holder` has a port_transform(def).
func throw_from(holder: Node3D, def: WeaponDef) -> void:
	var cam := get_viewport().get_camera_3d() if on else null
	if not def.throws_cases() or cam == null or cam.global_position.distance_squared_to(holder.global_position) > SEEN_FROM * SEEN_FROM:
		return
	_later.append([Viewmodel.throws_after(def), def, holder])


func clear() -> void:
	for mesh: Mesh in _kinds:
		_kinds[mesh][1].clear()
		_show(mesh)


## How many of them there are, moving or not.
func count() -> int:
	var n := 0
	for mesh: Mesh in _kinds:
		n += _kinds[mesh][1].size()
	return n


func _process(delta: float) -> void:
	for i in range(_later.size() - 1, -1, -1):
		var wait: Array = _later[i]
		wait[0] -= delta
		if wait[0] <= 0.0:
			_later.remove_at(i)
			if is_instance_valid(wait[2]) and wait[2].visible:
				throw(wait[1], wait[2].port_transform(wait[1]))
	step(delta)


func step(delta: float) -> void:
	for mesh: Mesh in _kinds:
		var all: Array = _kinds[mesh][1]
		for i in range(all.size() - 1, -1, -1):
			var c: Spent = all[i]
			c.age += delta
			if c.age >= LIES:
				_remove(mesh, i)
				continue
			if not c.still:
				c.step(minf(delta, 0.05))
			elif c.age < LIES - GOES:
				continue
			_place(mesh, i)


## Find the floor under where `c` comes down, and a wall on the way there.
func _look_ahead(c: Spent, thick: float) -> void:
	if probe == null:
		return
	var way := Vector3(c.vel.x, 0.0, c.vel.z) * 0.6
	var wall := probe.ray(c.pos, c.pos + way) if way.length() > 0.01 else {}
	if not wall.is_empty():
		c.room = maxf(c.pos.distance_to(wall.position) - 0.05, 0.0)
		way = way.normalized() * c.room
	var below := probe.ray(c.pos + way, c.pos + way + Vector3(0.0, -8.0, 0.0))
	if not below.is_empty():
		c.ground = below.position.y + thick


func _many(mesh: Mesh) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = MOST
	many.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	node.visible = false
	add_child(node)
	return node


func _place(mesh: Mesh, i: int) -> void:
	_kinds[mesh][0].multimesh.set_instance_transform(i, _kinds[mesh][1][i].at())


func _show(mesh: Mesh) -> void:
	var node: MultiMeshInstance3D = _kinds[mesh][0]
	node.multimesh.visible_instance_count = _kinds[mesh][1].size()
	node.visible = not _kinds[mesh][1].is_empty()


## The last one takes its place, so that those that are left stay together.
func _remove(mesh: Mesh, i: int) -> void:
	var all: Array = _kinds[mesh][1]
	var last: Spent = all.pop_back()
	if i < all.size():
		all[i] = last
		_place(mesh, i)
	_show(mesh)
