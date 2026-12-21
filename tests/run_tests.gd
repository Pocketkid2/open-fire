extends SceneTree
## Headless simulation tests. Run with:
##   godot --headless --path . --script tests/run_tests.gd
## Exit code is the number of failed checks.

const DT := NetConfig.TICK_DT

var _failed := 0
var _passed := 0
var _map: MapBase
var _probe: MoveProbe


func _initialize() -> void:
	Engine.physics_ticks_per_second = NetConfig.TICK_RATE
	WeaponDB.load_all()
	_map = MapDB.instantiate(MapDB.DEFAULT)
	root.add_child(_map)
	_probe = MoveProbe.new()
	root.add_child(_probe)
	_run.call_deferred()


func _run() -> void:
	# Let the physics and navigation servers pick up the new world.
	for i in 4:
		await physics_frame
	_test_rng()
	_test_hitboxes()
	_test_weapons()
	_test_standing()
	_test_walk_and_sprint()
	_test_wall()
	_test_ramp()
	_test_steps()
	_test_jump()
	_test_slide()
	_test_mantle()
	_test_crouch_headroom()
	_test_determinism()
	_test_serialization()
	_test_navigation()
	print("\n%d passed, %d failed" % [_passed, _failed])
	quit(_failed)


# ---------------------------------------------------------------- helpers

func check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
		print("  ok    ", what)
	else:
		_failed += 1
		print("  FAIL  ", what)


func near(a: float, b: float, tol: float) -> bool:
	return absf(a - b) <= tol


func make_state(pos: Vector3, yaw_deg := -90.0) -> PlayerState:
	var st := PlayerState.new()
	PlayerSim.spawn(st, pos, deg_to_rad(yaw_deg), WeaponDB.primaries[0], WeaponDB.sidearms[0])
	st.equip_left = 0.0
	return st


func make_cmd(st: PlayerState, forward := 0, strafe := 0, buttons := 0) -> InputCmd:
	var c := InputCmd.new()
	c.yaw = st.yaw
	c.pitch = st.pitch
	c.move_y = forward
	c.move_x = strafe
	c.buttons = buttons
	return c


func run(st: PlayerState, ticks: int, forward := 0, strafe := 0, buttons := 0, shots: Array = []) -> void:
	for i in ticks:
		var c := make_cmd(st, forward, strafe, buttons)
		c.seq = i
		PlayerSim.step(st, c, _probe, DT, 0, shots)


func hspeed(st: PlayerState) -> float:
	return Vector2(st.vel.x, st.vel.z).length()


# ---------------------------------------------------------------- tests

func _test_rng() -> void:
	print("rng")
	check(DetRng.hash3(1, 2, 3) == DetRng.hash3(1, 2, 3), "hash is stable")
	check(DetRng.hash3(1, 2, 3) != DetRng.hash3(1, 2, 4), "hash varies with input")
	var sum := Vector3.ZERO
	var max_angle := 0.0
	for i in 2000:
		var d := DetRng.cone(0.0, 0.0, deg_to_rad(2.0), DetRng.hash3(7, i, 0))
		sum += d
		max_angle = maxf(max_angle, rad_to_deg(d.angle_to(Vector3.FORWARD)))
	check(max_angle <= 2.001, "spread stays inside the cone (max %.3f deg)" % max_angle)
	check((sum / 2000.0).normalized().angle_to(Vector3.FORWARD) < deg_to_rad(0.1), "spread is centred")


