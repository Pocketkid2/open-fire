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

var client: GameClient

var _tracer_nodes: Array[MeshInstance3D] = []
var _tracer_free: Array[int] = []
var _live: Array = [] # [Projectile, node index, visual offset]
var _puffs: Array[CPUParticles3D] = []
var _puff_i := 0
var _marks: Array[MeshInstance3D] = []
var _mark_i := 0
var _tracer_mat: StandardMaterial3D
var _enabled := true


func _ready() -> void:
	_enabled = MapBase.is_visual()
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


## Show one of each effect at `at` so their shaders are compiled before the
## first real shot needs them. Call `end_prewarm` a few frames later.
func prewarm(at: Vector3) -> void:
	if not _enabled:
		return
	_tracer_nodes[0].global_position = at
	_tracer_nodes[0].visible = true
	_marks[0].global_position = at + Vector3(0.4, 0.0, 0.0)
	_marks[0].visible = true
	puff(at + Vector3(-0.4, 0.0, 0.0), Vector3.UP, Color.WHITE)


func end_prewarm() -> void:
	if not _enabled:
		return
	_marks[0].visible = false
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
	var idx: int = _tracer_free.pop_back()
	_live.append([b, idx, visual_from - ev.origin])


func _process(delta: float) -> void:
	if not _enabled or _live.is_empty():
		return
	var i := 0
	while i < _live.size():
		var entry: Array = _live[i]
		var b: Projectile = entry[0]
		var node := _tracer_nodes[entry[1]]
		var offset: Vector3 = entry[2]
		b.advance(delta)
		var from := b.seg_from
		var to := b.seg_to
		var seg := from.distance_to(to)
		var stop := seg
		var hit_normal := Vector3.ZERO
		var hit_player := false
		if not b.dead:
			var world := client.probe.ray(from, to)
			if not world.is_empty():
				stop = from.distance_to(world.position)
				hit_normal = world.normal
				b.dead = true
			for p: ClientPlayer in client.players.values():
				if p.pid == b.owner or p.team == b.team or not p.alive or p.pid == client.my_pid:
					continue
				var t := Hitbox.test(p.pos, p.crouch_t, from, to)
				if t >= 0.0 and t < stop:
					stop = t
					hit_player = true
					b.dead = true
		b.distance += stop
		if b.dead:
			if seg > 0.0001 and (hit_player or hit_normal != Vector3.ZERO):
				var at := from + (to - from) / seg * stop
				if hit_player:
					puff(at, (from - to).normalized(), Color(1.0, 0.95, 0.8), 1.4)
				else:
					puff(at, hit_normal, Color(0.78, 0.74, 0.68), 1.0)
					mark(at, hit_normal)
			node.visible = false
			_tracer_free.append(entry[1])
			_live[i] = _live[_live.size() - 1]
			_live.pop_back()
			continue
		# Draw a streak ending at the bullet, sliding from the muzzle onto the true path.
		var blend := 1.0 - clampf(b.distance / 10.0, 0.0, 1.0)
		var head := to + offset * blend
		var dir := b.vel.normalized()
		var length := clampf(b.distance, 0.3, clampf(b.vel.length() * 0.011, 1.2, 8.0))
		node.visible = b.distance > 0.8
		node.global_position = head - dir * length * 0.5
		var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT
		node.global_transform.basis = Basis.looking_at(dir, up).scaled(Vector3(1.0, 1.0, length))
		i += 1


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
