extends SceneTree
## Measures what fallen bodies and dropped guns cost the physics engine.
##   godot --headless --fixed-fps 15 --path . --script tests/ragdoll_bench.gd
## --fixed-fps 15 makes every frame run four 60 Hz physics ticks back to back,
## so the time between two ticks in the same frame is the cost of one tick:
## scripts, the physics step and the bookkeeping around it.

const COUNTS: Array[int] = [0, 1, 2, 4, 8, 16, 32]
const FALL_TICKS := 150 # 2.5 s: everything is in the air or tumbling
const WATCH_TICKS := 270 # bodies clear themselves away after 9 s, so stop short of that

var _map: MapBase
var _frame := 0
var _last_frame := -1
var _last_usec := 0
var _samples: PackedFloat64Array = []
var _first_in_frame := false
var _mark_usec := 0
var _after_mark := -1.0


func _initialize() -> void:
	WeaponDB.load_all()
	_map = MapDB.instantiate(MapDB.DEFAULT)
	root.add_child(_map)
	physics_frame.connect(_on_tick)
	process_frame.connect(func() -> void: _frame += 1)
	_run.call_deferred()


func _on_tick() -> void:
	var now := Time.get_ticks_usec()
	_first_in_frame = _last_frame != _frame
	if _last_frame == _frame:
		_samples.append(float(now - _last_usec))
		if _mark_usec > 0:
			_after_mark = float(now - _mark_usec)
	_mark_usec = 0
	_last_frame = _frame
	_last_usec = now


func _ticks(n: int) -> Array:
	_samples.clear()
	for i in n:
		await physics_frame
	var sum := 0.0
	var worst := 0.0
	for s in _samples:
		sum += s
		worst = maxf(worst, s)
	return [sum / maxf(_samples.size(), 1.0), worst]


func _run() -> void:
	for i in 30:
		await physics_frame
	print("bodies  build each   first tick   falling avg / worst later tick   settled avg   all still after")
	var base := 0.0
	for count in COUNTS:
		var made: Array[Node] = []
		var build_usec := 0
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		# Start on the first tick of a frame, so the tick the bodies appear in
		# is followed by another in the same frame and can be timed.
		await physics_frame
		while not _first_in_frame:
			await physics_frame
		for i in count:
			var pos := Vector3(-34.0 + (i % 8) * 1.5, 0.0, -4.0 + (i / 8) * 2.0)
			var yaw := rng.randf() * TAU
			var dir := Basis(Vector3.UP, yaw) * Vector3.FORWARD
			var speed := [0.0, 5.0, 8.0, 0.0][i % 4] as float
			var weapon := i % WeaponDB.defs.size()
			var m := CharacterModel.new(i % 2, i)
			root.add_child(m)
			m.set_weapon(weapon, WeaponDB.default_mods(weapon))
			for step in 10:
				m.apply(1.0 / 60.0, pos, dir * speed, yaw, 0.0, PlayerState.F_ALIVE | PlayerState.F_ON_FLOOR, 0.0, true)
			var t0 := Time.get_ticks_usec()
			var rag := Ragdoll.new()
			root.add_child(rag)
			rag.build(m, dir * speed, Vector3(rng.randf_range(-3.0, 3.0), 0.6, rng.randf_range(-3.0, 3.0)), i % 3 == 0)
			var gun := DroppedGun.new()
			gun.drop_id = 1
			root.add_child(gun)
			gun.build(WeaponDB.get_def(weapon), m.gun_transform(), dir * speed)
			build_usec += Time.get_ticks_usec() - t0
			m.free()
			made.append(rag)
			made.append(gun)
		_after_mark = -1.0
		_mark_usec = Time.get_ticks_usec()
		await physics_frame
		var first := _after_mark
		var fall: Array = await _ticks(FALL_TICKS)
		# How long until nothing is moving any more.
		var still_at := -1
		for t in WATCH_TICKS:
			await physics_frame
			if still_at < 0 and Ragdoll.awake_bodies == 0:
				still_at = FALL_TICKS + t
		var rest: Array = await _ticks(60)
		if count == 0:
			base = fall[0]
		print("%5d   %7.0f us   %7.0f us   %7.0f us / %5.0f us (+%.0f us)   %7.0f us   %s" % [
			count, build_usec / maxf(count, 1.0), first, fall[0], fall[1], fall[0] - base, rest[0],
			"%.1f s" % (still_at / 60.0) if still_at >= 0 else "not within %.0f s" % ((FALL_TICKS + WATCH_TICKS) / 60.0)])
		for n in made:
			if is_instance_valid(n):
				n.free()
		for i in 10:
			await physics_frame
	quit()