func _test_hitboxes() -> void:
	print("hitboxes")
	var feet := Vector3(10, 0, 5)
	var t := Hitbox.test(feet, 0.0, feet + Vector3(0, 1.6, -20), feet + Vector3(0, 1.6, 20))
	check(t > 19.0 and t < 20.0 and Hitbox.hit_zone == Hitbox.ZONE_HEAD, "head hit at head height")
	t = Hitbox.test(feet, 0.0, feet + Vector3(-20, 1.2, 0), feet + Vector3(20, 1.2, 0))
	check(t > 19.0 and Hitbox.hit_zone == Hitbox.ZONE_TORSO, "torso hit at chest height")
	t = Hitbox.test(feet, 0.0, feet + Vector3(-20, 0.4, 0), feet + Vector3(20, 0.4, 0))
	check(t > 19.0 and Hitbox.hit_zone == Hitbox.ZONE_LEGS, "legs hit at shin height")
	t = Hitbox.test(feet, 0.0, feet + Vector3(-20, 1.6, 0.5), feet + Vector3(20, 1.6, 0.5))
	check(t < 0.0, "shot past the ear misses")
	t = Hitbox.test(feet, 0.0, feet + Vector3(-20, 2.0, 0), feet + Vector3(20, 2.0, 0))
	check(t < 0.0, "shot over the head misses")
	t = Hitbox.test(feet, 1.0, feet + Vector3(-20, 1.6, 0), feet + Vector3(20, 1.6, 0))
	check(t < 0.0, "crouching ducks a head-height shot")
	t = Hitbox.test(feet, 0.0, feet + Vector3(-20, 1.2, 0), feet + Vector3(-5, 1.2, 0))
	check(t < 0.0, "segment that stops short misses")
	t = Hitbox.test(feet, 0.0, feet + Vector3(0, 10, 0), feet + Vector3(0, -1, 0))
	check(t >= 0.0 and Hitbox.hit_zone == Hitbox.ZONE_HEAD, "shot from straight above hits the head")
	# The head is the head from every side and all the way down to the chin.
	for h in [1.47, 1.55, 1.7, 1.8]:
		for ang in 8:
			var from := feet + Vector3(cos(ang * TAU / 8.0), 0.0, sin(ang * TAU / 8.0)) * 20.0 + Vector3(0.0, h, 0.0)
			t = Hitbox.test(feet, 0.0, from, feet + Vector3(0.0, h, 0.0))
			if t < 0.0 or Hitbox.hit_zone != Hitbox.ZONE_HEAD:
				check(false, "head hit at height %.2f from direction %d" % [h, ang])
	check(true, "the whole head counts as the head from every side")
	t = Hitbox.test(feet, 0.0, feet + Vector3(20, 1.4, 0), feet + Vector3(-20, 1.4, 0))
	check(t > 19.0 and Hitbox.hit_zone == Hitbox.ZONE_TORSO, "shot just under the chin is a torso hit")
	t = Hitbox.test(feet, 0.0, feet + Vector3(20, 1.45, 0.27), feet + Vector3(-20, 1.45, 0.27))
	check(t < 0.0, "shot over the shoulder misses")
	t = Hitbox.test(feet, 1.0, feet + Vector3(20, 0.95, 0), feet + Vector3(-20, 0.95, 0))
	check(t > 19.0 and Hitbox.hit_zone == Hitbox.ZONE_HEAD, "crouched head is hit at its own height")
	t = Hitbox.test(feet, 1.0, feet + Vector3(20, 0.6, 0), feet + Vector3(-20, 0.6, 0))
	check(t > 19.0 and Hitbox.hit_zone == Hitbox.ZONE_TORSO, "crouched torso is hit below the head")
	# A steep shot down through the chest and out is not a headshot.
	t = Hitbox.test(feet, 0.0, feet + Vector3(0.2, 1.3, -3.0), feet + Vector3(0.2, 1.1, 3.0))
	check(t >= 0.0 and Hitbox.hit_zone == Hitbox.ZONE_TORSO, "chest shot stays a torso hit")


