class_name Fx
extends Node3D
## Bullet tracers, impact puffs and bullet marks. Everything is pooled, so a
## firefight allocates nothing.
##
## Tracers are cosmetic copies of the real bullets: they fly the same ballistic
## path at the same speed, so what you see leave the barrel matches what the
## server is simulating.

const MAX_TRACERS := 96
const MAX_PUFFS := 24
const MAX_MARKS := 64
const MAX_BLASTS := 4
const BLAST_FLASH := 0.24 ## seconds the flash of one lasts
const FLASH_REACH := 3.0 ## metres it gets
const BLAST_BURN := 1.6 ## and its fire, by when the last of it has cooled
const FLAMES := 26 ## lumps of fire in one
const FLAMES_REACH := 3.1 ## metres the fastest of them get
## One that sets the place on fire has more of it: this many lumps go along the
## ground, to cover all that is about to burn, and this many up, each so big for
## every metre of its radius.
const FLAMES_ALONG := 56
const FLAMES_UP := 30
const FLAMES_SIZE := 0.36
const FLAMES_MOST := FLAMES_ALONG + FLAMES_UP
const MAX_SHATTERS := 6 ## windows breaking at once
const MAX_SHARDS := 180 ## pieces per window
const SHARD := 0.24 ## metres: about how big a piece of a small window is
const SHATTER_LIFE := 7.0 ## seconds the pieces lie there

var client: GameClient
var brass: SpentCases ## the empties

var _tracer_nodes: Array[MeshInstance3D] = []
var _tracer_free: Array[int] = []
var _live: Array = [] # [Projectile, node index, visual offset]
var _puffs: Array[CPUParticles3D] = []
var _puff_i := 0
var _marks: Array[MeshInstance3D] = []
var _mark_i := 0
var _tracer_mat: StandardMaterial3D
var _enabled := true
var _blasts: Array = [] # [flash, its material, debris, smoke, scorch, age, size, white, fire, its material]
var _blast_i := 0
var _shatters: Array = [] # [MultiMeshInstance3D, its material, age]
var _shatter_i := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_enabled = MapBase.is_visual()
	brass = SpentCases.new()
	brass.on = _enabled
	brass.probe = client.probe if client else null
	add_child(brass)
	if not _enabled:
		return
	_tracer_mat = StandardMaterial3D.new()
	_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mat.albedo_color = Color(1.0, 0.88, 0.6)
	var tracer_mesh := BoxMesh.new()
	tracer_mesh.size = Vector3(0.018, 0.018, 1.0)
	for i in MAX_TRACERS:
		var mi := MeshInstance3D.new()
		mi.mesh = tracer_mesh
		mi.material_override = _tracer_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_tracer_nodes.append(mi)
		_tracer_free.append(i)

	var chip := BoxMesh.new()
	chip.size = Vector3(0.035, 0.035, 0.035)
	var chip_mat := StandardMaterial3D.new()
	chip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chip_mat.vertex_color_use_as_albedo = true
	chip.material = chip_mat
	for i in MAX_PUFFS:
		var p := CPUParticles3D.new()
		p.mesh = chip
		p.emitting = false
		p.one_shot = true
		p.amount = 7
		p.lifetime = 0.38
		p.explosiveness = 1.0
		p.spread = 42.0
		p.initial_velocity_min = 1.6
		p.initial_velocity_max = 4.2
		p.gravity = Vector3(0.0, -11.0, 0.0)
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.2
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_puffs.append(p)

	var mark_mesh := BoxMesh.new()
	mark_mesh.size = Vector3(0.07, 0.07, 0.012)
	var mark_mat := StandardMaterial3D.new()
	mark_mat.albedo_color = Color(0.09, 0.09, 0.1)
	mark_mat.roughness = 1.0
	for i in MAX_MARKS:
		var m := MeshInstance3D.new()
		m.mesh = mark_mesh
		m.material_override = mark_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_marks.append(m)
	_build_blasts()
	_build_shatters()


func _build_blasts() -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 14
	ball.rings = 7
	var chunk := BoxMesh.new()
	chunk.size = Vector3(0.07, 0.07, 0.07)
	var chunk_mat := StandardMaterial3D.new()
	chunk_mat.albedo_color = Color(0.16, 0.15, 0.14)
	chunk_mat.roughness = 1.0
	chunk.material = chunk_mat
	var cloud := SphereMesh.new()
	cloud.radius = 0.5
	cloud.height = 1.0
	cloud.radial_segments = 8
	cloud.rings = 4
	var cloud_mat := StandardMaterial3D.new()
	cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_mat.vertex_color_use_as_albedo = true
	cloud.material = cloud_mat
	# Thin while the fire is out ahead of it, and lit by that.
	var fade := Gradient.new()
	fade.set_color(0, Color(0.6, 0.34, 0.16, 0.1))
	fade.set_color(1, Color(0.4, 0.39, 0.38, 0.0))
	fade.add_point(0.3, Color(0.3, 0.27, 0.25, 0.5))
	var lump := SphereMesh.new()
	lump.radius = 1.0
	lump.height = 2.0
	lump.radial_segments = 8
	lump.rings = 4
	var burn := CylinderMesh.new()
	burn.top_radius = 1.25
	burn.bottom_radius = 1.25
	burn.height = 0.012
	burn.radial_segments = 14
	burn.rings = 0
	var burn_mat := StandardMaterial3D.new()
	burn_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burn_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	burn_mat.albedo_color = Color(0.05, 0.05, 0.05, 0.5)
	for i in MAX_BLASTS:
		var fire_mat := StandardMaterial3D.new()
		fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fire_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fire_mat.albedo_color = Color(1.0, 0.75, 0.35)
		var fireball := MeshInstance3D.new()
		fireball.mesh = ball
		fireball.material_override = fire_mat
		fireball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fireball.visible = false
		add_child(fireball)
		var debris := CPUParticles3D.new()
		debris.mesh = chunk
		debris.emitting = false
		debris.one_shot = true
		debris.amount = 34
		debris.lifetime = 1.0
		debris.explosiveness = 1.0
		debris.direction = Vector3.UP
		debris.spread = 80.0
		debris.initial_velocity_min = 4.0
		debris.initial_velocity_max = 13.0
		debris.gravity = Vector3(0.0, -16.0, 0.0)
		debris.scale_amount_min = 0.5
		debris.scale_amount_max = 1.6
		debris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(debris)
		var smoke := CPUParticles3D.new()
		smoke.mesh = cloud
		smoke.emitting = false
		smoke.one_shot = true
		smoke.amount = 12
		smoke.lifetime = 1.7
		smoke.explosiveness = 0.9
		smoke.direction = Vector3.UP
		smoke.spread = 75.0
		smoke.initial_velocity_min = 0.6
		smoke.initial_velocity_max = 4.0
		smoke.damping_min = 2.0
		smoke.damping_max = 2.6
		smoke.gravity = Vector3(0.0, 0.7, 0.0)
		smoke.scale_amount_min = 1.0
		smoke.scale_amount_max = 2.3
		smoke.color_ramp = fade
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(smoke)
		var scorch := MeshInstance3D.new()
		scorch.mesh = burn
		scorch.material_override = burn_mat
		scorch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scorch.visible = false
		add_child(scorch)
		var flames := MultiMesh.new()
		flames.transform_format = MultiMesh.TRANSFORM_3D
		flames.use_custom_data = true
		flames.mesh = lump
		flames.instance_count = FLAMES_MOST
		for k in FLAMES_MOST:
			flames.set_instance_transform(k, Transform3D.IDENTITY)
		var burning := ShaderMaterial.new()
		burning.shader = preload("res://client/fx/fireball.gdshader")
		var fire := MultiMeshInstance3D.new()
		fire.multimesh = flames
		fire.material_override = burning
		fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fire.custom_aabb = AABB(Vector3.ONE * -7.0, Vector3.ONE * 14.0)
		fire.visible = false
		add_child(fire)
		_blasts.append([fireball, fire_mat, debris, smoke, scorch, 99.0, 1.0, false, fire, burning])