## A fresh spawn can top up straight away; a reload from empty chambers a
## round out of the new magazine, and a second reload replaces that round.
func _test_chamber(def: WeaponDef) -> void:
	var st := make_state(Vector3(-46, 0, 0))
	run(st, 40)
	var shots: Array = []
	check(st.ammo() == def.mag_size, "spawns with a full magazine (%d)" % st.ammo())
	PlayerSim.step(st, make_cmd(st, 0, 0, InputCmd.RELOAD), _probe, DT, 0, shots)
	check(st.reload_left > 0.0 and not WeaponSim.reload_chambers(st), "can reload without having fired, with no round to chamber")
	run(st, int(def.reload_time * 60.0) + 2)
	check(st.ammo() == def.mag_size + 1 and st.reserve() == def.reserve - 1, "topping up costs one round from the reserve")
	# Run dry: the automatic reload has to chamber a round.
	st.set_ammo(1)
	run(st, 3, 0, 0, InputCmd.FIRE, shots)
	run(st, 20)
	check(st.ammo() == 0 and WeaponSim.reload_chambers(st), "a reload from empty chambers a round")
	run(st, int(def.reload_time * 60.0) + 2)
	check(st.ammo() == def.mag_size, "a reload from empty ends at the magazine size (%d)" % st.ammo())
	PlayerSim.step(st, make_cmd(st, 0, 0, InputCmd.RELOAD), _probe, DT, 0, shots)
	check(st.reload_left > 0.0, "can reload again straight after")
	run(st, int(def.reload_time * 60.0) + 2)
	check(st.ammo() == def.mag_size + 1, "the second reload gets the extra round (%d)" % st.ammo())
	# With one round left in reserve, a top-up takes just that round.
	st.set_ammo(def.mag_size - 5)
	st.set_reserve(1)
	PlayerSim.step(st, make_cmd(st, 0, 0, InputCmd.RELOAD), _probe, DT, 0, shots)
	run(st, int(def.reload_time * 60.0) + 2)
	check(st.ammo() == def.mag_size - 4 and st.reserve() == 0, "a reload never takes more than the reserve holds")


func _test_weapons() -> void:
	print("weapons")
	check(WeaponDB.defs.size() >= 2, "weapon definitions loaded (%d)" % WeaponDB.defs.size())
	var carbine := WeaponDB.get_def(WeaponDB.primaries[0])
	var st := make_state(Vector3(-46, 0, 0))
	run(st, 5)
	var shots: Array = []
	run(st, 60, 0, 0, InputCmd.FIRE, shots)
	var expected := carbine.rpm / 60.0
	check(absf(shots.size() - expected) <= 1.0, "%s fires %d shots in 1 s (expect %.1f)" % [carbine.display_name, shots.size(), expected])
	check(st.ammo() == carbine.mag_size - shots.size(), "ammo drops one per shot")
	# Tap reload and wait it out.
	var c := make_cmd(st, 0, 0, InputCmd.RELOAD)
	PlayerSim.step(st, c, _probe, DT, 0, shots)
	check(st.reload_left > 0.0, "reload starts")
	var before := shots.size()
	run(st, 30, 0, 0, InputCmd.FIRE, shots)
	check(shots.size() == before, "cannot fire while reloading")
	run(st, int(carbine.reload_time * 60.0) + 2)
	check(st.ammo() == carbine.mag_size + 1, "reload with a round chambered gives a full magazine plus one (%d)" % st.ammo())
	var reserve_before := st.reserve()
	c = make_cmd(st, 0, 0, InputCmd.RELOAD)
	PlayerSim.step(st, c, _probe, DT, 0, shots)
	check(st.reload_left == 0.0 and st.reserve() == reserve_before, "cannot reload a gun that is already full plus one")
	_test_chamber(carbine)
	# Switch to the sidearm: semi-auto fires once per press.
	c = make_cmd(st, 0, 0, InputCmd.SLOT_B)
	PlayerSim.step(st, c, _probe, DT, 0, shots)
	check(st.slot == 1 and st.equip_left > 0.0, "switching weapons starts an equip delay")
	run(st, 40)
	shots.clear()
	run(st, 30, 0, 0, InputCmd.FIRE, shots)
	check(shots.size() == 1, "semi-auto fires once while the trigger is held (%d)" % shots.size())
	# Sprinting blocks firing.
	c = make_cmd(st, 0, 0, InputCmd.SLOT_A)
	PlayerSim.step(st, c, _probe, DT, 0, shots)
	run(st, 60, 127, 0, InputCmd.SPRINT)
	check(st.sprint_t > 0.9, "sprint pose reached")
	shots.clear()
	# Empty the magazine and check the automatic reload.
	run(st, 400, 0, 0, InputCmd.FIRE, shots)
	check(shots.size() > carbine.mag_size, "auto-reloads when the magazine runs dry (%d shots)" % shots.size())