## A grenade going off at `at`: a flash, fire, debris, smoke and a scorch mark on
## whatever floor is just below. `size` is 1 for the frag grenade's.
func explosion(at: Vector3, size := 1.0) -> void:
	_burst(at, size, false)


## One that sets everything within `radius` metres on fire. All of that is in its
## flames from the start.
func firebomb(at: Vector3, radius: float) -> void:
	_burst(at, radius * 1.1 / FLASH_REACH, false, radius)


## One that only makes light: a white ball of it, no debris, nothing burnt.
func flash(at: Vector3) -> void:
	_burst(at, 0.6, true)


## The smoke or the fire one leaves behind.
func zone(z: Zone) -> void:
	if _enabled:
		add_child(ZoneLook.new(client, z))


func _burst(at: Vector3, size: float, white: bool, burns := 0.0) -> void:
	if not _enabled:
		return
	var blast: Array = _blasts[_blast_i]
	_blast_i = (_blast_i + 1) % MAX_BLASTS
	var centre := at + Vector3(0.0, 0.25, 0.0)
	var fireball: MeshInstance3D = blast[0]
	fireball.global_position = centre
	fireball.scale = Vector3.ONE * 0.4
	fireball.visible = true
	blast[5] = 0.0
	blast[6] = size
	blast[7] = white
	for k in [2, 3]:
		if white and k == 2:
			continue
		var parts: CPUParticles3D = blast[k]
		parts.global_position = centre
		parts.scale = Vector3.ONE * size
		parts.restart()
		parts.emitting = true
	var scorch: MeshInstance3D = blast[4]
	var fire: MultiMeshInstance3D = blast[8]
	fire.visible = not white
	if white:
		scorch.visible = false
		return
	fire.global_position = centre
	blast[9].set_shader_parameter("age", 0.0)
	blast[9].set_shader_parameter("size", FLAMES_SIZE * burns if burns > 0.0 else size)
	var lumps := FLAMES_MOST if burns > 0.0 else FLAMES
	fire.multimesh.visible_instance_count = lumps
	for k in lumps:
		var way := _burning_way(centre, k, burns) if burns > 0.0 else _flame_way(centre, k, size)
		fire.multimesh.set_instance_custom_data(k, Color(way.x, way.y, way.z, _rng.randf()))
	var floor_hit := client.probe.ray(at + Vector3(0.0, 0.3, 0.0), at + Vector3(0.0, -0.9, 0.0)) if client and client.probe else {}
	scorch.visible = not floor_hit.is_empty()
	if scorch.visible:
		var n: Vector3 = floor_hit.normal
		var hit_pos: Vector3 = floor_hit.position
		var side := n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.FORWARD).normalized()
		scorch.global_transform = Transform3D(Basis(side, n, side.cross(n)), hit_pos + n * 0.012)


## Where lump `k` of a blast's fire gets to from `centre`: evenly to all sides, more
## up than down, along a floor or a wall that is in the way and never through one.
func _flame_way(centre: Vector3, k: int, size: float) -> Vector3:
	var y := 1.0 - 1.45 * (k + 0.5) / FLAMES
	return _blown(centre, _heading(k, y), FLAMES_REACH * size * sqrt(_rng.randf_range(0.03, 1.0)), 0.3 * size)


## The same for one that leaves everything within `radius` burning: the first of
## them lie evenly all over that, right out to its edge, and the rest go up.
func _burning_way(centre: Vector3, k: int, radius: float) -> Vector3:
	if k < FLAMES_ALONG:
		return _blown(centre, _heading(k, 0.0, 0.1), radius * sqrt((k + 1.0) / FLAMES_ALONG), 0.3)
	return _blown(centre, _heading(k, 1.0 - 0.8 * (k - FLAMES_ALONG + 0.5) / FLAMES_UP), radius * sqrt(_rng.randf_range(0.1, 1.0)), 0.3)


## Where the `k`th of many goes, so that they go evenly to all sides. `y` is how
## much of it is upwards.
func _heading(k: int, y: float, untidy := 0.35) -> Vector3:
	var turn := k * 2.39996 + _rng.randf_range(-untidy, untidy)
	return Vector3(cos(turn) * sqrt(1.0 - y * y), y, sin(turn) * sqrt(1.0 - y * y))


## `far` metres from `centre` along `dir`, but staying `gap` from what is in the way.
func _blown(centre: Vector3, dir: Vector3, far: float, gap: float) -> Vector3:
	if client == null or client.probe == null:
		return dir * far
	for i in 2:
		var hit := client.probe.ray(centre, centre + dir * (far + gap))
		if hit.is_empty():
			return dir * far
		var room := maxf(centre.distance_to(hit.position) - gap, 0.0)
		if room > far * 0.5 or i == 1:
			return dir * minf(room, far)
		dir = (dir.slide(hit.normal) + hit.normal * 0.12).normalized()
	return dir * far


func _step_blasts(delta: float) -> void:
	for blast: Array in _blasts:
		var age: float = blast[5]
		if age > BLAST_BURN:
			continue
		age += delta
		blast[5] = age
		blast[9].set_shader_parameter("age", age)
		if age > BLAST_BURN:
			blast[8].visible = false
		var fireball: MeshInstance3D = blast[0]
		var u := clampf(age / BLAST_FLASH, 0.0, 1.0)
		fireball.visible = u < 1.0
		# Out fast, then thinning to nothing.
		fireball.scale = Vector3.ONE * lerpf(0.4, FLASH_REACH, 1.0 - (1.0 - u) * (1.0 - u)) * float(blast[6])
		var mat: StandardMaterial3D = blast[1]
		mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0 - u) if blast[7] else Color(1.0, lerpf(0.85, 0.4, u), lerpf(0.55, 0.1, u), (1.0 - u) * 0.9)