func _test_standing() -> void:
	print("standing")
	var st := make_state(Vector3(-46, 0.5, 0))
	run(st, 60)
	check(st.on_floor, "settles on the floor")
	check(near(st.pos.y, 0.0, 0.02), "feet rest at ground level (y=%.4f)" % st.pos.y)
	var p := st.pos
	run(st, 120)
	check(st.pos.distance_to(p) < 0.001, "does not drift while idle")


func _test_walk_and_sprint() -> void:
	print("walk / sprint")
	var st := make_state(Vector3(-46, 0, 0))
	run(st, 10)
	var x0 := st.pos.x
	run(st, 60, 127)
	check(near(hspeed(st), PlayerMotor.WALK_SPEED, 0.05), "walk speed %.2f m/s" % hspeed(st))
	check(st.pos.x - x0 > 4.0, "walks forward (+%.2f m)" % (st.pos.x - x0))
	run(st, 30, 127, 0, InputCmd.SPRINT)
	check(near(hspeed(st), PlayerMotor.SPRINT_SPEED, 0.05), "sprint speed %.2f m/s" % hspeed(st))
	run(st, 30)
	check(hspeed(st) < 0.01, "stops when input is released")
	st = make_state(Vector3(-46, 0, 0))
	run(st, 60, 127, 127)
	check(near(hspeed(st), PlayerMotor.WALK_SPEED, 0.05), "diagonal movement is not faster (%.2f)" % hspeed(st))
	st = make_state(Vector3(-46, 0, 0))
	run(st, 60, 127, 0, InputCmd.CROUCH)
	check(near(hspeed(st), PlayerMotor.CROUCH_SPEED, 0.05) and st.crouched, "crouch-walk speed %.2f m/s" % hspeed(st))
	check(near(st.eye_height(), PlayerMotor.EYE_CROUCH, 0.01), "eye height lowers when crouched")


func _test_wall() -> void:
	print("walls")
	# Walk east from spawn straight into the base wall at x = -38.3.
	var st := make_state(Vector3(-44, 0, -14))
	run(st, 180, 127)
	var limit := -38.3 - PlayerMotor.RADIUS
	check(st.pos.x <= limit + 0.01 and st.pos.x > limit - 0.05, "stops flush against a wall (x=%.3f, wall face %.3f)" % [st.pos.x, limit])
	# Push diagonally: should slide along it.
	var z0 := st.pos.z
	run(st, 60, 127, 127)
	check(absf(st.pos.z - z0) > 2.0, "slides along a wall when pushing diagonally (%.2f m)" % absf(st.pos.z - z0))
	check(st.pos.x <= limit + 0.01, "does not leak through while sliding")
	# Push into the corner formed by the base wall and the map boundary.
	st = make_state(Vector3(-49, 0, -31))
	st.yaw = deg_to_rad(135.0)
	run(st, 240, 127)
	check(st.pos.x > -51.0 and st.pos.z > -33.0, "an inside corner holds (%.2f, %.2f)" % [st.pos.x, st.pos.z])
	check(st.on_floor, "still grounded in the corner")