func _build_shatters() -> void:
	# One triangle. Every piece of glass is this, stretched to its own shape.
	var verts := PackedVector3Array([Vector3(-1.0 / 3.0, -1.0 / 3.0, 0.0), Vector3(2.0 / 3.0, -1.0 / 3.0, 0.0), Vector3(-1.0 / 3.0, 2.0 / 3.0, 0.0)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	var shard := ArrayMesh.new()
	shard.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for i in MAX_SHATTERS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = shard
		mm.instance_count = MAX_SHARDS
		mm.visible_instance_count = 0
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://client/fx/shatter.gdshader")
		mat.set_shader_parameter("life", SHATTER_LIFE)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_shatters.append([mi, mat, 99.0])


## `pane` breaking where something hit it at `at`, travelling along `along`.
## The pane is cut into triangles exactly where it stood and each is let go
## with its own push: hard next to the hit, hardly at all far from it, those
## last. The shader then does all the falling (see shatter.gdshader).
func shatter(pane: GlassPane, at: Vector3, along: Vector3) -> void:
	if not _enabled:
		return
	var tint := Color(0.38, 0.64, 0.95) if pane.tint == GlassPane.CLEAR else pane.tint.lightened(0.25)
	_shatter_at(pane.position, pane.along(), pane.up(), pane.normal(), pane.width(), pane.size.y, pane.lean, tint, at, along)


func _shatter_at(centre: Vector3, u: Vector3, v: Vector3, n: Vector3, width: float, height: float, lean: Vector2, tint: Color, at: Vector3, along: Vector3) -> void:
	var slot: Array = _shatters[_shatter_i]
	_shatter_i = (_shatter_i + 1) % MAX_SHATTERS
	var mi: MultiMeshInstance3D = slot[0]
	var mat: ShaderMaterial = slot[1]
	var mm := mi.multimesh
	var cell := maxf(SHARD, sqrt(width * height * 2.0 / MAX_SHARDS))
	var nx := maxi(int(width / cell), 2)
	var ny := maxi(int(height / cell), 2)
	while nx * ny * 2 > MAX_SHARDS:
		if nx > ny:
			nx -= 1
		else:
			ny -= 1
	# Corners of the pieces: a grid with everything but the rim pushed about.
	var pts := PackedVector2Array()
	for j in ny + 1:
		for i in nx + 1:
			var p := Vector2((float(i) / nx - 0.5) * width, (float(j) / ny - 0.5) * height)
			if i > 0 and i < nx:
				p.x += _rng.randf_range(-0.38, 0.38) * width / nx
			if j > 0 and j < ny:
				p.y += _rng.randf_range(-0.38, 0.38) * height / ny
			p.x += (p.y / height + 0.5) * lerpf(lean.x, lean.y, float(i) / nx)
			pts.append(p)
	var push := along.normalized() if along.length_squared() > 0.0001 else n
	var hit := Vector2((at - centre).dot(u), (at - centre).dot(v))
	var count := 0
	for j in ny:
		for i in nx:
			var a := pts[j * (nx + 1) + i]
			var b := pts[j * (nx + 1) + i + 1]
			var c := pts[(j + 1) * (nx + 1) + i + 1]
			var d := pts[(j + 1) * (nx + 1) + i]
			var tris: Array = [[a, b, c], [a, c, d]] if _rng.randf() < 0.5 else [[b, c, d], [b, d, a]]
			for tri: Array in tris:
				var p0: Vector2 = tri[0]
				var e1: Vector2 = tri[1] - p0
				var e2: Vector2 = tri[2] - p0
				var mid := p0 + (e1 + e2) / 3.0
				var away := mid - hit
				var far := away.length()
				var near := exp(-far * 1.7)
				var vel := push * (1.0 + 6.5 * near * _rng.randf_range(0.5, 1.2))
				vel += n * _rng.randf_range(-0.7, 0.7)
				vel += (u * away.x + v * away.y) / maxf(far, 0.05) * _rng.randf_range(0.2, 1.6) * (0.3 + near)
				var wait := minf(far * 0.055, 0.26) * _rng.randf_range(0.5, 1.1)
				mm.set_instance_transform(count, Transform3D(
						Basis(u * e1.x + v * e1.y, u * e2.x + v * e2.y, n),
						centre + u * mid.x + v * mid.y))
				mm.set_instance_custom_data(count, Color(vel.x, vel.y, vel.z, wait))
				count += 1
	mm.visible_instance_count = count
	mat.set_shader_parameter("tint", tint)
	# Pieces come to rest on whatever is below each side of the window.
	var low := centre + Vector3(0.0, -height * 0.5 + 0.1, 0.0)
	for side: float in [1.0, -1.0]:
		var from := low + n * side * 0.75
		var ground := low.y - 30.0
		if client and client.probe:
			var below := client.probe.ray(from, from + Vector3(0.0, -30.0, 0.0))
			if not below.is_empty():
				ground = below.position.y
		mat.set_shader_parameter("ground_front" if side > 0.0 else "ground_back", ground)
	mat.set_shader_parameter("front", n)
	mat.set_shader_parameter("age", 0.0)
	mi.custom_aabb = AABB(centre - Vector3(10.0, 12.0, 10.0), Vector3(20.0, 16.0, 20.0))
	mi.visible = true
	slot[2] = 0.0


func _step_shatters(delta: float) -> void:
	for slot: Array in _shatters:
		var age: float = slot[2]
		if age > SHATTER_LIFE:
			continue
		age += delta
		slot[2] = age
		var mi: MultiMeshInstance3D = slot[0]
		if age > SHATTER_LIFE:
			mi.visible = false
		else:
			slot[1].set_shader_parameter("age", age)


## Show one of each effect at `at` so their shaders are compiled before the
## first real shot needs them. Call `end_prewarm` a few frames later.
func prewarm(at: Vector3) -> void:
	if not _enabled:
		return
	_warm_zones(at)
	explosion(at + Vector3(0.0, 0.6, 0.0))
	_blasts[0][4].global_position = at + Vector3(0.0, -0.4, 0.0)
	_blasts[0][4].visible = true
	_blast_i = 0
	_shatter_at(at, Vector3.RIGHT, Vector3.UP, Vector3.BACK, 0.8, 0.5, Vector2.ZERO, Color(0.38, 0.64, 0.95), at, Vector3.FORWARD)
	_shatter_i = 0
	brass.throw(WeaponDB.get_def(WeaponDB.primaries[0]), Transform3D(Basis.IDENTITY, at))
	_tracer_nodes[0].global_position = at
	_tracer_nodes[0].visible = true
	_marks[0].global_position = at + Vector3(0.4, 0.0, 0.0)
	_marks[0].visible = true
	puff(at + Vector3(-0.4, 0.0, 0.0), Vector3.UP, Color.WHITE)


## A little of smoke and of fire, for as long as that takes.
func _warm_zones(at: Vector3) -> void:
	for smoke: bool in [true, false]:
		var z := Zone.new()
		z.smoke = smoke
		z.weapon = WeaponDB.grenade_id
		z.spots = PackedVector3Array([at + Vector3(0.9 if smoke else -0.9, 0.0, 0.0)])
		z.sizes = PackedFloat32Array([0.2])
		z.age = 40
		var look := ZoneLook.new(client, z)
		look.set_process(false)
		add_child(look)
		get_tree().create_timer(0.3).timeout.connect(look.queue_free)


func end_prewarm() -> void:
	if not _enabled:
		return
	_marks[0].visible = false
	_blasts[0][4].visible = false
	_shatters[0][0].visible = false
	_shatters[0][2] = 99.0
	brass.clear()
	# Slot 0 may have gone to a real bullet in the meantime; leave that alone.
	if _tracer_free.has(0):
		_tracer_nodes[0].visible = false


## Start a cosmetic bullet. `visual_from` is where it should appear to leave
## from (the muzzle); the true path starts at the shooter's eye, and the tracer
## blends from one to the other over its first few metres.
func tracer(ev: ShotEvent, owner_pid: int, team: int, visual_from: Vector3) -> void:
	if not _enabled or _tracer_free.is_empty():
		return
	var b := Projectile.from_shot(ev, owner_pid, team, 0.0)
	if client.shot_report != null and owner_pid == client.my_pid:
		client.shot_report.follow(b)
	var idx: int = _tracer_free.pop_back()
	_live.append([b, idx, visual_from - ev.origin])


func _process(delta: float) -> void:
	if not _enabled:
		return
	_step_blasts(delta)
	_step_shatters(delta)
	if _live.is_empty():
		return
	var i := 0
	while i < _live.size():
		var entry: Array = _live[i]
		var b: Projectile = entry[0]
		var node := _tracer_nodes[entry[1]]
		var offset: Vector3 = entry[2]
		b.advance(delta)
		if not b.dead:
			while _hit_next(b):
				pass
		if b.dead:
			node.visible = false
			_tracer_free.append(entry[1])
			_live[i] = _live[_live.size() - 1]
			_live.pop_back()
			continue
		# Draw a streak ending at the bullet, sliding from the muzzle onto the true path.
		var blend := 1.0 - clampf(b.distance / 10.0, 0.0, 1.0)
		var head := b.pos + offset * blend
		var dir := b.vel.normalized()
		var length := clampf(b.distance, 0.3, clampf(b.vel.length() * 0.011, 1.2, 8.0))
		node.visible = b.distance > 0.8
		node.global_position = head - dir * length * 0.5
		node.global_transform.basis = streak_basis(dir, length)
		i += 1


## The same walk through whatever is in the way as GameServer._hit_next(), for
## show: chips and a mark where a bullet meets a wall, and where it comes out if
## it can. Returns true if it got through and there may be more.
func _hit_next(b: Projectile) -> bool:
	var from := b.seg_from
	var to := b.seg_to
	var seg := from.distance_to(to)
	if seg < 0.0001:
		return false
	var dir := (to - from) / seg
	var stop := seg
	var world := client.probe.ray(from, to)
	if not world.is_empty():
		stop = from.distance_to(world.position)
	var victim: ClientPlayer = null
	for p: ClientPlayer in client.players.values():
		if p.pid == b.owner or p.team == b.team or not p.alive or p.pid == client.my_pid or b.passed.has(p.pid):
			continue
		var t := Hitbox.test(p.pos, p.crouch_t, from, to, p.yaw, p.lie_tilt)
		if t >= 0.0 and t < stop:
			stop = t
			victim = p
	var at := from + dir * stop
	if not client.map.panes.is_empty():
		for found: Array in client.probe.glass_between(from, at):
			client.shatter(found[0].index, found[1], b.vel)
			return b.through_glass(from.distance_to(found[1]), found[0])
	if victim != null:
		puff(at, -dir, Color(1.0, 0.95, 0.8), 1.4)
		b.passed.append(victim.pid)
		var thick := Hitbox.depth(victim.pos, victim.crouch_t, at, dir, victim.yaw, victim.lie_tilt)
		b.note(Surface.BODY, thick, Surface.cost(Surface.BODY, thick), stop)
		return b.go_through(stop, 0.0, Surface.cost(Surface.BODY, thick))
	if not world.is_empty():
		var material := Surface.of(world.collider, world.shape)
		puff(at, world.normal, Surface.DUST[material], 1.0)
		mark(at, world.normal)
		var solid := client.probe.through(world, dir, b.momentum())
		b.note(material, solid.x, solid.y, stop)
		if not b.go_through(stop, solid.x, solid.y):
			return false
		# More comes out behind than flew off in front.
		puff(b.seg_from, client.probe.exit_normal, Surface.DUST[material], 1.3)
		mark(b.seg_from, client.probe.exit_normal)
		return true
	b.distance += seg
	return false


## Orientation for a tracer `length` metres long flying along `dir`: the
## mesh's own long axis (z) points along the flight and only that axis is
## stretched. (Basis.scaled() would stretch along the world's z instead, which
## made every tracer not flying north or south short and fat.)
static func streak_basis(dir: Vector3, length: float) -> Basis:
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT
	return Basis.looking_at(dir, up) * Basis.from_scale(Vector3(1.0, 1.0, length))


func puff(at: Vector3, normal: Vector3, color: Color, strength := 1.0) -> void:
	if not _enabled:
		return
	var p := _puffs[_puff_i]
	_puff_i = (_puff_i + 1) % MAX_PUFFS
	p.global_position = at + normal * 0.02
	p.direction = normal
	p.color = color
	p.initial_velocity_max = 4.2 * strength
	p.restart()
	p.emitting = true


func mark(at: Vector3, normal: Vector3) -> void:
	if not _enabled:
		return
	var m := _marks[_mark_i]
	_mark_i = (_mark_i + 1) % MAX_MARKS
	m.visible = true
	var up := Vector3.UP if absf(normal.y) < 0.99 else Vector3.RIGHT
	m.global_transform = Transform3D(Basis.looking_at(normal, up), at + normal * 0.004)