func _test_ramp() -> void:
	print("ramps")
	var st := make_state(Vector3(-19, 0, 0))
	var min_speed := 99.0
	var grounded_all := true
	for i in 150:
		run(st, 1, 127)
		if i > 20:
			min_speed = minf(min_speed, hspeed(st))
			grounded_all = grounded_all and st.on_floor
	check(near(st.pos.y, 1.2, 0.03), "climbs the dock ramp to y=1.2 (y=%.3f)" % st.pos.y)
	check(min_speed > PlayerMotor.WALK_SPEED - 0.3, "keeps speed on the slope (min %.2f)" % min_speed)
	check(grounded_all, "stays grounded all the way up")
	# And back down without leaving the ground.
	st.yaw = deg_to_rad(90.0)
	grounded_all = true
	for i in 150:
		run(st, 1, 127)
		grounded_all = grounded_all and st.on_floor
	check(near(st.pos.y, 0.0, 0.03) and grounded_all, "walks back down glued to the ramp (y=%.3f)" % st.pos.y)
	# Standing still on a slope must not creep.
	st = make_state(Vector3(-13, 0.6, 0))
	run(st, 60)
	var p := st.pos
	run(st, 120)
	check(st.pos.distance_to(p) < 0.001 and st.on_floor, "does not creep down a slope while idle")


func _test_steps() -> void:
	print("steps")
	var st := make_state(Vector3(0, 0, 11), 0.0)
	run(st, 120, 127)
	check(near(st.pos.y, 1.2, 0.03), "walks up two 0.4 m steps onto the dock (y=%.3f)" % st.pos.y)
	# A 1 m crate is too tall to step onto.
	st = make_state(Vector3(-9, 0, 13.5), 0.0)
	run(st, 120, 127)
	check(st.pos.y < 0.1, "does not step up a 1 m crate (y=%.3f)" % st.pos.y)


func _test_jump() -> void:
	print("jump")
	var st := make_state(Vector3(-46, 0, 0))
	run(st, 10)
	var c := make_cmd(st, 0, 0, InputCmd.JUMP)
	PlayerSim.step(st, c, _probe, DT, 0, [])
	var apex := 0.0
	var air_ticks := 1
	while not st.on_floor and air_ticks < 200:
		run(st, 1, 0, 0, InputCmd.JUMP)
		apex = maxf(apex, st.pos.y)
		air_ticks += 1
	var expect := PlayerMotor.JUMP_SPEED * PlayerMotor.JUMP_SPEED / (2.0 * PlayerMotor.GRAVITY)
	check(near(apex, expect, 0.08), "jump apex %.2f m (expect %.2f)" % [apex, expect])
	check(near(st.pos.y, 0.0, 0.02), "lands back on the ground")
	run(st, 20, 0, 0, InputCmd.JUMP)
	check(st.on_floor, "holding jump does not bunny-hop")
	# Jump onto a 1 m crate.
	st = make_state(Vector3(-9, 0, 13.5), 0.0)
	run(st, 12, 127)
	c = make_cmd(st, 127, 0, InputCmd.JUMP)
	PlayerSim.step(st, c, _probe, DT, 0, [])
	run(st, 60, 127)
	check(st.pos.y > 0.9 or st.pos.z < 10.0, "can jump onto or over a 1 m crate (y=%.2f z=%.2f)" % [st.pos.y, st.pos.z])


func _test_slide() -> void:
	print("slide")
	var st := make_state(Vector3(-46, 0, -28))
	run(st, 40, 127, 0, InputCmd.SPRINT)
	var x0 := st.pos.x
	run(st, 1, 127, 0, InputCmd.SPRINT | InputCmd.CROUCH)
	check(st.sliding, "crouching at a sprint starts a slide")
	check(hspeed(st) > PlayerMotor.SPRINT_SPEED + 1.0, "slide gives a speed boost (%.2f m/s)" % hspeed(st))
	var ticks := 1
	while st.sliding and ticks < 300:
		run(st, 1, 127, 0, InputCmd.SPRINT | InputCmd.CROUCH)
		ticks += 1
	check(not st.sliding and st.crouched, "slide ends in a crouch after %.2f s" % (ticks * DT))
	check(st.pos.x - x0 > 4.0, "slide covers ground (%.2f m)" % (st.pos.x - x0))
	# No slide from a walk.
	st = make_state(Vector3(-46, 0, -28))
	run(st, 40, 127)
	run(st, 1, 127, 0, InputCmd.CROUCH)
	check(not st.sliding, "walking does not slide")


func _test_mantle() -> void:
	print("mantle")
	# The mustard container at (-22, 1.3, 6) is 2.6 m tall: too high to jump, low enough to mantle.
	var st := make_state(Vector3(-22, 0, 8.2), 0.0)
	run(st, 5)
	var c := make_cmd(st, 127, 0, InputCmd.JUMP)
	PlayerSim.step(st, c, _probe, DT, 0, [])
	var mantled := false
	for i in 120:
		run(st, 1, 127, 0, InputCmd.JUMP)
		if st.mantle_left > 0.0:
			mantled = true
		elif mantled:
			break
	check(mantled, "jumping at a 2.6 m container starts a mantle")
	run(st, 20)
	check(near(st.pos.y, 2.6, 0.05) and st.on_floor, "ends standing on top (y=%.3f)" % st.pos.y)
	# The stacked containers at (-12, y, -27) are 5.2 m: too tall.
	st = make_state(Vector3(-12, 0, -24.8), 180.0)
	run(st, 5)
	c = make_cmd(st, 127, 0, InputCmd.JUMP)
	PlayerSim.step(st, c, _probe, DT, 0, [])
	run(st, 120, 127, 0, InputCmd.JUMP)
	check(st.pos.y < 0.1, "cannot mantle a 5.2 m stack (y=%.3f)" % st.pos.y)


func _test_crouch_headroom() -> void:
	print("headroom")
	# Under the office ramp the ceiling gets low. Crouch in, release, and stay crouched.
	var st := make_state(Vector3(-19, 0, 14.6), 90.0)
	run(st, 90, 127, 0, InputCmd.CROUCH)
	check(st.crouched, "crouch-walks under the ramp (x=%.2f)" % st.pos.x)
	var stuck_x := st.pos.x
	run(st, 30)
	var ceiling := (-17.0 - st.pos.x) / 9.0 * 3.5 - 0.3
	if ceiling < PlayerMotor.STAND_HEIGHT:
		check(st.crouched, "stays crouched where the ceiling is %.2f m" % ceiling)
	else:
		check(not st.crouched, "stands where there is room (%.2f m)" % ceiling)
	check(near(st.pos.x, stuck_x, 0.2), "holds position")


func _test_determinism() -> void:
	print("determinism")
	var script: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var buttons := 0
	var fwd := 127
	var strafe := 0
	var yaw := deg_to_rad(-90.0)
	for i in 900:
		if i % 20 == 0:
			buttons = 0
			if rng.randf() < 0.5:
				buttons |= InputCmd.SPRINT
			if rng.randf() < 0.25:
				buttons |= InputCmd.CROUCH
			if rng.randf() < 0.3:
				buttons |= InputCmd.JUMP
			if rng.randf() < 0.3:
				buttons |= InputCmd.FIRE
			fwd = [127, 127, 127, 0, -127][rng.randi() % 5]
			strafe = [0, 0, 127, -127][rng.randi() % 4]
		yaw += rng.randf_range(-0.03, 0.03)
		var c := InputCmd.new()
		c.seq = i
		c.buttons = buttons
		c.move_y = fwd
		c.move_x = strafe
		c.yaw = yaw
		c.quantize()
		script.append(c)

	var a := make_state(Vector3(-44, 0, 2))
	var b := make_state(Vector3(-44, 0, 2))
	var snapshot: PlayerState
	var shots_a: Array = []
	var shots_b: Array = []
	for i in script.size():
		PlayerSim.step(a, script[i], _probe, DT, 3, shots_a)
		if i == 449:
			snapshot = a.clone()
	for c in script:
		PlayerSim.step(b, c, _probe, DT, 3, shots_b)
	check(a.pos == b.pos and a.vel == b.vel, "same inputs give bit-identical results")
	check(shots_a.size() == shots_b.size() and shots_a.size() > 0, "same shots fired (%d)" % shots_a.size())
	var same_dirs := true
	for i in shots_a.size():
		same_dirs = same_dirs and shots_a[i].dir == shots_b[i].dir
	check(same_dirs, "same spread on every shot")
	# Rewind to a mid-run copy and replay: this is exactly what reconciliation does.
	var r := snapshot.clone()
	for i in range(450, script.size()):
		PlayerSim.step(r, script[i], _probe, DT, 3, [])
	check(r.pos == a.pos and r.vel == a.vel and r.ammo() == a.ammo(), "rewind and replay lands on the same state")
	check(a.pos.distance_to(Vector3(-44, 0, 2)) > 3.0, "the scripted run actually went somewhere (%.1f m)" % a.pos.distance_to(Vector3(-44, 0, 2)))
	check(a.pos.y > -1.0 and absf(a.pos.x) < 51.0 and absf(a.pos.z) < 33.0, "and stayed inside the map")


func _test_serialization() -> void:
	print("serialization")
	var st := make_state(Vector3(-44, 0, 2))
	run(st, 50, 127, 127, InputCmd.SPRINT | InputCmd.FIRE)
	var w := StreamPeerBuffer.new()
	st.write(w)
	var r := StreamPeerBuffer.new()
	r.data_array = w.data_array
	var back := PlayerState.new()
	back.read(r)
	check(not back.mispredicted(st), "player state survives the wire (%d bytes)" % w.data_array.size())
	check(back.pos == st.pos and back.vel == st.vel, "positions are exact")

	var c := InputCmd.new()
	c.buttons = InputCmd.FIRE | InputCmd.JUMP
	c.move_x = -127
	c.move_y = 90
	c.yaw = 1.234567
	c.pitch = -0.4321
	c.render_tick = 123456.78
	c.quantize()
	w = StreamPeerBuffer.new()
	c.write(w)
	check(w.data_array.size() == InputCmd.WIRE_SIZE, "input command is %d bytes" % InputCmd.WIRE_SIZE)
	r = StreamPeerBuffer.new()
	r.data_array = w.data_array
	var c2 := InputCmd.read(r, 9)
	check(c2.yaw == c.yaw and c2.pitch == c.pitch and c2.buttons == c.buttons and c2.move_x == c.move_x \
			and c2.move_y == c.move_y and c2.render_tick == c.render_tick, "quantized input round-trips exactly")


func _test_navigation() -> void:
	print("navigation")
	check(_map.nav_polygon_count() > 50, "navmesh baked (%d polygons)" % _map.nav_polygon_count())
	check(_map.spawns[0].size() >= 4 and _map.spawns[0].size() == _map.spawns[1].size(), "both teams have spawns (%d each)" % _map.spawns[0].size())
	var a: Vector3 = _map.spawns[0][0][0]
	var b: Vector3 = _map.spawns[1][0][0]
	var path := _map.find_path(a, b)
	check(path.size() >= 2 and path[path.size() - 1].distance_to(b) < 1.5, "path from base to base (%d points)" % path.size())
	var up := Vector3(-24, 3.5, 22)
	path = _map.find_path(a, up)
	check(path.size() >= 2 and absf(path[path.size() - 1].y - 3.5) < 0.6 and path[path.size() - 1].distance_to(up) < 1.5, \
			"path up to the office floor (%d points)" % path.size())
	path = _map.find_path(a, Vector3(0, 1.2, 3))
	check(path.size() >= 2 and absf(path[path.size() - 1].y - 1.2) < 0.6, "path onto the dock (%d points)" % path.size())
	var all_ok := true
	for team in 2:
		for s in _map.spawns[team]:
			var p: Vector3 = s[0]
			all_ok = all_ok and _map.closest_nav_point(p).distance_to(p) < 1.0
	check(all_ok, "every spawn sits on the navmesh")
	for h in _map.hotspots:
		var q := _map.closest_nav_point(h)
		if q.distance_to(h) > 1.2:
			check(false, "hotspot %s is off the navmesh (nearest %s)" % [h, q])
