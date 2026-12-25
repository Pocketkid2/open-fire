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
	_map = MapDB.instantiate("yard")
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
	_test_attachments()
	_test_magazines()
	_test_bipod()
	_test_gun_list()
	_test_loadout_page_numbers()
	await _test_loadout_page()
	_test_sights()
	_test_plain_guns()
	_test_view_bob()
	_test_long_sounds()
	_test_footsteps()
	_test_gun_sounds()
	_test_shotguns()
	_test_loading_singly()
	_test_under()
	_test_launcher()
	_test_chambers()
	_test_one_barrel()
	_test_empties()
	_test_brass()
	_test_ballistics()
	_test_locust()
	_test_burst_fire()
	_test_cicada()
	_test_ammo_drops()
	_test_melee()
	_test_quick_knife()
	_test_melee_kinds()
	_test_grenades()
	_test_grenade_kinds()
	_test_blast_fire()
	_test_zones()
	_test_grenade_effects()
	_test_tracers()
	_test_bot_trigger()
	_test_bot_shotgun_range()
	_test_bot_ranges()
	await _test_vehicles()
	_test_bot_looking()
	_test_bot_routes()
	_test_bot_skills()
	await process_frame # or the next server's map is built inside this one's
	_test_server_rules()
	await process_frame # or the next server's map is built inside the last one's
	await _test_swings()
	await process_frame
	_test_hibernation()
	_test_teams()
	_test_fair_play()
	_test_recoil()
	await _test_sight()
	_test_door()
	_test_aim_record()
	_test_kick_and_ban()
	_test_password()
	await _test_players_page()
	_test_spotting()
	_test_pointing()
	_test_sidearm_reloads()
	_test_empty_magazines()
	_test_spawning()
	_test_name_tags()
	_test_stats_bar()
	_test_mac_clicks()
	_test_figure()
	_test_health_bar()
	_test_build_id()
	_test_updates()
	_test_server_help()
	_test_clock()
	_test_daylight()
	_test_graphics()
	await _test_options_tabs()
	await _test_map_cards()
	_test_standing()
	_test_walk_and_sprint()
	_test_wall()
	_test_ramp()
	_test_steps()
	_test_jump()
	_test_slide()
	_test_mantle()
	_test_vault()
	await _test_ladder()
	_test_crouch_headroom()
	await _test_prone()
	_test_stance_keys()
	_test_wheel()
	_test_determinism()
	_test_serialization()
	_test_navigation()
	await _test_penetration()
	_test_objectives()
	await _test_objective_rounds()
	await _test_objective_points()
	await _test_map_vote()
	_test_ends()
	await _test_maps()
	await _test_transport()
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
	c.yaw = st.yaw - st.recoil.y # the view without what the last shots did to it
	c.pitch = st.pitch - st.recoil.x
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
	var inner := 0
	max_angle = 0.0
	for i in 2000:
		var off := rad_to_deg(DetRng.cone(0.0, 0.0, deg_to_rad(2.0), DetRng.hash3(7, i, 0), 1.0, 1.0, true).angle_to(Vector3.FORWARD))
		max_angle = maxf(max_angle, off)
		inner += 1 if off < 0.4 else 0
	check(max_angle <= 2.001 and max_angle > 1.95 and absf(inner / 2000.0 - 0.2) < 0.03, "a pattern that favours the middle puts a fifth of its pellets in the inner fifth and still reaches the edge (%d of 2000, max %.3f deg)" % [inner, max_angle])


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
	# Lying down, facing -Z turned by `yaw`: the body is behind the head.
	var wrong: Array[String] = []
	for yaw: float in [0.0, 1.1, PI]:
		var turn := Basis(Vector3.UP, yaw)
		# [from, to, what it hits, or -1], as seen by whoever lies there
		for shot: Array in [
				[Vector3(0, 0.44, -20), Vector3(0, 0.44, 20), Hitbox.ZONE_HEAD, "the face from the front"],
				[Vector3(20, 0.3, 0.45), Vector3(-20, 0.3, 0.45), Hitbox.ZONE_TORSO, "the ribs from the side"],
				[Vector3(-20, 0.15, 1.2), Vector3(20, 0.15, 1.2), Hitbox.ZONE_LEGS, "the legs from the side"],
				[Vector3(0.15, 0.2, 20), Vector3(0.15, 0.2, -20), Hitbox.ZONE_LEGS, "the soles from behind"],
				[Vector3(0, 5, 0.5), Vector3(0, -1, 0.5), Hitbox.ZONE_TORSO, "the back from above"],
				[Vector3(20, 0.95, 0), Vector3(-20, 0.95, 0), -1, "a crouching head"],
				[Vector3(20, 0.85, 0.7), Vector3(-20, 0.85, 0.7), -1, "over the back"],
				[Vector3(20, 0.3, -0.5), Vector3(-20, 0.3, -0.5), -1, "in front"],
				[Vector3(20, 0.3, 1.9), Vector3(-20, 0.3, 1.9), -1, "past the feet"]]:
			t = Hitbox.test(feet, 2.0, feet + turn * shot[0], feet + turn * shot[1], yaw)
			if (t >= 0.0) != (shot[2] >= 0) or (t >= 0.0 and Hitbox.hit_zone != shot[2]):
				wrong.append("%s at yaw %.1f" % [shot[3], yaw])
	check(wrong.is_empty(), "lying down, head, torso and legs are hit where they are, and nothing else is %s" % ", ".join(wrong))
	var through := Hitbox.depth(feet, 2.0, feet + Vector3(0.33, 0.3, 0.45), Vector3.LEFT)
	check(through > 0.5 and through < 0.75, "%.2f m through somebody lying, from side to side" % through)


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
	# The shotgun hits hard per pellet up close and loses it quickly with distance.
	var pump := WeaponDB.get_def(WeaponDB.find("Bramble Shotgun"))
	var close := pump.damage_at(4.0)
	check(ceili(PlayerState.MAX_HEALTH / close) <= pump.pellets - 2, "up close a shotgun shell kills with two pellets to spare (%d of %d needed)" % [ceili(PlayerState.MAX_HEALTH / close), pump.pellets])
	check(pump.pellets == 10 and close >= 18.0, "ten pellets a shell, each worth %d up close" % roundi(close))
	check(pump.damage_at(16.0) < close and pump.damage_at(16.0) > pump.damage_at(26.0) and pump.damage_at(26.0) == 4.0 and pump.damage_at(40.0) == 4.0, "they lose it with distance, down to 4 each from 26 m out")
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
	_test_point_blank()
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


## Every bullet must be tested from the muzzle on, however far into the tick
## it was fired: someone standing right in front of the gun is hit.
func _test_point_blank() -> void:
	var st := make_state(Vector3(-46, 0, 0))
	run(st, 5)
	var shots: Array = []
	run(st, 30, 0, 0, InputCmd.FIRE, shots)
	var missed := 0
	var max_sub := 0.0
	for ev: ShotEvent in shots:
		max_sub = maxf(max_sub, ev.sub_t)
		var hit := false
		for metres: float in [1.0, 3.0, 8.0]:
			var feet: Vector3 = ev.origin + ev.dir * metres - Vector3(0.0, 1.2, 0.0)
			var b := Projectile.from_shot(ev, 0, 0, 0.0)
			hit = false
			for i in 3:
				b.advance(DT)
				if Hitbox.test(feet, 0.0, b.seg_from, b.seg_to) >= 0.0:
					hit = true
					break
			if not hit:
				break
		if not hit:
			missed += 1
	check(shots.size() >= 5 and max_sub > 0.0, "a burst includes shots fired part-way through a tick (%d shots)" % shots.size())
	check(missed == 0, "every one of them hits a target 1, 3 and 8 m from the muzzle (%d of %d missed)" % [missed, shots.size()])


func _test_attachments() -> void:
	print("attachments")
	var carbine := WeaponDB.find("Kestrel Carbine")
	var shotgun := WeaponDB.find("Bramble Shotgun")
	var revolver := WeaponDB.find("Ridgeback Revolver")
	var supp := WeaponDB.find_attachment("Suppressor")
	var grip := WeaponDB.find_attachment("Vertical Grip")
	var long_scope := WeaponDB.find_attachment("Long Scope")
	check(carbine >= 0 and shotgun >= 0 and revolver >= 0 and supp != null and grip != null and long_scope != null, "the weapons and attachments the tests use exist")
	var mods := WeaponDB.with_mod(WeaponDB.with_mod(0, supp.slot, supp.index), grip.slot, grip.index)
	check(WeaponDB.mod_index(mods, supp.slot) == supp.index and WeaponDB.mod_index(mods, grip.slot) == grip.index, "attachment choices pack side by side")
	var most := WeaponDB.pack(WeaponDB.MOD_MASK, WeaponDB.MOD_MASK, WeaponDB.MOD_MASK, WeaponDB.MOD_MASK, WeaponDB.MOD_MASK)
	check(most <= 0xFFFFFFFF and WeaponDB.mod_index(most, AttachmentDef.SLOT_COUNT - 1) == WeaponDB.MOD_MASK, "all %d slots fit in the 32 bits they are sent in" % AttachmentDef.SLOT_COUNT)
	var plain := WeaponDB.get_def(carbine)
	var fitted := WeaponDB.get_def(carbine, mods)
	check(fitted.suppressed and not plain.suppressed, "a suppressor makes the fitted copy suppressed and leaves the original alone")
	check(fitted.recoil_pitch < plain.recoil_pitch and fitted.id == plain.id, "a grip lowers recoil on the same weapon id")
	check(WeaponDB.get_def(carbine, mods) == fitted, "fitted definitions are cached")
	var bad := WeaponDB.with_mod(mods, long_scope.slot, long_scope.index)
	check(WeaponDB.mod_index(WeaponDB.clean_mods(carbine, bad), long_scope.slot) == 0, "a scope the carbine cannot take is stripped")
	check(WeaponDB.mod_index(WeaponDB.clean_mods(carbine, bad), supp.slot) == supp.index, "and what it can take is kept")
	check(WeaponDB.clean_mods(shotgun, mods) & (WeaponDB.MOD_MASK << (grip.slot * WeaponDB.MOD_BITS)) == 0, "the shotgun has no grip slot")
	check(WeaponDB.clean_mods(carbine, most) == WeaponDB.clean_mods(carbine, WeaponDB.clean_mods(carbine, most)) and WeaponDB.clean_mods(carbine, 0xFFFFFFFF) == 0, "cleaning nonsense is stable")
	# --- shotgun chokes
	var pump := WeaponDB.get_def(shotgun)
	var half := WeaponDB.find_attachment("Half Choke")
	var full := WeaponDB.find_attachment("Full Choke")
	var duck := WeaponDB.find_attachment("Duckbill Choke")
	check(half != null and full != null and duck != null, "the three chokes exist")
	if half != null and full != null and duck != null:
		var only_shotguns := true
		for id in WeaponDB.defs.size():
			var d := WeaponDB.get_def(id)
			for choke: AttachmentDef in [half, full, duck]:
				if WeaponDB.fits(d, choke) != (d.weapon_class == WeaponDef.CLASS_SHOTGUN and d.attach_slots & 2 != 0):
					only_shotguns = false
		check(only_shotguns, "chokes fit shotguns and nothing else")
		var with_half := WeaponDB.get_def(shotgun, WeaponDB.with_mod(0, half.slot, half.index))
		var with_full := WeaponDB.get_def(shotgun, WeaponDB.with_mod(0, full.slot, full.index))
		var with_duck := WeaponDB.get_def(shotgun, WeaponDB.with_mod(0, duck.slot, duck.index))
		check(near(with_half.spread_hip, pump.spread_hip * 0.75, 0.001) and near(with_half.spread_ads, pump.spread_ads * 0.75, 0.001), "a half choke takes a quarter off the spread (%.2f from %.2f degrees)" % [with_half.spread_hip, pump.spread_hip])
		check(near(with_full.spread_hip, pump.spread_hip * 0.5, 0.001) and near(with_full.spread_ads, pump.spread_ads * 0.5, 0.001), "a full choke halves it (%.2f degrees)" % with_full.spread_hip)
		check(with_half.recoil_pitch > pump.recoil_pitch and with_half.recoil_yaw > pump.recoil_yaw and with_half.ads_time > pump.ads_time and with_half.equip_time > pump.equip_time, "a half choke kicks harder and handles slower")
		check(with_full.recoil_pitch > with_half.recoil_pitch and with_full.recoil_yaw > with_half.recoil_yaw and with_full.ads_time > with_half.ads_time and with_full.equip_time > with_half.equip_time and with_full.move_mult < pump.move_mult, "a full choke more so")
		check(with_duck.spread_hip == pump.spread_hip and with_duck.recoil_pitch == pump.recoil_pitch and with_duck.ads_time == pump.ads_time, "a duckbill leaves the size of the pattern, the recoil and the handling alone")
		# Fire real shells and measure the pattern: how far pellets stray sideways and up and down.
		var extent := func(def: WeaponDef) -> Vector2:
			var st := make_state(Vector3(-46, 0, 0), 0.0)
			st.wpn_a = def.id
			st.mods_a = def.mods
			st.ammo_a = 200
			var widest := 0.0
			var tallest := 0.0
			for shell in 40:
				var out: Array = []
				st.cooldown = 0.0
				st.prev_buttons = 0
				PlayerSim.step(st, make_cmd(st, 0, 0, InputCmd.FIRE), _probe, DT, 3, out)
				for ev: ShotEvent in out:
					var local: Vector3 = Basis.from_euler(Vector3(st.pitch, st.yaw, 0.0)).inverse() * ev.dir
					widest = maxf(widest, absf(local.x / -local.z))
					tallest = maxf(tallest, absf(local.y / -local.z))
			return Vector2(widest, tallest)
		var round_pattern: Vector2 = extent.call(pump)
		var flat: Vector2 = extent.call(with_duck)
		var tight: Vector2 = extent.call(with_full)
		check(near(round_pattern.x / round_pattern.y, 1.0, 0.12), "a plain shotgun's pattern is round (%.3f wide, %.3f tall)" % [round_pattern.x, round_pattern.y])
		check(near(flat.x / round_pattern.x, 1.5, 0.02) and near(flat.y / round_pattern.y, 0.5, 0.02), "a duckbill makes it 50%% wider and half as tall (%.3f wide, %.3f tall)" % [flat.x, flat.y])
		check(near(tight.x / round_pattern.x, 0.5, 0.03) and near(tight.y / round_pattern.y, 0.5, 0.03), "a full choke's pellets land in half the width and height (%.3f, %.3f)" % [tight.x, tight.y])
		check(DetRng.cone(0.3, 0.1, 0.05, 1234) == DetRng.cone(0.3, 0.1, 0.05, 1234, 1.0, 1.0), "a round cone is exactly what it was before patterns had a shape")
	for id in WeaponDB.defs.size():
		var d := WeaponDB.default_mods(id)
		if d != WeaponDB.clean_mods(id, d):
			check(false, "%s has a default attachment it cannot take" % WeaponDB.get_def(id).display_name)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ok := true
	for i in 200:
		var id := i % WeaponDB.defs.size()
		var m := WeaponDB.random_mods(id, rng)
		ok = ok and m == WeaponDB.clean_mods(id, m)
	check(ok, "random bot fits are always valid")

	# A fitted weapon in the simulation: the state carries the mods.
	var st := PlayerState.new()
	PlayerSim.spawn(st, Vector3(-46, 0, 0), 0.0, carbine, revolver, mods, 0)
	st.equip_left = 0.0
	var shots: Array = []
	run(st, 3, 0, 0, InputCmd.FIRE, shots)
	check(not shots.is_empty() and shots[0].mods == mods and st.def().suppressed, "shots carry the shooter's attachments")
	# The revolver keeps nothing in a chamber beyond its cylinder.
	st.slot = 1
	st.ammo_b = 2
	var c := make_cmd(st, 0, 0, InputCmd.RELOAD)
	PlayerSim.step(st, c, _probe, DT, 0, shots)
	run(st, int(WeaponDB.get_def(revolver).reload_time * 60.0) + 3)
	check(st.ammo_b == WeaponDB.get_def(revolver).mag_size, "a revolver reloads to its cylinder and no more (%d)" % st.ammo_b)


## A state holding `id` with `mods`, ready to fire.
func _holding(id: int, mods := 0) -> PlayerState:
	var st := PlayerState.new()
	var side := WeaponDB.get_def(id).slot_type == 1
	if side:
		PlayerSim.spawn(st, Vector3(-46, 0, 0), 0.0, WeaponDB.primaries[0], id, 0, mods)
		st.slot = 1
	else:
		PlayerSim.spawn(st, Vector3(-46, 0, 0), 0.0, id, WeaponDB.sidearms[0], mods, 0)
	st.equip_left = 0.0
	run(st, 5)
	return st


## Bigger and smaller magazines: only for guns that are loaded with one.
func _test_magazines() -> void:
	print("magazines")
	var light := WeaponDB.find_attachment("Light Magazine")
	var extended := WeaponDB.find_attachment("Extended Magazine")
	var drum := WeaponDB.find_attachment("Drum Magazine")
	check(light != null and extended != null and drum != null, "there is a light, an extended and a drum magazine")
	if light == null or extended == null or drum == null:
		return
	var wrong: Array[String] = []
	var said: PackedStringArray = []
	for id in WeaponDB.primaries + WeaponDB.sidearms:
		var def := WeaponDB.get_def(id)
		var takes := WeaponDB.options(def, AttachmentDef.SLOT_MAGAZINE).size() > 1
		if takes and def.mag_kind() != WeaponDef.MAG_BOX:
			wrong.append(def.display_name)
		if WeaponDB.fits(def, drum) and not [WeaponDef.CLASS_ASSAULT, WeaponDef.CLASS_SMG].has(def.weapon_class):
			wrong.append(def.display_name + " with a drum")
		if not takes:
			said.append(def.display_name)
			continue
		for att: AttachmentDef in [light, extended, drum]:
			if not WeaponDB.fits(def, att):
				continue
			var mods := WeaponDB.with_mod(0, att.slot, att.index)
			var fitted := WeaponDB.get_def(id, mods)
			var more := fitted.mag_size > def.mag_size
			if more == (att == light) or (fitted.reload_time > def.reload_time) != more or (fitted.ads_time > def.ads_time) != more:
				wrong.append("%s: %s" % [def.display_name, att.display_name])
			if fitted.damage_near != def.damage_near or fitted.rpm != def.rpm or fitted.reserve != def.reserve or fitted.recoil_pitch != def.recoil_pitch:
				wrong.append("%s: %s changes more than it should" % [def.display_name, att.display_name])
	check(wrong.is_empty(), "guns with a box magazine take them, drums are for rifles and SMGs, and more rounds always cost time %s" % [wrong])
	check(said.size() < WeaponDB.primaries.size() / 2.0, "tubes, breaks, cylinders and the machine guns' boxes stay as they are (%s)" % ", ".join(said))
	var kestrel := WeaponDB.find("Kestrel Carbine")
	var sizes: Array[int] = []
	for att: AttachmentDef in [light, null, extended, drum]:
		sizes.append(WeaponDB.get_def(kestrel, WeaponDB.with_mod(0, AttachmentDef.SLOT_MAGAZINE, att.index if att != null else 0)).mag_size)
	check(sizes == ([20, 30, 40, 60] as Array[int]), "the Kestrel holds 20, 30, 40 or 60 (%s)" % [sizes])
	# Through the simulation: spawn full, empty it, reload, and it is full again.
	var bad: Array[String] = []
	for att: AttachmentDef in [light, extended, drum]:
		var mods := WeaponDB.with_mod(0, att.slot, att.index)
		var def := WeaponDB.get_def(kestrel, mods)
		var st := _holding(kestrel, mods)
		if st.ammo() != def.mag_size + 1 and st.ammo() != def.mag_size:
			bad.append("%s spawns with %d" % [att.display_name, st.ammo()])
		var shots: Array = []
		var fired := st.ammo()
		run(st, ceili(fired * def.shot_interval() * 60.0) + 5, 0, 0, InputCmd.FIRE, shots)
		if shots.size() != fired or st.reload_left <= 0.0:
			bad.append("%s fires %d of %d" % [att.display_name, shots.size(), fired])
		var ticks := 0
		while st.reload_left > 0.0 and ticks < 600:
			run(st, 1)
			ticks += 1
		if st.ammo() != def.mag_size or absf(ticks * DT - def.reload_time) > 0.2:
			bad.append("%s reloads to %d in %.2f s" % [att.display_name, st.ammo(), ticks * DT])
	check(bad.is_empty(), "each is emptied, changed and full again in its own time %s" % [bad])
	# The state it is sent in.
	var full := _holding(kestrel, WeaponDB.with_mod(0, drum.slot, drum.index))
	var w := StreamPeerBuffer.new()
	full.write(w)
	var back := PlayerState.new()
	var r := StreamPeerBuffer.new()
	r.data_array = w.data_array
	back.read(r)
	check(back.mods_a == full.mods_a and back.ammo() == full.ammo() and back.def().mag_size == 60, "the server's word about a drum arrives whole")


## A bipod does its work lying down and nowhere else.
func _test_bipod() -> void:
	print("bipod")
	var bipod := WeaponDB.find_attachment("Bipod")
	check(bipod != null, "there is a bipod")
	if bipod == null:
		return
	var mods := WeaponDB.with_mod(0, bipod.slot, bipod.index)
	var rook := WeaponDB.find("Rook Rifle")
	var bare := WeaponDB.get_def(rook)
	var fitted := WeaponDB.get_def(rook, mods)
	check(fitted.recoil_pitch == bare.recoil_pitch and fitted.recoil_yaw == bare.recoil_yaw and fitted.lying_recoil == 0.5 and bare.lying_recoil == 1.0, "standing, the gun kicks as it did; lying down, half as much")
	var spread := func(def: WeaponDef, lying: bool) -> float:
		var st := _holding(rook, def.mods)
		st.aim_t = 1.0
		st.prone = lying
		st.crouched = lying
		st.crouch_t = 2.0 if lying else 0.0
		return WeaponSim.spread_degrees(st, def)
	check(near(spread.call(fitted, false), spread.call(bare, false), 0.0001), "aiming from your feet it spreads as it did (%.3f degrees)" % spread.call(bare, false))
	check(near(spread.call(fitted, true), spread.call(bare, true) * 0.7, 0.0001), "and lying down less (%.3f degrees against %.3f)" % [spread.call(fitted, true), spread.call(bare, true)])
	check(fitted.equip_time > bare.equip_time and fitted.spread_hip > bare.spread_hip, "it costs time to draw and a little from the hip")
	var takes: PackedStringArray = []
	var wrong: Array[String] = []
	for id in WeaponDB.primaries + WeaponDB.sidearms:
		var def := WeaponDB.get_def(id)
		if WeaponDB.fits(def, bipod):
			takes.append(def.display_name)
		var short := [WeaponDef.CLASS_SMG, WeaponDef.CLASS_SHOTGUN, WeaponDef.CLASS_PISTOL, WeaponDef.CLASS_GRENADE].has(def.weapon_class)
		if WeaponDB.fits(def, bipod) == short:
			wrong.append(def.display_name)
	check(wrong.is_empty(), "rifles and machine guns take one: %s %s" % [", ".join(takes), wrong])
	for n: String in ["Badger LMG", "Harrier Sniper Rifle", "Condor Heavy Rifle"]:
		var id := WeaponDB.find(n)
		if WeaponDB.mod_index(WeaponDB.default_mods(id), bipod.slot) != bipod.index:
			check(false, "the %s comes with its bipod" % n)
	# Bots never lie down, so they are never given one they were not issued.
	var rng := rng_of(77)
	var given := 0
	for i in 600:
		var id: int = WeaponDB.primaries[i % WeaponDB.primaries.size()]
		if WeaponDB.mod_index(WeaponDB.default_mods(id), bipod.slot) == 0 and WeaponDB.mod_index(WeaponDB.random_mods(id, rng), bipod.slot) == bipod.index:
			given += 1
	check(given == 0, "no bot picks one")
	# Settings written before bipods could be taken off.
	var kept: Variant = Settings.attachments.get("Condor Heavy Rifle")
	var condor := WeaponDB.find("Condor Heavy Rifle")
	Settings.attachments["Condor Heavy Rifle"] = ["Long Scope", "Suppressor", "", ""]
	var old := WeaponDB.get_def(condor, Settings.mods_for(condor))
	check(old.grip == bipod and old.suppressed and old.sight != null, "a choice saved by 0.19 keeps the bipod the gun had")
	Settings.attachments["Condor Heavy Rifle"] = ["Long Scope", "Suppressor", "", "", ""]
	check(WeaponDB.get_def(condor, Settings.mods_for(condor)).grip == null, "and one saved since can leave it off")
	if kept == null:
		Settings.attachments.erase("Condor Heavy Rifle")
	else:
		Settings.attachments["Condor Heavy Rifle"] = kept


## The list of guns: every one in exactly one group, and how each fires.
func _test_gun_list() -> void:
	print("the list of guns")
	var guns := WeaponDB.primaries + WeaponDB.sidearms
	check(WeaponDB.primaries.size() == 20 and WeaponDB.sidearms.size() == 6, "there are %d primaries and %d sidearms" % [WeaponDB.primaries.size(), WeaponDB.sidearms.size()])
	var seen := {}
	var lines: PackedStringArray = []
	for group: Array in WeaponDB.by_category(guns):
		var names: PackedStringArray = []
		for id: int in group[1]:
			seen[id] = seen.get(id, 0) + 1
			names.append(WeaponDB.get_def(id).display_name)
		lines.append("%s: %d" % [group[0], names.size()])
	check(seen.size() == guns.size() and seen.values().all(func(n: int) -> bool: return n == 1), "every gun is in one group and one only (%s)" % ", ".join(lines))
	var modes := {"Kestrel Carbine": "AUTO", "Shrike Burst Rifle": "BURST", "Longreach DMR": "SEMI", "Condor Heavy Rifle": "BOLT", "Harrier Sniper Rifle": "SEMI",
			"Bramble Shotgun": "PUMP", "Gorse Auto Shotgun": "SEMI", "Pocket Nine": "SEMI", "Gnat Machine Pistol": "AUTO", "Bison .50": "SEMI", "Swift Carbine": "AUTO", "Bullfrog Launcher": "SINGLE"}
	var wrong: Array[String] = []
	for n: String in modes:
		var def := WeaponDB.get_def(WeaponDB.find(n))
		if def.fire_mode() != modes[n]:
			wrong.append("%s is %s" % [n, def.fire_mode()])
	check(wrong.is_empty(), "each says how it fires %s" % [wrong])
	wrong.clear()
	# And what it says is what the trigger does: hold it down for most of a second.
	for id in guns:
		var def := WeaponDB.get_def(id)
		var st := _holding(id)
		var shots: Array = []
		run(st, 40, 0, 0, InputCmd.FIRE, shots)
		var pulls := shots.size() / float(def.pellets)
		var held: bool = {"AUTO": pulls >= 5.0, "SEMI": pulls == 1.0, "BOLT": pulls == 1.0, "PUMP": pulls == 1.0, "SINGLE": pulls == 1.0, "BURST": pulls == float(def.burst)}[def.fire_mode()]
		if not held:
			wrong.append("%s (%s) fires %.0f" % [def.display_name, def.fire_mode(), pulls])
	check(wrong.is_empty(), "holding the trigger does what the label says for all %d %s" % [guns.size(), wrong])
	# What the five new ones are for.
	var kills := func(n: String, metres: float) -> int:
		return _to_kill(WeaponDB.get_def(WeaponDB.find(n)), metres)
	check(kills.call("Rook Rifle", 15.0) == 3 and kills.call("Kestrel Carbine", 15.0) == 4, "the Rook needs three hits up close where the Kestrel needs four")
	check(kills.call("Swift Carbine", 10.0) == 4 and kills.call("Swift Carbine", 60.0) == 7 and WeaponDB.get_def(WeaponDB.find("Swift Carbine")).rpm > WeaponDB.get_def(WeaponDB.find("Kestrel Carbine")).rpm, "the Swift is quicker than the Kestrel and fades early")
	check(kills.call("Kite Rifle", 10.0) == 4 and kills.call("Kite Rifle", 80.0) == 4, "the Kite needs four at 10 m and still four at 80")
	check(kills.call("Hornet PDW", 5.0) == 5 and kills.call("Hornet PDW", 30.0) == 5 and kills.call("Wasp SMG", 30.0) > 5, "the Hornet needs five at 5 m and at 30, where the Wasp needs %d" % kills.call("Wasp SMG", 30.0))
	var bison := WeaponDB.get_def(WeaponDB.find("Bison .50"))
	check(kills.call("Bison .50", 10.0) == 2 and roundi(bison.damage_at(40.0) * bison.head_mult) >= PlayerState.MAX_HEALTH, "the Bison needs two, or one to the head as far as 40 m")
	check(kills.call("Wasp SMG", 5.0) == 4, "and the Wasp now needs four up close")


## The plain facts on the loadout page.
func _test_loadout_page_numbers() -> void:
	print("facts about a gun")
	var kestrel := WeaponDB.find("Kestrel Carbine")
	var def := WeaponDB.get_def(kestrel)
	var facts := LoadoutPanel.facts_of(def)
	check(facts.size() == LoadoutPanel.FACT_NAMES.size() and facts[0] == "Automatic" and facts[1] == str(roundi(def.rpm)) and facts[2] == "30" and facts[4] == "5.56 mm",
			"the Kestrel: %s" % ", ".join(facts))
	check(LoadoutPanel.facts_of(WeaponDB.get_def(WeaponDB.find("Shrike Burst Rifle")))[0] == "Burst of 3" and LoadoutPanel.facts_of(WeaponDB.get_def(WeaponDB.find("Bramble Shotgun")))[5].contains("×"), "a burst is counted, and so are pellets")
	var drum := WeaponDB.find_attachment("Drum Magazine")
	var big := WeaponDB.get_def(kestrel, WeaponDB.with_mod(0, drum.slot, drum.index))
	var change := LoadoutPanel._changes(def, big)
	check(LoadoutPanel.facts_of(big)[2] == "60" and change.size() == facts.size() and change[2] > 0.0 and change[6] < 0.0 and change[5] == 0.0, "a drum turns the magazine green, the reload red and leaves the damage alone")
	var empty: Array[String] = []
	for id in WeaponDB.primaries + WeaponDB.sidearms:
		var d := WeaponDB.get_def(id)
		for fact in LoadoutPanel.facts_of(d):
			if fact == "" or fact == "0":
				empty.append(d.display_name)
		for value in LoadoutPanel.stats_of(d):
			if value < 0.0 or value > 1.0:
				empty.append(d.display_name)
		if d.summary == "" or d.class_name_text() == "":
			empty.append(d.display_name)
	check(empty.is_empty(), "every gun has something to say in every place %s" % [empty])


## Every gun, fitted with as much as it takes, on the page it is chosen on.
func _test_loadout_page() -> void:
	var kept := Settings.attachments.duplicate(true)
	var guns := [Settings.primary, Settings.sidearm]
	for id in WeaponDB.primaries + WeaponDB.sidearms:
		var def := WeaponDB.get_def(id)
		var mods := 0
		for slot in AttachmentDef.SLOT_COUNT:
			# The attachment with the most to say.
			var options := WeaponDB.options(def, slot).filter(func(a: AttachmentDef) -> bool: return a != null)
			options.sort_custom(func(a: AttachmentDef, b: AttachmentDef) -> bool: return a.summary.length() > b.summary.length())
			if not options.is_empty():
				mods = WeaponDB.with_mod(mods, slot, options[0].index)
		Settings.set_mods(id, mods)
	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	root.add_child(view)
	var hud := Hud.new()
	view.add_child(hud)
	for i in 3:
		await process_frame
	hud._pause.show()
	hud.options.show_page(0)
	var panel: LoadoutPanel = hud.options.find_children("*", "LoadoutPanel", true, false)[0]
	var long: Array[String] = []
	var wide: Array[String] = []
	var listed := 0
	var cut: Array[String] = []
	for slot in 2:
		panel._show_slot(slot)
		await process_frame
		if panel._list.get_combined_minimum_size().y > LoadoutPanel.HEIGHT:
			cut.append("%.0f of %.0f" % [panel._list.get_combined_minimum_size().y, LoadoutPanel.HEIGHT])
		listed += panel._weapon_buttons.size()
		for b in panel._weapon_buttons.duplicate():
			panel._choose(b.get_meta("weapon"))
			for i in 2:
				await process_frame
			var name := WeaponDB.get_def(b.get_meta("weapon")).display_name
			var needs := hud.options._pages[0].get_combined_minimum_size().y
			if needs > hud.options._scroll.size.y:
				long.append("%s %.0f of %.0f" % [name, needs, hud.options._scroll.size.y])
			for value in panel._facts:
				if value.get_theme_font("font").get_string_size(value.text, HORIZONTAL_ALIGNMENT_LEFT, -1, value.get_theme_font_size("font_size")).x > value.size.x + 0.5:
					wide.append("%s: %s" % [name, value.text])
	check(listed == WeaponDB.primaries.size() + WeaponDB.sidearms.size(), "all %d guns are on the page" % listed)
	check(cut.is_empty(), "and the list needs no scrolling %s" % [cut])
	check(long.is_empty(), "with everything fitted each still fits it without scrolling %s" % [long])
	check(wide.is_empty(), "and no fact is cut off %s" % [wide])

	# Where the shots go.
	var spread := panel._spread
	var apart: Array[String] = []
	for id: int in WeaponDB.primaries + WeaponDB.sidearms:
		var d := WeaponDB.get_def(id)
		for aimed: bool in [false, true]:
			var st := PlayerState.new()
			st.on_floor = true
			st.aim_t = 1.0 if aimed else 0.0
			var far := SpreadPreview.reach(d, aimed)
			var inside := true
			for hit in SpreadPreview.hits(d, aimed):
				inside = inside and (hit / far.max(Vector2.ONE * 0.0001)).length() < 1.01
			if not inside or not near(far.x, tan(deg_to_rad(WeaponSim.spread_degrees(st, d))) * 10.0, 0.001) or SpreadPreview.reach(d, aimed, true).x < far.x:
				apart.append(d.display_name)
	check(apart.is_empty(), "every gun's spread is pictured as the game has it %s" % [apart])
	var pump := WeaponDB.find("Bramble Shotgun")
	Settings.set_mods(pump, WeaponDB.with_mod(0, AttachmentDef.SLOT_BARREL, WeaponDB.find_attachment("Duckbill Choke").index))
	panel._show_slot(0)
	panel._choose(pump)
	var plain := SpreadPreview.reach(spread._base, false)
	var flat := SpreadPreview.reach(spread._def, false)
	check(spread.visible and near(flat.x, plain.x * 1.5, 0.001) and near(flat.y, plain.y * 0.5, 0.001) and SpreadPreview.hits(spread._def, false).size() == 10 and SpreadPreview.size_text(spread._def, false) == "173 × 58 cm",
		"with a duckbill all ten pellets land in a flat pattern (%s, plain %s)" % [SpreadPreview.size_text(spread._def, false), SpreadPreview.size_text(spread._base, false)])
	Settings.set_mods(pump, 0)

	# The view through the sights.
	var sights := panel._sights
	var rifle := WeaponDB.find("Condor Heavy Rifle")
	Settings.set_mods(rifle, WeaponDB.with_mod(0, AttachmentDef.SLOT_SIGHT, (WeaponDB.options(WeaponDB.get_def(rifle), AttachmentDef.SLOT_SIGHT)[-1] as AttachmentDef).index))
	panel._show_slot(0)
	panel._choose(rifle)
	for i in 2:
		await process_frame
	var through := WeaponDB.get_def(rifle, Settings.mods_for(rifle))
	check(sights.visible and sights._def == through and sights._scope.visible and sights._scope.sight == through.sight, "the sights of the gun shown are pictured beside it, a scope as the view through it")
	Settings.set_mods(rifle, 0)
	panel._choose(rifle)
	for i in 2:
		await process_frame
	var pistol_fov := 0.0
	var iron_fov := sights._camera.fov
	check(not sights._scope.visible and sights._viewport.size.y >= int(SightPreview.SIZE.y), "without one, the gun's own sights close up")
	panel._show_slot(1)
	panel._choose(WeaponDB.sidearms[0])
	pistol_fov = sights._camera.fov
	check(iron_fov < 30.0 and pistol_fov < iron_fov, "as near as the picture needs them (%.0f and %.0f degrees)" % [iron_fov, pistol_fov])
	for i in 3:
		await process_frame
	check(sights._viewport.render_target_update_mode != SubViewport.UPDATE_ALWAYS and not sights.is_processing(), "and it is a still picture, which costs nothing once it is taken")
	panel._show_slot(LoadoutPanel.MELEE)
	check(not sights.visible and not spread.visible, "there is none for a knife")
	view.queue_free()
	await process_frame
	Settings.attachments = kept
	Settings.primary = guns[0]
	Settings.sidearm = guns[1]


## Fly one bullet level from 50 m up and report [metres fallen, seconds taken]
## when it has covered `metres` of ground.
func _fly(id: int, metres: float, mods := 0, aim_up := 0.0) -> Array[float]:
	var ev := ShotEvent.new()
	ev.origin = Vector3(0.0, 50.0, 0.0)
	ev.dir = Vector3(0.0, aim_up, -metres).normalized()
	ev.weapon = id
	ev.mods = mods
	var b := Projectile.from_shot(ev, 0, 0, 0.0)
	for i in 400:
		b.advance(DT)
		if b.dead:
			break
		b.distance += b.seg_from.distance_to(b.seg_to)
		if -b.seg_to.z >= metres:
			var f := inverse_lerp(-b.seg_from.z, -b.seg_to.z, metres)
			return [50.0 - lerpf(b.seg_from.y, b.seg_to.y, f), (i + f) * DT]
	return [-1.0, -1.0]


func _test_shotguns() -> void:
	print("shotguns and their ammunition")
	var pump := WeaponDB.get_def(WeaponDB.find("Bramble Shotgun"))
	var double := WeaponDB.get_def(WeaponDB.find("Briar Double Barrel"))
	var auto := WeaponDB.get_def(WeaponDB.find("Gorse Auto Shotgun"))
	var pocket := WeaponDB.get_def(WeaponDB.find("Nettle Pocket Shotgun"))
	check(pump.action == WeaponDef.ACTION_PUMP and pump.mag_kind() == WeaponDef.MAG_TUBE, "one shotgun is worked by a pump")
	check(double.mag_kind() == WeaponDef.MAG_BREAK and double.mag_size == 2 and not double.chambered and double.slot_type == 0, "one is a double barrel that breaks open for two shells")
	check(auto.action == 0 and auto.mag_kind() == WeaponDef.MAG_BOX and auto.mag_size > pump.mag_size and auto.rpm > pump.rpm * 2.0, "one loads itself from a magazine, and is the quickest to empty it")
	check(auto.damage_near * auto.pellets < pump.damage_near * pump.pellets and pump.damage_near * pump.pellets < double.damage_near * double.pellets, "the slower they are to keep firing, the harder one shell hits")

	var bird := WeaponDB.find_attachment("Birdshot")
	var slug := WeaponDB.find_attachment("Slugs")
	check(bird != null and slug != null, "birdshot and slugs exist")
	if bird == null or slug == null:
		return
	for id in WeaponDB.defs.size():
		var def := WeaponDB.get_def(id)
		if def.slot_type == WeaponDef.SLOT_UNDER:
			continue # an attachment itself, it takes none
		var shotgun := def.weapon_class == WeaponDef.CLASS_SHOTGUN
		if WeaponDB.fits(def, bird) != shotgun or WeaponDB.fits(def, slug) != shotgun:
			check(false, "%s: special shells are for shotguns, all of them and nothing else" % def.display_name)
		if shotgun and WeaponDB.standard_name(def, AttachmentDef.SLOT_AMMO) != "Buckshot":
			check(false, "%s: the usual shell is called buckshot" % def.display_name)
	for plain: WeaponDef in [pump, double, auto, pocket]:
		var b := WeaponDB.get_def(plain.id, WeaponDB.with_mod(0, bird.slot, bird.index))
		var s := WeaponDB.get_def(plain.id, WeaponDB.with_mod(0, slug.slot, slug.index))
		check(b.pellets == plain.pellets * 2 and b.damage_near < plain.damage_near * 0.6 and b.spread_ads > plain.spread_ads and b.range_far < plain.range_far and b.recoil_pitch < plain.recoil_pitch,
				"%s with birdshot: %d pellets of %d instead of %d of %d, wider, shorter and softer" % [plain.display_name, b.pellets, roundi(b.damage_near), plain.pellets, roundi(plain.damage_near)])
		check(s.pellets == 1 and s.is_slug() and s.damage_near > plain.damage_near * 5.0 and s.spread_ads < plain.spread_ads * 0.15 and s.range_far > plain.range_far * 2.0 and s.muzzle_velocity > plain.muzzle_velocity,
				"with slugs: one of %d, %.2f degrees of spread, good to %d m" % [roundi(s.damage_near), s.spread_ads, roundi(s.range_far)])
		# Through the simulation: one pull, that many projectiles.
		for def: WeaponDef in [plain, b, s]:
			var st := PlayerState.new()
			var primary := def.slot_type == 0
			PlayerSim.spawn(st, Vector3(-46, 0, 0), 0.0, def.id if primary else 0, WeaponDB.sidearms[0] if primary else def.id, def.mods if primary else 0, 0 if primary else def.mods)
			if not primary:
				st.slot = 1
			st.equip_left = 0.0
			var shots: Array = []
			var loaded := st.ammo()
			PlayerSim.step(st, make_cmd(st, 0, 0, InputCmd.FIRE), _probe, DT, 0, shots)
			if shots.size() != def.pellets or st.ammo() != loaded - 1:
				check(false, "%s fires %d projectiles for one shell (%d, %d left)" % [def.display_name, def.pellets, shots.size(), st.ammo()])
			if def.is_slug():
				continue
			# Many shells: most of them send something down the middle, and the pattern is no smaller for it.
			var middle := 0
			var widest := 0.0
			for shell in 300:
				shots.clear()
				st.cooldown = 0.0
				st.prev_buttons = 0
				st.set_ammo(2)
				PlayerSim.step(st, make_cmd(st, 0, 0, InputCmd.FIRE), _probe, DT, 0, shots)
				var edge := tan(deg_to_rad(WeaponSim.spread_degrees(st, def)))
				var nearest := INF
				for ev: ShotEvent in shots:
					var local: Vector3 = Basis.from_euler(Vector3(st.pitch, st.yaw, 0.0)).inverse() * ev.dir
					var off := Vector2(local.x, local.y).length() / -local.z / edge
					nearest = minf(nearest, off)
					widest = maxf(widest, off)
				middle += 1 if nearest < 0.2 else 0
			check(middle > 225 and middle <= 300 and widest > 0.97 and widest < 1.001, "%s, %d pellets: %d shells of 300 put one in the inner fifth of the cone, whose edge has not moved (%.3f)" % [def.display_name, def.pellets, middle, widest])
	var full := WeaponDB.find_attachment("Full Choke")
	var pump_slug := WeaponDB.get_def(pump.id, WeaponDB.with_mod(0, slug.slot, slug.index))
	check(pump_slug.damage_at(20.0) >= PlayerState.MAX_HEALTH and pump_slug.damage_at(45.0) < PlayerState.MAX_HEALTH, "a slug from the pump kills with one hit at 20 m and not at 45")
	check(pump_slug.damage_at(45.0) * pump_slug.head_mult >= PlayerState.MAX_HEALTH, "unless it is to the head")
	var both := WeaponDB.get_def(pump.id, WeaponDB.with_mod(WeaponDB.with_mod(0, slug.slot, slug.index), full.slot, full.index))
	check(both.pellets == 1 and both.barrel == full and both.ammo == slug and near(both.spread_ads, pump_slug.spread_ads * 0.5, 0.001), "a choke and slugs go together")
	# Bots: a slug has no pattern to close in for.
	var bird_reach := BotBrain.engage_range(WeaponDB.get_def(pump.id, WeaponDB.with_mod(0, bird.slot, bird.index)))
	check(bird_reach < BotBrain.engage_range(pump) and near(BotBrain.engage_range(pump_slug), pump_slug.range_far, 0.01), "bots hold birdshot until %.1f m and fire slugs from %.0f" % [bird_reach, BotBrain.engage_range(pump_slug)])


func _test_ballistics() -> void:
	print("ballistics")
	var dmr := WeaponDB.find("Longreach DMR")
	var carbine := WeaponDB.find("Kestrel Carbine")
	var smg := WeaponDB.find("Wasp SMG")
	var shotgun := WeaponDB.find("Bramble Shotgun")
	var order: Array[int] = [dmr, carbine, smg, shotgun]
	var speeds: Array[float] = []
	for id in order:
		speeds.append(WeaponDB.get_def(id).muzzle_velocity)
	check(speeds[0] > speeds[1] and speeds[1] > speeds[2] and speeds[2] > speeds[3],
			"bullet speed: marksman rifle %d > carbine %d > SMG %d > shotgun %d m/s" % [speeds[0], speeds[1], speeds[2], speeds[3]])
	var seen := {}
	var slowest := shotgun
	var guns := (WeaponDB.primaries + WeaponDB.sidearms).filter(func(id: int) -> bool: return not WeaponDB.get_def(id).launches())
	for id in guns:
		var def := WeaponDB.get_def(id)
		seen[def.muzzle_velocity] = true
		if def.muzzle_velocity < WeaponDB.get_def(slowest).muzzle_velocity:
			slowest = id
		if def.bullet_gravity <= 0.0:
			slowest = -1
	check(seen.size() == guns.size(), "all %d guns fire at different speeds" % guns.size())
	check(slowest == WeaponDB.find("Nettle Pocket Shotgun"), "a two-shell pocket shotgun's is the slowest, and every gun's bullets fall")

	# One bullet, fired level.
	var def := WeaponDB.get_def(carbine)
	var at50 := _fly(carbine, 50.0)
	var at100 := _fly(carbine, 100.0)
	check(near(at100[1], 100.0 / def.muzzle_velocity, 0.001), "a carbine bullet takes %.0f ms to fly 100 m" % (at100[1] * 1000.0))
	check(at100[0] > 0.2 and near(at100[0], def.drop_at(100.0), 0.01), "and lands %.0f cm low (drop_at says %.0f)" % [at100[0] * 100.0, def.drop_at(100.0) * 100.0])
	check(at100[0] > at50[0] * 3.5 and at50[0] > 0.0, "drop grows with the square of distance (%.0f cm at 50 m)" % (at50[0] * 100.0))
	var low: Array[float] = []
	var late: Array[float] = []
	for id in order:
		var flown := _fly(id, 60.0)
		low.append(flown[0])
		late.append(flown[1])
	check(low[0] < low[1] and low[1] < low[2] and low[2] < low[3], "at 60 m the slower the bullet the lower it lands (%.0f, %.0f, %.0f, %.0f cm)" % [low[0] * 100.0, low[1] * 100.0, low[2] * 100.0, low[3] * 100.0])
	check(late[0] < late[1] and late[1] < late[2] and late[2] < late[3], "and the later it arrives (%.0f, %.0f, %.0f, %.0f ms)" % [late[0] * 1000.0, late[1] * 1000.0, late[2] * 1000.0, late[3] * 1000.0])
	var barrel := WeaponDB.find_attachment("Long Barrel")
	if barrel != null and WeaponDB.fits(def, barrel):
		var mods := WeaponDB.with_mod(0, barrel.slot, barrel.index)
		check(_fly(carbine, 100.0, mods)[0] < at100[0], "a long barrel flattens it (%.0f cm at 100 m)" % (_fly(carbine, 100.0, mods)[0] * 100.0))
	else:
		check(false, "the carbine takes a long barrel")

	# What that means for a shot at a head 100 m away, level with the barrel.
	var feet := Vector3(0.0, 50.0 - Hitbox.head_y(0.0), -100.0)
	var zone := func(aim_up: float) -> int:
		var ev := ShotEvent.new()
		ev.origin = Vector3(0.0, 50.0, 0.0)
		ev.dir = Vector3(0.0, aim_up, -100.0).normalized()
		ev.weapon = carbine
		var b := Projectile.from_shot(ev, 0, 0, 0.0)
		for i in 60:
			b.advance(DT)
			if Hitbox.test(feet, 0.0, b.seg_from, b.seg_to) >= 0.0:
				return Hitbox.hit_zone
		return -1
	check(zone.call(0.0) != Hitbox.ZONE_HEAD, "aimed dead on, the bullet passes under the head")
	check(zone.call(def.drop_at(100.0)) == Hitbox.ZONE_HEAD, "held over by the drop, it hits the head")
	_test_tracker(guns)


## The ballistics tracker's ring: a shot at it, with any gun, at any distance,
## up or down a slope and at somebody running or in the air, is a headshot.
func _test_tracker(guns: Array) -> void:
	var eye := Vector3(3.0, 50.0, -2.0)
	var shots := 0
	var heads := 0
	var worst := 0.0
	for id: int in guns:
		var def := WeaponDB.get_def(id)
		for metres: float in [6.0, 25.0, 60.0, 110.0, 180.0]:
			for vel: Vector3 in [Vector3.ZERO, Vector3(8.0, 0.0, 0.0), Vector3(-3.5, 0.0, 3.5), Vector3(5.0, 4.0, 0.0)]:
				for up: float in [-0.3, 0.0, 0.25]:
					var falling := vel.y != 0.0
					var head := eye + Vector3(sin(metres), 0.0, cos(metres)) * metres + Vector3(0.0, metres * up, 0.0)
					var ev := ShotEvent.new()
					ev.origin = eye
					ev.dir = (BallisticsTracker.aim_point(def, eye, head, vel, falling) - eye).normalized()
					ev.weapon = id
					var b := Projectile.from_shot(ev, 0, 0, 0.0)
					var hit := -1
					for i in 150:
						b.advance(DT)
						# Where they are as this tick's stretch of the flight is tested.
						var t := (i + 1) * DT
						var there := head + vel * t - Vector3(0.0, 0.5 * PlayerMotor.GRAVITY * t * t if falling else 0.0, 0.0)
						if Hitbox.test(there - Vector3(0.0, Hitbox.head_y(0.0), 0.0), 0.0, b.seg_from, b.seg_to) >= 0.0:
							hit = Hitbox.hit_zone
							break
					shots += 1
					heads += int(hit == Hitbox.ZONE_HEAD)
					worst = maxf(worst, BallisticsTracker.aim_point(def, eye, head, vel, falling).distance_to(head))
	check(heads == shots, "a shot at the tracker's ring is a headshot: %d of %d, held off by up to %.1f m" % [heads, shots, worst])
	check(not BallisticsTracker.on, "and the tracker is off until somebody turns it on")


## Bullets to the torso it takes to bring a full-health player down from `metres` away.
func _to_kill(def: WeaponDef, metres: float) -> int:
	return ceili(float(PlayerState.MAX_HEALTH) / maxi(1, roundi(def.damage_at(metres))))


## The Shrike: one pull of the trigger fires three rounds.
func _test_burst_fire() -> void:
	print("burst fire")
	var id := WeaponDB.find("Shrike Burst Rifle")
	check(WeaponDB.primaries.has(id), "the Shrike Burst Rifle is a primary")
	if id < 0:
		return
	var def := WeaponDB.get_def(id)
	check(def.burst == 3 and not def.automatic, "it fires three rounds a pull")
	var fresh := func() -> PlayerState:
		var st := PlayerState.new()
		PlayerSim.spawn(st, Vector3(-46, 0, 0), 0.0, id, WeaponDB.sidearms[0])
		st.equip_left = 0.0
		run(st, 5)
		return st
	# One tap: the trigger is down for a single tick.
	var st: PlayerState = fresh.call()
	var shots: Array = []
	var when: Array[int] = []
	for tick in 60:
		var before := shots.size()
		PlayerSim.step(st, make_cmd(st, 0, 0, InputCmd.FIRE if tick == 0 else 0), _probe, DT, 0, shots)
		if shots.size() > before:
			when.append(tick)
	check(shots.size() == 3 and st.ammo() == def.mag_size - 3 and st.burst_left == 0, "one tap fires exactly three rounds (%d)" % shots.size())
	var gap := def.shot_interval() / DT
	check(when.size() == 3 and absf((when[2] - when[0]) - 2.0 * gap) <= 1.0, "at %d rounds a minute within the burst (ticks %s)" % [def.rpm, str(when)])
	# Holding the trigger down is still one burst.
	st = fresh.call()
	shots.clear()
	run(st, 90, 0, 0, InputCmd.FIRE, shots)
	check(shots.size() == 3, "holding the trigger down fires one burst, not more (%d rounds)" % shots.size())
	# Hammering the trigger: bursts come no faster than the pause allows.
	st = fresh.call()
	shots.clear()
	for tick in 120:
		PlayerSim.step(st, make_cmd(st, 0, 0, InputCmd.FIRE if tick % 2 == 0 else 0), _probe, DT, 0, shots)
	var most := ceili(120.0 * DT / def.cycle_time()) * 3
	check(shots.size() % 3 == 0 and shots.size() <= most and shots.size() >= most - 3, "hammering it for two seconds gives %d rounds, the most the pause between bursts allows" % shots.size())
	check(def.sustained_rpm() < def.rpm * 0.6, "so its rate over time (%d a minute) is well under its rate within a burst" % def.sustained_rpm())
	# Two rounds left: it fires those and stops.
	st = fresh.call()
	st.ammo_a = 2
	st.reserve_a = 0
	shots.clear()
	run(st, 1, 0, 0, InputCmd.FIRE, shots)
	run(st, 40, 0, 0, 0, shots)
	check(shots.size() == 2 and st.ammo() == 0 and st.burst_left == 0, "with two rounds left a burst is two rounds")
	# Switching weapons part-way through ends the burst.
	st = fresh.call()
	shots.clear()
	run(st, 1, 0, 0, InputCmd.FIRE, shots)
	check(st.burst_left == 2, "after the first round two are still to come")
	var w := StreamPeerBuffer.new()
	st.write(w)
	var back := PlayerState.new()
	var r := StreamPeerBuffer.new()
	r.data_array = w.data_array
	back.read(r)
	check(back.burst_left == 2 and not back.mispredicted(st), "a burst in progress survives the wire")
	back.burst_left = 1
	check(back.mispredicted(st), "and a client that lost count of it is corrected")
	run(st, 1, 0, 0, InputCmd.SLOT_B, shots)
	run(st, 60, 0, 0, 0, shots)
	check(shots.size() == 1 and st.burst_left == 0 and st.slot == 1, "switching weapons part-way through ends it")
	run(st, 1, 0, 0, InputCmd.SLOT_A, shots)
	run(st, 60, 0, 0, 0, shots)
	check(shots.size() == 1, "and it does not pick up again when the rifle comes back out")
	# One burst up close leaves a full-health player just alive; the fourth round finishes it.
	var burst_damage := roundi(def.damage_at(5.0)) * 3
	check(burst_damage < PlayerState.MAX_HEALTH and burst_damage + roundi(def.damage_at(5.0)) >= PlayerState.MAX_HEALTH, "one burst to the body takes %d of 100, so a kill needs a second pull or a headshot" % burst_damage)
	# Bots pull once per burst.
	var brain := BotBrain.new()
	brain.rng.seed = 3
	var pulls: Array[int] = []
	for tick in range(1, 601):
		if brain.pull_trigger(tick, def, 20.0):
			pulls.append(tick)
	var spaced := BotBrain.fire_style(def) == BotBrain.FIRE_SINGLE and pulls.size() > 5
	for i in range(1, pulls.size()):
		if pulls[i] - pulls[i - 1] < int(def.cycle_time() / DT):
			spaced = false
	check(spaced, "a bot pulls the trigger once a burst and waits for it to finish (%d pulls in ten seconds)" % pulls.size())


## The Cicada: a second SMG, faster and bigger than the Wasp but wilder.
func _test_cicada() -> void:
	print("cicada")
	var id := WeaponDB.find("Cicada SMG")
	check(WeaponDB.primaries.has(id), "the Cicada SMG is a primary")
	if id < 0:
		return
	var def := WeaponDB.get_def(id)
	var wasp := WeaponDB.get_def(WeaponDB.find("Wasp SMG"))
	check(def.weapon_class == WeaponDef.CLASS_SMG and def.automatic and def.ammo_type == wasp.ammo_type, "it is an automatic SMG in the Wasp's calibre")
	check(def.rpm > wasp.rpm, "it fires faster than the Wasp (%d against %d a minute)" % [def.rpm, wasp.rpm])
	check(def.mag_size > wasp.mag_size, "and holds more (%d against %d)" % [def.mag_size, wasp.mag_size])
	check(def.spread_hip > wasp.spread_hip and def.spread_ads > wasp.spread_ads, "its spread is wider from the hip and aimed (%.1f and %.2f against %.1f and %.2f degrees)" % [def.spread_hip, def.spread_ads, wasp.spread_hip, wasp.spread_ads])
	check(def.recoil_yaw > wasp.recoil_yaw * 1.5 and def.recoil_yaw > def.recoil_pitch, "it kicks sideways more than the Wasp, and more sideways than up (%.2f against %.2f)" % [def.recoil_yaw, wasp.recoil_yaw])
	var mine := ceili(PlayerState.MAX_HEALTH / maxf(roundf(def.damage_at(5.0)), 1.0))
	var theirs := ceili(PlayerState.MAX_HEALTH / maxf(roundf(wasp.damage_at(5.0)), 1.0))
	var my_time := (mine - 1) * def.shot_interval()
	var their_time := (theirs - 1) * wasp.shot_interval()
	check(theirs == 4 and mine == 5 and absf(my_time - their_time) < 0.02, "up close it takes one round more to kill than the Wasp and is done as soon (%d in %.0f ms, %d in %.0f)" % [mine, my_time * 1000.0, theirs, their_time * 1000.0])
	var st := PlayerState.new()
	PlayerSim.spawn(st, Vector3(-46, 0, 0), 0.0, id, WeaponDB.sidearms[0])
	st.equip_left = 0.0
	run(st, 5)
	var shots: Array = []
	run(st, 60, 0, 0, InputCmd.FIRE, shots)
	# The first round leaves at once, then one every 60 / rpm seconds.
	check(absi(shots.size() - roundi(def.rpm / 60.0)) <= 1, "held down for a second it fires %d rounds" % shots.size())


## The Locust: a fast, light machine gun with three boxes of rounds. The Badger's are
## bigger, and it has two.
func _test_locust() -> void:
	print("locust")
	var id := WeaponDB.find("Locust LMG")
	check(WeaponDB.primaries.has(id), "the Locust LMG is a primary")
	if id < 0:
		return
	var def := WeaponDB.get_def(id)
	var smg := WeaponDB.get_def(WeaponDB.find("Wasp SMG"))
	var badger := WeaponDB.get_def(WeaponDB.find("Badger LMG"))
	var biggest := true
	for other in WeaponDB.primaries + WeaponDB.sidearms:
		var size := WeaponDB.get_def(other).mag_size
		if other != badger.id and size >= badger.mag_size or other != id and other != badger.id and size >= def.mag_size:
			biggest = false
	check(biggest and def.mag_size == 75 and def.reserve == 150 and badger.mag_size == 100 and badger.reserve == 100, "the Badger holds the most rounds (%d + %d), the Locust comes next (%d + %d)" % [badger.mag_size, badger.reserve, def.mag_size, def.reserve])
	var cicada := WeaponDB.get_def(WeaponDB.find("Cicada SMG"))
	check(absf(def.punch() / cicada.punch() - 1.0) < 0.05 and def.punch() < smg.punch() and def.bullet_mass() > cicada.bullet_mass(), "its bullets get as far through things as an SMG's (%.2f N s; the SMGs have %.2f and %.2f)" % [def.punch(), cicada.punch(), smg.punch()])
	check(def.rpm > badger.rpm * 1.25 and def.rpm >= 800.0, "it fires fast (%d a minute, the Badger %d)" % [def.rpm, badger.rpm])
	check(def.damage_near < smg.damage_near and def.damage_near >= smg.damage_near * 0.8 and def.damage_far < smg.damage_far and def.damage_far >= smg.damage_far * 0.8,
			"a round does a little less than the SMG's (%d to %d against %d to %d)" % [def.damage_near, def.damage_far, smg.damage_near, smg.damage_far])
	var one_more := true
	for metres: float in [0.0, 5.0, 10.0, 15.0, 20.0, 25.0, 28.0, 32.0, 36.0, 44.0, 60.0, 100.0]:
		if _to_kill(def, metres) != _to_kill(smg, metres) + 1:
			one_more = false
	check(one_more, "it takes one more bullet than the SMG, near (%d against %d) and far (%d against %d)" % [_to_kill(def, 0.0), _to_kill(smg, 0.0), _to_kill(def, 100.0), _to_kill(smg, 100.0)])
	var gap := 0
	for i in 1000:
		if _to_kill(def, i * 0.1) != _to_kill(smg, i * 0.1) + 1:
			gap += 1
	check(gap <= 40, "at every distance but %.1f m of the first hundred" % (gap * 0.1))
	# Recoil in the middle of the automatic guns, up and sideways.
	var softer := [0, 0]
	var harder := [0, 0]
	for other in WeaponDB.primaries + WeaponDB.sidearms:
		var o := WeaponDB.get_def(other)
		if other == id or not o.automatic:
			continue
		softer[0] += int(o.recoil_pitch < def.recoil_pitch)
		harder[0] += int(o.recoil_pitch > def.recoil_pitch)
		softer[1] += int(o.recoil_yaw < def.recoil_yaw)
		harder[1] += int(o.recoil_yaw > def.recoil_yaw)
	check(softer[0] > 0 and harder[0] > 0 and softer[1] > 0 and harder[1] > 0, "medium recoil: some automatics kick less and some more, both up and sideways")
	var carbine := WeaponDB.get_def(WeaponDB.find("Kestrel Carbine"))
	check(def.reload_time >= carbine.reload_time * 2.0, "the reload takes at least twice the carbine's (%.1f s against %.1f)" % [def.reload_time, carbine.reload_time])
	check(def.mag_style == 1 and def.mag_dims.x < badger.mag_dims.x and def.mag_dims.y < badger.mag_dims.y and def.mag_dims.z < badger.mag_dims.z, "its magazine is a box, smaller than the Badger's")
	var least_zoom := true
	for other in WeaponDB.primaries + WeaponDB.sidearms:
		if other != id and WeaponDB.get_def(other).ads_fov >= def.ads_fov:
			least_zoom = false
	check(least_zoom, "aiming zooms in less than with any other gun (%.2fx)" % (80.0 / def.ads_fov))
	var shotgun := WeaponDB.get_def(WeaponDB.find("Bramble Shotgun"))
	check(def.muzzle_velocity > shotgun.muzzle_velocity and def.muzzle_velocity < smg.muzzle_velocity, "its bullets are faster than the shotgun's and slower than the SMG's (%d m/s)" % def.muzzle_velocity)
	# Play it through: the box, two reloads, the last box, and then nothing.
	var st := PlayerState.new()
	PlayerSim.spawn(st, Vector3(-46, 0, 0), deg_to_rad(-90.0), id, WeaponDB.sidearms[0])
	st.equip_left = 0.0
	run(st, 5)
	check(st.ammo() == def.mag_size and st.reserve() == def.mag_size * 2, "spawns with a full box and exactly two more in reserve")
	var shots: Array = []
	var drum_ticks := int(def.mag_size * def.shot_interval() * 60.0) + 30
	run(st, drum_ticks, 0, 0, InputCmd.FIRE, shots)
	check(shots.size() == def.mag_size and st.reload_left > 0.0, "the first box is %d shots, then it reloads itself" % shots.size())
	run(st, int(def.reload_time * 60.0) + 5)
	check(st.ammo() == def.mag_size and st.reserve() == def.mag_size, "the reload fills it and leaves one in reserve")
	run(st, drum_ticks, 0, 0, InputCmd.FIRE, shots)
	run(st, int(def.reload_time * 60.0) + 5)
	run(st, drum_ticks, 0, 0, InputCmd.FIRE, shots)
	run(st, 30, 0, 0, InputCmd.FIRE, shots)
	check(shots.size() == def.mag_size * 3 and st.ammo() == 0 and st.reload_left == 0.0, "after %d shots it is empty and cannot reload again" % shots.size())
	PlayerSim.step(st, make_cmd(st, 0, 0, InputCmd.RELOAD), _probe, DT, 0, shots)
	check(st.reload_left == 0.0, "pressing reload then does nothing")


func _test_ammo_drops() -> void:
	print("ammo drops")
	var carbine := WeaponDB.find("Kestrel Carbine")
	var lmg := WeaponDB.find("Badger LMG")
	var dmr := WeaponDB.find("Longreach DMR")
	var pistol := WeaponDB.find("Pocket Nine")
	var smg := WeaponDB.find("Wasp SMG")
	var dead := PlayerState.new()
	PlayerSim.spawn(dead, Vector3(-40, 0, 0), 0.0, lmg, pistol)
	var drop := AmmoDrop.from_state(dead, 7, 100)
	var total: int = drop.rounds[0]
	check(total + drop.mag == WeaponDB.get_def(lmg).max_rounds() and drop.rounds[1] == WeaponDB.get_def(pistol).max_rounds(), "a drop holds everything its owner carried")
	check(drop.mag == dead.ammo_a and total == dead.reserve_a, "the rounds in the gun on the ground stay in it; the spare ones lie loose")

	var me := PlayerState.new()
	PlayerSim.spawn(me, Vector3(-40, 0, 1), 0.0, carbine, pistol)
	check(drop.offer(me) == PackedInt32Array([0, 0]), "nothing is offered to someone already full")
	me.reserve_a = 60
	me.ammo_a = 5
	var want := WeaponDB.get_def(carbine).max_rounds() - 65
	check(drop.offer(me)[0] == want, "the same calibre is offered, up to what fits (%d)" % want)
	var before := me.reserve_a
	var got := drop.take(me)
	check(got[0] == want and me.reserve_a == before + want and drop.rounds[0] == total - want, "taking moves exactly that many rounds")
	check(drop.offer(me) == PackedInt32Array([0, 0]), "and then there is no room for more")

	var other := PlayerState.new()
	PlayerSim.spawn(other, Vector3(-40, 0, 1), 0.0, dmr, pistol)
	other.reserve_a = 0
	check(drop.offer(other)[0] == 0, "a different calibre is not offered")
	# 9 mm from a pistol feeds a 9 mm SMG.
	var third := PlayerState.new()
	PlayerSim.spawn(third, Vector3(-40, 0, 1), 0.0, smg, pistol)
	third.reserve_a = 0
	third.reserve_b = 0
	var offer := drop.offer(third)
	check(offer[0] + offer[1] == drop.rounds[1] and offer[0] > 0, "a sidearm's rounds can go to a primary of the same calibre")

	check(drop.in_reach(Vector3(-40, 0, 2)) and not drop.in_reach(Vector3(-40, 0, 4)) and not drop.in_reach(Vector3(-40, 3, 0)), "reach is a couple of metres, on the same level")
	check(not drop.expired(100 + AmmoDrop.LIFE_TICKS) and drop.expired(101 + AmmoDrop.LIFE_TICKS), "drops expire")
	var w := StreamPeerBuffer.new()
	drop.write(w, 400)
	var r := StreamPeerBuffer.new()
	r.data_array = w.data_array
	var back := AmmoDrop.read(r, 5000)
	check(back.id == 7 and back.pos == drop.pos and back.rounds == drop.rounds and back.weapons == drop.weapons and back.mag == drop.mag and back.born_tick == 5000 - 300, "a drop survives the wire, age included")
	# With the knife out, the gun left on the ground is the primary.
	dead.slot = PlayerState.SLOT_MELEE
	check(AmmoDrop.from_state(dead, 8, 0).held_weapon() == lmg, "dying with the knife out drops the primary")

	# --- swapping the gun in hand for the one on the ground
	dead.slot = 0
	dead.ammo_a = 17
	dead.reserve_a = 60
	var gun := AmmoDrop.from_state(dead, 9, 100)
	var hand := PlayerState.new()
	PlayerSim.spawn(hand, Vector3(-39, 0, 0), 0.0, dmr, pistol)
	hand.equip_left = 0.0
	hand.ammo_a = 4
	hand.reserve_a = 33
	hand.reload_left = 1.0
	check(gun.can_swap(hand) and gun.swap_slot(hand) == 0, "a different gun on the ground can be swapped for")
	gun.swap(hand, 500)
	check(hand.wpn_a == lmg and hand.ammo_a == 17 and hand.reserve_a == 60, "the gun comes with its magazine and its spare rounds (%d + %d)" % [hand.ammo_a, hand.reserve_a])
	check(hand.wpn_b == pistol and hand.slot == 0, "the other weapon is untouched")
	check(hand.equip_left > 0.0 and hand.reload_left == 0.0, "it is drawn like any weapon, and a reload under way is dropped")
	check(gun.held_weapon() == dmr and gun.mag == 4 and gun.rounds[gun.held] == 33, "the gun put down lies there with its own rounds")
	check(gun.pos == hand.pos and gun.born_tick == 500 and not gun.expired(500 + AmmoDrop.LIFE_TICKS), "where it was put down, with its time starting again")
	gun.swap(hand, 600)
	check(hand.wpn_a == dmr and hand.ammo_a == 4 and hand.reserve_a == 33 and gun.held_weapon() == lmg and gun.mag == 17 and gun.rounds[gun.held] == 60, "swapping back undoes it exactly")
	var same := PlayerState.new()
	PlayerSim.spawn(same, Vector3(-39, 0, 0), 0.0, lmg, pistol)
	check(not gun.can_swap(same), "there is no swapping for the very same gun")
	same.mods_a = WeaponDB.clean_mods(lmg, 1)
	if same.mods_a != 0:
		check(gun.can_swap(same), "the same gun with other attachments is a different gun")
	hand.slot = 1
	check(gun.swap_slot(hand) == 1, "with the sidearm out, it is the sidearm that is put down")
	hand.slot = PlayerState.SLOT_MELEE
	check(gun.swap_slot(hand) == 0, "with the knife out, a primary on the ground replaces the primary")
	gun.swap(hand, 700)
	check(hand.slot == 0 and hand.wpn_a == lmg, "and the new gun ends up in hand")
	hand.throw_left = 0.2
	check(not gun.can_swap(hand), "not in the middle of a throw")
	hand.throw_left = 0.0
	hand.alive = false
	check(not gun.can_swap(hand), "and not when dead")


func _test_melee() -> void:
	print("melee")
	check(WeaponDB.melee_id >= 0, "there is a melee weapon")
	var knife := WeaponDB.get_def(WeaponDB.melee_id)
	check(not WeaponDB.primaries.has(knife.id) and not WeaponDB.sidearms.has(knife.id), "it is not offered as a primary or sidearm")
	var st := make_state(Vector3(-46, 0, 0))
	var shots: Array = []
	var c := make_cmd(st, 0, 0, InputCmd.SLOT_C)
	PlayerSim.step(st, c, _probe, DT, 0, shots)
	check(st.slot == PlayerState.SLOT_MELEE and st.weapon_id() == knife.id and st.equip_left > 0.0, "the third slot is the knife")
	run(st, 20)
	var ammo := [st.ammo_a, st.reserve_a, st.ammo_b, st.reserve_b]
	run(st, 60, 0, 0, InputCmd.FIRE, shots)
	check(absf(shots.size() - knife.rpm / 60.0) <= 1.0, "holding the trigger swings %d times a second" % shots.size())
	check(ammo == [st.ammo_a, st.reserve_a, st.ammo_b, st.reserve_b] and st.reload_left == 0.0, "swinging uses no ammunition and never reloads")
	run(st, 30, 0, 0, InputCmd.AIM)
	check(st.aim_t == 0.0, "a knife cannot be aimed")
	run(st, 60, 127, 0, InputCmd.SPRINT)
	check(hspeed(st) > PlayerMotor.SPRINT_SPEED * 1.05, "running with the knife out is faster (%.2f m/s)" % hspeed(st))
	shots.clear()
	run(st, 3, 127, 0, InputCmd.SPRINT | InputCmd.FIRE, shots)
	check(shots.size() == 1, "a swing lands straight out of a sprint")

	check(knife.damage_near * knife.back_mult >= PlayerState.MAX_HEALTH and knife.damage_near < PlayerState.MAX_HEALTH, "from behind it kills outright; from the front it takes two")
	c = make_cmd(st, 0, 0, InputCmd.SLOT_A)
	PlayerSim.step(st, c, _probe, DT, 0, shots)
	check(st.slot == 0, "and back to the primary")


## One key swings the knife without putting the gun away.
func _test_quick_knife() -> void:
	print("quick knife")
	const F := InputCmd.MELEE
	var knife := WeaponDB.get_def(WeaponDB.melee_id)
	var st := make_state(Vector3(-46, 0, 0))
	var shots: Array = []
	var before := [st.slot, st.ammo_a, st.reserve_a, st.weapon_id()]
	run(st, 1, 0, 0, F, shots)
	check(shots.size() == 1 and shots[0].weapon == knife.id and shots[0].dir.angle_to(DetRng.cone(st.yaw, st.pitch, 0.0, 0)) < 0.001, "the swing lands the moment the key goes down")
	check([st.slot, st.ammo_a, st.reserve_a, st.weapon_id()] == before and st.hands_full(), "the gun and its rounds stay as they are")
	shots.clear()
	run(st, 30, 0, 0, F | InputCmd.FIRE | InputCmd.AIM, shots)
	check(shots.is_empty() and st.aim_t == 0.0, "for a while there is no firing, aiming or swinging again")
	run(st, 1, 0, 0, InputCmd.SLOT_B)
	run(st, 1, 0, 0, InputCmd.GRENADE)
	check(st.slot == 0 and st.throw_left == 0.0, "no other gun and no grenade either")
	run(st, 15, 0, 0, InputCmd.FIRE, shots)
	check(not st.hands_full() and shots.size() >= 1 and shots[0].weapon == st.weapon_id(), "then the gun fires again")

	st = make_state(Vector3(-46, 0, 0))
	st.ammo_a = 3
	run(st, 10, 0, 0, InputCmd.RELOAD)
	var reloading := st.reload_left > 0.0
	run(st, 1, 0, 0, F)
	check(reloading and st.reload_left == 0.0 and st.ammo_a == 3, "it breaks off a reload")
	st = make_state(Vector3(-46, 0, 0))
	run(st, 25, 0, 0, InputCmd.GRENADE)
	shots.clear()
	run(st, 1, 0, 0, F, shots)
	check(shots.is_empty(), "it waits for a throw to finish")

	# With the knife already out the key is a trigger like the other one.
	st = make_state(Vector3(-46, 0, 0))
	run(st, 1, 0, 0, InputCmd.SLOT_C)
	run(st, 20)
	shots.clear()
	run(st, 1, 0, 0, F, shots)
	check(shots.size() == 1 and st.stab_left == 0.0, "with the knife drawn it swings that")
	# Two cuts kill, so no trick with the keys may bring them close together.
	run(st, 1, 0, 0, InputCmd.SLOT_A)
	run(st, 1, 0, 0, F, shots)
	check(shots.size() == 1, "a swing, a change of weapon and a quick swing do not land together")
	run(st, 60)
	run(st, 1, 0, 0, InputCmd.SLOT_B)
	run(st, 1, 0, 0, F, shots)
	check(shots.size() == 2, "but one gun may still be on its way up when the key is pressed")


## What is different about each melee weapon, and that none of them is simply better.
func _test_melee_kinds() -> void:
	print("melee weapons")
	check(WeaponDB.melees.size() >= 6 and WeaponDB.melees[0] == WeaponDB.melee_id, "there are %d to choose from, and the field knife is what one has without choosing" % WeaponDB.melees.size())
	var best := {}
	for id in WeaponDB.melees:
		var def := WeaponDB.get_def(id)
		var n := def.display_name
		var st := make_state(Vector3(-46, 0, 0))
		st.melee = id
		run(st, 1, 0, 0, InputCmd.SLOT_C)
		run(st, 40)
		check(st.weapon_id() == id and st.def() == def, "%s: the third slot is that" % n)
		# One press: when it lands.
		var shots: Array = []
		run(st, 1, 0, 0, InputCmd.FIRE, shots)
		var ticks := 0
		while shots.is_empty() and ticks < 60:
			run(st, 1, 0, 0, 0, shots)
			ticks += 1
		run(st, 100, 0, 0, 0, shots)
		check(shots.size() == 1 and shots[0].weapon == id and absf(ticks * DT - def.windup) <= DT * 1.5, "%s: one press, one blow, after %.2f s" % [n, ticks * DT])
		shots.clear()
		run(st, 300, 0, 0, InputCmd.FIRE, shots)
		check(absf(shots.size() - def.rpm / 12.0) <= 1.01, "%s: held down for five seconds it lands %d" % [n, shots.size()])
		# With a gun in the other hand.
		st = make_state(Vector3(-46, 0, 0))
		st.melee = id
		shots.clear()
		run(st, 1, 0, 0, InputCmd.MELEE, shots)
		var busy := 1
		while st.hands_full() and busy < 200:
			run(st, 1, 0, 0, InputCmd.MELEE | InputCmd.FIRE if busy % 2 == 0 and busy < 20 else 0, shots)
			busy += 1
		check(shots.filter(func(ev: ShotEvent) -> bool: return ev.weapon == id).size() == 1 and st.slot == 0 and absf(busy * DT - def.quick) < 0.04, "%s: quickly, one blow, and the gun is back after %.2f s" % [n, busy * DT])
		check(def.quick >= def.shot_interval() - 0.12 or def.quick >= 0.44, "%s: that is no way to strike much faster" % n)
		check(def.damage_near * def.back_mult >= PlayerState.MAX_HEALTH, "%s: kills outright from behind" % n)
		var kill_time := (ceili(PlayerState.MAX_HEALTH / def.damage_near) - 1) * def.shot_interval() + def.windup
		check(kill_time >= 0.3 and kill_time <= 1.0, "%s: from the front it takes %.2f s" % [n, kill_time])
		for what: Array in [["speed", def.move_mult], ["reach", def.reach], ["kill", -kill_time], ["quick", -def.quick], ["blow", def.damage_near]]:
			if not best.has(what[0]) or what[1] > best[what[0]][0]:
				best[what[0]] = [what[1], n]
	var winners := {}
	for what: String in best:
		winners[best[what][1]] = true
	check(winners.size() >= 4, "each is best at something else (%s)" % ", ".join(winners.keys()))

	# Their size follows their reach, and the handle fits the figure's hand.
	var sizes: Array[Vector2] = []
	var wrong: Array[String] = []
	var in_the_way: Array[String] = []
	var cam := Camera3D.new()
	root.add_child(cam)
	for id in WeaponDB.melees:
		var def := WeaponDB.get_def(id)
		var tool := GunBuilder.build(def)
		var bounds := GunBuilder.bounds(tool)
		tool.free()
		var hand := GunBuilder.HANDLE_Z - def.body_size.z * 0.5
		var out := hand - bounds.position.z
		sizes.append(Vector2(def.reach, out))
		if not near(def.body_size.z, CharacterModel.ARM_WIDTH, 0.01) or bounds.end.z < hand + CharacterModel.ARM_WIDTH:
			wrong.append("%s: handle" % def.display_name)
		# A hook reaches its length along a slant.
		if not near(out, def.tool_length(), 0.15 if def.blade == WeaponDef.BLADE_HOOK else 0.03):
			wrong.append("%s: %.2f m of %.2f" % [def.display_name, out, def.tool_length()])
		# At rest nothing of it is in front of the crosshair.
		var view := Viewmodel.new()
		cam.add_child(view)
		var still := make_state(Vector3(-46, 0, 0))
		still.melee = id
		still.slot = PlayerState.SLOT_MELEE
		for i in 90:
			view.update(DT, still, Vector2.ZERO, Vector3.ZERO)
		var from := view.transform * Vector3(0.0, GunBuilder.HANDLE_Y, hand)
		var to := view.transform * (view.gun.get_node("Muzzle") as Node3D).position
		for i in 21:
			var at := from.lerp(to, i / 20.0)
			if Vector2(at.x, at.y).length() / -at.z < 0.08:
				in_the_way.append(def.display_name)
				break
		view.free()
	cam.free()
	check(wrong.is_empty(), "each has a handle as long as the hand is wide, and stands out as far as its reach says %s" % [wrong])
	sizes.sort()
	check(sizes[0].y < sizes[-1].y and near(WeaponDB.get_def(WeaponDB.melee_id).tool_length(), 0.65, 0.1), "the one that reaches furthest is the longest (%.2f to %.2f m)" % [sizes[0].y, sizes[-1].y])
	check(in_the_way.is_empty(), "held still, none is in front of the crosshair %s" % [in_the_way])

	# A heavy one can be called off by putting it away, and never lands twice.
	var hammer := WeaponDB.find("Lump Hammer")
	var st := make_state(Vector3(-46, 0, 0))
	st.melee = hammer
	run(st, 1, 0, 0, InputCmd.SLOT_C)
	run(st, 40)
	var shots: Array = []
	run(st, 8, 0, 0, InputCmd.FIRE, shots)
	run(st, 1, 0, 0, InputCmd.SLOT_A, shots)
	run(st, 100, 0, 0, 0, shots)
	check(shots.is_empty() and st.slot == 0, "changing weapons before a hammer lands calls the blow off")


func _test_grenades() -> void:
	print("grenades")
	check(WeaponDB.grenade_id >= 0, "there is a grenade")
	var def := WeaponDB.get_def(WeaponDB.grenade_id)
	var st := make_state(Vector3(-46, 0, 0))
	check(st.grenades == def.reserve and st.grenades > 0, "a fresh life carries %d" % st.grenades)
	var events: Array = []
	const G := InputCmd.GRENADE
	const FIRE := InputCmd.FIRE
	var pin := ceili(WeaponSim.PIN_TIME * 60.0)
	var full := def.fuse_ticks()
	run(st, 1, 0, 0, G, events)
	check(st.pin_left > 0.0 and st.cook == 0 and events.is_empty(), "pressing the key goes for the pin; the fuse is not lit yet")
	run(st, pin, 0, 0, G, events)
	check(st.pin_left == 0.0 and st.cook >= full - 1, "it runs from the moment the pin is out (%d ticks)" % st.cook)
	var held_for := st.cook
	var fired: Array = []
	run(st, 60, 0, 0, G | FIRE | InputCmd.AIM | InputCmd.SLOT_B, fired)
	check(fired.is_empty() and st.slot == 0 and st.aim_t == 0.0, "with the key held, it stays in the hand, and there is no firing, aiming or changing weapons")
	check(st.cook == held_for - 60 and st.grenades == def.reserve, "while the fuse burns down")
	run(st, 1, 0, 0, 0, events)
	check(events.is_empty() and st.throw_left > 0.0, "letting go starts the throw")
	run(st, 12, 0, 0, 0, events)
	check(events.size() == 1 and events[0].throw and events[0].weapon == def.id, "and one grenade leaves the hand")
	check(events[0].fuse < held_for - 60 and events[0].fuse > held_for - 75, "with what is left of its fuse (%d ticks)" % events[0].fuse)
	check(events[0].dir.angle_to(DetRng.cone(st.yaw, st.pitch, 0.0, 0)) < 0.001, "where its owner is looking")
	run(st, 40, 0, 0, 0, events)
	check(st.grenades == def.reserve - 1 and not st.hands_full() and events.size() == 1, "and the count goes down by one")
	run(st, 1, 0, 0, G, events)
	var tapped := 1
	while events.size() < 2 and tapped < 120:
		run(st, 1, 0, 0, 0, events)
		tapped += 1
	check(tapped <= pin + 10 and events.size() == 2, "a tap pulls the pin and throws (%.2f s)" % (tapped / 60.0))
	for i in def.reserve - 2:
		run(st, 40)
		run(st, 1, 0, 0, G, events)
		run(st, pin + 10, 0, 0, 0, events)
	run(st, 40)
	run(st, 60, 0, 0, G, events)
	check(st.grenades == 0 and events.size() == def.reserve and not st.throwing(), "no more throws than grenades carried (%d thrown)" % events.size())
	fired.clear()
	run(st, 1)
	run(st, 10, 0, 0, FIRE, fired)
	check(not fired.is_empty(), "afterwards the gun works again")

	# Held for too long.
	st = make_state(Vector3(-46, 0, 0))
	events.clear()
	run(st, pin + full + 5, 0, 0, G, events)
	check(events.size() == 1 and events[0].fuse == 0 and events[0].dir == Vector3.ZERO, "held for too long it goes off in the hand")
	check(st.grenades == def.reserve - 1 and st.cook == 0, "and that one is gone")

	# In hand, like a weapon.
	st = make_state(Vector3(-46, 0, 0))
	st.grenades = 2
	events.clear()
	run(st, 1, 0, 0, InputCmd.SLOT_B)
	run(st, 1, 0, 0, InputCmd.SLOT_D | FIRE, events)
	check(st.slot == PlayerState.SLOT_GRENADE and st.def() == def and st.weapon_id() == def.id, "its own key takes one in hand")
	run(st, 60, 0, 0, FIRE, events)
	check(not st.throwing() and events.is_empty(), "a trigger still down from the gun before does nothing to it")
	run(st, 1)
	run(st, pin + 30, 0, 0, FIRE, events)
	check(st.cook > 0 and st.cook < full - 20 and events.is_empty(), "fire pulls the pin, and holding it holds the grenade")
	run(st, 10, 0, 0, 0, events)
	check(events.size() == 1 and events[0].throw and events[0].fuse > 0, "letting go throws it")
	run(st, 20)
	check(st.slot == PlayerState.SLOT_GRENADE and st.equip_left > 0.0, "the next one comes to hand")
	run(st, 5, 0, 0, FIRE, events)
	run(st, 60, 0, 0, FIRE, events)
	check(st.cook > 0, "and fire pressed while it does is not lost")
	run(st, 1, 0, 0, 0, events)
	run(st, 30, 0, 0, 0, events)
	check(events.size() == 2 and st.grenades == 0 and st.slot == 1, "after the last one the weapon before is back")
	run(st, 40, 0, 0, InputCmd.SLOT_D)
	check(st.slot == 1, "with none left there is nothing to take in hand")
	st = make_state(Vector3(-46, 0, 0))
	run(st, 1, 0, 0, InputCmd.SLOT_D)
	run(st, 40)
	run(st, 30, 127, 0, FIRE | InputCmd.SPRINT)
	check(st.sprinting and st.cook > 0, "one can run with it")

	# The pin is its owner's business: nobody else is told.
	var seen := StreamPeerBuffer.new()
	Protocol.put_entity(seen, 1, st)
	st.cook = 0
	st.pin_left = 0.0
	var idle := StreamPeerBuffer.new()
	Protocol.put_entity(idle, 1, st)
	check(seen.data_array == idle.data_array, "what others are sent does not say whether the pin is out")

	# Flight: thrown level across open floor, it lands, bounces and stops.
	var ev := ShotEvent.new()
	ev.origin = Vector3(-46, 1.6, 0)
	ev.dir = Vector3(1, 0, 0)
	ev.weapon = def.id
	ev.throw = true
	var g := Grenade.thrown(ev, Vector3.ZERO, _probe, 1, 0, 0)
	check(g.fuse == full and g.vel.x > 10.0 and g.vel.y > 0.0, "thrown forward and a little up, with the fuse running")
	var bounces := 0
	var highest := g.pos.y
	var lowest := g.pos.y
	var ticks := 0
	while g.fuse > 0:
		g.step(_probe, DT)
		ticks += 1
		if g.bounced > 0.0:
			bounces += 1
		highest = maxf(highest, g.pos.y)
		lowest = minf(lowest, g.pos.y)
	check(ticks == roundi(def.fuse * 60.0), "the fuse runs for %.1f s" % def.fuse)
	check(bounces >= 2, "it bounces (%d times)" % bounces)
	check(lowest > 0.0 and g.pos.y < 0.2, "it never goes through the floor and ends up on it (y=%.2f)" % g.pos.y)
	check(g.pos.x > -40.0 and g.pos.x < -22.0, "it travels a sensible distance (%.1f m)" % (g.pos.x + 46.0))
	check(g.vel.length() < 3.0, "and has all but stopped by the time it goes off (%.2f m/s)" % g.vel.length())
	# Against a wall it comes back.
	ev.origin = Vector3(-49.0, 1.6, 0)
	ev.dir = Vector3(-1, 0, 0)
	g = Grenade.thrown(ev, Vector3.ZERO, _probe, 2, 0, 0)
	var min_x := g.pos.x
	while g.fuse > 0:
		g.step(_probe, DT)
		min_x = minf(min_x, g.pos.x)
	check(g.pos.x > min_x + 0.5 and min_x > -52.5, "a wall sends it back (turned at x=%.2f, ended at x=%.2f)" % [min_x, g.pos.x])
	# The same throw twice lands in the same place: clients can draw it themselves.
	var a := Grenade.thrown(ev, Vector3(2, 0, 1), _probe, 3, 0, 0)
	var b := Grenade.thrown(ev, Vector3(2, 0, 1), _probe, 3, 0, 0)
	var w := StreamPeerBuffer.new()
	b.write(w)
	var r := StreamPeerBuffer.new()
	r.data_array = w.data_array
	b = Grenade.read(r)
	while a.fuse > 0:
		a.step(_probe, DT)
		b.step(_probe, DT)
	check(a.pos.distance_to(b.pos) < 0.001, "a grenade rebuilt from the wire follows the same path")

	check(Grenade.blast_damage(def, 0.5) >= PlayerState.MAX_HEALTH, "the blast kills at arm's length")
	check(Grenade.blast_damage(def, def.range_far) == 0.0 and Grenade.blast_damage(def, def.range_far + 5.0) == 0.0, "and does nothing beyond %.1f m" % def.range_far)
	var mid := Grenade.blast_damage(def, 4.0)
	check(mid > 20.0 and mid < PlayerState.MAX_HEALTH, "in between it wounds (%.0f at 4 m)" % mid)


func _thrown(kind: String, from: Vector3, dir: Vector3) -> Grenade:
	var ev := ShotEvent.new()
	ev.origin = from
	ev.dir = dir.normalized()
	ev.weapon = WeaponDB.find(kind)
	ev.throw = true
	return Grenade.thrown(ev, Vector3.ZERO, _probe, 1, 0, 0)


## The fire of a blast goes out to all sides, and not through walls.
func _test_blast_fire() -> void:
	print("the fire of a blast")
	var fx := Fx.new()
	fx.client = GameClient.new()
	fx.client.probe = _probe
	# In the open, right beside a wall, and on the ground in a corner.
	for place: Array in [["in the open", Vector3(-46, 0.32, 0)], ["beside a wall", Vector3(-38.6, 0.32, -14)], ["in a corner", Vector3(-50.6, 0.32, -32.6)]]:
		var centre: Vector3 = place[1]
		var through := 0
		var far := 0.0
		var sides := {}
		for k in Fx.FLAMES:
			var way := fx._flame_way(centre, k, 1.0)
			through += int(not _probe.ray(centre, centre + way).is_empty())
			far = maxf(far, way.length())
			if Vector2(way.x, way.z).length() > 0.3:
				sides[roundi(Vector2(way.x, way.z).angle() / (PI * 0.5))] = true
		check(through == 0 and far > 1.5 and far <= Fx.FLAMES_REACH and sides.size() >= 2, "%s it spreads up to %.1f m and stays on this side of everything (%d through)" % [place[0], far, through])
	# One that sets the place alight covers all that is going to burn, and has more
	# fire in it than a frag.
	for kind: String in ["Molotov", "Incendiary Grenade"]:
		var radius := WeaponDB.get_def(WeaponDB.find(kind)).range_far
		var lump := Fx.FLAMES_SIZE * radius
		for place: Array in [["in the open", Vector3(-46, 0.32, 0)], ["in a corner", Vector3(-50.6, 0.32, -32.6)]]:
			var centre: Vector3 = place[1]
			var ways: Array[Vector3] = []
			var through := 0
			var far := 0.0
			for k in Fx.FLAMES_MOST:
				var way := fx._burning_way(centre, k, radius)
				ways.append(way)
				through += int(not _probe.ray(centre, centre + way).is_empty())
				far = maxf(far, Vector2(way.x, way.z).length())
			var bare := 0
			for i in 400:
				var p := Vector2.from_angle(i * 2.39996) * radius * sqrt((i + 0.5) / 400.0)
				if not _probe.ray(centre, centre + Vector3(p.x, 0.0, p.y)).is_empty():
					continue # on the other side of a wall
				bare += int(ways.all(func(way: Vector3) -> bool: return Vector2(way.x, way.z).distance_to(p) > lump * 0.6))
			check(through == 0 and far > radius * 0.98 and bare < 12, "the %s's covers all %.1f m around it %s (%d of 400 spots left out, %d through walls)" % [kind, radius, place[0], bare, through])
		check(Fx.FLAMES_MOST * pow(lump, 3.0) > 3.0 * Fx.FLAMES, "and is %.0f times as much fire as a frag's" % (Fx.FLAMES_MOST * pow(lump, 3.0) / Fx.FLAMES))
	fx.client.free()
	fx.free()


func _test_grenade_kinds() -> void:
	print("kinds of grenade")
	check(WeaponDB.grenades.size() >= 6 and WeaponDB.grenades[0] == WeaponDB.grenade_id, "there are %d to choose from, and the frag is what one has without choosing" % WeaponDB.grenades.size())
	for id in WeaponDB.grenades:
		var def := WeaponDB.get_def(id)
		var st := PlayerState.new()
		PlayerSim.spawn(st, Vector3(-46, 0, 0), 0.0, WeaponDB.primaries[0], WeaponDB.sidearms[0], 0, 0, -1, id)
		st.equip_left = 0.0
		var events: Array = []
		run(st, 1, 0, 0, InputCmd.GRENADE, events)
		run(st, 40, 0, 0, 0, events)
		check(st.grenades == def.reserve - 1 and events.size() == 1 and events[0].weapon == id and events[0].throw, "%s: %d carried, and the key throws one" % [def.display_name, def.reserve])
		# Held for three seconds: gone off by then, unless its fuse is longer or it has none.
		run(st, 40)
		events.clear()
		run(st, 210, 0, 0, InputCmd.GRENADE, events)
		check(events.is_empty() == (not def.has_fuse() or def.fuse > 3.4), "%s: held for long, it %s" % [def.display_name, "goes off" if not events.is_empty() else "waits"])
		if not def.has_fuse():
			run(st, 10, 0, 0, 0, events)
			check(events.size() == 1 and events[0].fuse == def.fuse_ticks(), "%s: and flies as if it had just been picked up" % def.display_name)
		check((def.effect == WeaponDef.EFFECT_BLAST) == (def.lasts == 0.0) and def.range_far > def.range_near - 0.001, "%s: its numbers fit what it does" % def.display_name)

	var g := _thrown("Impact Grenade", Vector3(-46, 1.6, 0), Vector3(1, 0, 0))
	var ticks := 0
	while g.fuse > 0 and ticks < 400:
		g.step(_probe, DT)
		ticks += 1
	check(ticks < 80 and g.pos.y < 0.2 and g.pos.x > -44.0, "an impact grenade goes off where it first comes down (after %.2f s, %.1f m off)" % [ticks * DT, g.pos.x + 46.0])
	g = _thrown("Molotov", Vector3(-46, 1.6, 0), Vector3(1, 0, 0))
	ticks = 0
	while g.fuse > 0 and ticks < 400:
		g.step(_probe, DT)
		ticks += 1
	check(ticks < 80 and g.pos.y < 0.2 and g.pos.x > -44.0, "so does a Molotov (after %.2f s, %.1f m off)" % [ticks * DT, g.pos.x + 46.0])
	g = _thrown("Incendiary Grenade", Vector3(-46, 1.6, 0), Vector3(1, 0, 0))
	ticks = 0
	var hits := 0
	while g.fuse > 0 and ticks < 400:
		g.step(_probe, DT)
		ticks += 1
		hits += int(g.bounced > 1.0)
	var burner := WeaponDB.get_def(WeaponDB.find("Incendiary Grenade"))
	var bottle := WeaponDB.get_def(WeaponDB.find("Molotov"))
	check(hits >= 2 and ticks == burner.fuse_ticks(), "an incendiary grenade bounces, %d times, and goes off after %.1f s" % [hits, ticks * DT])
	check(near(burner.range_far / bottle.range_far, 1.2, 0.01) and burner.lasts == 10.0, "its fire reaches a fifth further than a Molotov's, %.1f m, for %.0f s" % [burner.range_far, burner.lasts])
	check(not bottle.has_fuse() and bottle.reserve == WeaponDB.get_def(WeaponDB.grenade_id).reserve and bottle.damage_near < burner.damage_near, "of which there are as many as frags, and which burn a little less")

	g = _thrown("Sticky Charge", Vector3(-49.0, 1.6, 0), Vector3(-1, 0, 0))
	for i in 60:
		g.step(_probe, DT)
	var at := g.pos
	for i in 60:
		g.step(_probe, DT)
	check(g.resting and g.pos == at and at.y > 1.2 and g.fuse > 0, "a sticky charge stays on the wall it hits (%.1f m up)" % at.y)

	var hops := {}
	for n: String in ["Frag Grenade", "Mini Grenade"]:
		g = _thrown(n, Vector3(-46, 1.6, 0), Vector3(1, 0, 0))
		hops[n] = [0, 0.0]
		while g.fuse > 0:
			var was := g.pos
			g.step(_probe, DT)
			hops[n][0] += int(g.bounced > 1.0)
			hops[n][1] += Vector2(g.pos.x - was.x, g.pos.z - was.z).length()
	var aloft := 0
	for up in range(0, 90, 10):
		g = _thrown("Smoke Grenade", Vector3(-46, 1.6, 0), Vector3(cos(deg_to_rad(up)), sin(deg_to_rad(up)), 0))
		var landed := false
		while g.fuse > 0:
			g.step(_probe, DT)
			landed = landed or g.bounced > 0.0
		aloft += int(not landed)
	check(aloft == 0, "however high it is thrown, a smoke grenade comes down before it goes off")
	var mini := WeaponDB.get_def(WeaponDB.find("Mini Grenade"))
	var frag := WeaponDB.get_def(WeaponDB.grenade_id)
	check(hops["Mini Grenade"][1] > hops["Frag Grenade"][1] + 5.0 and mini.bounce > frag.bounce, "a mini grenade bounces further than a frag (%.0f m against %.0f, %d bounces against %d)" % [hops["Mini Grenade"][1], hops["Frag Grenade"][1], hops["Mini Grenade"][0], hops["Frag Grenade"][0]])
	check(mini.range_far < frag.range_far and mini.reserve > frag.reserve, "with a smaller blast, and more of them")

	# How near one has to go off to kill somebody unhurt.
	var kills_within := func(def: WeaponDef) -> float:
		var metres := 0.0
		while Grenade.blast_damage(def, metres) >= PlayerState.MAX_HEALTH:
			metres += 0.05
		return metres
	var impact := WeaponDB.get_def(WeaponDB.find("Impact Grenade"))
	var sticky := WeaponDB.get_def(WeaponDB.find("Sticky Charge"))
	var deadly := [kills_within.call(frag), kills_within.call(impact)]
	check(impact.damage_near > frag.damage_near and impact.range_far < frag.range_far and deadly[1] > 2.2 and deadly[1] < deadly[0], "an impact grenade hits harder than a frag over a smaller distance, and kills almost as far out (%.1f m against %.1f)" % [deadly[1], deadly[0]])
	check(sticky.range_far > frag.range_far, "a sticky charge has the widest blast (%.0f m)" % sticky.range_far)
	check(mini.throw_speed > frag.throw_speed + 4.0 and bottle.throw_speed > burner.throw_speed + 3.0, "a mini grenade is thrown faster than a frag, and a Molotov than an incendiary")

	var flash := WeaponDB.get_def(WeaponDB.find("Flash Grenade"))
	var eye := Vector3(0, 1.6, 0)
	var ahead := Vector3(0, 1.6, -5.0)
	var full := Grenade.dazzle(flash, ahead, eye, 0.0, 0.0)
	var away := Grenade.dazzle(flash, ahead, eye, PI, 0.0)
	var aside := Grenade.dazzle(flash, ahead, eye, PI * 0.5, 0.0)
	var far := Grenade.dazzle(flash, Vector3(0, 1.6, -18.0), eye, 0.0, 0.0)
	check(near(full, flash.lasts, 0.01), "looking at a flash close by costs %.1f s" % full)
	check(away < full * 0.25 and aside < full * 0.5 and aside > away, "looking away helps: %.1f s to the side, %.1f s with the back to it" % [aside, away])
	check(far < full * 0.6 and Grenade.dazzle(flash, Vector3(0, 1.6, -30.0), eye, 0.0, 0.0) == 0.0, "so does distance (%.1f s at 18 m, nothing at 30)" % far)


## Smoke and fire: where they are, how long for, and what they do.
func _test_zones() -> void:
	print("smoke and fire")
	var smoke_id := WeaponDB.find("Smoke Grenade")
	var fire_id := WeaponDB.find("Incendiary Grenade")
	check(Zone.left_by(WeaponDB.grenade_id, Vector3.ZERO, _probe, 0, 0) == null, "a frag leaves nothing behind")
	var at := Vector3(-38, 0.1, 2)
	var z := Zone.left_by(smoke_id, at, _probe, 0, 0)
	var zones: Array[Zone] = [z]
	var from := Vector3(-45, 1.6, 2)
	var to := Vector3(-31, 1.6, 2)
	check(not Zone.hidden(zones, from, to), "smoke is not there at once")
	z.age = 90
	check(z.fullness() == 1.0 and Zone.hidden(zones, from, to) and Zone.hidden(zones, to, from), "a moment later nobody sees through it, either way")
	check(not Zone.hidden(zones, from + Vector3(0, 0, 9), to + Vector3(0, 0, 9)) and not Zone.hidden(zones, from, from + Vector3(-3, 0, 0)), "past it and in front of it they do")
	check(z.around(at + Vector3(0, 1.5, 0)) == 1.0 and z.around(from) == 0.0, "in the middle of it there is nothing else to see")
	# Every way through the middle, at eye height.
	var open := 0
	for i in 72:
		var out := Vector3(cos(TAU * i / 72.0), 0.0, sin(TAU * i / 72.0)) * 8.0
		for y: float in [0.6, 1.1, 1.6]:
			var mid := Vector3(at.x, y, at.z)
			open += 0 if Zone.hidden(zones, mid - out, mid + out) else 1
	check(open == 0, "it has no holes (%d of 216 ways through)" % open)
	var life := roundi(WeaponDB.get_def(smoke_id).lasts * 60.0)
	z.age = life - 1
	check(not z.over() and not Zone.hidden(zones, from, to), "it thins out at the end")
	Zone.step(zones)
	check(zones.is_empty(), "and is gone after %.0f s" % (life / 60.0))

	# One that starts in the air settles on the floor under it.
	z = Zone.left_by(smoke_id, Vector3(-38, 4.5, 2), _probe, 0, 0)
	check(near(z.source().y, 4.5, 0.01), "smoke in the air comes out of the can")
	z.age = 90
	var low := [z]
	var open_air: Array[Zone] = []
	open_air.assign(low)
	check(z.source().y < 0.2 and Zone.hidden(open_air, from, to) and Zone.hidden(open_air, from + Vector3(0, -1.2, 0), to + Vector3(0, -1.2, 0)), "and settles on the floor, where it hides people")

	# It stops at walls.
	var wall := _probe.ray(Vector3(-46, 1.5, 0), Vector3(-60, 1.5, 0))
	z = Zone.left_by(smoke_id, wall.position + Vector3(0.6, -1.4, 0), _probe, 0, 0)
	var through := 0
	for spot in z.spots:
		through += 1 if spot.x < wall.position.x else 0
	check(through == 0 and z.spots.size() > 20, "no smoke gets through a wall")
	var again := Zone.left_by(smoke_id, wall.position + Vector3(0.6, -1.4, 0), _probe, 0, 0)
	check(again.spots == z.spots, "worked out twice, it is in the same places")

	# Fire.
	var f := Zone.left_by(fire_id, at, _probe, 0, 0)
	f.age = 90
	var wide := WeaponDB.get_def(fire_id).range_far
	check(f.burns(Vector3(-38, 0, 2)) and f.burns(Vector3(-38 + wide * 0.75, 0, 2)) and not f.burns(Vector3(-38 + wide * 1.25, 0, 2)), "a fire burns whoever stands in it, up to about %.1f m out" % wide)
	var cold := 0
	var hot := {}
	for id: int in [fire_id, WeaponDB.find("Molotov")]:
		var pool := Zone.left_by(id, at, _probe, 0, 0)
		pool.age = 90
		var reach := WeaponDB.get_def(id).range_far
		hot[id] = 0.0
		for i in 101:
			for j in 101:
				var off := Vector3(i - 50, 0, j - 50) * 0.1
				var burning := pool.burns(Vector3(-38, 0, 2) + off)
				hot[id] += 0.01 if burning else 0.0
				cold += int(not burning and off.length() < reach * 0.95)
	check(cold == 0, "there is nowhere to stand in the middle of one")
	check(near(hot[fire_id] / hot[WeaponDB.find("Molotov")], 1.44, 0.04), "an incendiary's covers %.0f m², a Molotov's %.0f" % [hot[fire_id], hot[WeaponDB.find("Molotov")]])
	check(not f.burns(Vector3(-38, 1.6, 2)), "but not somebody jumping over it")
	var high := Zone.left_by(fire_id, Vector3(-38, 3.0, 2), _probe, 0, 0)
	check(high.spots.size() == f.spots.size() and near(high.spots[0].y, 0.0, 0.02), "one that bursts in the air falls to the floor")
	zones = []
	Zone.add(zones, f)
	z = Zone.left_by(smoke_id, at + Vector3(1.5, 0, 0), _probe, 0, 0)
	Zone.add(zones, z)
	for i in 120:
		Zone.step(zones)
	check(zones == [z], "smoke puts a fire out")
	var w := StreamPeerBuffer.new()
	z.write(w)
	w.seek(0)
	var late := Zone.read(w)
	late.fill(_probe)
	check(late.age == z.age and late.spots == z.spots and late.smoke, "whoever joins later has the same smoke")
	for i in 40:
		Zone.add(zones, Zone.left_by(fire_id, at + Vector3(i * 0.1, 0, 20), _probe, 0, 0))
	check(zones.size() == Zone.MAX, "there are never more than %d at once" % Zone.MAX)


## What the server does with each kind of grenade.
func _test_grenade_effects() -> void:
	print("what grenades do")
	var srv := GameServer.new()
	srv.port = 27977
	srv.map_name = "yard"
	srv.bot_mode = "still"
	root.add_child(srv)
	srv.set_physics_process(false)
	srv.bot_mode = ""
	var a := srv._add_player("Ann", true, 0)
	var b := srv._add_player("Bob", true, 0)
	var mate := srv._add_player("Cat", true, 0)
	a.team = 0
	mate.team = 0
	b.team = 1
	const EAST := -PI * 0.5
	var put := func(p: ServerPlayer, pos: Vector3, yaw: float) -> void:
		PlayerSim.spawn(p.state, pos, yaw, WeaponDB.primaries[0], WeaponDB.sidearms[0])
		p.state.equip_left = 0.0
		p.protect_until = 0
		p.dazzled_until = 0
		p.hurt_by.clear()
		p.record(srv.tick)
	var throw := func(kind: String, from: Vector3, dir: Vector3, ticks := 1) -> Grenade:
		var ev := ShotEvent.new()
		ev.origin = from
		ev.dir = dir.normalized()
		ev.weapon = WeaponDB.find(kind)
		ev.throw = true
		srv._throw(a, ev)
		var g: Grenade = srv.grenades[-1]
		for i in ticks:
			srv.tick += 1
			srv._step_grenades()
		return g
	var burn := func(ticks: int) -> void:
		for i in ticks:
			srv.tick += 1
			srv._step_zones()

	# --- goes off on whoever it hits
	put.call(a, Vector3(-46, 0, 0), EAST)
	put.call(b, Vector3(-40, 0, 0), -EAST)
	put.call(mate, Vector3(-43, 0, 0), EAST)
	var g: Grenade = throw.call("Impact Grenade", Vector3(-46, 1.6, 0), Vector3(1, -0.1, 0), 60)
	check(srv.grenades.is_empty() and not b.state.alive and absf(g.pos.x + 40.0) < 0.6, "an impact grenade goes off on the enemy it hits (x=%.2f)" % g.pos.x)
	check(mate.state.health == PlayerState.MAX_HEALTH, "and flies past a team mate")
	put.call(b, Vector3(-40, 0, 0), -EAST)
	put.call(mate, Vector3(-43, 0, 0), EAST)
	throw.call("Grenade Launcher", Vector3(-46, 1.6, 0), Vector3(1, -0.1, 0), 12)
	check(srv.grenades.is_empty() and not b.state.alive and a.state.alive and srv.total_deaths_by[2] == 2, "so does one out of a launcher, sooner")
	a.kills -= 1

	# --- sticks to whoever it hits
	put.call(b, Vector3(-40, 0, 0), -EAST)
	g = throw.call("Sticky Charge", Vector3(-46, 1.6, 0), Vector3(1, -0.1, 0), 40)
	check(g.host == b.pid and g.fuse > 0 and b.state.alive, "a sticky charge takes hold of an enemy")
	var hold := g.pos - b.state.pos
	b.state.pos += Vector3(3, 0, 5)
	b.state.yaw += PI
	srv._step_grenades()
	var now := g.pos - b.state.pos
	check(near(now.x, -hold.x, 0.01) and near(now.y, hold.y, 0.01) and near(now.z, -hold.z, 0.01), "goes where they go, and turns as they turn")
	b.state.alive = false
	srv._step_grenades()
	for i in 40:
		srv._step_grenades()
	check(g.host == -1 and g.pos.y < 0.2, "and falls off when they fall")
	srv.grenades.clear()
	put.call(b, Vector3(-40, 0, 0), -EAST)
	throw.call("Sticky Charge", Vector3(-46, 1.6, 0), Vector3(1, -0.1, 0), 200)
	check(not b.state.alive and a.kills == 2, "left alone it kills, and that is credited")

	# --- flash
	put.call(a, Vector3(-46, 0, 0), EAST)
	put.call(b, Vector3(-36, 0, 2), -EAST)
	put.call(mate, Vector3(-37, 0, 2), -EAST)
	var flash := func(at: Vector3) -> void:
		var f := Grenade.new()
		f.owner = a.pid
		f.team = a.team
		f.weapon = WeaponDB.find("Flash Grenade")
		f.pos = at
		f.fuse = 1
		f.resting = true
		srv.grenades.append(f)
		srv.tick += 1
		srv._step_grenades()
	flash.call(Vector3(-41, 0.1, 2))
	var blind := (b.dazzled_until - srv.tick) * DT
	check(blind > 2.5 and b.state.health == PlayerState.MAX_HEALTH, "a flash blinds an enemy looking at it for %.1f s and does no harm" % blind)
	check(mate.dazzled_until == 0 and a.dazzled_until > srv.tick, "not a team mate, but whoever threw it")
	b.last_cmd = null
	var cmd := b.brain.think(srv.tick)
	check(cmd.buttons == InputCmd.CROUCH and cmd.move_x == 0 and cmd.move_y == 0, "a blinded bot ducks and waits")
	a.score = 0
	mate.score = 0
	srv._kill(b, mate, WeaponDB.primaries[0], false)
	check(a.score == GameServer.ASSIST_MIN and mate.score == 100, "blinding somebody a team mate then kills is an assist (%d)" % a.score)
	put.call(b, Vector3(-36, 0, 2), -EAST)
	b.dazzled_by = -1
	flash.call(Vector3(-41, 0.1, 2) + Vector3(0, -3, 0))
	check(b.dazzled_until == 0, "nothing gets through the floor")

	# --- smoke
	var sees := func() -> bool:
		return srv.probe.sees(a.state.eye_pos(), b.state.pos, 0.0, 0.0, 0.0)
	put.call(a, Vector3(-46, 0, 2), EAST)
	put.call(b, Vector3(-36, 0, 2), -EAST)
	var before: bool = sees.call()
	throw.call("Smoke Grenade", Vector3(-41, 0.3, 2), Vector3(0, -1, 0), 200)
	burn.call(60)
	check(before and not sees.call() and srv.probe.zones.size() == 1, "smoke hides an enemy")
	srv.spotting.spot(a, 0.0)
	check(not srv.spotting.has(b.pid), "who cannot be spotted through it")
	check(srv.probe.line_clear(a.state.eye_pos(), b.state.eye_pos()), "bullets go through")
	check(b.state.health == PlayerState.MAX_HEALTH, "and it hurts nobody")
	burn.call(1000)
	check(sees.call() and srv.probe.zones.is_empty(), "until it is gone")

	# --- fire
	put.call(b, Vector3(-38, 0, 2), EAST)
	put.call(mate, Vector3(-39, 0, 2), EAST)
	put.call(a, Vector3(-37, 0, 2), EAST)
	a.kills = 0
	throw.call("Incendiary Grenade", Vector3(-38, 0.6, 3.0), Vector3(0, -1, 0), 20)
	check(srv.probe.zones.is_empty(), "an incendiary grenade does not burst on the ground")
	srv.grenades.clear()
	throw.call("Molotov", Vector3(-38, 0.6, 3.0), Vector3(0, -1, 0), 20)
	check(srv.probe.zones.size() == 1 and not srv.probe.zones[0].smoke, "a Molotov does, at once")
	burn.call(120)
	check(b.state.health < 90 and b.state.alive and mate.state.health == PlayerState.MAX_HEALTH, "two seconds in the fire cost an enemy %d, a team mate nothing" % (PlayerState.MAX_HEALTH - b.state.health))
	check(a.state.health == b.state.health, "and whoever lit it as much as the enemy")
	put.call(a, Vector3(-46, 0, 2), EAST)
	burn.call(200)
	check(not b.state.alive and a.kills == 1, "it kills in the end, and the kill is credited")
	put.call(b, Vector3(-39, 0, 1.5), EAST)
	b.brain.on_spawn()
	b.brain._yaw = EAST
	cmd = b.brain.think(srv.tick)
	var step := Vector3(cmd.move_x, 0, -cmd.move_y).rotated(Vector3.UP, cmd.yaw).normalized()
	check(step.dot((b.state.pos - srv.probe.zones[0].pos).slide(Vector3.UP).normalized()) > 0.6, "a bot steps out of the fire")
	put.call(b, Vector3(-38, 0, 2), EAST)
	srv._put_on_team(a, 1)
	burn.call(60)
	check(b.state.health == PlayerState.MAX_HEALTH, "once they have changed sides their fire hurts nobody")

	# --- choosing
	srv._set_loadout(a, PackedInt32Array([WeaponDB.primaries[1], 0, WeaponDB.sidearms[1], 0, WeaponDB.melees[2], WeaponDB.grenades[3]]))
	a.is_bot = false
	srv._spawn(a)
	check(a.state.melee == WeaponDB.melees[2] and a.state.nade == WeaponDB.grenades[3] and a.state.grenades == WeaponDB.get_def(WeaponDB.grenades[3]).reserve, "the server hands out what was chosen")
	srv._set_loadout(a, PackedInt32Array([WeaponDB.primaries[1], 0, WeaponDB.sidearms[1], 0, WeaponDB.primaries[0], 200]))
	srv._spawn(a)
	check(a.state.melee == WeaponDB.melee_id and a.state.nade == WeaponDB.grenade_id, "and the ordinary ones to whoever asks for nonsense")
	srv.queue_free()


## Points and the hill by themselves: how one is taken, held, disputed and paid
## for, and how it goes over the wire.
func _test_objectives() -> void:
	print("objectives")
	var draw := RandomNumberGenerator.new()
	draw.seed = 5
	var drawn := {}
	for i in 90:
		drawn[GameMode.pick("", draw)] = true
	check(drawn.size() == 3 and GameMode.pick("Hill", draw) == GameMode.HILL and GameMode.pick("point", draw) == GameMode.POINT, "a server not told which mode starts in any of the three, and one that is starts in that")
	var ticks := func(o: Objective, orange: int, blue: int, until: int, most := 2000) -> int:
		o.inside = PackedInt32Array([orange, blue])
		for i in most:
			if o.step(DT) == until:
				return i + 1
		return -1
	var o := Objective.new()
	var alone: int = ticks.call(o, 1, 0, Objective.TAKEN)
	check(absi(alone - roundi(Objective.POINT_SECONDS / DT)) <= 1 and o.owner == 0, "one player takes a free point in %.1f s" % (alone * DT))
	var lost: int = ticks.call(o, 0, 1, Objective.LOST)
	check(absi(lost - alone) <= 1 and o.owner == Objective.NOBODY, "the other team first has to clear it, which takes as long again")
	var taken: int = ticks.call(o, 0, 1, Objective.TAKEN)
	check(absi(taken - alone) <= 1 and o.owner == 1, "and then takes it")
	var many: Array = [1, 2, 3, 8].map(func(n: int) -> int: return ticks.call(Objective.new(), n, 0, Objective.TAKEN))
	check(many[0] > many[1] and many[1] > many[2] and many[2] == many[3] and absi(many[2] - alone / 2) <= 1, "more of them are faster, up to three (%s ticks)" % ", ".join(many.map(func(n: int) -> String: return str(n))))
	o = Objective.new()
	ticks.call(o, 1, 0, -1, 150)
	var half := o.hold
	ticks.call(o, 3, 1, -1, 300)
	check(half < -0.4 and o.hold == half and o.contested(), "with both teams in it nothing moves")
	ticks.call(o, 0, 0, -1, 150)
	var less := o.hold
	ticks.call(o, 0, 0, -1, 600)
	check(less > half and less < 0.0 and o.hold == 0.0 and o.owner == Objective.NOBODY, "left alone, what somebody had got of it goes back slowly")
	ticks.call(o, 1, 0, Objective.TAKEN)
	ticks.call(o, 0, 1, -1, 120)
	var dented := o.hold
	ticks.call(o, 0, 0, -1, 600)
	check(dented > -0.7 and o.hold == -1.0 and o.owner == 0, "and to whoever has it")
	var paid := func(o2: Objective, seconds: float) -> int:
		var sum := 0
		for i in roundi(seconds / DT):
			sum += o2.pay(DT)
		return sum
	o.inside = PackedInt32Array([0, 0])
	check(paid.call(o, 60.0) == 30, "a point pays its owner 30 a minute, with nobody in it too")
	o.inside = PackedInt32Array([1, 2])
	check(paid.call(o, 60.0) == 0, "and nothing while the other team disputes it")
	o.owner = Objective.NOBODY
	o.inside = PackedInt32Array([1, 0])
	check(paid.call(o, 60.0) == 0, "nobody's pays nobody")
	var h := Objective.new()
	h.hill = true
	h.radius = Objective.HILL_RADIUS
	ticks.call(h, 0, 1, Objective.TAKEN)
	check(paid.call(h, 60.0) == 60, "the hill pays 60 a minute")
	o.pos = Vector3(10, 2, 0)
	check(o.has(Vector3(14.4, 2, 0)) and not o.has(Vector3(14.6, 2, 0)), "a point reaches %.1f m out" % o.radius)
	check(o.has(Vector3(10, 3.5, 0)) and not o.has(Vector3(10, 6, 0)) and not o.has(Vector3(10, -1, 0)), "and up to somebody on a crate, but not to the floor above or below")
	check(h.radius > o.radius * 1.5, "the hill is larger")
	# On the wire.
	var same := true
	for owner: int in [-1, 0, 1]:
		for hold: float in [-1.0, -0.37, 0.0, 0.5, 1.0]:
			for inside: Array in [[0, 0], [1, 0], [2, 3], [7, 20]]:
				var out := Objective.new()
				out.owner = owner
				out.hold = hold
				out.inside = PackedInt32Array(inside)
				var w := StreamPeerBuffer.new()
				out.write(w)
				same = same and w.data_array.size() == 2
				w.seek(0)
				var back := Objective.new()
				var news := back.read(w)
				same = same and back.owner == owner and near(back.hold, hold, 0.006) and back.contested() == out.contested() and back.alone() == out.alone() and news == (owner != -1)
	check(same, "it goes over the wire in two bytes")
	# What the player reads.
	o = Objective.new()
	o.letter = "B"
	var says: Array[String] = []
	for step: Array in [[-1, 0.0, 1, 0], [0, -1.0, 1, 0], [0, -0.5, 1, 0], [1, 0.8, 1, 0], [0, -1.0, 1, 1]]:
		o.owner = step[0]
		o.hold = step[1]
		o.inside = PackedInt32Array([step[2], step[3]])
		says.append(ObjectiveBar.say(o, 0))
	check(says == (["TAKING POINT B", "POINT B IS YOURS", "SECURING POINT B", "CLEARING POINT B", "POINT B IS CONTESTED"] as Array[String]), "the line under the scores says what is going on (%s)" % ", ".join(says))


## Whole rounds of Point and Hill on a server.
func _test_objective_rounds() -> void:
	print("objective rounds")
	var srv := GameServer.new()
	srv.port = 27938
	srv.map_name = "yard"
	srv.mode = GameMode.POINT
	srv.fill = 0
	root.add_child(srv)
	srv.set_physics_process(false)
	var letters := srv.objectives.map(func(o: Objective) -> String: return o.letter)
	check(srv.mode == GameMode.POINT and letters == ["A", "B", "C"], "a round of Point has three (%s)" % ", ".join(letters))
	var a := srv._add_player("A", true, 0)
	var b := srv._add_player("B", true, 0)
	var put := func(p: ServerPlayer, pos: Vector3) -> void:
		PlayerSim.spawn(p.state, pos, 0.0, WeaponDB.primaries[0], WeaponDB.sidearms[0])
	var go := func(seconds: float) -> void:
		for i in roundi(seconds / DT):
			srv._step_objectives()
	var home := {}
	for p: ServerPlayer in [a, b]:
		home[p] = srv.map.spawns_of(p.team)[0][0]
		put.call(p, home[p])
	var first := srv.objectives[0]
	put.call(a, first.pos)
	go.call(Objective.POINT_SECONDS + 0.1)
	check(first.owner == a.team and a.score == 300 and srv.total_taken == 1, "whoever takes one alone gets %d points" % a.score)
	put.call(a, home[a])
	go.call(20.0)
	check(near(srv.scores[a.team], 10.0, 1.0) and srv.scores[b.team] == 0, "then the team scores for as long as it has it (%d in 20 s)" % srv.scores[a.team])
	put.call(a, first.pos)
	put.call(b, first.pos + Vector3(1, 0, 0))
	var had := srv.scores[a.team]
	go.call(10.0)
	check(srv.scores[a.team] == had and first.contested(), "but not while an enemy is in it")
	b.state.alive = false
	go.call(4.0)
	check(srv.scores[a.team] == had + 2 and not first.contested(), "a dead one does not count")
	put.call(b, home[b])
	had = srv.scores[a.team]
	var before := a.score
	srv._kill(b, a, WeaponDB.primaries[0], false, 10.0)
	check(srv.scores[a.team] == had and a.kills == 1 and a.score >= before + GameServer.KILL_POINTS, "a kill scores for the player and not for the team")
	srv.limits[GameMode.POINT] = had + 1
	srv.scores[a.team] = had + 1
	srv._physics_process(DT)
	check(srv.phase == Protocol.PHASE_INTERMISSION, "the round ends at the limit of its mode")
	# Votes for the mode, next to those for the map.
	var c := srv._add_player("C", false, 911)
	var d := srv._add_player("D", false, 912)
	srv._on_vote(c, GameMode.HILL, Protocol.VOTE_MODE)
	srv._on_vote(c, 3, Protocol.VOTE_MAP)
	srv._on_vote(d, 3, Protocol.VOTE_MODE)
	srv._on_vote(d, 0, 2)
	check(srv.mode_votes() == PackedInt32Array([0, 0, 1]) and srv.map_votes()[3] == 1 and d.mode_vote == -1 and d.map_vote == -1, "a player votes for a mode and for a map, and anything else is ignored")
	srv._on_vote(c, Protocol.NO_VOTE, Protocol.VOTE_MODE)
	check(srv.mode_votes() == PackedInt32Array([0, 0, 0]) and srv.map_votes()[3] == 1, "each can be taken back without the other")
	var places := {}
	var hills := {}
	for i in 40:
		srv.next_mode = GameMode.POINT if i % 2 == 0 else GameMode.HILL
		srv._start_round()
		if srv.mode == GameMode.POINT:
			places[srv.picks] = true
		elif srv.objectives.size() == 1 and srv.objectives[0].letter == "H" and srv.objectives[0].radius == Objective.HILL_RADIUS:
			hills[srv.picks[0]] = true
	check(places.size() >= 8 and hills.size() == srv.map.hill_spots.size(), "every round draws its places afresh (%d different in 20 rounds of Point, %d in 20 of Hill)" % [places.size(), hills.size()])
	check(srv.objectives[0].owner == Objective.NOBODY and srv.scores == ([0, 0] as Array[int]), "and they are nobody's again")
	srv.map.hill_spots.clear()
	srv._start_round()
	check(srv.mode == GameMode.DEATHMATCH and srv.objectives.is_empty(), "a map without a place for the hill plays a deathmatch")
	srv._kill(b, a, WeaponDB.primaries[0], false, 10.0)
	check(srv.scores[a.team] == 1, "where kills do score")
	srv.queue_free()
	await physics_frame

	# --- bots play for them
	srv = GameServer.new()
	srv.port = 27939
	srv.map_name = "yard"
	srv.mode = GameMode.POINT
	srv.fill = 8
	srv.hibernates = false
	root.add_child(srv)
	srv.set_physics_process(false)
	# How soon depends on how their fights go, so give them time.
	while srv.tick < 60 * 1500 and (srv.total_taken < 2 or srv.scores[0] + srv.scores[1] <= 5):
		srv._physics_process(DT)
	check(srv.total_taken >= 2 and srv.scores[0] + srv.scores[1] > 5, "bots go for them (%d taken in %d s, %d to %d)" % [srv.total_taken, srv.tick / 60, srv.scores[0], srv.scores[1]])
	srv.queue_free()
	await physics_frame


## What a player gets for points and the hill: taking one, staying in it, and
## kills in defence of it.
func _test_objective_points() -> void:
	print("points for holding and defending")
	var shares := func(hill: bool) -> Array:
		return range(1, 13).map(func(n: int) -> int: return GameServer.taken_points(hill, n))
	check(shares.call(false) == [300, 150, 100, 75, 60, 50, 50, 50, 50, 50, 50, 50], "300 for a point, shared by those who take it, and 50 each from six on (%s)" % str(shares.call(false)))
	check(shares.call(true) == [500, 250, 166, 125, 100, 83, 71, 62, 55, 50, 50, 50], "500 for the hill, and 50 each from ten on (%s)" % str(shares.call(true)))
	var every := [0.0, 30.0, 60.0, 600.0].map(func(t: float) -> float: return GameServer.hold_every(t))
	check(near(every[0], 5.0, 0.001) and near(every[1], 3.5, 0.001) and near(every[2], 2.0, 0.001) and near(every[3], 2.0, 0.001), "holding pays every 5 s at first, and every 2 s from a minute on")

	var srv := GameServer.new()
	srv.port = 27940
	srv.map_name = "yard"
	srv.mode = GameMode.HILL
	srv.fill = 0
	root.add_child(srv)
	srv.set_physics_process(false)
	var a := srv._add_player("A", true, 0)
	var b := srv._add_player("B", true, 0)
	var mate := srv._add_player("Mate", true, 0)
	mate.team = a.team
	b.team = 1 - a.team
	var hill := srv.objectives[0]
	var put := func(p: ServerPlayer, off: Vector3) -> void:
		PlayerSim.spawn(p.state, hill.pos + off, 0.0, WeaponDB.primaries[0], WeaponDB.sidearms[0])
	var far := Vector3(0, 0, 60)
	# At which second `p` was paid, over so many seconds.
	var paid_at := func(p: ServerPlayer, seconds: float) -> Array[float]:
		var out: Array[float] = []
		for i in roundi(seconds / DT):
			var had := p.score
			srv._step_objectives()
			if p.score != had:
				out.append((i + 1) * DT if p.score == had + 10 else -1.0)
		return out
	put.call(a, Vector3.ZERO)
	put.call(mate, Vector3(2, 0, 0))
	put.call(b, far)
	while hill.owner == Objective.NOBODY:
		srv._step_objectives()
	check(a.score == 250 and mate.score == 250, "two who take the hill together get %d and %d" % [a.score, mate.score])
	put.call(mate, far)
	var at: Array[float] = paid_at.call(a, 90.0)
	var gaps: Array[float] = []
	for i in at.size() - 1:
		gaps.append(at[i + 1] - at[i])
	var falling := true
	for i in gaps.size() - 1:
		falling = falling and gaps[i + 1] <= gaps[i] + 0.02
	check(near(at[0], 5.0, 0.05) and falling and near(gaps[-1], 2.0, 0.02), "staying in it pays 10 after 5 s, then ever faster, up to every 2 s")
	check(at.filter(func(t: float) -> bool: return t <= 60.0).size() in range(16, 20), "%d times in the first minute" % at.filter(func(t: float) -> bool: return t <= 60.0).size())
	check(mate.score == 250, "and nothing to somebody elsewhere")
	put.call(b, Vector3(3, 0, 0))
	check(paid_at.call(a, 10.0).is_empty() and paid_at.call(b, 1.0).is_empty(), "nor to anybody while both teams are in it")
	put.call(b, far)
	check(paid_at.call(a, 10.0).size() == 5, "after which it goes on as before")
	put.call(a, far)
	paid_at.call(a, 2.0)
	put.call(a, Vector3.ZERO)
	check(paid_at.call(a, 10.0).size() == 5, "and so it does after a step outside")
	put.call(a, far)
	paid_at.call(a, 4.0)
	put.call(a, Vector3.ZERO)
	check(near(paid_at.call(a, 6.0)[0], 5.0, 0.05), "but not after a longer one, that starts over")
	a.state.alive = false
	srv._step_objectives()
	put.call(a, Vector3.ZERO)
	check(near(paid_at.call(a, 6.0)[0], 5.0, 0.05), "as does dying")
	hill.owner = b.team
	hill.hold = Objective.side(b.team)
	check(paid_at.call(a, 2.0).is_empty(), "being in the enemy's pays nothing")

	# --- kills. `killer` and `victim` say how far from the middle they are.
	var bonus := func(owner: int, killer: float, victim: float, dead := false) -> int:
		hill.owner = owner
		put.call(a, Vector3(0, 0, killer))
		put.call(b, Vector3(0, 0, victim))
		a.state.alive = not dead
		var had := a.score
		srv._kill(b, a, WeaponDB.primaries[0], false, 10.0)
		return a.score - had - GameServer.KILL_POINTS
	var ours := a.team
	check(bonus.call(ours, 2.0, 19.5) == 50, "a kill within 20 m from inside a place your team has pays 50 more")
	check(bonus.call(ours, 2.0, 20.5) == 0, "further away it does not")
	check(bonus.call(ours, 12.0, 15.0) == 0, "nor from outside")
	check(bonus.call(ours, 2.0, 19.5, true) == 0, "nor for whoever is dead by then")
	check(bonus.call(ours, 40.0, 4.0) == 50, "a kill on somebody who is in it to take it pays 50 more from anywhere")
	check(bonus.call(ours, -2.0, 4.0) == 50, "and no more than that from inside")
	check(bonus.call(Objective.NOBODY, -2.0, 4.0) == 0 and bonus.call(b.team, -2.0, 4.0) == 0, "in a place your team does not have there is nothing to defend")
	srv.queue_free()
	await physics_frame


## Voting on the next map: how votes are counted, what the server does with the
## result, and a real client going along with it.
func _test_map_vote() -> void:
	print("map vote")
	var ballot := MapDB.ballot()
	check(not ballot.has("range") and not ballot.has("yard"), "the Range is not on the ballot, nor what is behind the main menu")
	check(ballot.size() == MapDB.MAPS.size() - 1 and ballot.size() >= 4, "every other map is (%s)" % ", ".join(ballot))
	var first := RandomNumberGenerator.new()
	first.seed = 3
	var drawn := {}
	for i in 300:
		drawn[MapDB.pick("", first)] = true
		drawn[MapDB.pick("nowhere", first)] = true
	check(drawn.size() == ballot.size() and drawn.keys().all(func(m: String) -> bool: return ballot.has(m)), "a server that is not told where to start does so on any of those")
	check(MapDB.pick("yard", first) == "yard" and MapDB.pick("range", first) == "range", "the other two can still be asked for by name")

	# --- counting
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var draw := func(votes: Array, times := 400) -> Dictionary:
		var out := {}
		for i in times:
			var got := GameServer.draw_winner(PackedInt32Array(votes), rng)
			out[got] = out.get(got, 0) + 1
		return out
	check(draw.call([1, 3, 2, 0]).keys() == [1], "the map with the most votes is next")
	var two: Dictionary = draw.call([2, 0, 2, 1])
	check(two.size() == 2 and two.get(0, 0) > 140 and two.get(2, 0) > 140, "a tie is drawn at random between the maps in it (%d and %d of 400)" % [two.get(0, 0), two.get(2, 0)])
	var none: Dictionary = draw.call([0, 0, 0, 0])
	check(none.size() == 4 and none.values().min() > 60, "with no votes that is all of them (%s of 400)" % ", ".join(none.values().map(func(n: int) -> String: return str(n))))

	# --- on the server
	var srv := GameServer.new()
	srv.port = 27936
	srv.map_name = "yard"
	srv.fill = 4
	root.add_child(srv)
	srv.set_physics_process(false)
	var a := srv._add_player("A", false, 901)
	var b := srv._add_player("B", false, 902)
	var c := srv._add_player("C", false, 903)
	var bot: ServerPlayer = null
	for p: ServerPlayer in srv.players.values():
		if p.is_bot:
			bot = p
	var cold := ballot.find("coldstore")
	var vesp := ballot.find("vespers")
	srv._on_vote(a, cold)
	srv._on_vote(b, vesp)
	srv._on_vote(c, vesp)
	check(srv.map_votes()[cold] == 1 and srv.map_votes()[vesp] == 2, "each player's vote counts")
	bot.map_vote = cold
	check(srv.map_votes()[cold] == 1, "a bot's never does")
	bot.map_vote = -1
	srv._on_vote(c, cold)
	check(srv.map_votes()[cold] == 2 and srv.map_votes()[vesp] == 1, "voting again moves your vote, it does not add one")
	srv._on_vote(c, ballot.size())
	srv._on_vote(c, 200)
	check(c.map_vote == cold, "a vote for something not on the ballot is ignored")
	srv._on_vote(c, Protocol.NO_VOTE)
	check(srv.map_votes()[cold] == 1, "a vote can be taken back")
	srv._remove_player(b)
	check(srv.map_votes()[vesp] == 0, "and goes when its player leaves")
	for p: ServerPlayer in srv.players.values():
		p.entered = true # nobody here is still in the menu they joined to
	# Ticks without the network: only what the match does at the end of a round.
	var turn := func(ticks: int) -> void:
		for i in ticks:
			srv._physics_process(DT)
	srv._end_round()
	turn.call(GameServer.INTERMISSION_SECONDS * GameServer.TICK_RATE - 1)
	check(srv.map_name == "yard" and srv.phase == Protocol.PHASE_INTERMISSION, "voting stays open while the scoreboard is up")
	srv._on_vote(c, cold)
	var old_map := srv.map
	turn.call(1)
	check(srv.map_name == "coldstore" and srv.map.display_name == "Coldstore" and not is_instance_valid(old_map), "then the winner replaces the old map")
	check(srv.phase == Protocol.PHASE_INTERMISSION and srv.map_votes().size() == ballot.size() and srv.map_votes().count(0) == ballot.size(), "everyone gets a moment to load it, and the votes start again from nothing")
	var sun_was := srv.clock.start
	turn.call(GameServer.MAP_LOAD_SECONDS * GameServer.TICK_RATE)
	check(srv.phase == Protocol.PHASE_PLAYING and srv.scores == ([0, 0] as Array[int]), "the round starts there")
	check(srv.clock.start != sun_was and srv.clock.since == srv.tick, "at another time of day")
	var at_home := true
	for p: ServerPlayer in srv.players.values():
		at_home = at_home and p.state.alive and srv.map.spawns_of(p.team).any(func(s: Array) -> bool: return p.state.pos.distance_to(s[0]) < 0.6)
	check(at_home, "with everybody on a spawn point of the new map")
	var before := {}
	for p: ServerPlayer in srv.players.values():
		before[p.pid] = p.state.pos
	turn.call(240)
	var walked := 0
	for p: ServerPlayer in srv.players.values():
		if p.is_bot and before.has(p.pid) and p.state.pos.distance_to(before[p.pid]) > 4.0:
			walked += 1
	check(walked >= 1, "and the bots find their way around it (%d on the move)" % walked)
	# The same map again. The coin decides who comes in where.
	old_map = srv.map
	var kept := 0
	var changed := 0
	var right := true
	for i in 20:
		srv._on_vote(a, cold)
		var was := srv.map.swapped
		srv._end_round()
		srv.phase_end_tick = srv.tick + 1
		turn.call(1)
		if srv.map.swapped == was:
			kept += 1
			right = right and srv.phase == Protocol.PHASE_PLAYING
		else:
			changed += 1
			right = right and srv.phase == Protocol.PHASE_INTERMISSION
			turn.call(GameServer.MAP_LOAD_SECONDS * GameServer.TICK_RATE)
			right = right and srv.phase == Protocol.PHASE_PLAYING
		right = right and srv.map == old_map and a.state.pos.x * (-1.0 if a.team == 0 else 1.0) * (-1.0 if srv.map.swapped else 1.0) > 0.0
	check(right and kept + changed == 20, "voting for the map you are on plays it again, without the wait unless the teams change ends")
	check(kept >= 3 and changed >= 3, "which they do about every other time (%d of 20)" % changed)
	var flat := MapDB.instantiate("range")
	check(range(20).all(func(_i: int) -> bool: return not srv._draw_ends(flat)), "but never on the Range, where the distances are measured from one end")
	flat.free()
	srv._remove_player(a)
	srv._remove_player(c)
	var stayed := true
	for i in 6:
		srv._end_round()
		srv.phase_end_tick = srv.tick + 1
		turn.call(1)
		stayed = stayed and srv.map == old_map
	check(stayed, "with only bots on the server there is no vote, and it stays where it is")
	srv.queue_free()

	# --- over the network, with worlds of their own
	ClientInput.setup_actions()
	var here := SubViewport.new()
	here.own_world_3d = true
	root.add_child(here)
	var host := GameServer.new()
	host.port = 27937
	host.map_name = "yard"
	host.mode = GameMode.POINT
	host.fill = 4
	here.add_child(host)
	var there := SubViewport.new()
	there.own_world_3d = true
	root.add_child(there)
	var guest := GameClient.new()
	guest.port = 27937
	there.add_child(guest)
	var wait := func(done: Callable) -> bool:
		for i in 600:
			await physics_frame
			if done.call():
				return true
		return false
	var let_in: bool = await wait.call(func() -> bool: return guest.in_game)
	guest.ask_spawn()
	var joined: bool = let_in and await wait.call(func() -> bool: return guest.state.alive and guest.votes.size() == ballot.size())
	check(joined and guest.map_name == "yard" and guest.my_vote == -1, "a client joins and is told how the vote stands")
	check(guest.mode == GameMode.POINT and guest.limit == GameMode.LIMITS[GameMode.POINT] and guest.objectives.size() == 3 and range(3).all(func(i: int) -> bool: return guest.objectives[i].pos == host.objectives[i].pos),
			"and what the round is about, and where")
	host.objectives[1].owner = 1
	host.objectives[1].hold = 1.0
	var heard: bool = await wait.call(func() -> bool: return guest.objectives[1].owner == 1 and guest.objectives[1].hold == 1.0)
	check(heard and guest.objectives[0].owner == Objective.NOBODY, "it hears when one changes hands")
	guest.vote_map(vesp)
	guest.vote_mode(GameMode.HILL)
	var counted: bool = await wait.call(func() -> bool: return guest.votes[vesp] == 1 and guest.mode_votes == PackedInt32Array([0, 0, 1]))
	check(counted and guest.my_vote == vesp and guest.my_mode_vote == GameMode.HILL, "its votes for a map and for a mode are counted and it hears so")
	host._end_round()
	host.phase_end_tick = host.tick + 20
	var moved: bool = await wait.call(func() -> bool: return guest.map_name == "vespers")
	check(moved and guest.map.display_name == "Vespers", "when the round is over it loads the map that won")
	var wiped: bool = await wait.call(func() -> bool: return guest.my_vote == -1 and guest.votes[vesp] == 0 and guest.my_mode_vote == -1 and guest.mode_votes[GameMode.HILL] == 0)
	check(wiped, "and can vote on the one after")
	var playing: bool = await wait.call(func() -> bool: return guest.phase == Protocol.PHASE_PLAYING and guest.state.alive and guest.state.pos.distance_to(host.players[guest.my_pid].state.pos) < 0.5)
	check(guest.mode == GameMode.HILL and guest.objectives.size() == 1 and guest.objectives[0].hill and guest.objectives[0].pos == host.objectives[0].pos, "the round there is of the mode that won")
	var wrong := guest.stat_corrections
	Input.action_press("move_forward")
	for i in 90:
		await physics_frame
	Input.action_release("move_forward")
	check(guest.map.swapped == host.map.swapped, "it has the teams at the ends the server drew")
	check(is_equal_approx(guest.clock.start, host.clock.start) and guest.clock.since == host.clock.since and guest.clock.running, "it has the time of day the round started at")
	check(playing and guest.stat_corrections == wrong, "and plays on there with every step predicted right (%d corrections)" % (guest.stat_corrections - wrong))
	# And the same map from the other end.
	host._end_round()
	host.phase = Protocol.PHASE_INTERMISSION
	host._change_map("vespers", not host.map.swapped)
	host.map_chosen = true
	host.phase_end_tick = host.tick + 30
	var loaded := guest.stat_maps
	var turned: bool = await wait.call(func() -> bool: return guest.stat_maps > loaded and guest.phase == Protocol.PHASE_PLAYING and guest.state.alive)
	var home := func(p: Vector3) -> bool: return host.map.spawns_of(guest.my_team).any(func(s: Array) -> bool: return p.distance_to(s[0]) < 1.0)
	check(turned and guest.map.swapped == host.map.swapped and home.call(guest.state.pos), "when the teams change ends it does too, and comes in at the other one")
	guest.leave()
	there.queue_free()
	here.queue_free()
	await physics_frame


## The end a team has is painted in its colours, whichever that is.
func _test_ends() -> void:
	print("ends")
	var seen := []
	for swapped: bool in [false, true]:
		var map := MapDB.instantiate("highsteel") as BlockoutMap
		map.swapped = swapped
		map.visual = true
		map.merged = false
		map.for_bots = false
		root.add_child(map)
		seen.append([map._material("orange").get_shader_parameter("base_color"), map._material("blue").get_shader_parameter("base_color"),
				map._material("dirt").get_shader_parameter("base_color"), map.spawns_of(0), map.spawns_of(1)])
		map.free()
	var a: Array = seen[0]
	var b: Array = seen[1]
	check(a[0] == b[1] and a[1] == b[0] and a[0] != a[1] and a[2] == b[2], "when the teams change ends, their colours on the walls go with them")
	check(a[3] == b[4] and a[4] == b[3] and a[3] != a[4], "and so do the places they come in at")


## Bullets going through things: momentum against toughness times thickness (see
## Surface). The walls stand in the air well above the map, out of everything's way.
func _test_penetration() -> void:
	print("penetration")
	# --- how hard each gun hits
	var loads := {} # what is in the gun -> what a bullet from it has to get through things
	for id: int in WeaponDB.primaries + WeaponDB.sidearms:
		var gun := WeaponDB.get_def(id)
		if gun.launches():
			continue
		for att: AttachmentDef in WeaponDB.options(gun, AttachmentDef.SLOT_AMMO):
			var d := gun if att == null else WeaponDB.get_def(id, WeaponDB.with_mod(0, att.slot, att.index))
			loads["%s, %s" % [gun.display_name, att.display_name if att != null else "standard"]] = d.punch()
	var deepest: String = loads.keys().reduce(func(m: String, k: String) -> String: return k if loads[k] > loads[m] else m)
	var birdshot := 0.0
	var others := INF
	for k: String in loads:
		if k.ends_with("Birdshot"):
			birdshot = maxf(birdshot, loads[k])
		else:
			others = minf(others, loads[k])
	check(deepest.begins_with("Condor Heavy Rifle") and near(loads[deepest], 45.0, 3.0), "of everything that fires, the heavy rifle hits hardest (%s, %.1f N s)" % [deepest, loads[deepest]])
	check(birdshot > 0.0 and birdshot * 5.0 < others and others > 0.5, "and birdshot by far the least (%.2f N s; the next least has %.2f)" % [birdshot, others])
	var carbine := WeaponDB.get_def(WeaponDB.find("Kestrel Carbine"))
	var condor := WeaponDB.get_def(WeaponDB.find("Condor Heavy Rifle"))
	var known := true
	for id: int in WeaponDB.primaries + WeaponDB.sidearms:
		var gun := WeaponDB.get_def(id)
		known = known and (gun.launches() or Surface.MASS.has(gun.ammo_type))
	check(known and near(carbine.momentum(), Surface.MASS["5.56 mm"] * 0.001 * carbine.muzzle_velocity, 0.001), "momentum is what the bullet weighs times how fast it leaves the barrel (%.1f g x %.0f m/s = %.2f N s for the carbine)" % [Surface.MASS["5.56 mm"], carbine.muzzle_velocity, carbine.momentum()])
	check(WeaponDB.get_def(WeaponDB.melee_id).momentum() == 0.0, "a knife goes through nothing")
	var slugs := loads.keys().filter(func(k: String) -> bool: return k.ends_with("Slugs")).map(func(k: String) -> float: return loads[k])
	check(slugs.size() == 4 and slugs.max() < loads["Kestrel Carbine, standard"] and slugs.min() > loads["Wasp SMG, standard"], "slugs are too wide to get further than a carbine's bullets, but further than an SMG's (%.2f to %.2f N s against %.2f and %.2f)" % [slugs.min(), slugs.max(), loads["Kestrel Carbine, standard"], loads["Wasp SMG, standard"]])
	check(loads["Bison .50, standard"] < loads["Rook Rifle, standard"] * 0.8 and loads["Bison .50, standard"] > loads["Ridgeback Revolver, standard"], "the Bison gets further than the revolver and not as far as the big rifles (%.2f N s against %.2f and %.2f)" % [loads["Bison .50, standard"], loads["Ridgeback Revolver, standard"], loads["Rook Rifle, standard"]])
	var tough := Surface.TOUGHNESS
	check(minf(tough[Surface.CONCRETE], tough[Surface.METAL]) > tough[Surface.WOOD] * 2.0 and tough[Surface.WOOD] > tough[Surface.GLASS] * 2.0, "concrete and metal are the toughest, then wood, and glass the least")
	check(Surface.toughness[Surface.GROUND] == Surface.toughness[Surface.CONCRETE] and Surface.toughness[Surface.PLANT] == Surface.toughness[Surface.WOOD], "the ground and grass are as tough as concrete, and leaves as wood")
	check(tough[Surface.BODY] > tough[Surface.WOOD] * 1.5 and tough[Surface.BODY] < tough[Surface.CONCRETE] / 1.5, "a player is tougher than wood and less so than concrete")
	check(Surface.toughness[Surface.CARPET] == Surface.toughness[Surface.WOOD] and BlockoutMap.PAINTS.carpet[1] == Surface.CARPET and BlockoutMap.PAINTS.rug[1] == Surface.CARPET, "and carpets are as tough as wood")

	var srv := GameServer.new()
	srv.port = 27935
	srv.map_name = "yard"
	srv.fill = 0
	srv.known_spread = true
	root.add_child(srv)
	srv.set_physics_process(false)
	var map := srv.map as KitMap
	map.symmetric = false
	const Y := 50.0
	map.box(Vector3(0.03, Y, 0), Vector3(0.06, 4, 4), "wall") # 6 cm of concrete, near face at x = 0
	map.box(Vector3(0.05, Y, 10), Vector3(0.1, 4, 4), "wood") # two boards that touch
	map.box(Vector3(0.12, Y, 10), Vector3(0.04, 4, 4), "wood")
	map.box(Vector3(0.05, Y, 20), Vector3(0.1, 4, 4), "wood") # wood, with metal in the middle of it
	map.box(Vector3(0.05, Y, 20), Vector3(0.02, 4, 4), "red")
	map.box(Vector3(0.05, Y, 30), Vector3(0.1, 4, 4), "wood") # two with a gap
	map.box(Vector3(1.05, Y, 30), Vector3(0.1, 4, 4), "wood")
	map.box(Vector3(0.01, Y, 40), Vector3(0.02, 4, 4), "red") # a metal plate
	map.box(Vector3(1.0, Y, 50), Vector3(2.0, 4, 4), "wall") # a block
	var ball := StaticBody3D.new()
	ball.collision_layer = MoveProbe.WORLD_MASK
	ball.position = Vector3(0.1, Y, 60)
	var round_shape := CollisionShape3D.new()
	round_shape.shape = SphereShape3D.new()
	round_shape.shape.radius = 0.1
	ball.add_child(round_shape)
	map.add_child(ball)
	map.add_pane(Vector3(0, Y, 70), Vector3(0.04, 4, 4)) # two windows
	map.add_pane(Vector3(1, Y, 70), Vector3(0.04, 4, 4))
	map.hollow(0.03, func() -> void: map.box(Vector3(0.6, Y, 90), Vector3(1.2, 1.2, 1.2), "wood")) # a crate
	map.hollow(0.005, func() -> void: map.lathe(Transform3D(Basis.IDENTITY, Vector3(0.3, Y - 0.5, 100)), [Vector2(0.3, 0.0), Vector2(0.3, 1.0)], 10, "navy")) # a drum
	map.terrain(-4.0, 4.0, 106.0, 114.0, 2.0, func(x: float, _z: float) -> float: return Y + 1.0 if x > -1.0 else Y - 3.0, func(_at: Vector3, _up: Vector3) -> String: return "sand")
	for i in 3:
		await physics_frame

	# --- what is in the way, and what it costs
	var behind := func(z: float, dir := Vector3.RIGHT, momentum := 1000.0) -> Vector2:
		var from := Vector3(0, Y, z) - dir * 2.0
		return srv.probe.through(srv.probe.ray(from, from + dir * 4.0), dir, momentum)
	var plain: Vector2 = behind.call(0.0)
	check(near(plain.x, 0.06, 0.005) and near(plain.y, 3.0, 0.02) and srv.probe.exit_normal.is_equal_approx(Vector3.RIGHT), "6 cm of concrete take %.2f N s: %.1f for each" % [plain.y, tough[Surface.CONCRETE]])
	var slant := Vector3(1, 0, 1).normalized()
	check(near(behind.call(0.0, slant).y, 3.0 * sqrt(2.0), 0.02), "and %.2f at 45 degrees, where there is more of it in the way" % behind.call(0.0, slant).y)
	check(near(behind.call(10.0).y, 14.0 * tough[Surface.WOOD], 0.02) and near(behind.call(10.0).x, 0.14, 0.005), "boards that touch are one (%.2f N s for 14 cm)" % behind.call(10.0).y)
	check(near(behind.call(20.0).y, 8.0 * tough[Surface.WOOD] + 2.0 * tough[Surface.METAL], 0.02), "where wood and metal are in the same place the metal counts (%.2f N s)" % behind.call(20.0).y)
	check(near(behind.call(30.0).x, 0.1, 0.005) and near(behind.call(30.0).y, 10.0 * tough[Surface.WOOD], 0.02), "a gap ends it")
	check(behind.call(0.0, Vector3.RIGHT, 2.9).y == INF and behind.call(0.0, Vector3.RIGHT, 3.1).y < INF, "with less momentum than that nothing gets through, with more it does")
	check(behind.call(60.0).y == INF and behind.call(110.0, Vector3.RIGHT, 1000.0).y == INF, "nothing gets through what has no far side, such as the ground")
	var crate: Vector2 = behind.call(90.0)
	check(near(crate.x, 1.2, 0.005) and near(crate.y, 6.0 * tough[Surface.WOOD], 0.02), "a crate of 1.2 m is two boards of 3 cm to a bullet (%.2f N s)" % crate.y)
	var drum: Vector2 = behind.call(100.0)
	check(near(drum.x, 0.6, 0.03) and near(drum.y, 1.0 * tough[Surface.METAL], 0.05), "a drum is two sheets of half a centimetre (%.2f N s)" % drum.y)
	var torso := Hitbox.depth(Vector3.ZERO, 0.0, Vector3(-Hitbox.TORSO_R, 1.1, 0), Vector3.RIGHT)
	var skull := Hitbox.depth(Vector3.ZERO, 0.0, Vector3(-Hitbox.HEAD_R, 1.63, 0), Vector3.RIGHT)
	check(near(torso, Hitbox.TORSO_R * 2.0, 0.01) and near(skull, Hitbox.HEAD_R * 2.0, 0.01), "a player is %.2f m through the chest and %.2f through the head" % [torso, skull])

	# --- through the server
	var a := srv._add_player("A", true, 0)
	var b := srv._add_player("B", true, 0)
	var mate := srv._add_player("Mate", true, 0)
	var c := srv._add_player("C", true, 0)
	check(a.team == mate.team and b.team == c.team and a.team != b.team, "two on each side")
	var far := Vector3(-200, Y, 0)
	# One bullet from 5 m in front of x = 0, chest high on whoever stands at `spots`. Returns [damage to each, the bullet].
	var shoot := func(weapon: String, mods: int, z: float, spots: Array) -> Array:
		var id := WeaponDB.find(weapon)
		var hit := [b, c]
		for i in 2:
			PlayerSim.spawn(hit[i].state, Vector3(spots[i], Y - 1.1, z) if i < spots.size() else far, 0.0, WeaponDB.primaries[0], WeaponDB.sidearms[0])
			hit[i].state.health = 10000
			hit[i].protect_until = 0
		for p: ServerPlayer in [a, mate]:
			PlayerSim.spawn(p.state, far, 0.0, WeaponDB.primaries[0], WeaponDB.sidearms[0])
		srv.tick += 1
		for q: ServerPlayer in srv.players.values():
			q.record(srv.tick)
		var ev := ShotEvent.new()
		ev.origin = Vector3(-5, Y, z)
		ev.dir = Vector3.RIGHT
		ev.weapon = id
		ev.mods = mods
		var shot := Projectile.from_shot(ev, a.pid, a.team, 0.0)
		shot.gravity = 0.0
		srv.projectiles.append(shot)
		for i in 6:
			srv._step_projectiles()
		srv.projectiles.clear()
		return [10000 - b.state.health, 10000 - c.state.health, shot]
	var share := func(def: WeaponDef, cost: float) -> float: return maxf(1.0 - cost / def.momentum(), 0.0)
	var clear: Array = shoot.call("Kestrel Carbine", 0, 80.0, [3.0])
	check(clear[0] == roundi(carbine.damage_near), "in the open a carbine bullet does %d" % clear[0])
	var wall: Array = shoot.call("Kestrel Carbine", 0, 10.0, [3.0])
	var left: float = share.call(carbine, 14.0 * tough[Surface.WOOD])
	check(wall[0] == roundi(carbine.damage_near * left) and left > 0.3 and left < 0.7, "behind 14 cm of wood %d of that is left: the %.0f %% of its momentum it still has" % [wall[0], left * 100.0])
	var after: Projectile = shoot.call("Kestrel Carbine", 0, 10.0, [])[2]
	check(not after.dead and near(after.vel.length(), carbine.muzzle_velocity * left, 1.0), "and the bullet flies on at %.0f m/s, not %.0f" % [after.vel.length(), carbine.muzzle_velocity])
	var in_open: Projectile = shoot.call("Kestrel Carbine", 0, 80.0, [])[2]
	check(after.distance < in_open.distance * 0.8 and near(after.distance, after.pos.x + 5.0, 0.01), "so it gets there later (%.0f m in the time of %.0f)" % [after.distance, in_open.distance])
	var heavy: Array = shoot.call("Condor Heavy Rifle", 0, 10.0, [3.0])
	check(heavy[0] / condor.damage_near > wall[0] / carbine.damage_near + 0.2, "the heavy rifle keeps more behind the same boards (%d of %d)" % [heavy[0], roundi(condor.damage_near)])
	var slug := WeaponDB.find_attachment("Slugs")
	var slug_mods := WeaponDB.with_mod(0, slug.slot, slug.index)
	check(shoot.call("Condor Heavy Rifle", 0, 50.0, [3.0])[0] == 0 and shoot.call("Bramble Shotgun", slug_mods, 50.0, [3.0])[0] == 0, "but not even that gets through 2 m of concrete, nor a slug")
	check(shoot.call("Pocket Nine", 0, 0.0, [3.0])[0] == 0 and shoot.call("Pocket Nine", 0, 40.0, [3.0])[0] > 0, "a pistol bullet stays in 6 cm of concrete and gets through 2 cm of metal")
	# A slug pays for being wide: the same metal takes more of its speed than of a carbine's.
	var wide: Projectile = shoot.call("Bramble Shotgun", slug_mods, 40.0, [])[2]
	var pump := WeaponDB.get_def(WeaponDB.find("Bramble Shotgun"), slug_mods)
	check(near(wide.kept, 1.0 - 2.0 * tough[Surface.METAL] * pump.area / pump.momentum(), 0.01) and wide.kept < shoot.call("Kestrel Carbine", 0, 40.0, [])[2].kept, "2 cm of metal leave a slug %.0f %% of its speed, less than a carbine's bullet" % (wide.kept * 100.0))
	var buck_left: float = shoot.call("Bramble Shotgun", 0, 90.0, [])[2].kept
	check(buck_left < 0.5, "a crate leaves buckshot %d %% of its momentum, where a carbine keeps %d %%" % [roundi(buck_left * 100.0), roundi(shoot.call("Kestrel Carbine", 0, 90.0, [])[2].kept * 100.0)])
	var bird := WeaponDB.find_attachment("Birdshot")
	var bird_mods := WeaponDB.with_mod(0, bird.slot, bird.index)
	var bird_stopped: Array = shoot.call("Bramble Shotgun", bird_mods, 90.0, [3.0])
	check(bird_stopped[0] == 0 and bird_stopped[2].dead, "and stops birdshot")
	var bird_pair: Array = shoot.call("Bramble Shotgun", bird_mods, 80.0, [2.0, 5.0])
	check(bird_pair[0] > 0 and bird_pair[1] == 0, "and so does whoever it hits")
	check(shoot.call("Kestrel Carbine", 0, 10.0, [0.14 + PlayerMotor.RADIUS])[0] == wall[0], "someone with their back to the far side of the boards is no safer")
	var gap: Projectile = shoot.call("Kestrel Carbine", 0, 30.0, [])[2]
	check(near(gap.kept, share.call(carbine, 20.0 * tough[Surface.WOOD]), 0.01), "two thin walls cost what they are thick together (%.0f %% left)" % (gap.kept * 100.0))
	var leaning: Projectile = shoot.call("Condor Heavy Rifle", 0, 10.0, [-PlayerMotor.RADIUS])[2]
	check(near(leaning.kept, share.call(condor, torso * 100.0 * tough[Surface.BODY] + 14.0 * tough[Surface.WOOD]), 0.01), "a wall someone leans on is not skipped (%.0f %% left)" % (leaning.kept * 100.0))
	# The server can be told otherwise.
	check(Surface.use("wood:0.4, metal:2").is_empty() and near(Surface.toughness[Surface.WOOD], 0.4, 0.001) and near(Surface.toughness[Surface.PLANT], 0.4, 0.001) and Surface.toughness[Surface.METAL] == 2.0 and Surface.toughness[Surface.CONCRETE] == tough[Surface.CONCRETE], "a server can make wood and metal tougher and leave the rest")
	check(shoot.call("Kestrel Carbine", 0, 10.0, [3.0])[0] == 0, "and then those boards stop the carbine")
	check(Surface.use("wool:1,wood,metal:x,glass:-1").size() == 4 and Surface.toughness == Surface._standard(), "what makes no sense changes nothing")

	# --- glass
	var pane_cost: float = 4.0 * tough[Surface.GLASS]
	var glazed: Array = shoot.call("Kestrel Carbine", 0, 70.0, [3.0])
	check(glazed[0] == roundi(carbine.damage_near * share.call(carbine, pane_cost * 2.0)) and glazed[0] > clear[0] * 0.85 and glazed[2].passed.size() == 1, "a bullet through two windows does %d behind them, not %d" % [glazed[0], clear[0]])
	check(map.panes[-1].broken and map.panes[-2].broken, "and both of them break")
	map.restore_glass()
	check(shoot.call("Bramble Shotgun", bird_mods, 70.0, [])[2].dead and map.panes[-2].broken, "any pellet breaks one, even one that stays in it")
	map.restore_glass()
	var pane_shot: Projectile = shoot.call("Kestrel Carbine", 0, 70.0, [])[2]
	check(near(pane_shot.vel.length(), carbine.muzzle_velocity * share.call(carbine, pane_cost * 2.0), 1.0), "it flies on at %.0f m/s, not %.0f" % [pane_shot.vel.length(), carbine.muzzle_velocity])
	check(near(pane_shot.distance, pane_shot.pos.x + 5.0, 0.01), "and has covered as much ground as it says")
	var second: Projectile = shoot.call("Kestrel Carbine", 0, 70.0, [])[2]
	check(near(second.vel.length(), carbine.muzzle_velocity, 0.1), "the next one finds the windows gone and loses nothing")

	# --- people
	var pair: Array = shoot.call("Condor Heavy Rifle", 0, 80.0, [2.0, 5.0])
	var body: Projectile = pair[2]
	check(pair[0] == roundi(condor.damage_near) and pair[1] > 0 and pair[1] < pair[0], "one bullet through two people: %d to the first, %d to the second" % [pair[0], pair[1]])
	var one: Projectile = shoot.call("Condor Heavy Rifle", 0, 80.0, [2.0])[2]
	check(near(one.kept, share.call(condor, torso * 100.0 * tough[Surface.BODY]), 0.01), "a player costs %.2f N s through the chest" % (torso * 100.0 * tough[Surface.BODY]))
	check(near(1.0 - body.kept, (1.0 - one.kept) * 2.0, 0.01) and body.passed.size() == 2, "and each of them is hit and paid for once")
	var close: Array = shoot.call("Condor Heavy Rifle", 0, 80.0, [2.0, 2.3])
	check(close[0] == pair[0] and close[1] == pair[1], "the same when they stand inside each other's reach")
	var stays := ["Pocket Nine", "Kestrel Carbine", "Bison .50", "Goshawk Bolt Rifle"].filter(func(gun: String) -> bool: return shoot.call(gun, 0, 80.0, [2.0, 5.0])[1] == 0)
	check(stays.size() == 4 and shoot.call("Bramble Shotgun", slug_mods, 80.0, [2.0, 5.0])[1] == 0, "any other bullet stays in the first, and so does a slug %s" % [stays])

	# --- two with one shot. A really pulls the trigger; B and C stand at `spots` with that much health.
	var pull := func(weapon: String, spots: Array, health: Array) -> Array:
		for p: ServerPlayer in [a, b, c, mate]:
			PlayerSim.spawn(p.state, far, 0.0, WeaponDB.primaries[0], WeaponDB.sidearms[0])
			p.score = 0
			p.protect_until = 0
			p.hurt_by.clear()
		for i in 2:
			var q: ServerPlayer = [b, c][i]
			q.state.pos = Vector3(spots[i].x, Y - 1.6, 80.0 + spots[i].y)
			q.state.health = health[i]
		PlayerSim.spawn(a.state, Vector3(-5, Y - 1.6, 80), -PI * 0.5, WeaponDB.find(weapon), WeaponDB.sidearms[0])
		a.state.equip_left = 0.0
		a.state.aim_t = 1.0
		srv.tick += 1
		for q: ServerPlayer in srv.players.values():
			q.record(srv.tick)
		var points: int = srv.scores[a.team]
		srv._sim(a, make_cmd(a.state, 0, 0, InputCmd.FIRE | InputCmd.AIM))
		var fired: Array = srv.projectiles.duplicate()
		for i in 6:
			srv._step_projectiles()
		srv.projectiles.clear()
		return [int(not b.state.alive) + int(not c.state.alive), a.score, srv.scores[a.team] - points, fired]
	var full := PlayerState.MAX_HEALTH
	var in_line := [Vector2(-3, 0), Vector2(-1, 0)]
	var extra := GameServer.COLLATERAL_POINTS + GameServer.KILL_POINTS * 2
	var both: Array = pull.call("Condor Heavy Rifle", in_line, [full, full])
	check(both[0] == 2 and both[1] == extra + GameServer.HEADSHOT_POINTS * 2 and both[2] == 2, "one heavy bullet through two heads: two kills, and %d points with the collateral" % both[1])
	var wounded: Array = pull.call("Condor Heavy Rifle", in_line, [10000, full])
	check(wounded[0] == 1 and wounded[1] == GameServer.KILL_POINTS + GameServer.HEADSHOT_POINTS, "only wounding the first pays nothing extra for the second (%d)" % wounded[1])
	var beside := [Vector2(1, -0.3), Vector2(1, 0.3)]
	var shell: Array = pull.call("Bramble Shotgun", beside, [1, 1])
	var through := 0
	for pellet: Projectile in shell[3]:
		through += int(pellet.passed.size() > 1)
	var heads := int(shell[1] - extra) / GameServer.HEADSHOT_POINTS
	check(shell[0] == 2 and through == 0 and shell[1] == extra + heads * GameServer.HEADSHOT_POINTS and heads <= 2, "one shell counts as one shot, whichever pellet kills whom (%d kills, %d points)" % [shell[0], shell[1]])
	pull.call("Kestrel Carbine", [in_line[0], Vector2(-1, 30)], [1, 1])
	var first_only := a.score
	a.state.cooldown = 0.0
	a.state.prev_buttons = 0
	c.state.pos = Vector3(-3, Y - 1.6, 80)
	a.state.pos = Vector3(-5, Y - 1.6, 80)
	a.state.vel = Vector3.ZERO
	srv.tick += 1
	for q: ServerPlayer in srv.players.values():
		q.record(srv.tick)
	srv._sim(a, make_cmd(a.state, 0, 0, InputCmd.FIRE | InputCmd.AIM))
	srv._step_projectiles()
	check(not c.state.alive and first_only == a.score - first_only, "two kills with two shots are just two kills (%d, %d)" % [first_only, a.score - first_only])
	srv.projectiles.clear()
	srv.queue_free()
	await process_frame # gone before the next test builds a map in its place


## Coming back after a death: by yourself or when you say so.
func _test_spawning() -> void:
	print("spawning")
	var srv := GameServer.new()
	srv.port = 27938
	srv.map_name = "yard"
	srv.fill = 0
	root.add_child(srv)
	srv.set_physics_process(false)
	var human := srv._add_player("Human", false, 77)
	srv._peer_pid[77] = human.pid
	var bot := srv._add_player("Bot", true, 0)
	var pass_ticks := func(n: int) -> void:
		for i in n:
			srv.tick += 1
			srv._upkeep()
	var say := func(flags: int) -> void:
		var w := Protocol.writer(Protocol.C_SPAWN)
		w.put_u8(flags)
		srv._on_packet(77, w.data_array)
	var kill := func() -> void:
		for p: ServerPlayer in [human, bot]:
			srv._kill(p, null, 0, false)
	pass_ticks.call(GameServer.RESPAWN_TICKS * 3)
	check(not human.state.alive and bot.state.alive, "whoever joins stays out until they ask, a bot does not")
	srv._start_round()
	check(not human.state.alive, "and a new round does not pull them out of the menu")
	say.call(Protocol.SPAWN_NOW)
	pass_ticks.call(1)
	check(human.state.alive, "they are in the moment they ask")
	var keen := srv._add_player("Keen", false, 78)
	keen.auto_spawn = true
	pass_ticks.call(30)
	check(keen.state.alive, "with auto-respawn on they need not ask even once")
	srv._remove_player(keen)
	kill.call()
	pass_ticks.call(GameServer.RESPAWN_TICKS * 3)
	check(not human.state.alive and bot.state.alive, "after a death a player waits to be told, a bot does not")
	say.call(Protocol.SPAWN_NOW)
	pass_ticks.call(1)
	check(human.state.alive, "and is back the moment they ask")
	say.call(Protocol.SPAWN_NOW)
	kill.call()
	pass_ticks.call(GameServer.RESPAWN_TICKS * 2)
	check(not human.state.alive, "asking while still alive does not count for the next death")
	say.call(Protocol.SPAWN_NOW)
	pass_ticks.call(1)
	kill.call()
	say.call(Protocol.SPAWN_NOW)
	pass_ticks.call(GameServer.RESPAWN_TICKS - 1)
	var early := human.state.alive
	pass_ticks.call(1)
	check(not early and human.state.alive, "asking early does not shorten the wait, and need not be done again")
	say.call(Protocol.SPAWN_AUTO)
	for i in 2:
		kill.call()
		pass_ticks.call(GameServer.RESPAWN_TICKS)
	check(human.state.alive, "with auto-respawn on they come back by themselves, every time")
	say.call(0)
	kill.call()
	pass_ticks.call(GameServer.RESPAWN_TICKS * 2)
	check(not human.state.alive, "and off again they do not")
	srv._start_round()
	check(human.state.alive, "a new round puts everyone in who has been in before")
	srv.queue_free()

	# What the client makes of it.
	var was := Settings.auto_respawn
	Settings.auto_respawn = false
	var c := GameClient.new()
	var hud := Hud.new()
	hud.client = c
	c.in_game = true
	c.hud = hud
	check(not c.entered and c.waiting_to_spawn() and hud.resume_text() == "Spawn", "just joined, the button in the menu says Spawn")
	hud.paused = true
	Settings.auto_respawn = true
	check(c.waiting_to_spawn() and hud.resume_text() == "Spawn", "turning auto-respawn on in that menu does not throw us out of it")
	hud.paused = false
	check(not c.waiting_to_spawn(), "but once it is closed we go in by ourselves")
	Settings.auto_respawn = false
	c.entered = true
	c.state.alive = true
	check(hud.resume_text() == "Resume", "in the field it says Resume")
	c.state.alive = false
	c._on_died()
	check(c.waiting_to_spawn() and hud.resume_text() == "Spawn in 5", "just dead it says %s" % hud.resume_text())
	c.respawn_at -= 6.0
	check(hud.resume_text() == "Spawn" and near(c.dead_for(), 6.0, 0.1), "and Spawn once the wait is over")
	c.spawn_asked = true
	check(hud.resume_text() == "Spawn" and not c.waiting_to_spawn(), "and still after it was pressed, until we are in")
	check(not c.done_watching(), "whoever asked goes in, not back to the menu")
	c.spawn_asked = false
	Settings.auto_respawn = true
	check(not c.waiting_to_spawn(), "with auto-respawn on there is nothing to press")
	check(not c.done_watching(), "and the menu stays away")
	Settings.auto_respawn = false
	c._on_died()
	c.killer_pid = 3
	c.killed_by = "Someone"
	c.respawn_at -= 4.9
	var soon := c.done_watching()
	c.respawn_at -= 0.2
	check(not soon and c.done_watching(), "with it off the killer is watched for as long as a respawn takes")
	c.phase = Protocol.PHASE_INTERMISSION
	check(not c.done_watching(), "but the result of a round is not covered up")
	c.phase = Protocol.PHASE_PLAYING
	hud.paused = true
	c._send_back()
	check(c.killer_pid == -1 and c.killed_by == "" and c.waiting_to_spawn() and not c.done_watching(), "then it is back to the menu, once")
	Settings.auto_respawn = true
	check(c.waiting_to_spawn(), "turning auto-respawn on there does not throw us out of it either")
	hud.paused = false
	check(not c.waiting_to_spawn(), "but closing it does")
	Settings.auto_respawn = false
	c._on_died()
	c.respawn_at -= 6.0
	check(c.done_watching(), "and the next death goes the same way")
	Settings.auto_respawn = was
	c.hud = null
	hud.free()
	c.free()


## The strip of numbers along the top: the sums behind it, and that it fits.
func _test_stats_bar() -> void:
	print("stats bar")
	var smooth := PackedFloat32Array()
	smooth.resize(500)
	smooth.fill(10.0)
	check(near(StatsBar.one_percent_low(smooth), 100.0, 0.01), "steady 10 ms frames: the 1%% low is the frame rate (%.1f)" % StatsBar.one_percent_low(smooth))
	for i in 5:
		smooth[i * 90] = 50.0
	check(near(StatsBar.one_percent_low(smooth), 20.0, 0.01), "five 50 ms hitches in five hundred frames: a 1%% low of %.1f" % StatsBar.one_percent_low(smooth))
	check(StatsBar.one_percent_low(PackedFloat32Array()) == 0.0 and near(StatsBar.one_percent_low(PackedFloat32Array([20.0])), 50.0, 0.01), "nothing and a single frame are no trouble")
	check(StatsBar._last_seconds(smooth, 1.0).size() == 100 and StatsBar._last_seconds(smooth, 60.0).size() == 500, "it looks back over seconds, not a number of frames")

	var ticks := PackedInt32Array()
	for i in 100:
		ticks.append(1000 + i * NetConfig.SNAPSHOT_INTERVAL)
	check(GameClient.missing_share(ticks) == 0.0 and GameClient.missing_share(PackedInt32Array()) == 0.0, "every snapshot heard is no loss")
	for i in [80, 41, 40, 7, 3]:
		ticks.remove_at(i)
	check(near(GameClient.missing_share(ticks), 0.05, 0.0001), "five missing of a hundred is %.1f%%" % (GameClient.missing_share(ticks) * 100.0))

	var bar := StatsBar.new()
	root.add_child(bar)
	var was := Settings.stats_bar
	Settings.stats_bar = false
	bar._process(0.1)
	check(not bar._panel.visible and not process_frame.is_connected(bar._script_begins), "off, it shows and measures nothing")
	Settings.stats_bar = true
	bar._process(0.1)
	check(bar._panel.visible and process_frame.is_connected(bar._script_begins), "on, it does")
	# The widest it can sensibly get.
	var most := {}
	for item: Array in StatsBar.ITEMS:
		most[item[0]] = 888.0
	most["frame"] = 88.8
	most["cpu"] = 88.8
	most["physics"] = 88.8
	most["gpu"] = 88.8
	most["jitter"] = 88.0
	most["loss"] = 88.8
	most["up"] = 88.0
	most["updates"] = 88.0
	most["draws"] = 8888.0
	most["triangles"] = 888000.0
	bar.show_numbers(most)
	var wide := bar._panel.get_combined_minimum_size()
	check(wide.x <= 1280.0 and wide.y <= StatsBar.HEIGHT, "full of big numbers it fits the smallest window (%d x %d)" % [wide.x, wide.y])
	most.erase("gpu")
	for key: String in StatsBar.NETWORK:
		most.erase(key)
	bar.show_numbers(most)
	check(bar._values["gpu"].text == StatsBar.NOT_KNOWN and bar._groups["gpu"].visible and not bar._groups["ping"].visible, "a time the driver will not tell is n/a, and without a match there is no network part")
	check(StatsBar.color_for("fps", 144.0) == UiKit.TEXT and StatsBar.color_for("fps", 45.0) == UiKit.ACCENT and StatsBar.color_for("fps", 25.0) == UiKit.DANGER, "a frame rate is coloured when it is low")
	check(StatsBar.color_for("ping", 30.0) == UiKit.TEXT and StatsBar.color_for("ping", 120.0) == UiKit.ACCENT and StatsBar.color_for("ping", 250.0) == UiKit.DANGER, "and a ping when it is high")
	Settings.stats_bar = false
	bar._process(0.1)
	check(not process_frame.is_connected(bar._script_begins), "and off again it lets go")
	Settings.stats_bar = was
	bar.free()


## The figure on the screen has to be where the server's hit shapes are.
func _test_figure() -> void:
	print("player figure")
	var ground := PlayerState.F_ALIVE | PlayerState.F_ON_FLOOR
	var low := ground | PlayerState.F_CROUCHED
	var off := 0.0
	var where := ""
	var belt := 0.0
	# [flags, crouch, speed]
	for pose: Array in [[ground, 0.0, 0.0], [ground, 0.0, 5.0], [ground | PlayerState.F_SPRINTING, 0.0, PlayerMotor.SPRINT_SPEED],
			[low, 0.5, 2.5], [low, 1.0, 0.0], [low, 1.0, 2.5], [low | PlayerState.F_SLIDING, 1.0, 9.0],
			[low, 1.5, 0.0], [low, 2.0, 0.0], [low, 2.0, PlayerMotor.PRONE_SPEED]]:
		for pitch: float in [-1.2, 0.0, 1.2]:
			var figure := CharacterModel.new()
			root.add_child(figure)
			figure.set_weapon(0)
			for i in 90:
				var at := Vector3(0.0, 0.0, -float(pose[2]) * i / 60.0)
				figure.apply(1.0 / 60.0, at, Vector3(0.0, 0.0, -float(pose[2])), 0.0, pitch, pose[0], pose[1], true)
				var head: Node3D = figure.segments().head
				var miss := head.global_position.distance_to(at + Vector3(0.0, Hitbox.head_y(pose[1]), 0.0))
				if miss > off:
					off = miss
					where = "crouch %.1f, speed %.1f, pitch %.1f" % [pose[1], pose[2], pitch]
			if pose == [ground, 0.0, 0.0] and pitch == 0.0:
				var spine: Node3D = figure.segments().spine
				belt = spine.global_position.y - 0.015
			figure.free()
	check(off < 0.05, "the head is drawn on its hit shape in every pose: never more than %.3f m off (%s)" % [off, where])
	# Lying down the rest of the body has to lie on its shapes too.
	var astray := 0.0
	for tilt: float in [0.0, 0.6, -0.6]:
		var figure := CharacterModel.new()
		root.add_child(figure)
		figure.set_weapon(0)
		for i in 60:
			figure.apply(1.0 / 60.0, Vector3.ZERO, Vector3.ZERO, 0.7, 0.0, low, 2.0, true, tilt)
		var parts := figure.segments()
		var soles := Vector3.ZERO
		for leg: Node3D in parts.legs:
			soles += leg.global_transform * Vector3(0.0, -CharacterModel.LEG, 0.0) * 0.5
		astray = maxf(astray, soles.distance_to(Hitbox.foot(Vector3.ZERO, 2.0, 0.7, tilt)))
		var ribs: Vector3 = parts.chest.global_transform * Vector3(0.0, CharacterModel.TORSO.y * 0.6, 0.0)
		astray = maxf(astray, ribs.distance_to(Hitbox.chest(Vector3.ZERO, 2.0, 0.7, tilt)))
		figure.free()
	check(astray < 0.2, "and lying down, level or on a slope, the chest and feet are on theirs too (%.2f m off at most)" % astray)
	check(near(belt, CharacterModel.TORSO.y, 0.01), "the torso (%.2f m) is as tall as the legs under it (%.2f m)" % [CharacterModel.TORSO.y, belt])
	var zones: Array[int] = []
	for y: float in [belt - 0.03, belt + 0.03]:
		Hitbox.test(Vector3.ZERO, 0.0, Vector3(0.0, y, 5.0), Vector3(0.0, y, -5.0))
		zones.append(Hitbox.hit_zone)
	check(zones == [Hitbox.ZONE_LEGS, Hitbox.ZONE_TORSO], "a shot just under the belt hits the legs, one just over it the torso")
	var helmet := HelmetMesh.shell()
	var box := helmet.get_aabb()
	check(box.end.y < Hitbox.HEAD_HI + Hitbox.HEAD_R, "the top of the helmet is inside the head's hit shape")
	check(HelmetMesh.edge_y(0.0) - HelmetMesh.edge_y(180.0) > 0.1 and box.end.z > -box.position.z, "it is open over the face and deep at the nape")
	check(helmet.get_faces().size() / 3 < 600, "%d triangles" % (helmet.get_faces().size() / 3))
	# The arms are thicker than most guns, so they have to run under them.
	var most := [0.0, 0.0] # of the action, of the barrel
	var worst := ["", ""]
	for id: int in WeaponDB.primaries + WeaponDB.sidearms:
		var mods := WeaponDB.default_mods(id)
		var def := WeaponDB.get_def(id, mods)
		var figure := CharacterModel.new()
		root.add_child(figure)
		figure.set_weapon(id, mods)
		for i in 40:
			figure.apply(DT, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0, ground, 0.0, true)
		var muzzle: Vector3 = figure._gun.get_node("Muzzle").position
		var front := 0.09 - def.body_size.z
		var points: Array[Array] = [[], []]
		for i in 24:
			points[1].append(Vector3(muzzle.x, muzzle.y, lerpf(front, muzzle.z, i / 23.0)))
			for x: float in [-0.35, 0.0, 0.35]:
				for y: float in [0.35, 0.6, 0.85]:
					points[0].append(Vector3(x * def.body_size.x, y * def.body_size.y, lerpf(0.07, front, i / 23.0)))
		for part in 2:
			var buried := 0
			for p: Vector3 in points[part]:
				var at: Vector3 = figure._gun.global_transform * p
				buried += int(figure._arms.any(func(arm: Node3D) -> bool:
					var q := arm.global_transform.affine_inverse() * at
					return absf(q.x) < CharacterModel.ARM_WIDTH * 0.5 and absf(q.z) < CharacterModel.ARM_WIDTH * 0.5 and q.y < 0.05 and q.y > -CharacterModel.ARM))
			var share := float(buried) / points[part].size()
			if share > most[part]:
				most[part] = share
				worst[part] = def.display_name
		figure.free()
	check(most[0] < 0.1 and most[1] == 0.0, "guns lie on the arms, not in them: at most %d%% of an action (%s) and %d%% of a barrel is inside one" % [roundi(most[0] * 100.0), worst[0], roundi(most[1] * 100.0)])


## Plays hands on a Mac: every click made with Ctrl held is reported as a right
## one, and the fixer has to work out what was really pressed.
func _test_mac_clicks() -> void:
	print("Ctrl and the mouse on a Mac")
	var mouse := MacMouse.new()
	var heard := {MOUSE_BUTTON_LEFT: false, MOUSE_BUTTON_RIGHT: false}
	var clicks := [0]
	# As the engine does it: each event changes what it takes to be held.
	var hear := func(event: InputEventMouseButton) -> void:
		var all: Array[InputEventMouseButton] = [event]
		all.append_array(mouse.sort_out(event))
		for e in all:
			if e.button_index == MOUSE_BUTTON_LEFT and e.pressed and not heard[MOUSE_BUTTON_LEFT]:
				clicks[0] += 1
			heard[e.button_index] = e.pressed
	var report := func(button: MouseButton, pressed: bool, ctrl: bool, mask: int) -> void:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		e.ctrl_pressed = ctrl
		e.button_mask = mask
		hear.call(e)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var left := false
	var right := false
	var ctrl := false
	var as_right := false
	var wrong := 0
	var disguised := 0
	for i in 4000:
		match rng.randi() % 3:
			0:
				ctrl = not ctrl
				continue
			1:
				left = not left
				if left:
					as_right = ctrl
					disguised += int(ctrl)
				report.call(MOUSE_BUTTON_RIGHT if as_right else MOUSE_BUTTON_LEFT, left, ctrl, int(left) | int(right) << 1)
			2:
				right = not right
				report.call(MOUSE_BUTTON_RIGHT, right, ctrl, int(left) | int(right) << 1)
		wrong += int(heard[MOUSE_BUTTON_LEFT] != left or heard[MOUSE_BUTTON_RIGHT] != right)
	check(wrong == 0 and disguised > 300, "both buttons are always known for what they are, through %d Ctrl clicks (%d wrong)" % [disguised, wrong])
	# Clicks so quick that the button is up again before the first word of them.
	for aiming: bool in [false, true]:
		mouse._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		heard[MOUSE_BUTTON_LEFT] = false
		heard[MOUSE_BUTTON_RIGHT] = false
		clicks[0] = 0
		var mask := MOUSE_BUTTON_MASK_RIGHT if aiming else 0
		if aiming:
			report.call(MOUSE_BUTTON_RIGHT, true, true, mask)
		report.call(MOUSE_BUTTON_RIGHT, true, true, mask)
		var fired: bool = heard[MOUSE_BUTTON_LEFT]
		report.call(MOUSE_BUTTON_RIGHT, false, true, mask)
		check(fired and clicks[0] == 1 and not heard[MOUSE_BUTTON_LEFT] and heard[MOUSE_BUTTON_RIGHT] == aiming, "a very quick Ctrl click is one shot%s" % (", and we go on aiming" if aiming else ""))
	mouse.free()


func _test_health_bar() -> void:
	print("health bar")
	var bar := Hud.HealthBar.new()
	bar.show_health(100, UiKit.TEXT, DT)
	check(bar.share == 1.0 and bar.trail == 1.0, "full is full")
	bar.show_health(40, UiKit.TEXT, DT)
	check(bar.share == 0.4 and bar.trail == 1.0, "a hit shows at once, and so does what it took")
	var frames := 0
	while bar.trail > bar.share and frames < 600:
		bar.show_health(40, UiKit.TEXT, DT)
		frames += 1
	check(frames > 20 and frames < 120, "which is gone %.1f s later" % (frames * DT))
	bar.show_health(70, UiKit.TEXT, DT)
	check(bar.share == 0.7 and bar.trail == 0.7, "health that comes back fills it again")
	var bar_ends := bar._full.size.x
	var number_ends := bar.INSET + bar._number.get_minimum_size().x
	check(bar._number.text == "70" and bar_ends > number_ends, "the number stands in the bar")
	bar.show_health(5, UiKit.DANGER, DT)
	check(bar._number.text == "5" and bar._full.size.x > 0.0 and bar._full.size.x < bar.INSET + 8.0, "and is not covered up when there is hardly any left")
	bar.show_health(-20, UiKit.DANGER, DT)
	check(bar._number.text == "0" and bar._full.size.x == 0.0, "nor goes below nothing")
	bar.free()


## The space each melee weapon cuts through, on a real GameServer.
func _test_swings() -> void:
	print("swings")
	var srv := GameServer.new()
	srv.port = 27977
	srv.map_name = "yard"
	srv.fill = 0
	root.add_child(srv)
	srv.set_physics_process(false)
	var a := srv._add_player("A", true, 0)
	var b := srv._add_player("B", true, 0)
	var c := srv._add_player("C", true, 0)
	c.team = b.team
	var here := Vector3(-46, 0, 0)
	var put := func(p: ServerPlayer, pos: Vector3, yaw: float, melee: int, crouch := 0.0) -> void:
		PlayerSim.spawn(p.state, pos, yaw, WeaponDB.primaries[0], WeaponDB.sidearms[0], 0, 0, melee)
		p.state.crouch_t = crouch
		p.state.equip_left = 0.0
		p.protect_until = 0
		p.record(srv.tick)
	var far_away := here + Vector3(0, 0, 40)
	# Swings `id` once at somebody `distance` off, `aside` degrees to the right of
	# where A looks and with A looking `up`, and tells whether it landed.
	var lands := func(id: int, distance: float, aside: float, up := 0.0, quick := false, crouch := 0.0) -> bool:
		var yaw := -PI * 0.5
		put.call(a, here, yaw, id)
		put.call(c, far_away, 0.0, id)
		put.call(b, here + Vector3.FORWARD.rotated(Vector3.UP, yaw - deg_to_rad(aside)) * distance, yaw + PI, id, crouch)
		a.state.pitch = deg_to_rad(up)
		a.swing = MeleeSwing.start(WeaponDB.get_def(id), quick)
		while a.swing != null:
			srv._step_swings()
		return b.state.health < PlayerState.MAX_HEALTH
	# The furthest `lands` still says yes to, going up from `from` in steps.
	var most := func(from: float, step: float, ask: Callable) -> float:
		var at := from
		while absf(at) < 180.0 and ask.call(at + step):
			at += step
		return at
	var wide := {}
	var table: PackedStringArray = []
	for id in WeaponDB.melees:
		var def := WeaponDB.get_def(id)
		var out: float = most.call(0.8, 0.05, func(d: float) -> bool: return lands.call(id, d, 0.0))
		var right: float = most.call(0.0, 2.0, func(deg: float) -> bool: return lands.call(id, 1.8, deg))
		var left: float = -most.call(0.0, -2.0, func(deg: float) -> bool: return lands.call(id, 1.8, deg))
		var over: float = most.call(0.0, 2.0, func(deg: float) -> bool: return lands.call(id, 1.8, 0.0, deg))
		wide[def.blade] = left + right
		table.append("%s %.2f m, %.0f° left %.0f° right, %.0f° above" % [def.display_name, out, left, right, over])
		# To the skin of somebody a third of a metre thick, and a hand further.
		check(out > def.reach + 0.3 and out < def.reach + Hitbox.TORSO_R + MeleeSwing.EDGE + 0.05, "%s: reaches somebody %.2f m away" % [def.display_name, out])
		var sure := rad_to_deg(def.swing_across())
		check(minf(left, right) >= sure and maxf(left, right) <= sure + 26.0, "%s: from %.0f° on the left to %.0f° on the right of where one looks" % [def.display_name, left, right])
		check(not lands.call(id, 0.9, 180.0) and not lands.call(id, 0.9, -130.0), "%s: never somebody behind one's back" % def.display_name)
		check(lands.call(id, 1.2, 0.0, 0.0, false, 1.0), "%s: somebody crouching in front is hit looking straight ahead" % def.display_name)
	print("        ", "\n        ".join(table))
	check(wide[WeaponDef.BLADE_MACHETE] > wide[WeaponDef.BLADE_HOOK] and wide[WeaponDef.BLADE_HOOK] > wide[WeaponDef.BLADE_KNIFE] and wide[WeaponDef.BLADE_KNIFE] > wide[WeaponDef.BLADE_HATCHET] and wide[WeaponDef.BLADE_KNIFE] > wide[WeaponDef.BLADE_SPIKE], "a machete sweeps widest, then the hook, then the knife; what comes from above or goes straight in is narrow")
	# A slice on its side reaches lower than one that lies flat.
	var hammer := WeaponDB.find("Lump Hammer")
	var spike := WeaponDB.find("Trench Spike")
	check(lands.call(hammer, 1.6, 0.0, 50.0) and not lands.call(spike, 1.6, 0.0, 50.0), "a hammer that comes down from above hits somebody below where one looks, a thrust does not")
	# Left-handed it is the other way round.
	var machete := WeaponDB.find("Machete")
	var one := MeleeSwing.fan(WeaponDB.get_def(machete), false)
	var other := MeleeSwing.fan(WeaponDB.get_def(machete), true)
	var mirrored := one.size() == other.size() and one[0].is_equal_approx(Vector3.FORWARD)
	for dir in one:
		mirrored = mirrored and Array(other).any(func(o: Vector3) -> bool: return o.is_equal_approx(dir * Vector3(-1.0, 1.0, 1.0)))
	check(mirrored, "the left hand swings the same the other way round, and the middle comes first")

	# Of two in the way it takes the one in the middle of the view, and only that one.
	put.call(a, here, -PI * 0.5, machete)
	put.call(b, here + Vector3(1.0, 0, 1.2), PI * 0.5, machete)
	put.call(c, here + Vector3(2.4, 0, 0), PI * 0.5, machete)
	a.swing = MeleeSwing.start(WeaponDB.get_def(machete), false)
	while a.swing != null:
		srv._step_swings()
	check(c.state.health < PlayerState.MAX_HEALTH and b.state.health == PlayerState.MAX_HEALTH, "of two in reach it hits the one nearest to the crosshair, and nobody else")
	# Turning into somebody while the blade is still moving counts.
	put.call(a, here, PI * 0.5, machete)
	put.call(b, here + Vector3(1.6, 0, 0), PI * 0.5, machete)
	a.swing = MeleeSwing.start(WeaponDB.get_def(machete), false)
	srv._step_swings()
	var not_yet := b.state.health == PlayerState.MAX_HEALTH and a.swing != null
	a.state.yaw = -PI * 0.5
	srv._step_swings()
	check(not_yet and b.state.health < PlayerState.MAX_HEALTH and a.swing == null, "turning into somebody while it is still going by hits them, once")
	# Walls stop it.
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.1, 4.0, 6.0)
	shape.shape = box
	wall.add_child(shape)
	wall.collision_layer = 1
	srv.add_child(wall)
	wall.global_position = here + Vector3(0.8, 1.0, 0.0)
	PhysicsServer3D.body_set_state(wall.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, wall.global_transform)
	await physics_frame
	await physics_frame
	var through: bool = lands.call(machete, 1.5, 0.0)
	wall.queue_free()
	await physics_frame
	await physics_frame
	check(not through and lands.call(machete, 1.5, 0.0), "nothing is hit through a wall")
	srv.queue_free()


## The server's own rulings, on a real GameServer driven by hand: knife hits,
## blasts, cover, team mates, and picking up ammunition.
func _test_server_rules() -> void:
	print("server rules")
	var srv := GameServer.new()
	srv.port = 27931
	srv.map_name = "yard"
	srv.fill = 0
	srv.known_spread = true
	root.add_child(srv)
	srv.set_physics_process(false)
	var a := srv._add_player("A", true, 0)
	var b := srv._add_player("B", true, 0)
	var mate := srv._add_player("Mate", true, 0)
	check(a.team != b.team and mate.team == a.team, "three players: two on one team, one on the other")
	var east := -PI * 0.5 # facing +X
	var put := func(p: ServerPlayer, pos: Vector3, yaw: float) -> void:
		PlayerSim.spawn(p.state, pos, yaw, WeaponDB.primaries[0], WeaponDB.sidearms[0])
		p.state.equip_left = 0.0
		p.protect_until = 0
		p.record(srv.tick)
	var swing := func(p: ServerPlayer) -> void:
		# Let the last swing finish, then one tick with the trigger down.
		for i in 45:
			srv.tick += 1
			srv._sim(p, make_cmd(p.state))
		srv.tick += 1
		for q: ServerPlayer in srv.players.values():
			q.record(srv.tick)
		srv._sim(p, make_cmd(p.state, 0, 0, InputCmd.FIRE))
		while p.swing != null:
			srv._step_swings()

	# --- knife
	var knife := WeaponDB.get_def(WeaponDB.melee_id)
	put.call(a, Vector3(-46, 0, 0), east)
	put.call(b, Vector3(-44.5, 0, 0), -east) # facing A
	put.call(mate, Vector3(-46, 0, 30), east)
	a.state.slot = PlayerState.SLOT_MELEE
	swing.call(a)
	check(b.state.health == PlayerState.MAX_HEALTH - roundi(knife.damage_near), "a knife in the front takes %d (health %d)" % [roundi(knife.damage_near), b.state.health])
	put.call(b, Vector3(-44.5, 0, 0.45), -east)
	swing.call(a)
	check(b.state.health < PlayerState.MAX_HEALTH, "it lands on someone a little off the aim line")
	put.call(b, Vector3(-42.9, 0, 0), -east)
	swing.call(a)
	check(b.state.health == PlayerState.MAX_HEALTH, "but not on someone 3.1 m away")
	put.call(b, Vector3(-44.5, 0, 0), east) # back turned
	var kills_before := a.kills
	swing.call(a)
	check(not b.state.alive and a.kills == kills_before + 1 and srv.total_deaths_by[1] == 1, "from behind it kills outright, and the kill is credited")
	put.call(mate, Vector3(-44.5, 0, 0), east)
	swing.call(a)
	check(mate.state.health == PlayerState.MAX_HEALTH, "a team mate is never cut")

	# --- ammunition: B's drop is where B fell
	check(srv.drops.size() == 1, "the dead player left a drop")
	put.call(mate, Vector3(-46, 0, 30), east)
	var fallen: AmmoDrop = srv.drops[0]
	var ground_gun := fallen.held_weapon()
	var ground_mag := fallen.mag
	a.state.slot = 0
	a.state.reserve_a = 0
	a.state.pos = Vector3(-46, 0, 6)
	var mine := a.state.wpn_a
	srv._sim(a, make_cmd(a.state, 0, 0, InputCmd.USE))
	check(a.state.reserve_a == 0 and a.state.wpn_a == mine, "out of reach, nothing is picked up and the key does nothing")
	# Give the drop loose rounds that fit, so walking over it has something to take.
	fallen.weapons[1 - fallen.held] = mine
	fallen.rounds[1 - fallen.held] = 500
	a.state.pos = Vector3(-44.5, 0, 0.8)
	srv._sim(a, make_cmd(a.state))
	check(a.state.reserve_a == WeaponDB.get_def(a.state.wpn_a).max_rounds() - a.state.ammo_a and srv.total_looted == 1, "walking over it fills up on rounds that fit, no key needed (%d)" % a.state.reserve_a)
	check(srv.drops.size() == 1 and srv.total_swapped == 0, "and the gun stays on the ground")
	if ground_gun != mine:
		var my_mag := a.state.ammo_a
		srv._sim(a, make_cmd(a.state, 0, 0, InputCmd.USE))
		check(a.state.wpn_a == ground_gun and a.state.ammo_a == ground_mag and srv.total_swapped == 1, "the key swaps the gun in hand for the one on the ground")
		check(srv.drops.size() == 1 and srv.drops[0].held_weapon() == mine and srv.drops[0].mag == my_mag, "and the old one lies there instead")
		srv._sim(a, make_cmd(a.state))
		srv._sim(a, make_cmd(a.state, 0, 0, InputCmd.USE))
		check(a.state.wpn_a == mine and srv.total_swapped == 2, "pressing it again takes the old gun back")

	# --- grenades
	var frag := WeaponDB.get_def(WeaponDB.grenade_id)
	var blast := func(at: Vector3) -> void:
		var g := Grenade.new()
		g.id = 99
		g.owner = a.pid
		g.team = a.team
		g.weapon = frag.id
		g.pos = at
		g.fuse = 1
		g.resting = true
		srv.grenades.append(g)
		srv._step_grenades()
	put.call(a, Vector3(-40, 0, 4.5), east)
	put.call(b, Vector3(-40, 0, -4.0), east)
	put.call(mate, Vector3(-40, 0, 1.5), east)
	blast.call(Vector3(-40, 0.07, 0))
	check(b.state.alive and b.state.health < 80 and b.state.health > 0, "a blast 4 m away wounds an enemy (health %d)" % b.state.health)
	check(mate.state.health == PlayerState.MAX_HEALTH, "and does not touch a team mate standing closer")
	check(a.state.health < PlayerState.MAX_HEALTH and a.state.health > b.state.health, "but does hurt whoever threw it, less from further off (health %d)" % a.state.health)
	check(srv.grenades.is_empty(), "the grenade is gone afterwards")
	put.call(b, Vector3(-40, 0, 0.3), east)
	put.call(a, Vector3(-40, 0, 30), east)
	var deaths_before := b.deaths
	blast.call(Vector3(-40, 0.07, 0))
	check(not b.state.alive and b.deaths == deaths_before + 1 and srv.total_deaths_by[2] == 1, "on top of it, it kills")
	put.call(b, Vector3(-40, 0, 9.0), east)
	blast.call(Vector3(-40, 0.07, 0))
	check(b.state.health == PlayerState.MAX_HEALTH, "nine metres off, nothing")
	put.call(a, Vector3(-40, 0, 0.3), east)
	blast.call(Vector3(-40, 0.07, 0))
	check(not a.state.alive and a.kills == kills_before + 2, "your own grenade can kill you, and that scores nothing")
	# With the pin out: too long in the hand, and dropped by a dead one.
	put.call(a, Vector3(-40, 0, 0), east)
	put.call(b, Vector3(-40, 0, 2.0), east)
	a.state.grenades = 1
	a.state.slot = PlayerState.SLOT_GRENADE
	a.state.cook = 2
	a.state.prev_buttons = InputCmd.FIRE
	for i in 3:
		srv._sim(a, make_cmd(a.state, 0, 0, InputCmd.FIRE))
		srv._step_grenades()
	check(not a.state.alive and not b.state.alive and srv.grenades.is_empty(), "one held for too long kills whoever holds it, and enemies close by")
	put.call(a, Vector3(-40, 0, 0), east)
	put.call(b, Vector3(-40, 0, 2.0), east)
	a.state.grenades = 1
	a.state.slot = 0
	a.state.cook = 30
	srv._kill(a, b, b.state.wpn_a, false)
	check(srv.grenades.size() == 1 and srv.grenades[0].fuse == 30 and srv.grenades[0].owner == a.pid and a.state.cook == 0, "shot with the pin out, a player drops it with the fuse still burning")
	for i in 30:
		srv._step_grenades()
	check(not b.state.alive and srv.grenades.is_empty(), "and it goes off where they fell")
	# The same while the pin is still on its way out, whichever kind it is.
	for id in WeaponDB.grenades:
		var kind := WeaponDB.get_def(id)
		put.call(a, Vector3(-40, 0, 0), east)
		put.call(b, Vector3(-40, 0, 20.0), east)
		a.state.nade = id
		a.state.grenades = 2
		a.state.slot = 0
		a.state.prev_buttons = 0
		srv._sim(a, make_cmd(a.state, 0, 0, InputCmd.GRENADE))
		var pulling := a.state.pin_left > 0.0 and a.state.cook == 0
		srv._kill(a, b, b.state.wpn_a, false)
		var fell := srv.grenades.size() == 1 and srv.grenades[0].fuse == kind.fuse_ticks() and a.state.grenades == 1 and not a.state.throwing()
		for i in 260:
			srv._step_grenades()
		check(pulling and fell and srv.grenades.is_empty(), "%s: shot while pulling the pin, a player drops it live, and it goes off" % kind.display_name)
	srv.probe.zones.clear()
	a.state.nade = WeaponDB.grenade_id
	put.call(a, Vector3(-40, 0, 0), east)
	srv._kill(a, b, b.state.wpn_a, false)
	check(srv.grenades.is_empty(), "with the pin in, nothing falls")

	# Cover: the same distance, with a 2.6 m container in between.
	var victim_at := Vector3(-22, 0, 9.2)
	var behind := Vector3.INF
	var z := 7.0
	while z > 2.0 and not behind.is_finite():
		var at := Vector3(-22, 0.07, z)
		var hidden := true
		for h: float in [0.15, 1.2, 1.6]:
			hidden = hidden and not _probe.line_clear(at + Vector3(0, 0.12, 0), victim_at + Vector3(0, h, 0))
		if hidden and _probe.ray(at + Vector3(0, 1.0, 0), at + Vector3(0, 0.05, 0)).is_empty():
			behind = at
		z -= 0.25
	check(behind.is_finite() and behind.distance_to(victim_at) < frag.range_far, "found a spot behind the container within blast range (%.1f m away)" % behind.distance_to(victim_at))
	if behind.is_finite():
		put.call(b, victim_at, east)
		put.call(a, Vector3(-46, 0, 30), east)
		blast.call(behind)
		check(b.state.health == PlayerState.MAX_HEALTH, "solid cover stops the blast completely")

	# --- points
	var gun_id: int = WeaponDB.primaries[0]
	var fresh := func() -> void:
		put.call(a, Vector3(-46, 0, 0), east)
		put.call(mate, Vector3(-46, 0, 4), east)
		put.call(b, Vector3(-40, 0, 0), -east)
		for p: ServerPlayer in [a, b, mate]:
			p.score = 0
			p.hurt_by.clear()
	var hit := func(victim: ServerPlayer, by: ServerPlayer, amount: int) -> void:
		srv._damage(victim, by, amount, Hitbox.ZONE_TORSO, gun_id)
	fresh.call()
	var team_before: int = srv.scores[a.team]
	hit.call(b, mate, 60)
	hit.call(b, a, 40)
	check(not b.state.alive and a.score == 100, "a kill is worth 100 points (%d)" % a.score)
	check(mate.score == 60, "whoever took 60 of the health first gets a 60 point assist (%d)" % mate.score)
	check(b.score == 0 and srv.scores[a.team] == team_before + 1, "the victim gets nothing and the team gets its point")
	fresh.call()
	hit.call(b, mate, 95)
	hit.call(b, a, 5)
	check(mate.score == GameServer.ASSIST_MAX and a.score == 100, "an assist never reaches a kill's worth (%d)" % mate.score)
	fresh.call()
	hit.call(b, mate, 3)
	hit.call(b, a, 97)
	check(mate.score == GameServer.ASSIST_MIN, "and a graze still counts for something (%d)" % mate.score)
	fresh.call()
	hit.call(b, a, 30)
	hit.call(b, a, 70)
	check(a.score == 100, "the killer is not also given an assist on their own kill")
	fresh.call()
	hit.call(b, mate, 50)
	b.healed(25, b.state.health)
	b.state.health += 25
	hit.call(b, a, 75)
	check(mate.score == 25, "health that came back no longer counts towards an assist (%d)" % mate.score)
	fresh.call()
	hit.call(b, mate, 50)
	b.healed(50, b.state.health)
	b.state.health += 50
	hit.call(b, a, 100)
	check(mate.score == 0, "and a wound that healed completely earns nothing")
	fresh.call()
	hit.call(b, mate, 50)
	hit.call(b, b, 50)
	check(not b.state.alive and mate.score == 50 and b.score == 0 and a.score == 0, "hurt someone who then kills themselves and the assist is still yours")

	# --- the damage multiplier
	fresh.call()
	var usual := srv.damage_mult
	var wounds: Array = []
	for times: float in [1.0, 0.5, 1.5, 2.0]:
		srv.damage_mult = times
		put.call(b, Vector3(-40, 0, 0), -east)
		srv._damage(b, a, 30.4, Hitbox.ZONE_TORSO, gun_id)
		wounds.append(PlayerState.MAX_HEALTH - b.state.health)
	check(usual == 1.0 and wounds == [30, 15, 46, 61], "damage is normal unless the server multiplies it, rounded once at the end (%s)" % str(wounds))
	var hurt := func(times: float) -> int:
		srv.damage_mult = times
		put.call(b, Vector3(-40, 0, -4.0), east)
		blast.call(Vector3(-40, 0.07, 0))
		return PlayerState.MAX_HEALTH - b.state.health
	put.call(a, Vector3(-46, 0, 30), east)
	var normal: int = hurt.call(1.0)
	var halved: int = hurt.call(0.5)
	check(normal > 20 and absf(halved - normal * 0.5) <= 1.0, "it goes for grenades too (%d, and %d at half)" % [normal, halved])
	srv.damage_mult = 2.0
	fresh.call()
	hit.call(b, mate, 20)
	hit.call(b, a, 30)
	check(not b.state.alive and a.score == 100 and mate.score == 40, "at double, 20 and 30 kill, and the assist is worth what was really done (%d)" % mate.score)
	srv.damage_mult = 1.0

	# --- bonuses
	var bonus := func(metres: float, headshot := false, weapon := gun_id) -> int:
		var sum := 0
		for extra: Array in GameServer.kill_bonuses(weapon, headshot, metres):
			sum += extra[1]
		return sum
	var paid: Array = []
	for metres: float in [0.0, 74.0, 75.0, 99.0, 100.0, 124.0, 125.0, 149.0, 150.0, 199.0, 200.0, 280.0]:
		paid.append(bonus.call(metres))
	check(paid == [0, 0, 25, 25, 50, 50, 75, 75, 100, 100, 200, 200], "a longshot pays 25 from 75 m, 25 more every 25 m up to 150, and a snipe 200 from 200 m (%s)" % str(paid))
	var honest := true
	for i in 3000:
		# What the player reads on screen is what decides, to the last decimal.
		var metres := 70.0 + i * 0.0457
		var w := StreamPeerBuffer.new()
		Protocol.put_distance(w, metres)
		w.seek(0)
		var shown := Hud.distance_text(Protocol.get_distance(w)).to_int()
		honest = honest and bonus.call(metres) == bonus.call(float(shown))
	check(honest, "the bonus always matches the distance shown on screen")
	check(bonus.call(10.0, true) == 50 and bonus.call(110.0, true) == 100 and bonus.call(230.0, true) == 250, "a headshot adds 50 to whatever the distance pays")
	check(bonus.call(0.0, false, WeaponDB.melee_id) == 50 and bonus.call(0.0, true, WeaponDB.melee_id) == 50, "a knife kill pays 50, wherever it lands")
	check(bonus.call(0.0, false, WeaponDB.grenade_id) == 0, "a grenade pays nothing extra")
	var collateral := GameServer.kill_bonuses(gun_id, true, 130.0, true)
	check(collateral.size() == 3 and collateral[2] == [Protocol.AWARD_COLLATERAL, 100], "a collateral pays 100, on top of the headshot and the distance")
	fresh.call()
	team_before = srv.scores[a.team]
	hit.call(b, mate, 40)
	srv._damage(b, a, 60, Hitbox.ZONE_HEAD, gun_id, Vector3.INF, 130.0)
	check(a.score == 225 and mate.score == 40 and srv.scores[a.team] == team_before + 1, "a headshot from 130 m is worth 225, the assist and the team's point are what they always were (%d)" % a.score)
	fresh.call()
	srv._damage(b, a, 100, Hitbox.ZONE_HEAD, WeaponDB.melee_id)
	check(a.score == 150, "a knife kill is worth 150 (%d)" % a.score)
	fresh.call()
	srv._damage(b, b, 100, Hitbox.ZONE_TORSO, WeaponDB.grenade_id)
	check(a.score == 0 and b.score == 0, "blowing yourself up pays nobody a bonus")

	# --- who may join
	var hello := func(peer: int, protocol: int, build: String) -> void:
		var w := Protocol.writer(Protocol.C_HELLO)
		w.put_u16(protocol)
		w.put_utf8_string(build)
		w.put_utf8_string("Guest")
		Protocol.put_loadout(w, make_state(Vector3.ZERO).loadout())
		var r := Protocol.reader(w.data_array)
		r.get_u8()
		srv._on_hello(peer, r)
	var guests := func() -> int:
		var n := 0
		for p: ServerPlayer in srv.players.values():
			if not p.is_bot:
				n += 1
		return n
	hello.call(901, NetConfig.PROTOCOL_VERSION, BuildInfo.version() + "-0badc0de")
	check(guests.call() == 0 and srv.total_refused == 1, "a client running a different build is refused")
	hello.call(902, NetConfig.PROTOCOL_VERSION, "9.9.9-" + BuildInfo.id().get_slice("-", 1))
	check(guests.call() == 0 and srv.total_refused == 2, "so is the same files under a different version number")
	hello.call(903, NetConfig.PROTOCOL_VERSION + 1, BuildInfo.id())
	check(guests.call() == 0 and srv.total_refused == 3, "and one that speaks a different protocol")
	hello.call(904, NetConfig.PROTOCOL_VERSION, BuildInfo.id())
	check(guests.call() == 1 and srv.total_refused == 3, "a client running the same build is let in")
	hello.call(905, NetConfig.PROTOCOL_VERSION, BuildInfo.id())
	check(guests.call() == 2, "and so is the next one")
	srv._on_packet(904, Protocol.writer(Protocol.C_LEAVE).data_array)
	check(guests.call() == 1 and not srv._peer_pid.has(904), "who says goodbye is gone at once")
	srv._on_peer_disconnected(905)
	check(guests.call() == 0 and not srv._peer_pid.has(905), "and so is who loses the connection")
	check(GameServer.lost_text(7.25, 180).contains("nothing heard from them for 7.") and GameServer.lost_text(7.25, 180).contains("180 ms"), "the console says how long they had been silent")
	check(GameServer.lost_text(0.1, 180).contains("no longer answered"), "or that only their end stopped hearing the server")
	check(Console.tidy("Ann \u001b[31m\u202eB\n[b]") == "Ann [31mB[b]", "a name cannot steer the terminal it is printed in")
	check(Console.paint("x", Console.RED) == "\u001b[91mx\u001b[0m", "colours are put around a line")
	srv.free()


func _test_hibernation() -> void:
	print("hibernation")
	var srv := GameServer.new()
	srv.port = 27933
	srv.map_name = "yard"
	srv.fill = 4
	root.add_child(srv)
	srv.set_physics_process(false)
	var fps := Engine.max_fps
	var step := func(n: int) -> int:
		var from := srv.tick
		for i in n:
			srv._physics_process(NetConfig.TICK_DT)
		return srv.tick - from
	check(step.call(GameServer.HIBERNATE_AFTER + 20) == GameServer.HIBERNATE_AFTER + 20 and not srv.hibernating, "a server that is not told to hibernate never does")
	srv.hibernates = true
	check(step.call(GameServer.HIBERNATE_AFTER - 1) == GameServer.HIBERNATE_AFTER - 1 and not srv.hibernating, "one that is waits a few seconds after the last person")
	check(step.call(50) == 0 and srv.hibernating, "and then the match stands still")
	check(Engine.max_fps == GameServer.HIBERNATE_RATE and Engine.physics_ticks_per_second == GameServer.HIBERNATE_RATE, "and the server runs %d times a second" % GameServer.HIBERNATE_RATE)
	srv.transport._heard[77] = Time.get_ticks_msec()
	check(step.call(10) == 10 and not srv.hibernating, "it goes on the moment somebody connects")
	check(Engine.max_fps == fps and Engine.physics_ticks_per_second == NetConfig.TICK_RATE, "at full speed")
	check(step.call(GameServer.HIBERNATE_AFTER * 2) == GameServer.HIBERNATE_AFTER * 2, "and for as long as they are there")
	srv.transport._heard.clear()
	step.call(GameServer.HIBERNATE_AFTER + 5)
	check(srv.hibernating, "when they are gone it stops again")
	srv.free()
	check(Engine.max_fps == fps and Engine.physics_ticks_per_second == NetConfig.TICK_RATE, "closing the server leaves the engine as it was")


## Somebody joining `srv` as `peer`, the way their first message would have it.
func greet(srv: GameServer, peer: int, named := "Guest", id := "", proof := PackedByteArray()) -> ServerPlayer:
	var w := Protocol.writer(Protocol.C_HELLO)
	w.put_u16(NetConfig.PROTOCOL_VERSION)
	w.put_utf8_string(BuildInfo.id())
	w.put_utf8_string(named)
	Protocol.put_loadout(w, make_state(Vector3.ZERO).loadout())
	w.put_u8(Protocol.ANY_TEAM)
	w.put_utf8_string(id)
	w.put_data(proof)
	srv._on_packet(peer, w.data_array)
	return srv.players.get(srv._peer_pid.get(peer, -1))


## What a changed client gets out of sending more than its share, and of lying
## about what it was looking at.
func _test_fair_play() -> void:
	print("fair play")
	var srv := GameServer.new()
	srv.port = 27934
	srv.map_name = "yard"
	root.add_child(srv)
	srv.set_physics_process(false)
	srv._tick_zero = Time.get_ticks_usec() + 1000000000 # this server is never late
	var p := greet(srv, 901)
	srv._on_packet(901, PackedByteArray([Protocol.C_SPAWN, Protocol.SPAWN_NOW]))
	for i in 30:
		srv._physics_process(DT)
	var seq := [100]
	# Send `rate` commands a tick and return how far that got them, in metres.
	var runs := func(ticks: int, rate: int) -> float:
		var path := 0.0
		for t in ticks:
			var w := Protocol.writer(Protocol.C_INPUT)
			w.put_u32(seq[0] + rate)
			w.put_u8(rate)
			for k in rate:
				var c := InputCmd.new()
				c.move_y = 127
				c.yaw = t * 0.05
				c.render_tick = 0.0
				c.write(w)
			seq[0] += rate
			if rate > 0:
				srv._on_packet(901, w.data_array)
			var was := p.state.pos
			srv._physics_process(DT)
			path += p.state.pos.distance_to(was)
		return path
	runs.call(300, 1)
	var fair: float = runs.call(300, 1)
	check(p.owed <= ServerPlayer.OWED_FREE and p.skipped == 0 and p.inputs.is_empty(), "one command a tick is what everybody sends, and none is lost")
	var twice: float = runs.call(300, 2)
	check(twice < fair * 1.05, "sending two gets nobody further (%.1f m, not %.1f)" % [twice, fair])
	check(p.skipped > 250, "what is too much is thrown away")
	p.inputs.clear()
	runs.call(300, 1)
	# A connection that stalls and then delivers everything at once.
	var moved: float = runs.call(12, 0)
	check(moved == 0.0 and p.owed > 14.0, "ticks in which nothing arrived are owed")
	var many := p.skipped
	for i in 4:
		moved += runs.call(1, 3)
	moved += runs.call(20, 1)
	check(p.inputs.size() <= 2 and p.skipped == many and near(moved, fair * 32.0 / 300.0, 0.4), "and made up for: a stall costs an honest player nothing (%.2f m in 32 ticks)" % moved)
	runs.call(12, 0)
	runs.call(300, 1)
	check(near(p.owed, ServerPlayer.OWED_FREE, 0.1), "but nobody can save them up")
	p.owed = 0.0
	srv._tick_zero = Time.get_ticks_usec() - (srv.tick + 40) * 1000000 / NetConfig.TICK_RATE
	srv._make_up_time()
	check(p.owed >= 20.0, "ticks the server itself lost are owed as well")

	# --- shooting at the past
	srv.tick = 5000
	srv._measure()
	runs.call(1, 1)
	check(p.lag <= NetConfig.INTERP_TICKS + NetConfig.REWIND_SLACK and p.lag > 0.0, "on a good connection nobody shoots further back than %.0f ms, whatever they claim" % (p.lag * DT * 1000.0))
	check(srv.transport.round_trip(901) == Vector2.ZERO and srv.transport.address(901) == "", "there is nothing to measure for a peer that is not there")
	srv.free()


## The kick of a gun is part of the simulation, so the server adds it whatever a
## client does, and where in its cone a bullet goes only the server knows.
func _test_recoil() -> void:
	print("recoil")
	var id := WeaponDB.find("Kestrel Carbine")
	var def := WeaponDB.get_def(id)
	var fresh := func() -> PlayerState:
		var st := make_state(Vector3(-44, 0, 2))
		st.wpn_a = id
		st.ammo_a = def.mag_size
		return st
	var pull := func(st: PlayerState, ticks: int, buttons: int, shots: Array, luck := -1) -> void:
		for i in ticks:
			var c := InputCmd.new() # looking straight ahead, whatever the gun does
			c.yaw = deg_to_rad(-90.0)
			c.buttons = buttons
			PlayerSim.step(st, c, _probe, DT, 1, shots, luck)
	var st: PlayerState = fresh.call()
	var shots: Array = []
	pull.call(st, 1, InputCmd.FIRE, shots)
	check(shots.size() == 1 and st.pitch == 0.0 and st.recoil_vel.x > 0.0, "a shot leaves along the view and then kicks it")
	var peak := 0.0
	for i in 60:
		pull.call(st, 1, 0, shots)
		peak = maxf(peak, st.pitch)
	check(near(rad_to_deg(peak), def.recoil_pitch, def.recoil_pitch * 0.08), "it climbs %.2f degrees" % rad_to_deg(peak))
	pull.call(st, 120, 0, shots)
	check(st.recoil == Vector2.ZERO and st.recoil_vel == Vector2.ZERO and st.pitch == 0.0 and near(st.yaw, deg_to_rad(-90.0), 0.00001), "and is back where the player points it")
	shots.clear()
	pull.call(st, 40, InputCmd.FIRE, shots)
	check(st.pitch > deg_to_rad(def.recoil_pitch) and shots[-1].dir.y > sin(deg_to_rad(def.recoil_pitch * 0.5)), "a client that sends nothing of it fires a burst that climbs all the same")
	var next := st.recoil_in(1.0)
	var whole := true
	for i in 20:
		var a := st.recoil_in(i / 20.0)[0].x
		var b := st.recoil_in((i + 1) / 20.0)[0].x
		whole = whole and absf(b - a) < 0.002
	pull.call(st, 1, 0, shots)
	check(whole and st.recoil == next[0] and st.recoil_vel == next[1], "the view moves smoothly from one tick to where the next begins")
	var w := StreamPeerBuffer.new()
	st.write(w)
	w.seek(0)
	var copy := PlayerState.new()
	copy.read(w)
	check(copy.recoil == st.recoil and copy.recoil_vel == st.recoil_vel, "and the server's say on it arrives")

	# --- spread
	var a: PlayerState = fresh.call()
	var b: PlayerState = fresh.call()
	var guessed: Array = []
	var real: Array = []
	var luck := RandomNumberGenerator.new()
	for i in 120:
		var way := InputCmd.FIRE if i < 100 else 0
		pull.call(a, 1, way, guessed)
		pull.call(b, 1, way, real, luck.randi())
	var same := 0
	var furthest := 0.0
	for i in guessed.size():
		same += int(guessed[i].dir == real[i].dir)
		furthest = maxf(furthest, guessed[i].dir.angle_to(real[i].dir))
	check(guessed.size() == real.size() and guessed.size() > 15 and same == 0, "what a client works out for its tracers is not where the %d bullets go" % real.size())
	check(a.recoil == b.recoil and a.pitch == b.pitch and a.shots == b.shots and rad_to_deg(furthest) < def.spread_hip * 2.0 + 0.1, "but the same cone, and the same kick")


func _test_door() -> void:
	print("bans and the admin word")
	check(Door.place("127.0.0.1") == "" and Door.place("") == "" and Door.place("0:0:0:0:0:0:0:1") == "" and Door.place("::1") == "", "this computer is no place to ban: whoever comes through a tunnel is from there")
	check(Door.place("203.0.113.7") == "203.0.113.7", "an address is")
	check(Door.place("2001:DB8:1:2:3:4:5:6") == "2001:db8:1:2" and Door.place("2001:db8::5") == "2001:db8:0:0", "of the long kind the first half, which stays the same")
	var id := "0123456789abcdef0123456789abcdef"
	check(Door.tidy_id(id) == id and Door.tidy_id("x") == "" and Door.tidy_id(id.replace("0", "g")) == "", "ids are 32 digits")
	var folder := "user://test_door_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var door := Door.new(folder)
	check(door.word.length() == 14 and Door.new(folder).word == door.word and Door.read_word(folder) == door.word, "the first server makes up a word and keeps it")
	check(Door.new().word != Door.new().word, "never the same one")
	var asked := PackedByteArray([1, 2, 3, 4])
	check(door.proves(asked, Door.answer(asked, " %s " % door.word)), "whoever has it can prove it")
	check(not door.proves(asked, Door.answer(asked, "guess")) and not door.proves(asked, Door.answer(PackedByteArray([1, 2, 3, 5]), door.word)) and not door.proves(asked, PackedByteArray()), "and with another word, or the answer to another question, nobody")
	door.ban("Rude One", "203.0.113.7", id)
	door.ban("At Home", "127.0.0.1", "")
	check(door.bans.size() == 1 and door.bans[0].key() == id, "a ban has the address and the id of the game")
	check(door.is_banned("203.0.113.7", "") and door.is_banned("198.51.100.1", id), "either is enough to be known by")
	check(not door.is_banned("198.51.100.1", "") and not door.is_banned("127.0.0.1", ""), "and nobody else is")
	var other := Door.new(folder)
	check(other.is_banned("203.0.113.7", "") and other.bans[0].name == "Rude One" and other.bans[0].day.length() == 10, "the next server knows them too")
	check(other.lift(id) and not other.is_banned("203.0.113.7", id) and not other.lift(id), "until the ban is lifted")
	var f := FileAccess.open(folder.path_join(Door.BANS), FileAccess.WRITE)
	f.store_string("# by hand\n\n198.51.100.9\n- %s 2026-12-24 Some Body\nnonsense\n" % id)
	f.close()
	other._read_at = -1
	check(other.is_banned("198.51.100.9", "") and other.is_banned("", id) and other.bans[1].name == "Some Body", "the file can be written by hand")
	check(door.opens(asked, PackedByteArray()), "without a password the door is open")
	door.password = "swordfish"
	check(door.opens(asked, Door.answer(asked, "swordfish")) and door.opens(asked, Door.answer(asked, door.word)), "with one it opens to who knows it, or the admin word")
	check(not door.opens(asked, PackedByteArray()) and not door.opens(asked, Door.answer(asked, "Swordfish")) and not door.opens(PackedByteArray([9]), Door.answer(asked, "swordfish")), "and to nobody else")
	for i in Door.GUESSES:
		if i == Door.GUESSES - 1:
			check(not door.must_wait("203.0.113.7"), "one may be wrong a few times")
		door.guessed("203.0.113.7")
		door.guessed("127.0.0.1")
	check(door.must_wait("203.0.113.7") and not door.must_wait("203.0.113.8") and not door.must_wait("127.0.0.1"), "then that address has to wait, and no other, nor all those behind a tunnel")
	door._guesses["203.0.113.7"][1] -= Door.WAIT * 1000 + 1
	check(not door.must_wait("203.0.113.7"), "for a minute")
	for left in [Door.BANS, Door.WORD]:
		DirAccess.remove_absolute(folder.path_join(left))
	DirAccess.remove_absolute(folder)


## Whom each player is told about: not of enemies they can neither see nor hear,
## and always in time of those they can.
func _test_sight() -> void:
	print("who is told of whom")
	var srv := GameServer.new()
	srv.port = 27935
	srv.map_name = "yard"
	srv.fill = 0
	root.add_child(srv)
	srv.set_physics_process(false)
	srv._tick_zero = Time.get_ticks_usec() + 1000000000
	# High above the yard, nothing but a floor and one wall, 30 m wide and 8 high.
	const UP := 200.0
	for box: Array in [[Vector3(0, UP - 0.5, 0), Vector3(200, 1, 200)], [Vector3(0, UP + 4, 0), Vector3(30, 8, 0.5)]]:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = box[1]
		body.add_child(shape)
		body.position = box[0]
		srv.add_child(body)
	await physics_frame
	await physics_frame
	var a := greet(srv, 901, "Ann")
	var b := greet(srv, 902, "Bob")
	var mate := greet(srv, 903, "Cat")
	a.team = 0
	mate.team = 0
	b.team = 1
	var put := func(p: ServerPlayer, x: float, z: float) -> void:
		PlayerSim.spawn(p.state, Vector3(x, UP, z), 0.0, WeaponDB.primaries[0], WeaponDB.sidearms[0])
		p.state.on_floor = true
	# So many ticks of standing there. Whether Ann is told of Bob at the end.
	var wait := func(ticks: int) -> bool:
		for i in ticks:
			srv.tick += 1
			srv.sight.update()
		return srv.sight.tells(a, b)
	var after: int = Sight.KEEP + Sight.EVERY + 1
	put.call(a, 0.0, 20.0)
	put.call(b, 0.0, -20.0)
	put.call(mate, 3.0, -20.0)
	a.ping_ms = 60
	check(not wait.call(after), "an enemy standing behind a wall is not sent")
	check(srv.sight.tells(a, mate) and srv.sight.tells(b, a) == srv.sight.tells(a, b), "a team mate there is")
	var blobs := {}
	for p: ServerPlayer in srv.players.values():
		blobs[p.pid] = srv._blob(p, false)
	var without := srv._snapshot_for(a, blobs).size()
	a.told[b.pid] = srv.tick
	check(srv._snapshot_for(a, blobs).size() - without == blobs[b.pid].size(), "nothing about them is in the snapshot, not even that there is something")
	wait.call(after)
	b.state.vel = Vector3(8, 0, 0)
	b.state.sprinting = true
	check(wait.call(Sight.EVERY), "running they are heard")
	b.state.pos.z = -50.0
	check(not wait.call(after), "though not from everywhere")
	b.state.pos.z = -10.0
	b.state.vel = Vector3(2, 0, 0)
	b.state.sprinting = false
	b.state.crouched = true
	check(not wait.call(after), "and not when they crouch")
	put.call(b, 0.0, -20.0)
	b.shot_tick = srv.tick
	check(wait.call(Sight.EVERY), "whoever fires is sent")
	wait.call(Sight.SHOT_KEEP + after)
	check(not wait.call(1), "until that is over")
	srv.spotting._until[b.pid] = srv.tick + 1000
	check(wait.call(1), "whoever is marked is sent")
	srv.spotting._until.clear()
	put.call(b, 0.0, 5.0)
	check(wait.call(Sight.EVERY), "an enemy in plain view is sent")
	var smoke := Zone.left_by(WeaponDB.find("Smoke Grenade"), Vector3(0, UP + 0.2, 5), srv.probe, a.pid, 0)
	smoke.age = 60
	srv.probe.zones.append(smoke)
	check(not wait.call(after), "but not in the middle of smoke")
	srv.probe.zones.clear()

	# Coming round the end of the wall at a run, unheard, they have to be known
	# before they can be seen, and so must an enemy one comes round it upon.
	var late := 0
	for go in 40:
		put.call(a, 0.0, 60.0)
		put.call(b, 8.0, -20.0 if go % 2 == 0 else -4.0)
		a.told.clear()
		a.lines.clear()
		wait.call(go % Sight.EVERY)
		var mover: ServerPlayer = b if go % 4 < 2 else a
		var told_at := 0
		for t in 200:
			mover.state.vel = Vector3(6, 0, 0)
			mover.state.pos.x += 6.0 * DT
			b.state.on_floor = false # makes no sound
			if wait.call(1) and told_at == 0:
				told_at = t + 1
			var clear: bool = false
			for up: float in [0.3, 1.0, 1.6]:
				clear = clear or srv.probe.view_clear(a.state.eye_pos(), b.state.pos + Vector3(Hitbox.TORSO_R * 0.8, up, 0))
			if clear:
				# What is drawn now was sent this long ago.
				var ago: int = NetConfig.INTERP_TICKS + 4 if mover == a else 0
				late += int(told_at == 0 or told_at > t + 1 - ago)
				break
	check(late <= 2, "somebody coming round a corner is sent in time (%d of 40 times not)" % late)

	put.call(a, 0.0, 20.0)
	put.call(b, 0.0, -20.0)
	wait.call(after)
	a.looked = srv.tick - Sight.TOO_LONG - 1
	check(wait.call(1), "with too much to do for looking, all are sent")
	wait.call(after)
	srv._kill(a, b, WeaponDB.primaries[0], false)
	check(a.killer == b.pid and wait.call(1), "the dead are told who got them")
	blobs[b.pid] = srv._blob(b, false)
	blobs[mate.pid] = srv._blob(mate, false)
	mate.told[b.pid] = srv.tick
	check(srv._blob(b, true) != blobs[b.pid] and srv._snapshot_for(a, blobs).hex_encode().contains(srv._blob(b, true).hex_encode()) \
			and srv._snapshot_for(mate, blobs).hex_encode().contains(blobs[b.pid].hex_encode()), "and how they are, which nobody else hears")
	srv.free()

	var p := ClientPlayer.new()
	for t in [10, 13, 16]:
		p.push(t, Vector3(t, 0, 0), Vector3(60, 0, 0), 0.0, 0.0, PlayerState.F_ALIVE, 0.0, 0.0, 0.0, 1)
	p.miss(19)
	p.miss(22)
	p.sample(15.0)
	check(p.alive and near(p.pos.x, 15.0, 0.001), "an enemy missing from a snapshot is still drawn up to then")
	p.sample(19.0)
	check(not p.alive and not p.has_data, "and not after")
	p.push(40, Vector3(40, 0, 0), Vector3(60, 0, 0), 0.0, 0.0, PlayerState.F_ALIVE, 0.0, 0.0, 0.0, 1)
	p.sample(37.0)
	check(p.alive and near(p.pos.x, 37.0, 0.001), "coming back they are where they came from, not where they were")
	p.miss(43)
	p.push(43, Vector3(43, 0, 0), Vector3(60, 0, 0), 0.0, 0.0, PlayerState.F_ALIVE, 0.0, 0.0, 0.0, 1)
	p.sample(43.0)
	check(p.has_data, "one packet out of order does not take them away")
	p.miss(46)
	p.mark_dead()
	p.sample(46.0)
	check(p.has_data and not p.alive, "somebody killed as they go out of sight still falls")
	p.sample(46.5)
	check(not p.has_data, "and is gone after that")


## What tells a program from a hand.
func _test_aim_record() -> void:
	print("how somebody shoots")
	var id := WeaponDB.find("Kestrel Carbine")
	# Ten bursts, with the hand doing something about the kick, or not.
	var bursts := func(hand: Callable) -> AimRecord:
		var rec := AimRecord.new()
		var st := make_state(Vector3(-44, 0, 2))
		st.wpn_a = id
		var at := Vector2.ZERO
		for i in 10 * 90:
			st.ammo_a = 30
			var c := InputCmd.new()
			at = hand.call(st, at)
			c.pitch = at.x
			c.yaw = at.y
			c.buttons = InputCmd.FIRE if i % 90 < 60 else 0
			PlayerSim.step(st, c, _probe, DT, 1, [])
			rec.tick(at, st.recoil)
		rec.sum_up()
		return rec
	var rec: AimRecord = bursts.call(func(_st: PlayerState, at: Vector2) -> Vector2: return at)
	check(rec.signs == 0 and rec._kicks >= AimRecord.KICKS_LEAST, "a hand that lets the gun climb gives no sign (%d kicks)" % rec._kicks)
	rec = bursts.call(func(st: PlayerState, at: Vector2) -> Vector2: return at.lerp(-st.recoil, 0.12) + Vector2(randf_range(-0.0006, 0.0006), randf_range(-0.0006, 0.0006)))
	check(rec.signs == 0, "nor one that pulls against it (%d of %d undone)" % [rec._undone, rec._kicks])
	rec = bursts.call(func(st: PlayerState, _at: Vector2) -> Vector2: return -st.recoil_in(1.0)[0])
	check(rec.signs == AimRecord.NO_KICK, "one that undoes it to the hair does (%d of %d)" % [rec._undone, rec._kicks])

	# So many shots, of which this share hits, and this share of those the head.
	var shoots := func(hits: float, heads: float, far: bool, turn: float) -> AimRecord:
		var r := AimRecord.new()
		for i in 100:
			r.moved()
			for t in AimRecord.TURN_TICKS + 1:
				r.tick(Vector2(0.0, deg_to_rad(170.0 + turn * t / AimRecord.TURN_TICKS)), Vector2.ZERO)
			var s := r.shoot(far)
			if i < hits * 100.0:
				s.landed(i < hits * heads * 100.0)
				s.landed(false)
		r.sum_up()
		return r
	rec = shoots.call(0.4, 0.3, true, 5.0)
	check(rec.signs == 0 and near(rec.share_hit, 0.4, 0.001) and near(rec.share_head, 0.3, 0.001), "a good shot is no sign")
	check(shoots.call(0.9, 0.3, false, 5.0).signs == 0, "nor is hitting whoever stands in front of one")
	check(shoots.call(0.9, 0.3, true, 5.0).signs == AimRecord.SURE_SHOT, "hitting nearly always from afar is")
	check(shoots.call(0.4, 0.9, true, 5.0).signs == AimRecord.ALL_HEADS, "hitting nearly only heads is")
	check(shoots.call(0.4, 0.3, true, 40.0).signs == 0 and shoots.call(0.9, 0.3, false, 40.0).signs == AimRecord.FLICKS, "turning far in an instant is only with a hit at the end, also from one side of south to the other")
	check(AimRecord.words(AimRecord.ALL_HEADS | AimRecord.NO_KICK) == "hits hardly anything but heads, holds the gun as if it had no kick", "and there are words for it")


func _test_kick_and_ban() -> void:
	print("kick and ban")
	var srv := GameServer.new()
	srv.port = 27935
	srv.map_name = "yard"
	srv.fill = 4
	root.add_child(srv)
	srv.set_physics_process(false)
	var asks := func(peer: int, what: int, more: Array) -> void:
		var w := Protocol.writer(Protocol.C_ADMIN)
		w.put_u8(what)
		for part: Variant in more:
			if part is int:
				w.put_u8(part)
			elif part is String:
				w.put_utf8_string(part)
			else:
				w.put_data(part)
		srv._on_packet(peer, w.data_array)
	var id := "0123456789abcdef0123456789abcdef"
	var boss := greet(srv, 901, "Boss")
	var pest := greet(srv, 902, "Pest", id)
	check(pest.id == id and boss.id == "" and boss.asked.size() == 16 and boss.asked != pest.asked, "everybody is asked something else")
	asks.call(901, Protocol.ADMIN_KICK, [pest.pid, "Pest"])
	check(srv.players.has(pest.pid), "a player cannot kick anybody")
	asks.call(901, Protocol.ADMIN_PROVE, [Door.answer(pest.asked, srv.door.word)])
	check(not boss.admin and boss.tries == 1, "somebody else's answer proves nothing")
	asks.call(901, Protocol.ADMIN_PROVE, [Door.answer(boss.asked, srv.door.word)])
	check(boss.admin and not pest.admin, "the right word makes an admin")
	asks.call(901, Protocol.ADMIN_KICK, [pest.pid, "Somebody"])
	asks.call(901, Protocol.ADMIN_KICK, [boss.pid, "Boss"])
	var bot: ServerPlayer = srv.players.values().filter(func(p: ServerPlayer) -> bool: return p.is_bot)[0]
	asks.call(901, Protocol.ADMIN_KICK, [bot.pid, bot.name])
	check(srv.total_thrown_out == 0, "only the player who was meant, no bot and not oneself")
	asks.call(901, Protocol.ADMIN_KICK, [pest.pid, "Pest"])
	check(not srv._peer_pid.has(902) and srv.players.size() == 4 and srv.door.bans.is_empty(), "a kick takes them out, and a bot takes the place")
	greet(srv, 902, "Pest", id)
	check(not srv._peer_pid.has(902), "nothing more is heard from that connection")
	pest = greet(srv, 903, "Pest", id)
	check(pest != null, "but they may come back with another")
	asks.call(901, Protocol.ADMIN_BAN, [pest.pid, "Pest"])
	check(not srv._peer_pid.has(903) and srv.door.bans.size() == 1, "a ban takes them out as well")
	check(greet(srv, 904, "Angel", id) == null and srv._refused.has(904), "and they do not come back, whatever they call themselves")
	check(greet(srv, 905, "Angel") != null, "somebody else of that name does")
	asks.call(905, Protocol.ADMIN_LIFT, [id])
	check(srv.door.bans.size() == 1, "a player cannot lift a ban")
	asks.call(901, Protocol.ADMIN_LIFT, [id])
	check(srv.door.bans.is_empty() and greet(srv, 906, "Pest", id) != null, "an admin can")

	# --- watching somebody
	var angel: ServerPlayer = srv.players[srv._peer_pid[905]]
	for p: ServerPlayer in [boss, angel]:
		srv._on_packet(p.peer, PackedByteArray([Protocol.C_SPAWN, Protocol.SPAWN_AUTO | Protocol.SPAWN_NOW]))
	for i in 200:
		srv._physics_process(DT)
	check(boss.state.alive and angel.state.alive, "both are in the field")
	asks.call(905, Protocol.ADMIN_WATCH, [boss.pid])
	check(angel.watching < 0 and angel.state.alive, "a player cannot watch anybody")
	var deaths := boss.deaths
	asks.call(901, Protocol.ADMIN_WATCH, [angel.pid])
	for i in GameServer.RESPAWN_TICKS + 60:
		srv._physics_process(DT)
	check(boss.watching == angel.pid and not boss.state.alive and boss.deaths == deaths, "an admin leaves the field for it, for as long as it takes")
	check(srv.players.values().all(func(q: ServerPlayer) -> bool: return srv.sight.tells(boss, q)), "and is told where everybody is")
	srv._on_packet(901, PackedByteArray([Protocol.C_SPAWN, Protocol.SPAWN_AUTO | Protocol.SPAWN_NOW]))
	srv._physics_process(DT)
	check(boss.state.alive and boss.watching < 0, "until they want to play again")
	check(srv.players.values().any(func(q: ServerPlayer) -> bool: return q.team != boss.team) and srv.players.values().all(func(q: ServerPlayer) -> bool:
		return q.team == boss.team or not srv.sight.tells(boss, q) or boss.told.get(q.pid, -1) >= srv.tick), "and then like anybody else")
	asks.call(901, Protocol.ADMIN_WATCH, [angel.pid])
	srv._on_peer_disconnected(905)
	check(boss.watching < 0, "or whom they watch is gone")

	for i in Door.TRIES:
		asks.call(906, Protocol.ADMIN_PROVE, [Door.answer(PackedByteArray([i]), "guess")])
	check(not srv._peer_pid.has(906), "%d wrong words and one is out" % Door.TRIES)

	# --- those who never say who they are
	srv._on_peer_connected(950)
	srv._clear_the_door()
	check(srv._waiting.has(950), "somebody who connects has a moment to say who they are")
	srv._waiting[950] -= GameServer.HELLO_SECONDS * 1000 + 1
	srv._clear_the_door()
	check(not srv._waiting.has(950) and srv._waiting.size() == 4, "and is gone if they do not")
	srv.free()


## A server may have a password. One that has none asks nobody for anything.
func _test_password() -> void:
	print("a server's password")
	var srv := GameServer.new()
	srv.port = 27935
	srv.map_name = "yard"
	srv.fill = 4
	root.add_child(srv)
	srv.set_physics_process(false)
	var id := "0123456789abcdef0123456789abcdef"
	var says := func(peer: int, word: String) -> ServerPlayer:
		return greet(srv, peer, "Guest", id, Door.answer(srv._asked[peer][0], word))
	check(greet(srv, 901) != null and srv._asked.is_empty(), "without one everybody is let in at once")
	srv.door.password = "swordfish"
	check(greet(srv, 902) == null and srv._asked.has(902) and not srv._refused.has(902), "with one they are asked for it")
	check(srv.players.size() == 4, "and are not in the match before they have it")
	var first: PackedByteArray = srv._asked[902][0]
	check(first.size() == 16 and says.call(902, "sardine") == null and srv._asked[902][0] != first, "a wrong one is not enough, and the next answer has to be another")
	check(greet(srv, 902, "Guest", id, Door.answer(first, "swordfish")) == null, "nor is the right one for what was asked before")
	var guest: ServerPlayer = says.call(902, "swordfish")
	check(guest != null and guest.id == id and not guest.admin and srv._asked.is_empty(), "the right one is, and makes nobody an admin")
	greet(srv, 903)
	check(says.call(903, srv.door.word) != null, "the admin word does as well")
	check(greet(srv, 904, "Guest", id, Door.answer(first, "swordfish")) == null, "nobody gets in with an answer before the question")
	for i in Door.TRIES:
		if srv._asked.has(904):
			says.call(904, "guess %d" % i)
	check(srv._refused.has(904) and says_nothing(srv, 904), "after %d wrong ones that connection is over" % Door.TRIES)
	greet(srv, 905)
	srv._on_peer_disconnected(905)
	check(srv._asked.size() == 1 and srv._asked.has(904), "who gives up is forgotten")
	srv.door.ban("Guest", "", id)
	check(greet(srv, 906, "Guest", id) == null and srv._refused.has(906), "a ban holds with a password too")
	srv.free()


func says_nothing(srv: GameServer, peer: int) -> bool:
	return greet(srv, peer) == null and not srv._peer_pid.has(peer)


## The page of the menu for it.
func _test_players_page() -> void:
	print("players page")
	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	root.add_child(view)
	var client := GameClient.new()
	client.my_pid = 1
	for i in 5:
		var p := ClientPlayer.new()
		p.pid = i + 1
		p.name = ["Me", "Pest", "Zed", "Ann", "Botty"][i]
		p.team = [0, 1, 0, 0, 1][i]
		p.is_bot = i == 4
		p.known = true
		client.players[p.pid] = p
	var page := PlayersPage.new()
	page.client = client
	view.add_child(page)
	page.size = Vector2(700, 600)
	page.refresh()
	var texts := func() -> Array: return page._list.get_children().filter(func(c: Control) -> bool: return c is Label and c.clip_text).map(func(l: Label) -> String: return l.text)
	var buttons := func() -> Array: return page._list.get_children().filter(func(c: Control) -> bool: return c is Button)
	check(texts.call() == ["Ann", "Me (you)", "Zed", "Pest"] and page._bots.text == "And 1 bot.", "it lists the people of either side and counts the bots")
	check(buttons.call().is_empty() and page._ask.visible, "a player gets no buttons, but can type the admin word")
	var w := StreamPeerBuffer.new()
	w.put_u8(1)
	w.put_utf8_string("You can watch, kick and ban.")
	w.put_u8(1)
	for part in ["key", "Rude One", "2026-12-24"]:
		w.put_utf8_string(part)
	w.seek(0)
	client._on_admin(w)
	page.refresh_admin()
	check(client.admin and buttons.call().size() == 9 and not page._ask.visible, "an admin has three for everybody else")
	w = StreamPeerBuffer.new()
	w.put_u8(1)
	w.put_u8(2)
	w.put_u32(345)
	for v: int in [81, 66, AimRecord.ALL_HEADS]:
		w.put_u8(v)
	check(not page._odd.visible, "nobody stands out")
	w.seek(0)
	client._on_aim(w)
	page.refresh()
	check(page._shots[2].text == "81% / 66%" and page._odd.visible and page._odd.text.begins_with("Pest hits hardly anything but heads."), "how somebody shoots is there to see, and who stands out")
	check(page._banned.visible and page._banned.find_children("*", "Button", true, false).size() == 1, "and one for everybody banned")
	var ban: Button = buttons.call()[8]
	ban.pressed.emit()
	check(ban.text == "Sure?", "the first press asks once more")
	client.transport = NetTransport.new()
	ban.pressed.emit()
	client.transport.free()
	view.queue_free()
	client.free()
	await process_frame


func _test_teams() -> void:
	print("teams")
	var srv := GameServer.new()
	srv.port = 27932
	srv.map_name = "yard"
	srv.fill = 6
	root.add_child(srv)
	srv.set_physics_process(false)
	var hello := func(peer: int, team: int) -> ServerPlayer:
		var w := Protocol.writer(Protocol.C_HELLO)
		w.put_u16(NetConfig.PROTOCOL_VERSION)
		w.put_utf8_string(BuildInfo.id())
		w.put_utf8_string("Guest")
		Protocol.put_loadout(w, make_state(Vector3.ZERO).loadout())
		w.put_u8(team)
		var r := Protocol.reader(w.data_array)
		r.get_u8()
		srv._on_hello(peer, r)
		return srv.players[srv._peer_pid[peer]]
	var sizes := func() -> Array[int]:
		return [srv._team_size(0), srv._team_size(1)] as Array[int]
	check(sizes.call() == [3, 3], "six bots, three a side")

	# --- choosing on the way in
	var a: ServerPlayer = hello.call(911, 1)
	check(a.team == 1 and sizes.call() == [3, 3], "a player who asks for the second team gets it, in place of a bot there")
	var b: ServerPlayer = hello.call(912, 1)
	var c: ServerPlayer = hello.call(913, 1)
	check(b.team == 1 and c.team == 1 and sizes.call() == [3, 3], "so do their friends, for as long as it has bots")
	var d: ServerPlayer = hello.call(914, 1)
	check(d.team == 0 and sizes.call() == [3, 3], "with only people left there, the next goes to the other side")
	check(d.want_primary == WeaponDB.primaries[0], "and the loadout sent with the request still arrives")

	# --- changing during the match
	srv.tick = 1000
	for p: ServerPlayer in srv.players.values():
		srv._spawn(p)
	srv._on_team(d, 1)
	check(d.team == 0 and d.state.alive, "changing to a side full of people is refused, and nothing happens to you")
	var bots_there := 0
	a.kills = 4
	a.deaths = 2
	a.score = 400
	d.took_from(a.pid, 40)
	var g := Grenade.new()
	g.owner = a.pid
	g.team = a.team
	g.weapon = WeaponDB.grenade_id
	g.pos = b.state.pos + Vector3(0.4, 0.3, 0.0)
	g.fuse = 1
	g.resting = true
	srv.grenades.append(g)
	srv._on_team(a, 0)
	for p: ServerPlayer in srv.players.values():
		if p.is_bot and p.team == 1:
			bots_there += 1
	check(a.team == 0 and sizes.call() == [3, 3] and bots_there == 1, "changing to a side with a bot trades places with it")
	check(not a.state.alive and a.deaths == 2 and a.kills == 4 and a.score == 400 and srv.total_kills == 0, "it takes you out of the field without counting as a death, and your score stays")
	check(a.respawn_tick == srv.tick + GameServer.RESPAWN_TICKS and d.hurt_by.is_empty(), "you wait as long as after a death, and past damage earns no assist")
	b.protect_until = 0
	srv.tick += 1
	srv._step_grenades()
	check(srv.grenades.is_empty() and b.state.health == PlayerState.MAX_HEALTH, "a grenade thrown just before does not hurt old friends")
	srv._on_team(a, 1)
	check(a.team == 0, "changing straight back is refused")
	srv.tick += GameServer.SWITCH_TICKS
	srv._on_team(a, 1)
	check(a.team == 1 and sizes.call() == [3, 3], "and allowed ten seconds later")
	srv._on_team(a, 7)
	check(a.team == 1, "a team that does not exist is refused")
	srv.tick += GameServer.SWITCH_TICKS

	# --- without bots
	srv.fill = 0
	srv._balance_bots()
	check(sizes.call() == [1, 3], "no bots left: one against three")
	srv._on_team(d, 1)
	check(d.team == 0, "nobody may leave the smaller side")
	srv._on_team(b, 0)
	check(b.team == 0 and sizes.call() == [2, 2], "but the bigger side may even things out")
	srv.tick += GameServer.SWITCH_TICKS
	srv._on_team(b, 1)
	check(b.team == 0, "and even sides stay even")
	srv.free()


## Marking enemies for the team, on a real GameServer driven by hand.
func _test_spotting() -> void:
	print("spotting")
	var srv := GameServer.new()
	srv.port = 27933
	srv.map_name = "yard"
	srv.fill = 0
	root.add_child(srv)
	srv.set_physics_process(false)
	srv.tick = 1000
	var spots := srv.spotting
	var a := srv._add_player("A", true, 0)
	var b := srv._add_player("B", true, 0)
	var mate := srv._add_player("Mate", true, 0)
	var other := srv._add_player("Other", true, 0)
	check(a.team == mate.team and b.team == other.team and a.team != b.team, "two against two")
	var east := -PI * 0.5 # facing +X
	var put := func(p: ServerPlayer, pos: Vector3, yaw: float) -> void:
		PlayerSim.spawn(p.state, pos, yaw, WeaponDB.primaries[0], WeaponDB.sidearms[0])
		p.state.equip_left = 0.0
		p.record(srv.tick)
	var pass_time := func(ticks: int) -> void:
		for i in ticks:
			srv.tick += 1
			spots.update()
	# What somebody is told: whether they are marked, and whom they see marked.
	var told := func(p: ServerPlayer) -> Array:
		var r := Protocol.reader(spots.news_for(p))
		var out: Array = [r.get_u8() == Protocol.S_SPOTTED and r.get_u8() == 1]
		for i in r.get_u8():
			out.append(r.get_u8())
			r.get_u8()
		return out
	# What is left of the one mark that `a` sees.
	var left := func() -> int:
		var news := spots.news_for(a)
		return news[4] if news.size() == 5 else -1
	# An open lane the length of the map, and a corner behind walls.
	var here := Vector3(-46, 0, 30)
	var there := Vector3(-26, 0, 30)
	var hidden := Vector3(-20, 0, 0)
	put.call(a, here, east)
	put.call(mate, Vector3(-46, 0, 0), -east) # looking at a wall
	put.call(b, there, -east)
	put.call(other, hidden, east)

	srv._sim(a, make_cmd(a.state, 0, 0, InputCmd.SPOT))
	check(spots.has(b.pid) and spots.total == 1, "the key spots the enemy under the crosshair")
	check(not spots.has(other.pid) and not spots.has(mate.pid), "but not one behind a wall, nor a team mate")
	check(told.call(a) == [false, b.pid] and told.call(mate) == [false, b.pid], "the whole team sees them marked")
	check(told.call(b) == [true] and told.call(other) == [false], "they are told, and their team is shown nothing")

	# --- how close to the crosshair
	var aside := func(degrees: float, aim: float) -> bool:
		spots.clear()
		put.call(a, here, east + deg_to_rad(degrees))
		a.state.aim_t = aim
		spots.spot(a, 0.0)
		return spots.has(b.pid)
	check(aside.call(12.0, 0.0) and aside.call(-12.0, 0.0) and not aside.call(13.5, 0.0), "20 m away, 12 degrees off the crosshair counts and 13.5 does not")
	check(aside.call(6.0, 1.0) and not aside.call(12.0, 1.0), "zoomed in it takes more care")
	check(not aside.call(180.0, 0.0), "nobody is spotted behind you")
	put.call(b, hidden, east)
	b._h_pos[(srv.tick - 6) % ServerPlayer.H] = there
	b._h_pos[(srv.tick - 5) % ServerPlayer.H] = there
	for t in [srv.tick - 6, srv.tick - 5]:
		b._h_tick[t % ServerPlayer.H] = t
		b._h_alive[t % ServerPlayer.H] = 1
		b._h_spawn[t % ServerPlayer.H] = b.state.spawn_count
	spots.clear()
	put.call(a, here, east)
	spots.spot(a, 0.0)
	var now := spots.has(b.pid)
	spots.spot(a, 5.5)
	check(not now and spots.has(b.pid), "what counts is what the player saw, however late their picture is")

	# --- how long it lasts
	put.call(b, there, -east)
	pass_time.call(20 * 60)
	check(spots.has(b.pid), "it lasts while anybody on the team has them in view")
	a.state.yaw = -east
	mate.state.pos = here + Vector3(0.0, 0.0, 2.0)
	mate.state.yaw = east
	pass_time.call(20 * 60)
	check(spots.has(b.pid), "also when somebody else takes over watching")
	check(left.call() == Protocol.MARK_HELD, "meanwhile the team is told that it is not wearing off")
	b.state.pos = hidden
	pass_time.call(Spotting.LOOK_EVERY)
	var first: int = left.call()
	check(first >= 135 and first <= 143, "out of sight, that it has the rest of 5 seconds left (%.1f)" % (first / 30.0))
	pass_time.call(4 * 60 - Spotting.LOOK_EVERY)
	check(spots.has(b.pid) and left.call() < 40, "4 seconds after they got out of sight they are still marked, for another second")
	b.state.pos = there
	pass_time.call(Spotting.LOOK_EVERY)
	check(left.call() == Protocol.MARK_HELD, "seen again, it holds again")
	b.state.pos = hidden
	pass_time.call(4 * 60)
	pass_time.call(75)
	check(not spots.has(b.pid) and told.call(b) == [false] and told.call(a) == [false], "after 5 they are not")

	# --- what ends it at once
	var again := func() -> void:
		put.call(a, here, east)
		put.call(b, there, -east)
		spots.spot(a, 0.0)
	again.call()
	b.state.alive = false
	pass_time.call(1)
	check(not spots.has(b.pid), "dying ends it")
	again.call()
	var was := spots.has(b.pid)
	spots.clear()
	check(was and not spots.has(b.pid), "so does the end of the round")
	again.call()
	srv._put_on_team(b, a.team)
	pass_time.call(1)
	check(not spots.has(b.pid) and told.call(a) == [false], "and changing sides")
	srv._put_on_team(b, 1 - a.team)
	again.call()
	srv._remove_player(b)
	pass_time.call(1)
	check(not spots.has(b.pid), "and leaving")
	b = srv._add_player("B", true, 0, 1 - a.team)
	# Holding the key down does it once.
	put.call(a, here, east)
	put.call(b, there, -east)
	srv._sim(a, make_cmd(a.state, 0, 0, InputCmd.SPOT))
	was = spots.has(b.pid)
	spots.clear()
	for i in PlayerSim.SPOT_EVERY + 5:
		srv._sim(a, make_cmd(a.state, 0, 0, InputCmd.SPOT))
	check(was and not spots.has(b.pid), "each press spots once, however long the key is held")
	# Hammering the key, a tick down and a tick up, does it once in 1.25 seconds.
	put.call(a, here, east)
	var did: Array[int] = []
	for i in 160:
		srv._sim(a, make_cmd(a.state, 0, 0, InputCmd.SPOT if i % 2 == 0 else 0))
		if spots.has(b.pid):
			did.append(i)
			spots.clear()
	check(did == [0, 76, 152], "hammering it does it every 1.25 seconds (ticks %s)" % str(did))

	# --- the bonus when somebody else kills them
	var gun: int = WeaponDB.primaries[0]
	var stage := func(first: ServerPlayer, second: ServerPlayer) -> void:
		spots.clear()
		put.call(a, here, east)
		put.call(mate, here + Vector3(0.0, 0.0, 1.0), east)
		put.call(b, there, -east)
		for p: ServerPlayer in [a, b, mate, other]:
			p.score = 0
			p.hurt_by.clear()
		for p: ServerPlayer in [first, second]:
			if p != null:
				spots.spot(p, 0.0)
	stage.call(a, null)
	srv._kill(b, mate, gun, false)
	check(a.score == 10 and mate.score == 100, "a team mate kills someone you spotted: 10 for you, on top of their 100")
	stage.call(a, null)
	srv._kill(b, a, gun, false)
	check(a.score == 100 and mate.score == 0, "nothing extra for killing them yourself (%d)" % a.score)
	stage.call(null, null)
	srv._kill(b, mate, gun, false)
	check(a.score == 0 and mate.score == 100, "nor for someone nobody spotted")
	stage.call(a, mate)
	srv._kill(b, mate, gun, false)
	check(a.score == 10 and mate.score == 100, "the bonus stays with whoever spotted them first")
	stage.call(a, null)
	b.took_from(a.pid, 40)
	srv._kill(b, mate, gun, false)
	check(a.score == 50, "it comes on top of an assist (%d)" % a.score)
	stage.call(a, null)
	srv._kill(b, b, WeaponDB.grenade_id, false)
	check(a.score == 0 and mate.score == 0, "nothing for someone who blows themselves up")
	stage.call(a, null)
	b.took_from(mate.pid, 40)
	srv._kill(b, null, 0, false)
	check(a.score == 0 and mate.score == 40, "nor for a fall, though whoever had hurt them keeps their assist")
	stage.call(a, null)
	b.state.pos = hidden
	a.state.yaw = -east
	mate.state.yaw = -east
	pass_time.call(330)
	srv._kill(b, mate, gun, false)
	check(a.score == 0, "once the mark has worn off it pays nothing")
	stage.call(a, null)
	srv._put_on_team(a, b.team)
	srv._kill(b, mate, gun, false)
	check(a.score == 0, "nor after going over to their side")
	srv._put_on_team(a, mate.team)

	# --- a quick swing on the server
	put.call(a, Vector3(-46, 0, 30), east)
	put.call(b, Vector3(-44.5, 0, 30), -east)
	b.protect_until = 0
	a.protect_until = 0
	srv._sim(a, make_cmd(a.state, 0, 0, InputCmd.MELEE))
	srv._step_swings()
	var knife := WeaponDB.get_def(WeaponDB.melee_id)
	check(b.state.health == PlayerState.MAX_HEALTH - roundi(knife.damage_near) and a.state.slot == 0, "a quick swing with a gun in hand cuts like the knife (health %d)" % b.state.health)
	srv.queue_free()

	# --- bots leave the key alone
	srv = GameServer.new()
	srv.port = 27934
	srv.map_name = "yard"
	srv.fill = 12
	root.add_child(srv)
	srv.set_physics_process(false)
	var pointed := 0
	for i in 60 * 60:
		srv._physics_process(DT)
		for p: ServerPlayer in srv.players.values():
			pointed += 1 if p.last_cmd != null and p.last_cmd.buttons & InputCmd.SPOT else 0
	check(srv.total_kills > 0 and pointed == 0 and srv.spotting.total == 0, "a minute of twelve bots: %d kills and nobody spotted" % srv.total_kills)
	srv.queue_free()


## The arm that points: in the bottom half of the screen, and never much of it.
func _test_pointing() -> void:
	print("pointing")
	var cam := Camera3D.new()
	root.add_child(cam)
	var vm := Viewmodel.new()
	cam.add_child(vm)
	var st := PlayerState.new()
	PlayerSim.spawn(st, Vector3.ZERO, 0.0, WeaponDB.primaries[0], WeaponDB.sidearms[0])
	st.equip_left = 0.0
	# An arm as thick as this one would be this long on the figure.
	var whole := CharacterModel.ARM * Viewmodel.ARM / CharacterModel.ARM_WIDTH
	var middle := Viewmodel.ARM_TOP - Viewmodel.ARM * 0.5
	for slot: int in [0, PlayerState.SLOT_MELEE]:
		st.slot = slot
		for fov: float in [60.0, 80.0, 110.0]:
			cam.fov = fov
			for i in 30:
				vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
			vm.on_spot(st)
			var top := -9.0
			var most := 0.0
			var up := t_half(fov)
			for i in 58:
				vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
				var arm := vm._point_arm.transform
				var seen := 0.0
				for k in 100:
					var z := -0.055 + k * 0.01
					var p := arm * Vector3(0.0, middle, z)
					if p.z < -0.03 and absf(p.y / p.z) < up and absf(p.x / p.z) < up * 16.0 / 9.0:
						seen += 0.01
					for corner: Vector2 in [Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(-0.5, -0.5), Vector2(0.5, -0.5)]:
						p = arm * Vector3(corner.x * Viewmodel.ARM, middle + corner.y * Viewmodel.ARM, z)
						if p.z < -0.03:
							top = maxf(top, p.y / -p.z / up)
				# On its way to and from the gun it shows as much as when it holds it.
				if i > 14 and i < 42:
					most = maxf(most, seen / whole)
			check(top < -0.1 and most > 0.4 and most <= 0.667, "at %d degrees with the %s: %.0f%% of the way down at its highest, %.0f%% of the arm in view" % [fov, "gun" if slot == 0 else "knife", -top * 100.0, most * 100.0])
			vm.update(1.0, st, Vector2.ZERO, Vector3.ZERO)
			vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
			check(not vm._point_arm.visible and (vm._left_arm == null or vm._left_arm.visible), "and then the hand is back")
	st.slot = 0
	vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
	st.reload_left = 1.0
	vm.on_spot(st)
	vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
	check(not vm._point_arm.visible, "a hand that is reloading goes on reloading")
	cam.free()


## What comes out of a sidearm and what goes in: in view, and not behind an arm.
## A gun loaded round by round: each one counts as it goes in, and the trigger
## ends the reload and fires.
func _test_loading_singly() -> void:
	print("loading round by round")
	var which: Array[String] = []
	for def: WeaponDef in WeaponDB.defs:
		if not def.loads_singly():
			continue
		which.append(def.display_name)
		var id := def.id
		var each := ceili(def.load_each() * 60.0)
		# From empty, by itself, watching the count.
		var st := _holding(id)
		st.set_ammo(0)
		var counts: Array[int] = []
		var ticks := 0
		run(st, 1)
		var spare := st.reserve()
		var in_step := true
		while st.reload_left > 0.0 and ticks < 600:
			# The same tick again from what a client would have been sent.
			var sent := _over_the_wire(st)
			run(st, 1)
			run(sent, 1)
			in_step = in_step and not st.mispredicted(sent) and sent.load_count == st.load_count
			ticks += 1
			if counts.is_empty() or counts.back() != st.ammo():
				counts.append(st.ammo())
			if st.ammo() + st.reserve() != spare:
				check(false, "%s: rounds go missing on the way in" % def.display_name)
		check(counts == Array(range(def.mag_size + 1), TYPE_INT, "", null), "%s: the count goes up one at a time %s" % [def.display_name, counts])
		check(absf(ticks * DT - def.reload_time) < 0.1, "all of them take %.2f s" % (ticks * DT))
		check(in_step, "a client is told enough to stay in step with it")
		# Topping up takes as long as it needs.
		st = _holding(id)
		st.set_ammo(def.mag_size - 1)
		run(st, 1, 0, 0, InputCmd.RELOAD)
		var two := st.reload_left
		check(st.load_count == 2 and two < def.reload_time * 0.6, "two take only %.2f s" % two)
		run(st, ceili(two * 60.0) + 1)
		check(st.ammo() == def.mag_size + 1, "with one in the chamber it takes one more (%d)" % st.ammo())

		# Broken off with a round in the chamber: it fires there and then.
		st = _holding(id)
		st.set_ammo(1)
		var shots: Array = []
		run(st, 1, 0, 0, InputCmd.RELOAD)
		run(st, ceili(def.reload_time * WeaponDef.LOAD_REACH * 60.0) + each * 2 + 3)
		check(st.ammo() == 3 and st.reload_left > 0.0, "two more are in and the third is on its way (%d)" % st.ammo())
		run(st, 1, 0, 0, InputCmd.FIRE, shots)
		check(shots.size() == def.pellets and st.ammo() == 2 and st.reload_left == 0.0, "the trigger ends that and fires in the same tick, %d left" % st.ammo())
		check(st.reserve() == def.reserve - 2, "and only what went in is gone from the reserve")
		run(st, 60)
		check(st.reload_left == 0.0 and st.ammo() == 2 and shots.size() == def.pellets, "nothing starts again by itself, and it was one shot")

		# From empty: nothing to fire at first, then the gun has to be made ready.
		st = _holding(id)
		st.set_ammo(0)
		shots.clear()
		run(st, 3)
		run(st, 1, 0, 0, InputCmd.FIRE, shots)
		check(st.reload_left > 0.0 and not st.load_fire and st.load_count == def.mag_size, "with nothing in yet the trigger does nothing")
		run(st, ceili(def.reload_time * WeaponDef.LOAD_REACH * 60.0) + each)
		check(st.ammo() == 1, "one is in")
		run(st, 1, 0, 0, InputCmd.FIRE, shots)
		check(shots.is_empty() and absf(st.reload_left - def.load_close(true)) < 0.001, "from empty the first has to be chambered")
		ticks = 0
		while shots.is_empty() and ticks < 120:
			run(st, 1, 0, 0, 0, shots)
			ticks += 1
		check(shots.size() == def.pellets and absf(ticks * DT - def.load_close(true)) < 0.04, "and then it goes off by itself, %.2f s later" % (ticks * DT))
		check(st.ammo() == 0 and st.reserve() == def.reserve - 1, "one round in, one round out")
		# Holding the trigger is not pulling it.
		st = _holding(id)
		st.set_ammo(1)
		shots.clear()
		run(st, 1, 0, 0, InputCmd.FIRE, shots)
		run(st, ceili((def.shot_interval() + def.reload_time) * 60.0) - 20, 0, 0, InputCmd.FIRE, shots)
		check(shots.size() == def.pellets and st.ammo() >= def.mag_size - 1, "a trigger still held from the last shot does not break it off")

		# Changing weapons or using the knife keeps what is in.
		for other: int in [InputCmd.SLOT_B, InputCmd.MELEE]:
			st = _holding(id)
			st.set_ammo(0)
			shots.clear()
			run(st, 3 + ceili(def.reload_time * WeaponDef.LOAD_REACH * 60.0) + each * 2)
			var was_in := st.ammo_a
			run(st, 1, 0, 0, InputCmd.FIRE, shots)
			run(st, 1, 0, 0, other)
			run(st, 90, 0, 0, 0, shots)
			var fired := shots.any(func(ev: ShotEvent) -> bool: return ev.weapon == id)
			check(was_in == 2 and st.ammo_a == 2 and not fired and not st.load_fire, "%s: both stay in, and the shot is forgotten" % ("another weapon" if other == InputCmd.SLOT_B else "the knife"))
	check(which.has("Bramble Shotgun"), "the Bramble is one of them %s" % [which])

	# What is seen of it: every round's sound as it is counted, and no jumps.
	var pump := WeaponDB.get_def(WeaponDB.find("Bramble Shotgun"))
	var late: Array[String] = []
	for dry: bool in [true, false]:
		for n in range(1, pump.mag_size + 1):
			var st := _holding(pump.id)
			st.set_ammo(0 if dry else pump.mag_size + 1 - n)
			st.set_reserve(n)
			WeaponSim.begin_reload(st, pump)
			var heard: Array[float] = []
			for cue: Array in ReloadMotion.cues(pump, dry, st.load_count):
				if cue[1] == "shell":
					heard.append(cue[0])
			var counted: Array[float] = []
			var had := st.ammo()
			while st.reload_left > 0.0:
				var p := WeaponSim.reload_progress(st, pump)
				run(st, 1)
				if st.ammo() > had and st.reload_left > 0.0:
					counted.append(p)
				had = st.ammo()
			if counted.size() != n or heard.size() != n:
				late.append("%d of %d" % [counted.size(), n])
				continue
			for i in n:
				if absf(counted[i] - heard[i]) * pump.reload_span(n, dry) > 0.05:
					late.append("%d/%d by %.2f s" % [i, n, (counted[i] - heard[i]) * pump.reload_span(n, dry)])
	check(late.is_empty(), "every round is heard going in as it is counted %s" % [late])


## A launcher or a shotgun under a rifle.
func _test_under() -> void:
	print("a second gun under the first")
	const X := InputCmd.UNDER
	const FIRE := InputCmd.FIRE
	var launcher := WeaponDB.find_attachment("Grenade Launcher")
	var shotgun := WeaponDB.find_attachment("Underbarrel Shotgun")
	check(launcher != null and shotgun != null and launcher.gun != null and shotgun.gun != null, "there are two")
	if launcher == null or shotgun == null:
		return
	var wrong: Array[String] = []
	for def: WeaponDef in WeaponDB.defs:
		var rifle := def.slot_type == 0 and def.weapon_class in [WeaponDef.CLASS_ASSAULT, WeaponDef.CLASS_MARKSMAN]
		for att: AttachmentDef in [launcher, shotgun]:
			if WeaponDB.fits(def, att) != rifle:
				wrong.append(def.display_name)
			if not rifle:
				continue
			var fitted := WeaponDB.get_def(def.id, WeaponDB.with_mod(0, att.slot, att.index))
			if fitted.mag_size != def.mag_size or fitted.reserve != def.reserve - def.mag_size * 2 or fitted.reserve < def.mag_size:
				wrong.append("%s carries %d + %d" % [def.display_name, fitted.mag_size, fitted.reserve])
			for mag: AttachmentDef in WeaponDB.attachments[AttachmentDef.SLOT_MAGAZINE]:
				if mag == null or not WeaponDB.fits(def, mag):
					continue
				var alone := WeaponDB.get_def(def.id, WeaponDB.with_mod(0, mag.slot, mag.index))
				var both := WeaponDB.get_def(def.id, WeaponDB.with_mod(alone.mods, att.slot, att.index))
				var fewer := alone.mag_size * (1 if mag.display_name == "Drum Magazine" else 2)
				var off := absi(both.reserve - (def.reserve - fewer)) * 2
				var full := both.reserve % alone.mag_size == 0 and both.reserve >= alone.mag_size and both.reserve <= def.reserve
				if both.mag_size != alone.mag_size or alone.reserve != def.reserve or not full or (off > alone.mag_size and both.reserve != alone.mag_size):
					wrong.append("%s with a %s carries %d + %d" % [def.display_name, mag.display_name, both.mag_size, both.reserve])
			if fitted.under == null or fitted.under.mag_size != 1 or fitted.under.reserve != (1 if att == launcher else 3):
				wrong.append("%s has the wrong number of rounds under it" % def.display_name)
			var gun := GunBuilder.build(fitted)
			var muzzle := gun.get_node("Muzzle") as Node3D
			var under := gun.get_node_or_null("UnderMuzzle") as Node3D
			if under == null or under.position.z < muzzle.position.z or under.position.y > muzzle.position.y - 0.03:
				wrong.append("%s: it is not under the barrel" % def.display_name)
			gun.free()
	check(wrong.is_empty(), "they fit assault and marksman rifles, for two magazines' worth of spare rounds, or one drum's, to the nearest full one, and come with two grenades or four shells %s" % [wrong])
	check(WeaponDB.primaries.all(func(id: int) -> bool: return WeaponDB.get_def(id).slot_type == 0) and not WeaponDB.sidearms.has(launcher.gun.id) and not WeaponDB.grenades.has(launcher.gun.id), "and cannot be chosen as a gun of their own")
	var heron := WeaponDB.find("Heron Battle Rifle")
	check(WeaponDB.get_def(heron).reserve == 80 and WeaponDB.get_def(heron, WeaponDB.with_mod(0, shotgun.slot, shotgun.index)).reserve == 40, "the Heron has 80 spare rounds, and 40 with something under it")
	var spare := {}
	for mag: AttachmentDef in WeaponDB.attachments[AttachmentDef.SLOT_MAGAZINE]:
		if mag != null:
			spare[mag.display_name.get_slice(" ", 0)] = WeaponDB.get_def(WeaponDB.find("Rook Rifle"), WeaponDB.with_mod(WeaponDB.with_mod(0, mag.slot, mag.index), launcher.slot, launcher.index)).reserve
	check(spare == {"Extended": 40, "Light": 60, "Drum": 60}, "a Rook with a launcher keeps one long magazine or drum, or three short magazines %s" % [spare])
	var bots := RandomNumberGenerator.new()
	bots.seed = 5
	var armed := 0
	for i in 400:
		armed += int(WeaponDB.get_def(0, WeaponDB.random_mods(WeaponDB.primaries[0], bots)).under != null)
	check(armed == 0, "bots leave them alone")

	ClientInput.setup_actions()
	var keys := func(action: String) -> Array:
		return InputMap.action_get_events(action).map(func(ev: InputEventKey) -> int: return ev.physical_keycode)
	check(keys.call("under") == [KEY_X] and keys.call("prone") == [KEY_Z], "X goes over to it, and only Z lies down")

	# --- the launcher
	var id := WeaponDB.primaries[0]
	var rifle := WeaponDB.get_def(id)
	var st := _holding(id, WeaponDB.with_mod(0, launcher.slot, launcher.index))
	check(not st.under and st.def().id == id and st.ammo_u == 1 and st.reserve_u == 1, "one spawns with the rifle ready and two grenades")
	var shots: Array = []
	run(st, 1, 0, 0, X)
	check(st.under and st.def().id == launcher.gun.id and st.ammo() == 1 and st.weapon_id() == id, "X goes over to the launcher, on the same gun")
	run(st, 3, 0, 0, FIRE, shots)
	check(shots.is_empty(), "which takes a moment")
	run(st, 20)
	var rounds := st.ammo_a
	run(st, 1, 0, 0, FIRE, shots)
	check(shots.size() == 1 and shots[0].throw and shots[0].weapon == launcher.gun.id and st.ammo_u == 0 and st.ammo_a == rounds, "it fires one grenade and nothing out of the rifle")
	run(st, 30)
	check(st.reload_left > 0.0 and st.under, "then it loads the other one")
	var sent := _over_the_wire(st)
	check(sent.under and sent.ammo_u == st.ammo_u and sent.reserve_u == st.reserve_u and not st.mispredicted(sent), "all of which its owner is told")
	sent.ammo_u = 1
	check(st.mispredicted(sent), "and notices when it is not so")
	run(st, int(st.def().reload_time * 60.0) + 2)
	check(st.ammo_u == 1 and st.reserve_u == 0, "one in, none left")
	shots.clear()
	run(st, 1, 0, 0, FIRE, shots)
	run(st, 60)
	check(shots.size() == 1 and not st.under and st.def().id == id, "with both gone the rifle is ready again by itself")
	run(st, 2, 0, 0, X)
	check(not st.under, "and X does nothing more")
	shots.clear()
	run(st, 10, 0, 0, FIRE, shots)
	check(not shots.is_empty() and not shots[0].throw and shots[0].weapon == id, "the rifle fires")

	st = _holding(id, WeaponDB.with_mod(0, launcher.slot, launcher.index))
	run(st, 1, 0, 0, X)
	run(st, 1)
	run(st, 1, 0, 0, X)
	check(not st.under and st.ammo_u == 1, "X again goes back")
	run(st, 20)
	run(st, 1, 0, 0, X)
	run(st, 1, 0, 0, InputCmd.SLOT_A)
	check(not st.under, "so does 1")
	run(st, 20)
	run(st, 1, 0, 0, X)
	run(st, 1, 0, 0, InputCmd.SLOT_B)
	run(st, 1, 0, 0, X)
	check(st.slot == 1 and not st.under, "the sidearm has nothing under it")
	run(st, 60)
	run(st, 1, 0, 0, InputCmd.SLOT_A)
	check(st.slot == 0 and not st.under and st.ammo_u == 1, "and coming back to the rifle, it is the rifle")
	st = _holding(id)
	run(st, 2, 0, 0, X)
	check(not st.under and st.equip_left == 0.0, "without one X does nothing")

	# --- where the grenade goes: the marks on the screen are right
	var gun := launcher.gun
	var off: Array[String] = []
	for metres: int in Hud.Overlay.LOB_MARKS:
		var up := atan(Grenade.lob(gun, metres))
		var ev := ShotEvent.new()
		ev.origin = Vector3(0, 300, 0)
		ev.dir = Vector3(cos(up), sin(up), 0)
		ev.weapon = gun.id
		ev.throw = true
		var g := Grenade.thrown(ev, Vector3.ZERO, _probe, 1, 0, 0)
		var was := g.pos
		while g.pos.y >= 300.0:
			was = g.pos
			g.step(_probe, DT)
		var at := lerpf(was.x, g.pos.x, inverse_lerp(was.y, g.pos.y, 300.0))
		if absf(at - metres) > 1.0:
			off.append("%d m lands at %.1f" % [metres, at])
	check(off.is_empty(), "held over by its marks, a grenade comes down where they say %s" % [off])
	var hit := _thrown("Grenade Launcher", Vector3(-46, 1.6, 0), Vector3(1, -0.2, 0))
	var ticks := 0
	while hit.fuse > 0 and ticks < 300:
		hit.step(_probe, DT)
		ticks += 1
	check(ticks < 20 and hit.pos.y < 0.2, "and it goes off on the first thing it meets (after %.2f s)" % (ticks * DT))
	check(gun.is_explosive() and gun.contact == WeaponDef.CONTACT_GOES_OFF and gun.throw_speed > 50.0, "it is an impact grenade, a fast one")

	# --- the shotgun
	st = _holding(id, WeaponDB.with_mod(0, shotgun.slot, shotgun.index))
	run(st, 1, 0, 0, X)
	run(st, 20)
	shots.clear()
	run(st, 1, 0, 0, FIRE, shots)
	check(shots.size() == shotgun.gun.pellets and not shots[0].throw and st.ammo_u == 0 and st.reserve_u == 3, "the shotgun fires %d pellets, the only shell in it" % shots.size())
	var each := ceili((shotgun.gun.shot_interval() + shotgun.gun.reload_time) * 60.0) + 2
	var loads: Array = []
	for i in 3:
		run(st, each - 10)
		shots.clear()
		run(st, 1, 0, 0, FIRE, shots)
		loads.append(shots.is_empty() and st.reload_left > 0.0 and st.ammo_u == 0)
		run(st, 10)
		loads.append(st.under and st.ammo_u == 1 and st.reserve_u == 2 - i and st.reload_left == 0.0)
		run(st, 1, 0, 0, FIRE, shots)
		loads.append(shots.size() == shotgun.gun.pellets)
	check(not loads.has(false), "each of the other three has to be loaded first %s" % [loads])
	run(st, 60)
	check(not st.under and st.ammo_a == rifle.mag_size, "and that was all")
	st = _holding(id, WeaponDB.with_mod(0, shotgun.slot, shotgun.index))
	run(st, 1, 0, 0, X)
	run(st, 20)
	run(st, 1, 0, 0, FIRE)
	run(st, 60)
	run(st, 1, 0, 0, X)
	check(not st.under and st.ammo_u == 0 and st.reserve_u == 3, "X leaves it unloaded")
	run(st, 20)
	run(st, 1, 0, 0, X)
	run(st, each + 20)
	check(st.under and st.ammo_u == 1 and st.reserve_u == 2, "and next time that is made up for")
	# The hand brings the shell to the back of the tube, and it goes in there.
	var cam := Camera3D.new()
	root.add_child(cam)
	var vm := Viewmodel.new()
	cam.add_child(vm)
	vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
	var shell := vm.gun.get_node("UnderRound") as Node3D
	var home := shell.position
	var pump := vm.gun.get_node("UnderPump") as Node3D
	var forward := pump.position.z
	var seen := 0.0
	var pulled := 0.0
	var last := INF
	run(st, 1, 0, 0, FIRE)
	for i in each:
		run(st, 1)
		vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
		if shell.visible:
			seen += DT
			last = shell.position.distance_to(home)
		pulled = maxf(pulled, pump.position.z - forward)
	check(seen > 0.35 and last < 0.01 and pulled > 0.07 and not shell.visible and is_equal_approx(pump.position.z, forward), "the shell is seen going in (%.2f s, to %.1f mm), then the pump is worked" % [seen, last * 1000.0])
	cam.free()

	# --- on the ground
	var owner_ := _holding(id, WeaponDB.with_mod(0, launcher.slot, launcher.index))
	owner_.ammo_u = 0
	var drop := AmmoDrop.from_state(owner_, 3, 0)
	var w := StreamPeerBuffer.new()
	drop.write(w, 0)
	w.seek(0)
	drop = AmmoDrop.read(w, 0)
	var taker := _holding(WeaponDB.primaries[1], WeaponDB.with_mod(0, launcher.slot, launcher.index))
	run(taker, 1, 0, 0, X)
	drop.swap(taker, 10)
	check(taker.wpn_a == id and taker.ammo_u == 0 and taker.reserve_u == 1 and not taker.under, "a rifle picked up has in its launcher what was left in it")
	drop.swap(taker, 20)
	check(taker.ammo_u == 1 and taker.reserve_u == 1, "and swapped back, one's own does too")
	taker.reserve_a = 0
	var refill := AmmoDrop.from_state(_holding(taker.wpn_a), 4, 0)
	refill.rounds = PackedInt32Array([999, 0])
	refill.take(taker)
	check(taker.ammo_a + taker.reserve_a == WeaponDB.get_def(taker.wpn_a, taker.mods_a).max_rounds(), "ammunition on the ground does not bring back the rounds left at home")


## The launcher that is a gun of its own.
func _test_launcher() -> void:
	print("a grenade launcher of its own")
	const FIRE := InputCmd.FIRE
	var id := WeaponDB.find("Bullfrog Launcher")
	var def := WeaponDB.get_def(id)
	var slung := WeaponDB.find_attachment("Grenade Launcher").gun
	check(WeaponDB.primaries.has(id) and def.launches() and def.is_explosive() and def.contact == WeaponDef.CONTACT_GOES_OFF and def.mag_kind() == WeaponDef.MAG_BREAK, "it takes the place of a rifle, breaks open, and its grenades go off on what they hit")
	check(def.damage_near == slung.damage_near and def.range_far == slung.range_far and def.throw_speed > slung.throw_speed, "they are as strong as those from under a rifle and fly faster")
	check(range(AttachmentDef.SLOT_COUNT).all(func(slot: int) -> bool: return WeaponDB.options(def, slot).size() == 1), "nothing can be fitted to it")
	var st := _holding(id)
	check(st.slot == 0 and st.ammo() == 1 and st.reserve() == 11, "one is in it, and %d more" % st.reserve())
	# The same one for a sidearm, with fewer grenades.
	var small := WeaponDB.get_def(WeaponDB.find("Bullfrog Launcher", WeaponDB.sidearms))
	var other: Array[String] = []
	for p: Dictionary in def.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not p.name in ["id", "slot_type", "reserve"] and def.get(p.name) != small.get(p.name):
			other.append(p.name)
	check(small.id != id and not WeaponDB.primaries.has(small.id) and other.is_empty(), "it is a sidearm as well, the same in everything else %s" % [other])
	var side := _holding(small.id)
	check(side.slot == 1 and side.ammo() == 1 and side.reserve() == 4 and small.max_rounds() == 5, "which comes with five in all")
	var chosen := [Settings.primary, Settings.sidearm]
	Settings.primary = def.display_name
	Settings.sidearm = def.display_name
	var loadout := Settings.loadout()
	Settings.primary = chosen[0]
	Settings.sidearm = chosen[1]
	check(loadout[0] == id and loadout[2] == small.id, "chosen by the same name in either place, each is the right one")
	var drop := AmmoDrop.from_state(st, 1, 0)
	side.pos = st.pos
	check(drop.offer(side)[1] == 0 and drop.can_swap(side), "a full one takes no more off the ground, but can be swapped for the one lying there")
	var fired := 0
	var ticks := 0
	var thrown := true
	var shots: Array = []
	while st.ammo() + st.reserve() > 0 and ticks < 3000:
		shots.clear()
		# Let go and pull again, all the time.
		run(st, 1, 0, 0, FIRE if ticks % 2 == 0 else 0, shots)
		for ev: ShotEvent in shots:
			thrown = thrown and ev.throw and ev.weapon == id
			fired += 1
		ticks += 1
	var each := def.reload_time + def.shot_interval()
	check(fired == def.max_rounds() and thrown and absf(ticks * DT - def.reserve * each) < 1.5, "all %d are fired in %.0f s, with a reload after every one" % [fired, ticks * DT])
	# The rungs of its ladder are where the grenades come down.
	var gun := GunBuilder.build(def)
	var ladder := gun.get_node_or_null("Barrels/Ladder") as Node3D
	check(ladder != null and near(ladder.rotation.x, -PI * 0.5, 0.0001), "the ladder lies flat until it is wanted")
	GunBuilder.pose_ladder(gun, 1.0)
	var off: Array[String] = []
	if ladder != null:
		var eye := Vector3(0.0, float(gun.get_meta("sight_height")), Viewmodel.eye_distance(def))
		var faces := (ladder as MeshInstance3D).mesh.get_faces()
		var to_mesh := (gun.transform.affine_inverse() * (gun.get_node("Barrels") as Node3D).transform * ladder.transform).affine_inverse()
		for metres: int in Hud.Overlay.LOB_MARKS:
			var down := Vector3(0.01, -Grenade.lob(def, metres), -1.0)
			if not _meets(faces, to_mesh * eye, to_mesh * (eye + down * 0.5)):
				off.append("%d m" % metres)
	check(off.is_empty(), "each rung is at the mark on the screen %s" % [off])
	gun.free()
	var brain := BotBrain.new()
	brain.rng = rng_of(3)
	var bots := {}
	for i in 600:
		brain.skill = i / 600.0
		bots[brain.pick_gun(WeaponDB.primaries)] = true
	check(not bots.has(id) and bots.size() >= WeaponDB.primaries.size() - 1, "bots carry every primary but this one")
	check(range(300).all(func(_i: int) -> bool: return brain.pick_gun(WeaponDB.sidearms) != small.id), "nor is it their sidearm")
	var facts := LoadoutPanel.facts_of(def)
	check(facts.size() == LoadoutPanel.fact_names_of(def).size() and facts[0] == "Single shot" and facts[5] == "140 damage" and facts[7] == "4.6 m", "the loadout says what it does: %s" % ", ".join(facts))


## Whether a line from `from` to `to` meets any of these triangles.
func _meets(faces: PackedVector3Array, from: Vector3, to: Vector3) -> bool:
	for i in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(from, to, faces[i], faces[i + 1], faces[i + 2]) != null:
			return true
	return false


## Rounds put in by hand go into holes, not into solid metal: one can look right
## through an open barrel and an empty cylinder.
func _test_chambers() -> void:
	print("holes for the rounds")
	var solid: Array[String] = []
	var looked := 0
	for d: WeaponDef in WeaponDB.defs:
		var def := d
		var slides := d.slot_type == WeaponDef.SLOT_UNDER and d.launches()
		if slides:
			var att := WeaponDB.find_attachment("Grenade Launcher")
			def = WeaponDB.get_def(WeaponDB.primaries[0], WeaponDB.with_mod(0, att.slot, att.index))
		elif not d.mag_kind() in [WeaponDef.MAG_BREAK, WeaponDef.MAG_CYLINDER]:
			continue
		var gun := GunBuilder.build(def)
		var part := gun.get_node("UnderBarrel" if slides else "Barrels" if gun.has_node("Barrels") else "Mag") as MeshInstance3D
		var faces := part.mesh.get_faces()
		var holes: Array[Vector2] = []
		var r := 0.0
		if part.name == "Mag":
			r = GunBuilder.CHAMBER
			for i in 6:
				holes.append(Vector2.from_angle(TAU * i / 6.0) * d.mag_dims.x * 0.5 * GunBuilder.CHAMBERS_AT)
		else:
			r = d.barrel_radius * 0.88
			var at := part.position if slides else (gun.get_node("Mag") as Node3D).position
			for x: float in ([0.0] if d.mag_size == 1 else [-d.barrel_radius, d.barrel_radius]):
				holes.append(Vector2(at.x + x - part.position.x, at.y - part.position.y))
		for hole in holes:
			for off: Vector2 in [Vector2.ZERO, Vector2(0.9, 0.0), Vector2(0.0, 0.9), Vector2(-0.6, -0.6)]:
				var p := hole + off * r
				looked += 1
				if _meets(faces, Vector3(p.x, p.y, 1.0), Vector3(p.x, p.y, -1.0)):
					solid.append(d.display_name)
			# And there is metal round it.
			if not _meets(faces, Vector3(hole.x, hole.y + r * 1.22, 1.0), Vector3(hole.x, hole.y + r * 1.22, -1.0)):
				solid.append(d.display_name + " has no wall")
		gun.free()
	check(looked == 4 * (2 + 2 + 1 + 1 + 1 + 6) and solid.is_empty(), "two double barrels, two launchers and a revolver are hollow where the rounds go in %s" % [solid])


## What has been fired comes out again: guns loaded by hand throw their empties
## clear or have them tipped out.
## A double barrel with one shell left in it: only the other one comes out and is
## replaced, on one's own screen and on somebody else's.
func _test_one_barrel() -> void:
	print("one barrel of two")
	var cam := Camera3D.new()
	root.add_child(cam)
	var vm := Viewmodel.new()
	cam.add_child(vm)
	var other := CharacterModel.new()
	root.add_child(other)
	var wrong: Array[String] = []
	var guns := 0
	for id: int in WeaponDB.primaries + WeaponDB.sidearms:
		var def := WeaponDB.get_def(id)
		if def.mag_kind() != WeaponDef.MAG_BREAK or def.mag_size != 2:
			continue
		guns += 1
		# [shots fired, spare rounds, what comes out, what goes in, share of the time]
		for case: Array in [[1, 9, [false, true], [false, true], WeaponDef.LOAD_ONE], [2, 9, [true, true], [true, true], 1.0], [2, 1, [true, true], [true, false], WeaponDef.LOAD_ONE], [1, 1, [false, true], [false, true], WeaponDef.LOAD_ONE]]:
			var st := _holding(id)
			st.set_reserve(case[1])
			for i in 10:
				vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
			other.set_weapon(id)
			for i in case[0]:
				run(st, 1, 0, 0, InputCmd.FIRE)
				other.flash()
				run(st, 20 if i == 0 and case[0] == 2 else ceili(def.shot_interval() * 60.0))
			if st.reload_left == 0.0:
				run(st, 1, 0, 0, InputCmd.RELOAD)
			var time := st.reload_left
			var what := "%s, %d fired and %d spare: " % [def.display_name, case[0], case[1]]
			if absf(time - def.reload_time * case[4]) > 0.05 or st.load_count != mini(case[0], case[1]):
				wrong.append(what + "%d in %.2f s" % [st.load_count, time])
			var mine := vm.gun
			var shells: Array[Node3D] = [mine.get_node("Mag"), mine.get_node("Mag/Rounds")]
			var came := [false, false]
			var went := [false, false]
			var stayed := [true, true]
			var theirs := [false, false]
			for i in ceili(time * 60.0) + 1:
				if st.reload_left <= 0.0:
					break
				vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
				other.apply(DT, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0, PlayerState.F_ON_FLOOR | PlayerState.F_ALIVE | PlayerState.F_RELOADING, 0.0, true)
				# Where each is from where it belongs, which goes along with the barrels.
				var barrels := mine.get_node("Barrels") as Node3D
				var breech := barrels.transform.basis
				var chamber: Vector3 = barrels.position + breech * (_mag_home(def) - barrels.position)
				for side in 2:
					came[side] = came[side] or (mine.get_node("Case%d" % side) as Node3D).visible
					var at := shells[side].position if side == 0 else shells[0].transform * shells[1].position
					var there := shells[side].is_visible_in_tree()
					went[side] = went[side] or (there and at.distance_to(chamber) > 0.03)
					stayed[side] = stayed[side] and there and at.distance_to(chamber) < 0.001
					theirs[side] = theirs[side] or not (other._gun.get_node("Mag" if side == 0 else "Mag/Rounds") as Node3D).visible
				run(st, 1)
			other.apply(DT, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0, PlayerState.F_ON_FLOOR | PlayerState.F_ALIVE, 0.0, true)
			if came != case[2] or went != case[3] or stayed != [not case[2][0], not case[2][1]]:
				wrong.append(what + "out %s, in %s, untouched %s" % [came, went, stayed])
			if case[1] > 1 and theirs != [case[2][0], case[0] == 1]:
				wrong.append(what + "somebody else sees out %s" % [theirs])
			if st.ammo() != mini(2, 2 - case[0] + case[1]) or st.reserve() != case[1] - mini(case[0], case[1]):
				wrong.append(what + "ends with %d + %d" % [st.ammo(), st.reserve()])
	check(guns == 2 and wrong.is_empty(), "%d double barrels are filled one barrel at a time if only one was fired %s" % [guns, wrong])
	var sounds := [1, 2].map(func(n: int) -> int: return ReloadMotion.cues(WeaponDB.get_def(WeaponDB.find("Briar Double Barrel")), n == 2, n).filter(func(c: Array) -> bool: return c[1] == "shell").size())
	check(sounds == [1, 2], "and every shell is heard once %s" % [sounds])
	cam.free()
	other.free()


## Where the shells of `def` belong, with the gun shut.
func _mag_home(def: WeaponDef) -> Vector3:
	var gun := GunBuilder.build(def)
	var at := (gun.get_node("Mag") as Node3D).position
	gun.free()
	return at


func _test_empties() -> void:
	print("empties")
	var cam := Camera3D.new()
	root.add_child(cam)
	var vm := Viewmodel.new()
	cam.add_child(vm)
	var emptied := 0
	var wrong: Array[String] = []
	var tipped := 0.0
	var choices: Array = (WeaponDB.primaries + WeaponDB.sidearms).map(func(id: int) -> Array: return [id, 0])
	var launcher := WeaponDB.find_attachment("Grenade Launcher")
	choices.append([WeaponDB.primaries[0], WeaponDB.with_mod(0, launcher.slot, launcher.index)])
	for choice: Array in choices:
		var def := WeaponDB.get_def(choice[0], choice[1])
		var used := def.under if def.under != null else def
		var st := _holding(def.id, def.mods)
		if used != def:
			for i in 90:
				run(st, 1, 0, 0, InputCmd.UNDER if i == 0 else 0)
		if st.def() != used:
			wrong.append(used.display_name + " is not in hand")
			continue
		for i in 20:
			vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
		var cases: Array[Node3D] = []
		for i in 8:
			var node := vm.gun.get_node_or_null("Case%d" % i) as Node3D
			if node != null:
				cases.append(node)
		var by_hand := used.mag_kind() in [WeaponDef.MAG_BREAK, WeaponDef.MAG_CYLINDER] or (used.launches() and used != def)
		if cases.size() != (used.mag_size if by_hand else 0) or by_hand == used.throws_cases():
			wrong.append("%s has %d" % [used.display_name, cases.size()])
			continue
		if cases.is_empty():
			continue
		if cases.any(func(c: Node3D) -> bool: return c.visible):
			wrong.append(used.display_name + " shows them too early")
		emptied += int(by_hand)
		# Fire until something has to come out, and watch each on its way.
		var high := {}
		var low := {}
		var last := {}
		var seen := {}
		var guns_way := 0.0
		for i in 60 * 9:
			var before := st.reload_left
			run(st, 1, 0, 0, InputCmd.FIRE if i % 40 == 0 and st.ammo() > 0 else 0)
			if before > 0.0 and st.reload_left == 0.0:
				break
			vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
			for c in cases:
				if not c.visible:
					continue
				var at := (cam.global_transform.affine_inverse() * c.global_transform).origin
				high[c] = maxf(high.get(c, -INF), at.y)
				low[c] = minf(low.get(c, INF), at.y)
				last[c] = at
				seen[c] = seen.get(c, 0.0) + DT
				if used.mag_kind() == WeaponDef.MAG_CYLINDER:
					guns_way = maxf(guns_way, rad_to_deg(asin((cam.global_transform.basis.inverse() * vm.gun.global_transform.basis * Vector3.FORWARD).normalized().y)))
		if used.mag_kind() == WeaponDef.MAG_CYLINDER:
			tipped = guns_way
		for c in cases:
			if not seen.has(c) or seen[c] < 0.2 or high[c] - low[c] < 0.4:
				wrong.append("%s: %s seen for %.2f s, falls %.2f m" % [used.display_name, c.name, seen.get(c, 0.0), high.get(c, 0.0) - low.get(c, 0.0)])
		for i in 90:
			run(st, 1)
			vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
		if cases.any(func(c: Node3D) -> bool: return c.visible):
			wrong.append(used.display_name + " still shows them afterwards")
	check(emptied == 6 and wrong.is_empty(), "what was in %d guns falls out as they are loaded %s" % [emptied, wrong])
	check(tipped > 60.0, "the revolver is held muzzle up for it (%.0f degrees)" % tipped)
	cam.free()


## All the other guns throw one out of the side for every round, at once or as the
## bolt or the pump is worked, and it ends up on the floor.
func _test_brass() -> void:
	print("brass")
	var cam := Camera3D.new()
	root.add_child(cam)
	var vm := Viewmodel.new()
	cam.add_child(vm)
	var thrown: Array = []
	vm.case_thrown.connect(func(gun: WeaponDef, port: Transform3D) -> void: thrown.append([gun, vm.gun.global_transform.affine_inverse() * port.origin]))
	var wrong: Array[String] = []
	var guns := 0
	var choices: Array = (WeaponDB.primaries + WeaponDB.sidearms).map(func(id: int) -> Array: return [id, 0])
	var shotgun := WeaponDB.find_attachment("Underbarrel Shotgun")
	choices.append([WeaponDB.primaries[0], WeaponDB.with_mod(0, shotgun.slot, shotgun.index)])
	for choice: Array in choices:
		var def := WeaponDB.get_def(choice[0], choice[1])
		var used := def.under if def.under != null else def
		if not used.throws_cases():
			continue
		guns += 1
		if GunBuilder.spent_case(used) == null:
			wrong.append(used.display_name + " has none")
		var plain := GunBuilder.build(def, true)
		if plain.get_node_or_null("Port" if used == def else "UnderPort") == null:
			wrong.append(used.display_name + " has no opening on somebody else")
		plain.free()
		var st := _holding(def.id, def.mods)
		if used != def:
			for i in 90:
				run(st, 1, 0, 0, InputCmd.UNDER if i == 0 else 0)
		vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
		thrown.clear()
		var fired := 0
		var first := 0.0
		var after := 0.0
		# All of the magazine, and the reload, in which the last one of a bolt or a
		# pump comes out.
		var shots: Array = []
		for i in 60 * 60:
			shots.clear()
			run(st, 1, 0, 0, InputCmd.FIRE if (def.automatic or i % 4 == 0) and st.ammo() > 0 else 0, shots)
			if not shots.is_empty():
				fired += 1
				vm.on_shot(0.0)
				if fired == 1:
					first = i * DT
			vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
			if thrown.size() == 1 and after == 0.0:
				after = i * DT - first
			if st.ammo() == 0 and st.reload_left <= 0.0 and st.reserve() == 0 or (fired >= used.mag_size and st.ammo() > 0 and st.reload_left <= 0.0):
				break
		if used.action == 0 and thrown.size() != fired or used.action != 0 and absi(thrown.size() - fired) > (1 if st.reserve() == 0 else 0):
			wrong.append("%s: %d shots, %d cases" % [used.display_name, fired, thrown.size()])
		if absf(after - Viewmodel.throws_after(used)) > 0.05:
			wrong.append("%s: after %.2f s, not %.2f" % [used.display_name, after, Viewmodel.throws_after(used)])
		if thrown.any(func(t: Array) -> bool: return t[0] != used or t[1].x < 0.005):
			wrong.append(used.display_name + " does not throw it to the right")
	check(guns == 22 and wrong.is_empty(), "%d guns throw one to the right for every round %s" % [guns, wrong])
	cam.free()

	# Where they end up.
	var brass := SpentCases.new()
	brass.probe = _probe
	root.add_child(brass)
	brass.set_process(false)
	var carbine := WeaponDB.get_def(WeaponDB.primaries[0])
	var places: Array = [Transform3D(Basis.IDENTITY, Vector3(-46, 1.4, 0)), Transform3D(Basis(Vector3.UP, PI), Vector3(-50.6, 1.4, -32.6)), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-50.6, 1.4, -32.6))]
	for at: Transform3D in places:
		brass.throw(carbine, at)
	var all: Array = brass._kinds[GunBuilder.spent_case(carbine)][1]
	for i in 180:
		brass.step(DT)
	var lost := 0
	for i in places.size():
		var c: SpentCases.Spent = all[i]
		var level := Vector3(places[i].origin.x, c.pos.y, places[i].origin.z)
		lost += int(not c.still or absf(c.pos.y) > 0.02 or absf(c.turned.z.y) > 0.01 or not _probe.ray(level + Vector3(0.0, 0.05, 0.0), c.pos + Vector3(0.0, 0.05, 0.0)).is_empty())
	check(all.size() == 3 and lost == 0, "within three seconds they lie flat on the floor, on this side of the walls (%d do not)" % lost)
	for i in 200:
		brass.throw(carbine, places[0])
	check(brass.count() == SpentCases.MOST, "there are never more than %d of a kind" % SpentCases.MOST)
	for i in roundi(SpentCases.LIES / DT) + 2:
		brass.step(DT)
	check(brass.count() == 0, "and in %.0f s they are gone" % SpentCases.LIES)
	brass.free()


## `st` as its owner gets it from the server.
func _over_the_wire(st: PlayerState) -> PlayerState:
	var w := StreamPeerBuffer.new()
	st.write(w)
	w.seek(0)
	var got := PlayerState.new()
	got.read(w)
	return got


func _test_sidearm_reloads() -> void:
	print("sidearm reloads")
	var cam := Camera3D.new()
	root.add_child(cam)
	var vm := Viewmodel.new()
	cam.add_child(vm)
	for id: int in WeaponDB.sidearms:
		var st := PlayerState.new()
		PlayerSim.spawn(st, Vector3.ZERO, 0.0, WeaponDB.primaries[0], id)
		st.slot = 1
		st.equip_left = 0.0
		for i in 30:
			vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
		var def := WeaponDB.get_def(id)
		var filled := vm.gun.get_node("Mag/Rounds" if vm.gun.has_node("Mag/Rounds") and vm.gun.has_node("Case0") else "Mag") as MeshInstance3D
		var spent := vm.gun.get_node_or_null("Case0") as MeshInstance3D
		var seen := [0.0, 0.0]
		var steps := int(def.reload_time / DT)
		if def.mag_kind() == WeaponDef.MAG_BREAK:
			st.set_ammo(0)
			WeaponSim.begin_reload(st, def)
		for i in steps:
			var p := float(i) / steps
			st.reload_left = def.reload_time * (1.0 - p)
			vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
			var part := spent if spent != null and p < 0.4 else filled
			if p < 0.12 or p > 0.62 or not part.is_visible_in_tree():
				continue
			var at := cam.global_transform.affine_inverse() * part.global_transform * part.get_aabb().get_center()
			var clear := at.z < -0.05 and absf(at.y / at.z) < t_half(80.0) and absf(at.x / at.z) < t_half(80.0) * 16.0 / 9.0
			for arm: Node3D in [vm._left_arm, vm._right_arm]:
				var block := AABB(Vector3(-0.5 * Viewmodel.ARM, Viewmodel.ARM_TOP - Viewmodel.ARM, -0.055), Vector3(Viewmodel.ARM, Viewmodel.ARM, 0.75))
				var to_arm := arm.global_transform.affine_inverse()
				clear = clear and block.intersects_segment(to_arm * cam.global_position, to_arm * cam.global_transform * at) == null
			if clear:
				seen[0 if p < 0.4 else 1] += DT
		check(seen[0] > 0.12 and seen[1] > 0.12, "%s: seen coming out for %.2f s and going in for %.2f s" % [def.display_name, seen[0], seen[1]])
	cam.free()


## A magazine that was shot empty shows no rounds as it comes out, and the new one does.
func _test_empty_magazines() -> void:
	print("empty magazines")
	var cam := Camera3D.new()
	root.add_child(cam)
	var wrong: Array[String] = []
	var kinds := {}
	for id: int in WeaponDB.primaries + WeaponDB.sidearms:
		for mag: AttachmentDef in WeaponDB.options(WeaponDB.get_def(id), AttachmentDef.SLOT_MAGAZINE):
			var mods := 0 if mag == null else WeaponDB.with_mod(0, mag.slot, mag.index)
			var def := WeaponDB.get_def(id, mods)
			if def.mag_kind() not in [WeaponDef.MAG_BOX, WeaponDef.MAG_DRUM, WeaponDef.MAG_BELT]:
				continue
			kinds[def.mag_kind()] = true
			var vm := Viewmodel.new()
			cam.add_child(vm)
			for left: int in [0, 1, 2, def.mag_size]:
				var st := PlayerState.new()
				var first := WeaponDB.primaries.has(id)
				PlayerSim.spawn(st, Vector3.ZERO, 0.0, id if first else WeaponDB.primaries[0], WeaponDB.sidearms[0] if first else id, mods if first else 0, 0 if first else mods)
				st.slot = 0 if first else 1
				st.equip_left = 0.0
				st.set_ammo(left)
				var some := left > int(def.chambered) # one of them is in the chamber
				vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
				var rounds := vm.gun.get_node_or_null("Mag/Rounds") as Node3D
				if rounds == null:
					wrong.append("%s has none to show" % def.display_name)
					break
				var shows := [rounds.visible]
				WeaponSim.begin_reload(st, def)
				var whole := st.reload_left
				for p: float in [0.2, 0.33, 0.5, 0.8]:
					st.reload_left = whole * (1.0 - p)
					vm.update(DT, st, Vector2.ZERO, Vector3.ZERO)
					shows.append(rounds.visible)
				if whole <= 0.0 or shows != [some, some, some, true, true]:
					wrong.append("%s%s with %d left: %s" % [def.display_name, "" if mag == null else ", " + mag.display_name, left, shows])
			vm.free()
	check(kinds.size() == 3 and wrong.is_empty(), "a magazine that was shot empty comes out with no round on top, and the next one has some %s" % [wrong.slice(0, 6)])
	cam.free()


func t_half(fov: float) -> float:
	return tan(deg_to_rad(fov * 0.5))


func _test_name_tags() -> void:
	print("name tags")
	# What the client makes of the server's list.
	var client := GameClient.new()
	client._on_packet(1, PackedByteArray([Protocol.S_SPOTTED, 1, 2, 4, Protocol.MARK_HELD, 9, 75]))
	check(client.exposed and client.spotted.keys() == [4, 9], "the client knows it is spotted, and which enemies are")
	check(client.mark_left(4) == 1.0 and absf(client.mark_left(9) - 0.5) < 0.02, "and that one mark is held and the other half gone (%.2f)" % client.mark_left(9))
	client._on_packet(1, PackedByteArray([Protocol.S_SPOTTED, 0, 1, 9, 0]))
	check(client.mark_left(9) == 0.0, "down to nothing")
	check(not client.exposed and client.spotted.keys() == [9], "and each list takes the place of the last")
	client.free()
	check(NameTags.blend(10.0) == Vector2(1, 0), "a teammate 10 m away has a name")
	check(NameTags.blend(60.0) == Vector2(0, 1), "one 60 m away has a dot")
	var mid := NameTags.blend((NameTags.NAME_FADE + NameTags.NAME_GONE) * 0.5)
	check(mid.x > 0.4 and mid.y > 0.4, "in between, one fades into the other")
	check(NameTags.blend(60.0, 0.25).x == 1.0, "looking through a scope brings the name back")
	check(NameTags.text_size(720.0) >= 9 and NameTags.text_size(2160.0) > NameTags.text_size(1080.0), "letters are never under 9 pixels, and grow with the screen")
	check(Hud.distance_text(0.0) == "" and Hud.distance_text(0.3) == "1 m" and Hud.distance_text(41.6) == "42 m", "distances read in whole metres")


func _test_build_id() -> void:
	print("build id")
	var id := BuildInfo.id()
	var mark := BuildInfo.fingerprint()
	check(mark.length() == 8 and mark.is_valid_hex_number(), "the fingerprint is eight hex digits (%s)" % mark)
	check(id == "%s-%s" % [BuildInfo.version(), mark], "the id is the version number and the fingerprint (%s)" % id)
	check(BuildInfo.fingerprint() == mark, "and comes out the same every time")
	var files := BuildInfo.files()
	var has := func(path: String) -> bool: return files.has(path)
	check(has.call("res://shared/sim/player_motor.gd") and has.call("res://server/game_server.gd")
			and has.call("res://client/game_client.gd") and has.call("res://content/weapons/10_kestrel_carbine.tres")
			and has.call("res://main.gd"), "it covers the rules, the server, the client and the weapon files (%d files)" % files.size())
	var strays := 0
	for f in files:
		if f.begins_with("res://tests/") or f.begins_with("res://tools/") or f.begins_with("res://assets/") or f.ends_with(".import"):
			strays += 1
	check(strays == 0, "and leaves out tests, tools and sound files")
	check(BuildInfo.text("0.4.1-3fa91c07") == "Version 0.4.1 (build 3fa91c07)" and BuildInfo.text("unknown") == "Version unknown", "people get to read it in words")
	var told := func(theirs: String) -> String: return BuildInfo.refusal("0.10.1-3fa91c07", theirs)
	var older: String = told.call("0.9.4-0badc0de")
	check(older.contains("server has: Version 0.10.1 (build 3fa91c07)") and older.contains("You have: Version 0.9.4 (build 0badc0de)") and older.contains("Yours is older"), "whoever is turned away reads what each side has, and that theirs is the older one")
	check(told.call("0.10.2-0badc0de").contains("Yours is newer") and told.call("1.0-0badc0de").contains("Yours is newer"), "or the newer one")
	check(told.call("0.10.1-0badc0de").contains("not the same files"), "or that the files differ though the number does not")
	var noted := func(theirs: String) -> String: return BuildInfo.refusal_note("0.10.1-3fa91c07", theirs, "Ann")
	var note: String = noted.call("0.9.4-0badc0de")
	check(note.begins_with("WARNING: Ann ") and note.contains("client: Version 0.9.4 (build 0badc0de)") and note.contains("server: Version 0.10.1 (build 3fa91c07)") and note.contains("the client is out of date"), "the server's console names both versions, and which side is behind")
	check(noted.call("0.11.0-0badc0de").contains("this server is out of date") and noted.call("0.10.1-0badc0de").contains("same number"), "whichever it is")
	check(BuildInfo.tidy("0.1.0-ab12\n[b]x[/b] \u001b[31m") == "0.1.0-ab12bxb31m", "an id from a stranger is stripped to plain characters")
	check(BuildInfo.tidy("") == "unknown" and BuildInfo.tidy("x".repeat(500)).length() == 40, "and cut to a sane length")


## The copies people download, which get new versions by themselves.
func _test_updates() -> void:
	print("updates")
	var starter: Script = load("res://boot/starter.gd")
	check(starter.HOME == Updates.HOME and starter.UPDATE == Updates.UPDATE, "the starter and the game agree on where versions are and how a server asks for one")
	var same := true
	for id: String in ["0.54.0-3fa91c07", "1.0-00000000", BuildInfo.id(), "", "0.54.0", "0-unstamped", "../0.54.0-3fa91c07", "0.54.0-3fa91c07/..", "0.54.0-3FA91C07", "0.54.0-3fa91c07\n"]:
		same = same and starter.is_id(id) == Updates.is_id(id)
	check(same and Updates.is_id(BuildInfo.id()) and Updates.is_id("1.0-00000000"), "and on what the id of a version looks like")
	check(not Updates.is_id("../0.54.0-3fa91c07") and not Updates.is_id("0.54.0-3fa91c07/..") and not Updates.is_id("0.54.0-3fa91c07\n") and not Updates.is_id("0-unstamped"), "which cannot lead anywhere else on the disk")
	var good := {"id": "0.54.0-3fa91c07", "made": 1.0, "starter": 1.0, "size": 10.0, "sha256": "ab".repeat(32)}
	check(starter.check(good) == good and starter.check(null).is_empty() and starter.check([1]).is_empty() and starter.check({}).is_empty(), "it takes what an update.json should be and nothing else")
	var odd := true
	for change: Array in [["id", "../x"], ["id", 5.0], ["made", "x"], ["size", 0.0], ["sha256", "zz".repeat(32)], ["sha256", "ab"], ["starter", null]]:
		var bad := good.duplicate()
		bad[change[0]] = change[1]
		odd = odd and starter.check(bad).is_empty()
	check(odd, "not even with one thing in it wrong")
	var args := Updates.rejoin_args("0.54.0-3fa91c07", "10.0.0.5:27565", PackedStringArray(["--name=Ann", "--connect=other", "--build=0.53.3-63d31aa5", "--no-update"]), false)
	check(args == PackedStringArray(["--", "--name=Ann", "--build=0.54.0-3fa91c07", "--connect=10.0.0.5:27565"]), "whoever joins a server with another version starts again with that one (%s)" % " ".join(args))
	check(not Updates.packaged() and Updates.missing() == "", "none of which a copy from the project's files does")
	# What the download has in it and new versions do not replace.
	var settings: PackedStringArray = []
	for line in FileAccess.get_file_as_string("res://project.godot").replace("\r", "").split("\n"):
		if not line.begins_with("config/version="):
			settings.append(line)
	for line in FileAccess.get_file_as_string("res://.github/workflows/release.yml").replace("\r", "").split("\n"):
		if line.contains("GODOT_VERSION:"):
			settings.append(line.strip_edges())
	var mark := "\n".join(settings).sha256_text().left(8)
	check(starter.SETTINGS == mark, "the starter goes with these project settings and this Godot. If not, see NUMBER and NEEDED in boot/starter.gd, then set SETTINGS to \"%s\"" % mark)
	check(starter.NEEDED <= starter.NUMBER, "and is not older than the game needs")


## The time of day, which both sides work out for themselves.
func _test_clock() -> void:
	print("clock")
	var draw := RandomNumberGenerator.new()
	draw.seed = 5
	var clock := DayClock.new()
	var quarters := [0, 0, 0, 0]
	for i in 400:
		clock.new_round(i, draw)
		quarters[int(clock.hour(i, 15.0) / 6.0)] += 1
	check(quarters.min() > 70, "a round starts at any hour, by day and by night (%s of 400 in each quarter)" % [quarters])
	clock.start = 22.0
	clock.since = 500
	var hour := 50 * NetConfig.TICK_RATE # a day of 20 minutes
	check(is_equal_approx(clock.hour(500, 15.0), 22.0) and is_equal_approx(clock.hour(500 + hour, 15.0), 23.0) and is_equal_approx(clock.hour(500 + hour * 3, 15.0), 1.0), "an hour takes 50 seconds, and midnight comes and goes")
	check(is_equal_approx(clock.hour(500 + 20 * 60 * NetConfig.TICK_RATE, 15.0), 22.0), "a whole day takes 20 minutes")
	var w := StreamPeerBuffer.new()
	clock.write(w)
	w.seek(0)
	var other := DayClock.new()
	other.read(w)
	check(other.hour(12345, 15.0) == clock.hour(12345, 15.0), "both sides have the same time")
	clock.running = false
	clock.new_round(9, draw)
	w.seek(0)
	clock.write(w)
	w.seek(0)
	other.read(w)
	check(other.hour(9, 15.0) == 15.0 and other.hour(99999, 15.0) == 15.0, "switched off, a map stays at its own hour")


## A map looks the way it was made to at its own hour, and can be seen at any.
func _test_daylight() -> void:
	print("daylight")
	var light := DayLight.new()
	light.own_hour = 15.0
	light.sun_angles = Vector3(-38.0, -52.0, 0.0)
	root.add_child(light)
	light.add_lamp(Vector3.UP, 10.0, 0.0, 1.5, Color.WHITE, Vector3.ONE)
	light.add_lamp(Vector3.UP, 10.0, 1.0, 1.5)
	light._warming = 0
	light.set_hour(15.0)
	var own := Basis.from_euler(light.sun_angles * (PI / 180.0)) * Vector3.BACK
	check(light.sun_at(15.0).distance_to(own) < 0.001 and light.sun.basis.z.distance_to(own) < 0.001, "at its own hour the sun is where the map put it")
	check(light.sun.light_color.is_equal_approx(light.sun_color) and is_equal_approx(light.sun.light_energy, light.sun_energy), "and shines as the map says")
	check(absf(light.sun_at(6.0).y) < 0.001 and absf(light.sun_at(18.0).y) < 0.001 and light.sun_at(12.0).y > light.sun_at(9.0).y and light.sun_at(0.0).y < 0.0, "it rises at six, is highest at noon and sets at eighteen")
	var by_day: OmniLight3D = light._lamps[0][0]
	var always: OmniLight3D = light._lamps[1][0]
	check(not by_day.visible and always.visible, "by day only the lamps that belong on are lit")
	light.set_hour(23.0)
	check(by_day.visible and is_equal_approx(by_day.light_energy, 1.5) and is_equal_approx(always.light_energy, 1.5), "at night they all are")
	check(light.sun.basis.z.y > 0.5 and light.sun.light_color.is_equal_approx(DayLight.MOON_COLOR) and is_equal_approx(light.sun.light_energy, light.moon_energy), "and there is a moon high up instead of the sun")
	var dimmest := INF
	var hidden := 0
	var jump := 0.0
	var before := -1.0
	for i in 24 * 60 + 1:
		light.set_hour(i / 60.0)
		dimmest = minf(dimmest, light.env.ambient_light_energy)
		hidden += 0 if light.sun.visible else 1
		if before >= 0.0:
			jump = maxf(jump, absf(light.sun.light_energy - before))
		before = light.sun.light_energy
	check(dimmest > 0.2, "it is never pitch dark (ambient light down to %.2f)" % dimmest)
	check(hidden == 0 and jump < 0.05, "sun and moon change places without a jump (at most %.3f in a minute)" % jump)
	light.set_shadows(DayLight.SHADOWS_OFF)
	check(not light.sun.shadow_enabled, "shadows can be turned off")
	light.set_shadows(DayLight.SHADOWS_LOW)
	var low := light.sun.directional_shadow_max_distance
	light.set_shadows(DayLight.SHADOWS_HIGH)
	check(light.sun.shadow_enabled and low < light.sun.directional_shadow_max_distance and light.sun.directional_shadow_max_distance == light.shadow_distance, "or reach less far")
	light.free()


## The graphics settings, and the presets that set several of them.
func _test_graphics() -> void:
	print("graphics settings")
	var was := [Settings.shadows, Settings.occlusion, Settings.smoothing, Settings.render_scale]
	var named := true
	for title: String in Graphics.PRESETS:
		Graphics.use_preset(title)
		named = named and Graphics.preset() == title
		named = named and Settings.shadows < Graphics.SHADOW_LEVELS.size() and Settings.occlusion < Graphics.OCCLUSION_LEVELS.size() and Settings.smoothing < Graphics.SMOOTHING_LEVELS.size() and Settings.render_scale >= Graphics.LEAST_SCALE
	check(named, "each preset is known by its settings")
	Graphics.use_preset("Low")
	Settings.shadows = 1
	check(Graphics.preset() == "", "with one of them changed it is nobody's")
	Settings.shadows = was[0]
	Settings.occlusion = was[1]
	Settings.smoothing = was[2]
	Settings.render_scale = was[3]
	check(Graphics.preset() == "High", "a new player starts on High")


## The pages of options, in both menus: each fits without scrolling in the
## smallest window the interface is laid out for, and everything on it says
## what it does.
func _test_options_tabs() -> void:
	print("options")
	for title: String in ["title screen", "menu of a match"]:
		var view := SubViewport.new()
		view.size = Vector2i(1280, 720)
		root.add_child(view)
		var options: OptionsTabs
		if title == "title screen":
			var menu := MainMenu.new()
			view.add_child(menu)
			options = menu.options
			for i in 3:
				await process_frame
			var column: float = menu._scroll.get_child(0).get_combined_minimum_size().y
			check(column > 400.0 and column <= menu._scroll.size.y, "the column with Play and Quit fits as well (%.0f of %.0f)" % [column, menu._scroll.size.y])
			check(not menu._password.visible, "nobody is asked for a password")
			menu.ask_password("example.org:27570")
			for i in 3:
				await process_frame
			column = menu._scroll.get_child(0).get_combined_minimum_size().y
			check(menu._password.visible and menu._address.text == "example.org:27570" and column <= menu._scroll.size.y, "until a server wants one, and it still fits (%.0f of %.0f)" % [column, menu._scroll.size.y])
			menu._address.text_changed.emit("")
			check(not menu._password.visible and menu._password.text == "", "with another address the field is gone")
		else:
			var hud := Hud.new()
			view.add_child(hud)
			for i in 3:
				await process_frame
			hud._pause.show()
			options = hud.options
		var long: Array[String] = []
		var silent: Array[String] = []
		for page in options._pages.size():
			options.show_page(page)
			for i in 3:
				await process_frame
			var needs := options._pages[page].get_combined_minimum_size().y
			if needs > options._scroll.size.y:
				long.append("%d: %.0f of %.0f" % [page, needs, options._scroll.size.y])
			if page > 0 and options._pages[page].find_children("*", "Label", true, false).size() < 2:
				silent.append(str(page))
		check(options._pages.size() == (5 if title == "title screen" else 7) and long.is_empty(), "%s: all %d pages fit %s" % [title, options._pages.size(), long])
		check(silent.is_empty(), "%s: and say what each choice does %s" % [title, silent])
		view.queue_free()
		await process_frame


## The page where the next map is voted on: every map that can be next has its
## own picture and says in two lines what it is like.
func _test_map_cards() -> void:
	print("map cards")
	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	root.add_child(view)
	var hud := Hud.new()
	view.add_child(hud)
	hud._pause.show()
	check(not hud.map_vote.is_visible_in_tree() and hud.map_vote._pictures.all(func(p: TextureRect) -> bool: return p.texture == null), "the pictures wait until somebody looks")
	hud._vote_button.pressed.emit()
	check(hud.map_vote.is_visible_in_tree(), "the button in the menu opens the vote")
	var ballot := MapDB.ballot()
	for i in ballot.size() + 3:
		await process_frame
	var seen := {}
	var bad: Array[String] = []
	for i in ballot.size():
		var picture := hud.map_vote._pictures[i].texture
		if picture == null or not picture.get_image().has_mipmaps() or picture.get_width() < 2.0 * hud.map_vote._pictures[i].size.x:
			bad.append("%s has no good picture" % ballot[i])
			continue
		seen[picture] = true
		for label: Label in hud.map_vote.cards[i].find_children("*", "Label", true, false):
			if label.text == MapDB.about(ballot[i]) and label.get_line_count() > 2:
				bad.append("%s takes %d lines" % [ballot[i], label.get_line_count()])
		if MapDB.about(ballot[i]) == "" or not MapDB.size_text(ballot[i]).ends_with(" m"):
			bad.append("%s says nothing" % ballot[i])
	check(hud.map_vote.cards.size() == ballot.size() and bad.is_empty() and seen.size() == ballot.size(), "each of the %d maps has its own picture and two lines about it %s" % [ballot.size(), bad])
	var votes := PackedInt32Array()
	votes.resize(ballot.size())
	votes[2] = 2
	hud.map_vote.refresh(votes, 2, ballot[4], "")
	var lit := range(ballot.size()).filter(func(i: int) -> bool: return hud.map_vote.cards[i].button_pressed or hud.map_vote._counts[i].visible or hud.map_vote._yours[i].visible)
	check(lit == [2] and hud.map_vote._counts[2].text == "2 VOTES", "the one you voted for is lit and counted")
	check(range(ballot.size()).filter(func(i: int) -> bool: return hud.map_vote._here[i].visible) == [4], "and the one being played says so")
	var got: Array[int] = []
	hud.map_voted.connect(func(choice: int) -> void: got.append(choice))
	hud.map_vote.cards[5].pressed.emit()
	check(got == [5], "pressing a card votes for its map")
	hud.map_vote.refresh_modes(PackedInt32Array([0, 1, 2]), GameMode.HILL, GameMode.POINT)
	for i in 3:
		await process_frame
	var shown := func(i: int) -> Array: return hud.map_vote._mode_marks[i].map(func(l: Label) -> bool: return l.visible)
	check(shown.call(0) == [false, false, false] and shown.call(1) == [true, false, true] and shown.call(2) == [true, true, false] and hud.map_vote.modes[2].button_pressed, "over them is each mode, with its votes, yours, and the one being played")
	var fits := hud.map_vote.modes.all(func(m: Button) -> bool:
		return m.find_children("*", "Label", true, false).all(func(l: Label) -> bool: return m.get_global_rect().grow(1.0).encloses(l.get_global_rect())))
	check(fits, "and what it is about")
	got.clear()
	hud.mode_voted.connect(func(choice: int) -> void: got.append(choice))
	hud.map_vote.modes[1].pressed.emit()
	check(got == [GameMode.POINT], "pressing one votes for it")
	view.queue_free()
	await process_frame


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
	for dir: Array in [[-127, 0, "backwards"], [0, 127, "sideways"]]:
		st = make_state(Vector3(-40, 0, 0))
		run(st, 60, dir[0], dir[1], InputCmd.SPRINT)
		check(st.sprinting and near(hspeed(st), PlayerMotor.SPRINT_SPEED, 0.05), "sprints %s at full speed (%.2f)" % [dir[2], hspeed(st)])
	st = make_state(Vector3(-46, 0, 0))
	run(st, 60, 127, 0, InputCmd.CROUCH)
	check(near(hspeed(st), PlayerMotor.CROUCH_SPEED, 0.05) and st.crouched, "crouch-walk speed %.2f m/s" % hspeed(st))
	check(near(st.eye_height(), PlayerMotor.EYE_CROUCH, 0.01), "eye height lowers when crouched")
	var slowest := INF
	for id: int in WeaponDB.primaries + WeaponDB.sidearms:
		st = make_state(Vector3(-46, 0, 0))
		st.wpn_a = id
		var def := st.def()
		run(st, 60, 127, 0, InputCmd.CROUCH | InputCmd.AIM)
		slowest = minf(slowest, hspeed(st) / (PlayerMotor.CROUCH_SPEED * def.move_mult * def.ads_move_mult))
	check(slowest > 0.98, "and every gun can be aimed on the move in a crouch (%d%% of its pace at least)" % roundi(slowest * 100.0))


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
	var down := 0.0
	while not st.on_floor and air_ticks < 200:
		down = -st.vel.y
		run(st, 1, 0, 0, InputCmd.JUMP)
		apex = maxf(apex, st.pos.y)
		air_ticks += 1
	var expect := PlayerMotor.JUMP_SPEED * PlayerMotor.JUMP_SPEED / (2.0 * PlayerMotor.GRAVITY)
	check(near(apex, expect, 0.08), "jump apex %.2f m (expect %.2f)" % [apex, expect])
	check(near(st.pos.y, 0.0, 0.02), "lands back on the ground")
	check(down > 5.0 and down < GameClient.HEARD_LANDING, "too softly to be heard (%.1f m/s, heard from %.1f)" % [down, GameClient.HEARD_LANDING])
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


## Walk or run at something, press jump on the approach, and report how it went.
func _go_over(st: PlayerState, probe: MoveProbe, run_up: int, buttons: int, ticks := 60) -> Dictionary:
	var out := {"vaulted": false, "climbed": false, "slowest": INF, "jerk": 0.0, "top": -INF, "ticks": 0, "replayed": true}
	var shots: Array = []
	for i in run_up:
		PlayerSim.step(st, make_cmd(st, 127, 0, buttons), probe, DT, 0, shots)
	var last_v := Vector2(st.vel.x, st.vel.z)
	var last := st.pos
	for i in ticks:
		var c := make_cmd(st, 127, 0, buttons | (InputCmd.JUMP if i < 3 else 0))
		# Every state on the way has to survive the wire, or prediction fails.
		var w := StreamPeerBuffer.new()
		st.write(w)
		var twin := PlayerState.new()
		twin.read(Protocol.reader(w.data_array))
		PlayerSim.step(twin, c, probe, DT, 0, [])
		PlayerSim.step(st, c, probe, DT, 0, shots)
		if twin.mispredicted(st) or twin.pos != st.pos:
			out.replayed = false
		if st.mantle_left > 0.0:
			# Both are the same movement; a climb ends on top.
			out.vaulted = out.vaulted or st.mantle_to.y < st.vault_top
			out.climbed = out.climbed or st.mantle_to.y >= st.vault_top
			out.ticks += 1
			out.slowest = minf(out.slowest, Vector2(st.pos.x - last.x, st.pos.z - last.z).length() / DT)
			var v := Vector2(st.pos.x - last.x, st.pos.z - last.z) / DT
			out.jerk = maxf(out.jerk, v.distance_to(last_v))
			last_v = v
		out.top = maxf(out.top, st.pos.y)
		last = st.pos
	return out


func _test_vault() -> void:
	print("vault")
	# A low wall 1.1 m high and 0.4 m thick at x -27, z -10.5 to -5.5.
	var st := make_state(Vector3(-31.6, 0, -8.0))
	var r := _go_over(st, _probe, 24, InputCmd.SPRINT, 40)
	check(r.vaulted and not r.climbed and st.pos.x > -25.5, "a sprint and a jump go over a low wall (x=%.2f)" % st.pos.x)
	check(r.slowest > 5.5 and r.jerk < 1.6, "without losing its pace (slowest %.1f m/s, sharpest change %.2f m/s in a tick)" % [r.slowest, r.jerk])
	check(r.top < 1.4 and r.ticks < 26, "low and quick: feet reach %.2f m, %.2f s" % [r.top, r.ticks * DT])
	check(r.replayed, "a vault carries on the same from a state sent over the wire")
	check(near(st.pos.y, 0.0, 0.01) and st.on_floor and not st.crouched and st.sprinting, "and lands standing, still sprinting")
	# From a standstill, touching it.
	st = make_state(Vector3(-27.56, 0, -8.0))
	r = _go_over(st, _probe, 10, 0, 60)
	check(r.vaulted and st.pos.x > -26.0, "the same from a standstill against it (x=%.2f, %.2f s)" % [st.pos.x, r.ticks * DT])
	# At an angle it keeps going the way it was going.
	st = make_state(Vector3(-28.9, 0, -9.4), -125.0)
	r = _go_over(st, _probe, 14, 0, 40)
	check(r.vaulted and st.pos.x > -26.0 and st.pos.z > -8.6, "and at an angle (%.1f, %.1f)" % [st.pos.x, st.pos.z])
	# Facing away or standing still, jump is a jump.
	st = make_state(Vector3(-27.56, 0, -8.0), 90.0)
	r = _go_over(st, _probe, 0, 0, 30)
	check(not r.vaulted and r.top > 1.0, "facing the other way, jump just jumps")
	st = make_state(Vector3(-27.56, 0, -8.0))
	run(st, 4)
	run(st, 20, 0, 0, InputCmd.JUMP)
	check(st.mantle_left <= 0.0 and st.pos.y > 0.8, "and so it does without pushing forwards")
	# A crate a metre deep is something to stand on, not to clear.
	st = make_state(Vector3(-9, 0, 12.6), 0.0)
	r = _go_over(st, _probe, 6, 0, 26)
	check(r.climbed and not r.vaulted and near(r.top, 1.0, 0.03), "a crate is climbed onto (feet %.2f m)" % r.top)
	# Wherever on the approach the jump comes, pushing on gets you over.
	var short: Array[String] = []
	for step in 16:
		for buttons: int in [0, InputCmd.SPRINT]:
			st = make_state(Vector3(-31.6 - step * 0.12, 0, -8.0))
			var run_up := 40 if buttons == 0 else 26
			r = _go_over(st, _probe, run_up, buttons, 70)
			if st.pos.x < -26.0:
				short.append("%.2f/%d" % [-31.6 - step * 0.12, buttons])
	check(short.is_empty(), "a jump taken anywhere in the last two metres gets over (%s)" % ("all 32" if short.is_empty() else ", ".join(short)))
	# Something 2.6 m high cannot be reached from the ground.
	check(PlayerMotor.find_ledge(Vector3(-22, 0, 7.8), Vector3.FORWARD, _probe, 0.6, PlayerMotor.LEDGE_MIN) == PlayerMotor.LEDGE_NONE, "a container is no ledge from the ground")


## A ladder by itself, on a floor up in the air: 6 m to a platform.
func _test_ladder() -> void:
	print("ladder")
	var map := _map as BlockoutMap
	map.symmetric = false
	var at := Vector3(0.0, 100.0, 0.0)
	map.box(at + Vector3(0.0, -0.5, 0.0), Vector3(20.0, 1.0, 20.0), "ground")
	map.box(at + Vector3(0.0, 5.85, -2.08), Vector3(4.0, 0.3, 4.0), "ground")
	map.ladder(at, 106.0, Vector3.BACK, "dark")
	_probe.ladders = map.ladders
	await physics_frame
	await physics_frame
	var ladder := map.ladders[0]

	# --- up
	var st := make_state(at + Vector3(0.0, 0.0, 2.0), 0.0)
	var took := 0
	var held := 0
	while st.pos.y < 105.99 and took < 400:
		run(st, 1, 127)
		took += 1
		held += 1 if st.climbing else 0
	run(st, 20)
	check(near(st.pos.y, 106.0, 0.02) and st.on_floor and not st.climbing and st.pos.z < -0.4, "walking at it climbs it, onto the floor above (%.1f s)" % (took * DT))
	check(held > 60, "holding on all the way")
	var quick := make_state(at + Vector3(0.0, 0.0, 2.0), 0.0)
	var fast := 0
	while quick.pos.y < 105.99 and fast < 400:
		run(quick, 1, 127, 0, InputCmd.SPRINT)
		fast += 1
	check(fast < took * 0.8, "faster with sprint (%.1f s)" % (fast * DT))

	# --- holding still, and shooting from there
	st = make_state(at + Vector3(0.2, 0.0, 0.6), 0.0)
	run(st, 60, 127)
	var there := st.pos
	run(st, 90)
	check(st.climbing and st.pos.distance_to(there) < 0.05 and st.pos.y > 102.0, "letting go of the keys stays where one is")
	check(absf(st.pos.x) < 0.02 and near(st.pos.z, Ladder.STAND_OFF, 0.02), "in the middle of the rungs")
	var shots: Array = []
	run(st, 5, 0, 0, InputCmd.FIRE, shots)
	check(not shots.is_empty() and st.climbing, "with the hands free to shoot")
	var def := st.def()
	var hanging := WeaponSim.spread_degrees(st, def)
	st.climbing = false
	check(hanging < WeaponSim.spread_degrees(st, def), "straighter than in the air")
	st.climbing = true

	# --- down again
	var gone := st.clone()
	run(gone, 120, -127)
	check(near(gone.pos.y, 100.0, 0.02) and gone.on_floor and not gone.climbing and gone.pos.z > 1.0, "backwards is down, and off at the bottom")
	gone = st.clone()
	run(gone, 40, 0, 127)
	check(not gone.climbing and absf(gone.pos.x) > 0.5, "sideways goes off the side")
	gone = st.clone()
	run(gone, 12, 0, 0, InputCmd.JUMP)
	check(not gone.climbing and gone.pos.z > Ladder.STAND_OFF + 0.4, "a jump pushes off it")
	gone = st.clone()
	run(gone, 30, 0, 0, InputCmd.CROUCH)
	check(not gone.climbing and gone.pos.y < there.y - 1.0, "crouching lets go")
	gone = make_state(at + Vector3(0.0, 6.0, -2.0), 180.0)
	var caught := false
	for i in 240:
		run(gone, 1, 127)
		caught = caught or gone.climbing
	check(caught and near(gone.pos.y, 100.0, 0.02) and gone.pos.z > 1.0, "walking on over the edge at the top climbs down")
	gone = make_state(at + Vector3(0.0, 6.0, -2.0), 180.0)
	caught = false
	for i in 60:
		run(gone, 1, 127, 0, InputCmd.SPRINT)
		caught = caught or gone.climbing
	check(not caught and gone.pos.z > 3.0, "running over it is a jump into the open")

	# --- what does not take hold
	gone = make_state(at + Vector3(0.0, 0.0, 2.0), 180.0)
	run(gone, 60, -127)
	check(not gone.climbing and gone.pos.y < 100.1, "nor does backing into it")
	gone = make_state(at + Vector3(-2.0, 0.0, 0.5), -90.0)
	run(gone, 60, 127)
	check(not gone.climbing and gone.pos.x > 1.0, "nor walking past it")
	gone = make_state(at + Vector3(0.0, 0.0, -2.0), 180.0)
	run(gone, 90, 127)
	check(not gone.climbing and gone.pos.z < 0.0, "and nobody walks through one that stands by itself")

	# --- the same everywhere
	var a := make_state(at + Vector3(0.3, 0.0, 2.0), 10.0)
	var keep: Array[PlayerState] = []
	var cmds: Array[InputCmd] = []
	for i in 300:
		var c := make_cmd(a, 127 if i < 90 or i > 150 else -127, 0, InputCmd.SPRINT if i % 80 > 50 else 0)
		c.seq = i
		cmds.append(c)
		PlayerSim.step(a, c, _probe, DT, 0, [])
		keep.append(a.clone())
	var same := true
	for from: int in [20, 70, 120]:
		var w := StreamPeerBuffer.new()
		keep[from].write(w)
		w.seek(0)
		var b := PlayerState.new()
		b.read(w)
		same = same and b.climbing == keep[from].climbing
		for i in range(from + 1, 300):
			PlayerSim.step(b, cmds[i], _probe, DT, 0, [])
			same = same and not b.mispredicted(keep[i])
	check(same and keep[70].climbing, "replayed from what the server sends, it comes out the same")
	var bytes := StreamPeerBuffer.new()
	Protocol.put_entity(bytes, 1, keep[70])
	bytes.seek(1)
	check(bytes.get_u16() & PlayerState.F_CLIMBING != 0, "and the others see it")
	check(ladder.holds(ladder.lower_end()) and not ladder.holds(ladder.upper_end()), "its ends are where one stands")
	map.ladders.clear()
	_probe.ladders = []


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


## Lying down, on a floor of its own with a wall, a slope, a closet and a gap to
## crawl under.
func _test_prone() -> void:
	print("prone")
	const Y := 80.0
	var map := _map as BlockoutMap
	var both := map.symmetric
	map.symmetric = false
	map.box(Vector3(0, Y - 0.5, 0), Vector3(50, 1, 50), "ground")
	map.box(Vector3(10, Y + 1.5, 0), Vector3(1, 3, 10), "wall") # near face at x = 9.5
	map.box(Vector3(-10, Y + 1.3, 0), Vector3(4, 1, 4), "wall") # 80 cm under it
	map.box(Vector3(0, Y + 1.5, 11), Vector3(3, 3, 1), "wall") # a closet 1 m square
	map.box(Vector3(0, Y + 1.5, 9), Vector3(3, 3, 1), "wall")
	map.box(Vector3(1, Y + 1.5, 10), Vector3(1, 3, 1), "wall")
	map.box(Vector3(-1, Y + 1.5, 10), Vector3(1, 3, 1), "wall")
	map.ramp(Vector3(4, Y, -12), Vector3(12, Y + 5, -12), 4.0, "wall")
	map.symmetric = both
	for i in 3:
		await physics_frame
	const PRONE := InputCmd.PRONE

	var st := make_state(Vector3(0, Y, 0))
	run(st, 5, 0, 0, PRONE)
	check(st.prone and not st.lying(), "lying down takes a moment")
	var ticks := 5
	while not st.lying() and ticks < 100:
		run(st, 1, 0, 0, PRONE)
		ticks += 1
	check(ticks * DT > 0.3 and ticks * DT < 0.7, "%.2f s from standing" % (ticks * DT))
	check(near(st.eye_height(), PlayerMotor.EYE_PRONE, 0.001) and st.pos.distance_to(Vector3(0, Y, 0)) < 0.01, "the eyes come down to %.2f m, on the same spot" % st.eye_height())
	var rifle := st.def()
	var spread := WeaponSim.spread_degrees(st, rifle)
	run(st, 60, 127, 0, PRONE)
	check(near(hspeed(st), PlayerMotor.PRONE_SPEED * rifle.move_mult, 0.05), "crawls at %.2f m/s" % hspeed(st))
	run(st, 60, 127, 0, PRONE | InputCmd.SPRINT | InputCmd.JUMP)
	check(st.lying() and st.on_floor and hspeed(st) < 1.5, "and can neither sprint nor jump")
	run(st, 30)
	ticks = 0
	run(st, 1, 0, 0, InputCmd.CROUCH)
	check(st.crouched and not st.prone, "with the crouch key it comes up to a crouch")
	run(st, 60, 0, 0, InputCmd.CROUCH)
	var crouched := WeaponSim.spread_degrees(st, rifle)
	run(st, 60)
	check(st.crouch_t == 0.0 and not st.crouched, "and with none it stands")
	check(spread < crouched and crouched < WeaponSim.spread_degrees(st, rifle), "the lower, the steadier: %.2f, %.2f and %.2f degrees" % [WeaponSim.spread_degrees(st, rifle), crouched, spread])

	st = make_state(Vector3(-20, Y, 5))
	run(st, 40, 127, 0, InputCmd.SPRINT)
	var from := st.pos
	run(st, 40, 127, 0, InputCmd.SPRINT | PRONE)
	check(st.lying() and hspeed(st) < 1.5 and st.pos.distance_to(from) < 3.0, "a dive from a sprint goes %.1f m" % st.pos.distance_to(from))
	st = make_state(Vector3(0, Y, 5))
	run(st, 1, 0, 0, InputCmd.JUMP)
	run(st, 10, 0, 0, PRONE)
	check(not st.prone, "nobody lies down in the air")
	run(st, 80, 0, 0, PRONE)
	check(st.lying(), "but on landing")

	# --- the legs need room
	st = make_state(Vector3(9.1, Y, 0), 90.0) # back to the wall
	run(st, 60, 0, 0, PRONE)
	var feet := Hitbox.foot(st.pos, st.crouch_t, st.yaw, st.lie_tilt)
	check(st.lying() and feet.x < 9.5 and st.pos.x > 7.5, "with a wall behind it moves up until the legs fit (%.2f m)" % (9.1 - st.pos.x))
	st = make_state(Vector3(8.8, Y, 0), 0.0) # along the wall
	run(st, 60, 0, 0, PRONE)
	var held := st.pos
	st.yaw = deg_to_rad(90.0)
	run(st, 60, 0, 0, PRONE)
	check(held.x > 8.7 and st.lying() and Hitbox.foot(st.pos, 2.0, st.yaw, 0.0).x < 9.5, "and turning its legs into the wall does the same")
	st = make_state(Vector3(0, Y, 10))
	run(st, 60, 0, 0, PRONE)
	check(not st.prone and st.crouched, "in a closet 1 m square there is no lying down")

	# --- under something low
	st = make_state(Vector3(-15, Y, 0))
	run(st, 200, 127, 0, InputCmd.CROUCH)
	check(st.pos.x < -12.2, "a gap of 80 cm stops a crouched player")
	run(st, 200, 127, 0, PRONE)
	check(st.pos.x > -11.0 and st.pos.x < -8.0, "lying down goes under (x=%.1f)" % st.pos.x)
	run(st, 60)
	check(st.prone, "and cannot get up there")
	run(st, 200, 127)
	check(st.pos.x > -7.5 and not st.crouched, "but does as soon as it is out")

	# --- on a slope
	var slope := atan(5.0 / 8.0)
	for way: Array in [[-90.0, slope, "head uphill"], [90.0, -slope, "head downhill"], [0.0, 0.0, "across"]]:
		st = make_state(Vector3(8, Y + 2.6, -12), way[0])
		run(st, 90, 0, 0, PRONE)
		feet = Hitbox.foot(st.pos, st.crouch_t, st.yaw, st.lie_tilt)
		var ground := Y + (feet.x - 4.0) * 5.0 / 8.0
		check(st.lying() and near(st.lie_tilt, way[1], 0.1) and feet.y > ground and feet.y < ground + 0.4,
				"%s on a slope of %d degrees it lies along it (%d)" % [way[2], roundi(rad_to_deg(slope)), roundi(rad_to_deg(st.lie_tilt))])

	# --- a blast reaches the feet as well as the head
	var near_feet := Hitbox.nearest(Vector3.ZERO, 2.0, 0.0, 0.0, Vector3(0.3, 0.1, 1.5))
	check(near_feet.z > 1.3 and Hitbox.nearest(Vector3.ZERO, 0.0, 0.0, 0.0, Vector3(3, 1, 0)).is_equal_approx(Vector3(0, 1, 0)), "a blast is measured from the nearest part of the body")


## Crouch and prone as keys to hold or to press once.
func _test_stance_keys() -> void:
	print("crouch and prone keys")
	const C := InputCmd.CROUCH
	const P := InputCmd.PRONE
	var was := [Settings.crouch_toggle, Settings.prone_toggle]
	check(not Settings.crouch_toggle and Settings.prone_toggle, "to begin with, crouch is held and prone is a toggle")
	var play := func(crouch_toggle: bool, prone_toggle: bool, keys: Array) -> Array:
		Settings.crouch_toggle = crouch_toggle
		Settings.prone_toggle = prone_toggle
		var input := ClientInput.new()
		var out: Array = []
		var before := 0
		for held: int in keys:
			out.append(input.stance(held, held & ~before))
			before = held
		input.free()
		return out
	check(play.call(false, true, [C, C, 0, P, P, 0, 0, P, 0]) == [C, C, 0, P, P, P, P, 0, 0], "crouch lasts as long as the key, prone until the next press")
	check(play.call(true, false, [C, 0, 0, C, 0, P, P, 0]) == [C, C, C, 0, 0, P, P, 0], "the other way round")
	check(play.call(true, true, [P, 0, C, 0, P, 0, C, 0, C, 0]) == [P, P, C, C, P, P, C, C, 0, 0], "with both, each goes straight to the other")
	check(play.call(false, true, [P, 0, C, C, 0]) == [P, P, C, C, 0], "holding crouch gets up from prone and then stands")
	check(play.call(true, true, [P, 0, InputCmd.JUMP, 0, C, 0, InputCmd.SPRINT, 0]) == [P, P, 0, 0, C, C, 0, 0], "jumping or sprinting gets up from either")
	Settings.crouch_toggle = was[0]
	Settings.prone_toggle = was[1]


func _test_wheel() -> void:
	print("scroll wheel")
	ClientInput.setup_actions()
	var was := Settings.wheel_slots
	check(was == 2, "to begin with it goes between the two guns")
	var turn := func(from: int, wheel: int, times := 1, grenade := true) -> int:
		var input := ClientInput.new()
		input.enabled = true
		input.slot = from
		input.has_grenade = grenade
		input._wheel_msec = -1000
		for i in times:
			var ev := InputEventMouseButton.new()
			ev.button_index = wheel
			ev.pressed = true
			input._unhandled_input(ev)
		var got := input.sample(1, 0.0).buttons
		var after := input.sample(2, 0.0).buttons
		input.free()
		return got if after == 0 else -1
	const DOWN := MOUSE_BUTTON_WHEEL_DOWN
	const UP := MOUSE_BUTTON_WHEEL_UP
	const SLOTS := [InputCmd.SLOT_A, InputCmd.SLOT_B, InputCmd.SLOT_C, InputCmd.SLOT_D]
	Settings.wheel_slots = 2
	check([turn.call(0, DOWN), turn.call(1, DOWN), turn.call(0, UP), turn.call(1, UP)] == [SLOTS[1], SLOTS[0], SLOTS[1], SLOTS[0]], "never to the knife, one tick each")
	check([turn.call(2, DOWN), turn.call(2, UP), turn.call(3, DOWN), turn.call(3, UP)] == [SLOTS[0], SLOTS[1], SLOTS[0], SLOTS[1]], "and back to them from anything else")
	check(turn.call(0, DOWN, 12) == SLOTS[1], "a burst from a smooth wheel is one step")
	Settings.wheel_slots = 3
	check([turn.call(0, DOWN), turn.call(1, DOWN), turn.call(2, DOWN)] == [SLOTS[1], SLOTS[2], SLOTS[0]], "set to stop at the knife as well, down goes primary, sidearm, knife and round again")
	check([turn.call(0, UP), turn.call(1, UP), turn.call(2, UP)] == [SLOTS[2], SLOTS[0], SLOTS[1]], "up goes the other way")
	check([turn.call(3, DOWN), turn.call(3, UP)] == [SLOTS[0], SLOTS[2]], "with a grenade in hand it goes on to either end")
	Settings.wheel_slots = 4
	check([turn.call(1, DOWN), turn.call(2, DOWN), turn.call(3, DOWN), turn.call(0, UP), turn.call(3, UP)] == [SLOTS[2], SLOTS[3], SLOTS[0], SLOTS[3], SLOTS[2]], "set to everything it stops at the grenade too")
	check([turn.call(2, DOWN, 1, false), turn.call(0, UP, 1, false)] == [SLOTS[0], SLOTS[2]], "but not when there is none left")
	Settings.wheel_slots = was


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
			if rng.randf() < 0.15:
				buttons |= InputCmd.PRONE
			if rng.randf() < 0.3:
				buttons |= InputCmd.JUMP
			if rng.randf() < 0.3:
				buttons |= InputCmd.FIRE
			if rng.randf() < 0.15:
				buttons |= InputCmd.MELEE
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
	check(r.pos == a.pos and r.vel == a.vel and r.ammo() == a.ammo() and r.recoil == a.recoil and r.yaw == a.yaw and r.pitch == a.pitch, "rewind and replay lands on the same state")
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
	st.grenades = 1
	st.throw_left = 0.25
	st.pin_left = 0.1
	st.cook = 300
	st.slot_before = 1
	st.held_over = true
	st.stab_left = 0.4
	st.spot_wait = 31
	st.slot = PlayerState.SLOT_MELEE
	st.snap_floats()
	w = StreamPeerBuffer.new()
	st.write(w)
	r = StreamPeerBuffer.new()
	r.data_array = w.data_array
	back.read(r)
	check(back.grenades == 1 and back.throw_left == st.throw_left and back.stab_left == st.stab_left and back.spot_wait == 31 and back.slot == PlayerState.SLOT_MELEE and not back.mispredicted(st),
			"grenade count, throw and swing timers and the melee slot survive the wire")
	check(back.pin_left == st.pin_left and back.cook == 300 and back.slot_before == 1 and back.held_over, "and so do the pin, the fuse in the hand and the weapon to go back to")
	st.prone = true
	st.crouched = true
	st.crouch_t = 1.6
	st.lie_tilt = -0.4
	st.snap_floats()
	w = StreamPeerBuffer.new()
	st.write(w)
	r = StreamPeerBuffer.new()
	r.data_array = w.data_array
	back.read(r)
	check(back.prone and back.crouch_t == st.crouch_t and back.lie_tilt == st.lie_tilt and not back.mispredicted(st), "and so does lying down (%d bytes in all)" % w.data_array.size())
	back.prone = false
	check(back.mispredicted(st), "being wrong about it is put right")
	w = StreamPeerBuffer.new()
	Protocol.put_entity(w, 7, st)
	check(w.data_array.size() == 31, "another player takes %d bytes" % w.data_array.size())
	w = StreamPeerBuffer.new()
	var picked := PackedInt32Array([3, WeaponDB.pack(6, 4, 3, 1, 3), 21, WeaponDB.pack(1, 1, 0, 0, 2), WeaponDB.melees[3], WeaponDB.grenades[4]])
	Protocol.put_loadout(w, picked)
	r = StreamPeerBuffer.new()
	r.data_array = w.data_array
	check(w.data_array.size() == Protocol.LOADOUT_SIZE and Protocol.get_loadout(r) == picked, "a loadout round-trips in %d bytes" % Protocol.LOADOUT_SIZE)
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


## A tracer is a thin box stretched along the bullet's flight, whichever way
## that is.
func _test_tracers() -> void:
	print("tracers")
	var ok := true
	var worst := ""
	for dir: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3(1, 0, 1), Vector3(1, 0.3, -0.2), Vector3(-0.4, -0.6, 0.7), Vector3.UP, Vector3.DOWN]:
		var d := dir.normalized()
		var basis := Fx.streak_basis(d, 6.0)
		var along := absf(basis.z.dot(d))
		# 6 m long down the flight path, and as thin as the mesh across it.
		if absf(along - 6.0) > 0.001 or absf(basis.z.length() - 6.0) > 0.001 or absf(basis.x.length() - 1.0) > 0.001 or absf(basis.y.length() - 1.0) > 0.001 \
				or absf(basis.x.dot(d)) > 0.001 or absf(basis.y.dot(d)) > 0.001:
			ok = false
			worst = str(dir)
	check(ok, "a tracer is long in the direction it flies and thin across it, in every direction%s" % ("" if ok else " (wrong for %s)" % worst))


## Bots work the trigger to suit the weapon: held down for an assault rifle,
## short bursts for an SMG, single shots for a marksman rifle, and one slow
## careful shot at a time for a sniper rifle.
func _test_bot_trigger() -> void:
	print("bot trigger")
	# For ten seconds with the sights on a target 20 m off: the ticks the
	# trigger was down, as [longest run down, longest run up, times pressed].
	var pattern := func(weapon: String) -> Array:
		var def := WeaponDB.get_def(WeaponDB.find(weapon))
		var brain := BotBrain.new()
		brain.rng.seed = 7
		var longest_down := 0
		var longest_up := 0
		var run := 0
		var presses := 0
		var was := false
		var first := -1
		for tick in range(1, 601):
			var down := brain.pull_trigger(tick, def, 20.0)
			if down and first < 0:
				first = tick
			if first < 0:
				continue
			if down != was:
				run = 0
				if down:
					presses += 1
			run += 1
			was = down
			if down:
				longest_down = maxi(longest_down, run)
			else:
				longest_up = maxi(longest_up, run)
		return [longest_down, longest_up, presses]
	var rifle: Array = pattern.call("Kestrel Carbine")
	check(rifle[1] == 0 and rifle[0] == 600, "an assault rifle is held down for as long as the sights are on")
	var smg_def := WeaponDB.get_def(WeaponDB.find("Wasp SMG"))
	var smg: Array = pattern.call("Wasp SMG")
	var six := ceili(6.0 * smg_def.shot_interval() / DT)
	check(smg[0] <= six and smg[0] >= ceili(3.0 * smg_def.shot_interval() / DT), "an SMG fires bursts of three to six rounds (longest %d ticks)" % smg[0])
	check(smg[1] >= 10 and smg[1] <= 22 and smg[2] >= 12, "with a short pause between them (%d bursts in ten seconds, longest pause %d ticks)" % [smg[2], smg[1]])
	var dmr_def := WeaponDB.get_def(WeaponDB.find("Longreach DMR"))
	var dmr: Array = pattern.call("Longreach DMR")
	var dmr_gap := int(dmr_def.shot_interval() / DT)
	check(dmr[0] == 1 and dmr[1] >= dmr_gap and dmr[1] <= dmr_gap + 14, "a marksman rifle fires single shots as fast as it comfortably can (%d shots)" % dmr[2])
	var bolt_def := WeaponDB.get_def(WeaponDB.find("Goshawk Bolt Rifle"))
	var bolt: Array = pattern.call("Goshawk Bolt Rifle")
	var cycle := int(bolt_def.shot_interval() / DT)
	check(bolt[0] == 1 and bolt[2] <= 5, "a sniper rifle fires one shot at a time, and few of them (%d in ten seconds)" % bolt[2])
	var slow := true
	var brain := BotBrain.new()
	brain.rng.seed = 11
	var last := -1
	for tick in range(1, 3001):
		if brain.pull_trigger(tick, bolt_def, 40.0):
			if last > 0 and tick - last < cycle + 60:
				slow = false
			last = tick
	check(slow, "and waits at least a second beyond working the bolt before the next")
	# One facing an enemy who stands 40 m off, for `ticks`; between `hide` and
	# `show` the enemy is out of sight. Returns the ticks it fired on.
	var snipe := func(with_skill: float, ticks: int, hide := -1, show := -1) -> Array:
		var bot := ServerPlayer.new()
		bot.pid = 1
		PlayerSim.spawn(bot.state, Vector3.ZERO, 0.0, bolt_def.id, WeaponDB.sidearms[0])
		bot.state.equip_left = 0.0
		bot.state.aim_t = 1.0
		var foe := ServerPlayer.new()
		foe.pid = 2
		foe.team = 1
		PlayerSim.spawn(foe.state, Vector3(0.0, 0.0, -40.0), PI, WeaponDB.primaries[0], WeaponDB.sidearms[0])
		var sniper := BotBrain.new()
		sniper.me = bot
		sniper.skill = with_skill
		sniper.rng.seed = 5
		sniper.on_spawn()
		sniper._target = foe
		var fired := []
		for i in ticks:
			sniper._lost_ticks = 1 if i >= hide and i < show else 0
			# Ticks on which it does not look around (that needs a world).
			if sniper.think(i * BotBrain.WATCH_EVERY).buttons & InputCmd.FIRE:
				fired.append(i)
		return fired
	var easy: Array = snipe.call(0.0, 900)
	var hard: Array = snipe.call(1.0, 900)
	check(hard[0] * DT >= 1.0 and hard[0] * DT < 2.0 and easy[0] * DT >= 3.0 and easy[0] * DT < 5.0, "it holds its sights on someone before it shoots: %.1f s at full skill, %.1f at none" % [hard[0] * DT, easy[0] * DT])
	var gaps_ok := hard.size() >= 3
	for i in range(1, hard.size()):
		gaps_ok = gaps_ok and hard[i] - hard[i - 1] >= BotBrain.AIM_TICKS_HARD
	check(gaps_ok, "and again before every shot after that (%d in %d s)" % [hard.size(), 900 / 60])
	var back: int = hard[0] - 5 + 40
	var ducked: Array = snipe.call(1.0, 900, hard[0] - 5, back)
	check(ducked[0] - back >= BotBrain.AIM_TICKS_HARD, "getting behind something just before the shot makes it start over (%.1f s)" % ((ducked[0] - back) * DT))
	# Its sights are held where `up` metres above the chest of somebody 12 m off
	# would be, for a second. Returns whether it fires.
	var rifle_id := WeaponDB.find("Kestrel Carbine")
	var shoots := func(with_skill: float, up: float, stance := 0.0) -> bool:
		var bot := ServerPlayer.new()
		bot.pid = 1
		PlayerSim.spawn(bot.state, Vector3.ZERO, 0.0, rifle_id, WeaponDB.sidearms[0])
		bot.state.equip_left = 0.0
		var foe := ServerPlayer.new()
		foe.pid = 2
		foe.team = 1
		PlayerSim.spawn(foe.state, Vector3(0.0, 0.0, -12.0), PI, WeaponDB.primaries[0], WeaponDB.sidearms[0])
		foe.state.crouch_t = stance
		var gunner := BotBrain.new()
		gunner.me = bot
		gunner.skill = with_skill
		gunner.on_spawn()
		gunner._target = foe
		gunner._aim_err_until = 1 << 30
		gunner._aim_err_goal = Vector2(0.0, atan(up / 12.0))
		gunner._aim_err = gunner._aim_err_goal
		var fires := false
		for i in 120:
			var pulled := gunner.think(i * BotBrain.WATCH_EVERY).buttons & InputCmd.FIRE != 0
			fires = fires or (pulled and i >= 60)
		return fires
	var to_head := Hitbox.head_y(0.0) - Hitbox.chest_y(0.0)
	check(shoots.call(0.0, 0.0) and shoots.call(0.49, 0.0) and not shoots.call(0.0, to_head) and not shoots.call(0.49, to_head), "a bot below half skill shoots at the chest, and not while its sights are on the head")
	check(shoots.call(0.5, to_head) and shoots.call(1.0, to_head), "from half skill up it shoots there too")
	check(shoots.call(0.0, 0.0, 1.0) and not shoots.call(0.0, Hitbox.head_y(1.0) - Hitbox.chest_y(1.0), 1.0), "the same with somebody crouching")
	check(shoots.call(0.0, Hitbox.head_y(2.0) - Hitbox.chest_y(2.0), 2.0), "but the head of somebody lying down is fair game")
	check(BotBrain.fire_style(WeaponDB.get_def(WeaponDB.find("Badger LMG"))) == BotBrain.FIRE_RANGE_BURSTS and BotBrain.fire_style(WeaponDB.get_def(WeaponDB.find("Bramble Shotgun"))) == BotBrain.FIRE_SINGLE, "other automatics burst by range; other single-shot guns fire singly")
	var lmg: Array = pattern.call("Badger LMG")
	check(lmg[0] > 20 and lmg[1] >= 8, "a machine gun at 20 m fires long bursts with pauses (longest burst %d ticks)" % lmg[0])


## Blasts and windows are recordings of a few seconds, and near and far blasts
## hand over smoothly.
func _test_long_sounds() -> void:
	for want: Array in [["explosion", 4, 2.5], ["explosion_far", 3, 3.0], ["explosion_40mm", 4, 2.0], ["shot_launcher", 4, 0.8], ["shot_launcher_break", 4, 0.8], ["glass", 5, 1.5], ["bounce", 4, 0.2]]:
		var good := 0
		for i in int(want[1]):
			var stream := load("%s/%s_%d.wav" % [Sfx.AUDIO_DIR, want[0], i + 1]) as AudioStreamWAV
			if stream != null and stream.get_length() >= float(want[2]) and not stream.stereo:
				good += 1
		check(good == want[1], "%s has %d recorded takes of %.1f s or more (%d)" % [want[0], want[1], want[2], good])
	check(Sfx.far_share(5.0) == 0.0 and Sfx.far_share(120.0) == 1.0, "a blast beside you is all near recording, one across the map all far")
	var last := 0.0
	var smooth := true
	for d in range(0, 121):
		var share := Sfx.far_share(d)
		smooth = smooth and share >= last and share - last < 0.06
		last = share
	check(smooth, "and in between one gives way to the other without a step")
	# Your own sounds, out of a folder.
	var folder := OS.get_user_data_dir().path_join("own_sounds_test")
	DirAccess.make_dir_recursive_absolute(folder)
	var beep := AudioStreamWAV.new()
	beep.format = AudioStreamWAV.FORMAT_16_BITS
	beep.mix_rate = 8000
	beep.data = PackedByteArray([0, 0, 0, 64, 0, 0, 0, 192])
	for f: String in ["glass_1.wav", "glass_2.wav", "kill.wav"]:
		beep.save_to_wav(folder.path_join(f))
	var own := Sfx.new()
	var found := own.load_folder(folder)
	own._load_files()
	check(found == 3 and own._streams["glass"].size() == 2 and own._streams["kill"].size() == 1 and own._streams["explosion"].size() == 4 and own._streams["kill_head"].size() == 1, "sounds from a folder replace the game's own of the same name and no others")
	check(own.load_folder(folder.path_join("nowhere")) == 0, "a folder that is not there changes nothing")
	own.free()
	for f in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(f))
	DirAccess.remove_absolute(folder)
	var kills_ok := true
	for n in ["kill", "kill_head"]:
		var stream := load("%s/%s.wav" % [Sfx.AUDIO_DIR, n]) as AudioStreamWAV
		kills_ok = kills_ok and stream != null and stream.get_length() < 1.0
	check(kills_ok, "a kill and a kill to the head each have their own short sound")
	check(Sfx.kill_pitch(0) == 1.0 and Sfx.kill_pitch(1) > 1.0 and Sfx.kill_pitch(2) > Sfx.kill_pitch(1) and Sfx.kill_pitch(3) == 2.0 and Sfx.kill_pitch(9) == 2.0, "quick kills in a row climb to an octave and stay there")


## Boots on a solid floor: a knock with weight to it that is over at once. What
## swells up afterwards, or is mostly hiss, is somebody walking on sand.
func _test_footsteps() -> void:
	print("footsteps")
	var soft: PackedStringArray = []
	for want: Array in [["step", 8, 0.14], ["run", 8, 0.1], ["land", 3, 0.2]]:
		for i in int(want[1]):
			var name := "%s_%d" % [want[0], i + 1]
			var stream := AudioStreamWAV.load_from_file("%s/%s.wav" % [Sfx.AUDIO_DIR, name])
			var knock := int(stream.mix_rate * float(want[2]))
			var all := 0.0
			var early := 0.0
			var hiss := 0.0
			var before := 0.0
			for k in stream.data.size() / 2:
				var x := stream.data.decode_s16(k * 2) / 32768.0
				all += x * x
				early += x * x if k < knock else 0.0
				hiss += (x - before) * (x - before)
				before = x
			if early < all * 0.85 or hiss > all * 0.03:
				soft.append("%s %.2f %.3f" % [name, early / all, hiss / all])
	check(soft.is_empty(), "every step is a knock and not a hiss %s" % [soft])
	var sfx := Sfx.new()
	sfx._load_files()
	var again := 0
	var last: AudioStream = null
	var heard := {}
	for i in 200:
		var take := sfx._take(sfx.step_name(true))
		again += 1 if take == last else 0
		heard[take] = true
		last = take
	check(again == 0 and heard.size() == 8, "no two steps running are the same recording, and all of them are heard")
	check(sfx._streams["slide"].size() == 3 and sfx.step_name(true) != sfx.step_name(false), "sliding is recorded too, and running does not sound like walking")
	sfx.free()


## Every gun has recordings of its own, played as they were made.
func _test_gun_sounds() -> void:
	print("gun sounds")
	var sets := {}
	var short: Array[String] = []
	for id in WeaponDB.defs.size():
		var def := WeaponDB.get_def(id)
		if def.slot_type > 1:
			continue
		if id == WeaponDB.find(def.display_name, WeaponDB.sidearms) and WeaponDB.find(def.display_name) != id:
			continue # the same gun as the primary of that name
		check(not sets.has(def.sound_set), "the %s has a sound no other gun has (%s)" % [def.display_name, def.sound_set])
		sets[def.sound_set] = true
		for kind: String in ["", "_sup"]:
			if kind != "" and def.launches():
				continue # nothing goes on the end of it
			var takes := 0
			while ResourceLoader.exists("%s/shot_%s%s_%d.wav" % [Sfx.AUDIO_DIR, def.sound_set, kind, takes + 1]):
				takes += 1
			if takes < 2:
				short.append(def.sound_set + kind)
	check(short.is_empty(), "each of the %d has two takes or more, and as many through a suppressor %s" % [sets.size(), short])
	# A suppressor muffles a shot; it does not cut it short or make it disappear.
	var cut: Array[String] = []
	for each: String in sets:
		var take := 1
		while ResourceLoader.exists("%s/shot_%s_sup_%d.wav" % [Sfx.AUDIO_DIR, each, take]):
			var plain := load("%s/shot_%s_%d.wav" % [Sfx.AUDIO_DIR, each, take]) as AudioStreamWAV
			var muffled := load("%s/shot_%s_sup_%d.wav" % [Sfx.AUDIO_DIR, each, take]) as AudioStreamWAV
			if plain == null or absf(plain.get_length() - muffled.get_length()) > 0.02:
				cut.append("%s %d" % [each, take])
			take += 1
	check(cut.is_empty(), "a muffled shot is as long as the plain one it was made from %s" % [cut])
	var missing: Array[String] = []
	for n: String in ["mag_out", "mag_in", "rack", "pump", "bolt", "bolt_light", "bolt_action", "bolt_action_heavy", "mag_out_heavy", "mag_in_heavy", "cylinder", "shell_1", "dry_1", "equip", "ammo"]:
		if not ResourceLoader.exists("%s/%s.wav" % [Sfx.AUDIO_DIR, n]):
			missing.append(n)
	check(missing.is_empty(), "the sounds of handling them are recordings too %s" % [missing])
	# A bolt that is still being worked when the next shot goes off sounds wrong.
	var sfx := Sfx.new()
	sfx._load_files()
	var condor := WeaponDB.get_def(WeaponDB.primaries.filter(func(id: int) -> bool: return WeaponDB.get_def(id).sound_set == "heavy")[0])
	var kestrel := WeaponDB.get_def(WeaponDB.primaries[0])
	check(sfx.action_name(condor) == "bolt_action_heavy" and sfx.handling("mag_in", condor) == "mag_in_heavy" and sfx.handling("ammo", condor) == "ammo", "the heavy rifle is worked with sounds of its own")
	check(sfx.handling("mag_in", kestrel) == "mag_in", "and the others share theirs")
	var late: Array[String] = []
	for id in WeaponDB.defs.size():
		var def := WeaponDB.get_def(id)
		if def.action == 0:
			continue
		var working := sfx.action_name(def)
		var stream := load("%s/%s.wav" % [Sfx.AUDIO_DIR, working]) as AudioStreamWAV
		# With room for one round it is worked at the end of loading that.
		var time := def.shot_interval() * (1.0 - Viewmodel.CYCLE_START) if def.mag_size > 1 else def.reload_time * (1.0 - ReloadMotion.worked_at(def))
		if stream.get_length() > time + 0.1:
			late.append("%s %.2f s in %.2f s" % [def.display_name, stream.get_length(), time])
	sfx.free()
	check(late.is_empty(), "a bolt or pump has been worked by the time the gun can fire again %s" % [late])


## With the sights up the eye is so close that no part of a stock is in view.
func _check_stock_hidden() -> void:
	var seen: PackedStringArray = []
	var stocks := 0
	for id: int in WeaponDB.primaries:
		var def := WeaponDB.get_def(id)
		var gun := GunBuilder.build(def)
		var eye := Viewmodel.eye_distance(def)
		var line: float = gun.get_meta("sight_height")
		var half := tan(deg_to_rad(def.ads_fov) * 0.5)
		var mesh := (gun.get_child(0) as MeshInstance3D).mesh
		var worst := 0.0
		for v: Vector3 in mesh.get_faces():
			if v.z > 0.12:
				stocks += 1
			# Behind the receiver, and far enough ahead of the eye to be drawn.
			if v.z > 0.088 and v.z < eye - 0.03:
				worst = maxf(worst, half * (eye - v.z) - (line - v.y))
		if worst > 0.0:
			seen.append("%s %.3f" % [def.display_name, worst])
		gun.free()
	check(stocks > 1000 and seen.is_empty(), "with the sights up no stock is in view %s" % [seen])


## Which gun takes which sight, and that each can be looked through.
func _test_sights() -> void:
	print("sights")
	var takes := {}
	var centred := true
	var near_eye := true
	var stronger := true
	var smallest := 99
	for id: int in WeaponDB.primaries + WeaponDB.sidearms:
		var gun := WeaponDB.get_def(id)
		var names: PackedStringArray = []
		for att: AttachmentDef in WeaponDB.options(gun, AttachmentDef.SLOT_SIGHT):
			if att == null:
				continue
			names.append(att.display_name)
			var fitted := WeaponDB.get_def(id, WeaponDB.with_mod(0, att.slot, att.index))
			var model := GunBuilder.build(fitted)
			# The line of sight clears the top of the gun, and not by much.
			var above: float = model.get_meta("sight_height") - gun.body_size.y
			centred = centred and above > 0.01 and above < 0.07 and fitted.sight == att
			model.free()
			stronger = stronger and tan(deg_to_rad(gun.ads_fov * 0.5)) / tan(deg_to_rad(fitted.ads_fov * 0.5)) > 1.05
			if att.shape == GunBuilder.RING:
				continue
			# Its middle is over the trigger, unless a long tube has to go further
			# forward to stay out of the eye, and all of the mount is on the rail.
			var rail_back: float = GunBuilder._body_of(fitted).rail_back
			var z := GunBuilder._optic_z(fitted, rail_back)
			var foot: float = GunBuilder.OPTIC_FEET.get(att.shape, att.length * 0.3)
			near_eye = near_eye and z + foot * GunBuilder.OPTIC_SIZE <= rail_back + 0.0001
			if att.scope_overlay:
				near_eye = near_eye and z + att.length * 0.5 * GunBuilder.OPTIC_SIZE < GunBuilder.EYEPIECE_Z
			else:
				near_eye = near_eye and z > -0.11 and (z < 0.0 or gun.stock_length <= 0.0)
		takes[gun.display_name] = names
		if gun.stock_length > 0.0 and not gun.launches():
			smallest = mini(smallest, names.size())
	check(smallest >= 6, "every gun with a stock that fires bullets has a choice of sights (%d at least)" % smallest)
	check(centred, "each of them puts the eye just above the gun")
	check(near_eye, "and stands on the rail close to the eye")
	_check_stock_hidden()
	check(stronger, "every sight brings things a little closer than the gun does without")
	check(takes["Nettle Pocket Shotgun"] == PackedStringArray(["Reflex Sight", "Micro Dot"]) and takes["Pocket Nine"] == takes["Nettle Pocket Shotgun"], "what is held in the hand takes only the small ones")
	check(not takes["Wasp SMG"].has("Ranger Scope") and takes["Wasp SMG"].has("Prism Sight") and takes["Kestrel Carbine"].has("Field Scope") and not takes["Kestrel Carbine"].has("Summit Scope") and takes["Condor Heavy Rifle"].has("Summit Scope"), "and the bigger the scope, the longer the rifle it fits")
	var zoom := func(n: String) -> float:
		return tan(deg_to_rad(35.0)) / tan(deg_to_rad(WeaponDB.find_attachment(n).ads_fov * 0.5))
	var said := true
	for pair: Array in [["Prism Sight", 2], ["Ranger Scope", 3], ["Field Scope", 4], ["Long Scope", 6], ["Summit Scope", 10], ["Ladder Scope", 10]]:
		said = said and near(zoom.call(pair[0]), pair[1], 0.12) and WeaponDB.find_attachment(pair[0]).summary.contains("%dx" % pair[1])
	check(said, "each magnifies as much as it says")

	# The Ladder Scope's lines, against bullets really fired.
	var ladder := WeaponDB.find_attachment("Ladder Scope")
	var condor := WeaponDB.find("Condor Heavy Rifle")
	var marks := ladder.drop_marks()
	var on := marks.size() == 4 and WeaponDB.get_def(condor).muzzle_velocity == ladder.drop_speed
	var tapers := marks.size() == 4 and near(marks[0].y, 0.5, 0.0001) and near(marks[3].y, 0.1, 0.0001)
	for i in marks.size():
		var metres := 100.0 * (i + 1)
		on = on and near(_fly(condor, metres)[0], marks[i].x * metres, 0.01)
		on = on and near(_fly(condor, metres, 0, marks[i].x * metres)[0], 0.0, 0.03)
		if i > 0:
			tapers = tapers and near(marks[i - 1].y - marks[i].y, 0.4 / 3.0, 0.0001)
	check(on, "the Ladder Scope's lines are where a 1000 m/s bullet is at 100, 200, 300 and 400 m")
	check(tapers, "and get evenly shorter, from half the lens's radius to a tenth")
	check(WeaponDB.find_attachment("Summit Scope").drop_marks().is_empty(), "other scopes have none")
	var others := 0
	for id: int in WeaponDB.primaries + WeaponDB.sidearms:
		var gun := WeaponDB.get_def(id)
		if WeaponDB.fits(gun, ladder) != (gun.weapon_class == 3):
			others += 1
	check(others == 0, "it goes on every sniper rifle and on nothing else")


## What everybody else's guns are drawn with, next to your own.
func _test_plain_guns() -> void:
	print("plain guns")
	var count := func(gun: Node3D) -> Vector2i:
		var n := Vector2i.ZERO
		for mi: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh is ArrayMesh and mi.mesh.get_surface_count() > 0:
				n += Vector2i((mi.mesh as ArrayMesh).surface_get_array_len(0) / 3, 1)
		return n
	var total := Vector2i.ZERO
	var most := 0
	var same := true
	var draws := true
	var worst := ""
	for id: int in WeaponDB.primaries + WeaponDB.sidearms:
		for mods: int in [0, WeaponDB.default_mods(id), WeaponDB.random_mods(id, rng_of(id))]:
			var def := WeaponDB.get_def(id, mods)
			var full := GunBuilder.build(def)
			var plain := GunBuilder.build(def, true)
			var a: Vector2i = count.call(full)
			var b: Vector2i = count.call(plain)
			total += Vector2i(a.x, b.x)
			most = maxi(most, b.x)
			draws = draws and b.y < a.y
			for node in ["Mag", "Muzzle", "Handle", "Slide", "Pump", "Bolt", "Cover", "Barrels"]:
				var x := full.get_node_or_null(node) as Node3D
				var y := plain.get_node_or_null(node) as Node3D
				same = same and (x == null) == (y == null) and (x == null or x.transform == y.transform and x.visible == y.visible)
			for meta in ["sight_height", "support", "slide_travel"]:
				same = same and full.get_meta(meta) == plain.get_meta(meta)
			var big := GunBuilder.bounds(full)
			var small := GunBuilder.bounds(plain)
			if not big.grow(0.005).encloses(small) or not small.grow(0.03).encloses(big):
				worst = "%s %s %s" % [def.display_name, big, small]
			full.free()
			plain.free()
	check(total.y * 3.5 < total.x and most < 1000, "other players' guns have about a quarter of the triangles (%d of %d, %d at most)" % [total.y, total.x, most])
	check(draws, "and take fewer draw calls")
	check(same, "with the same moving parts, muzzle and hold, so they reload and fire the same")
	check(worst == "", "and the same outline to within 3 cm %s" % worst)
	var figure := CharacterModel.new()
	root.add_child(figure)
	var hands := Viewmodel.new()
	root.add_child(hands)
	var rifle := WeaponDB.primaries[0]
	figure.set_weapon(rifle)
	hands.set_weapon(WeaponDB.get_def(rifle))
	var theirs: Vector2i = count.call(figure._gun)
	var mine: Vector2i = count.call(hands.gun)
	check(theirs.x * 3 < mine.x, "a figure holds the plain one and we hold the full one")
	figure.free()
	hands.free()


static func rng_of(from: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = from
	return rng


## The view's own bob: enough to see, smooth, and level.
func _test_view_bob() -> void:
	print("view bob")
	var low := 0.0
	var wide := 0.0
	var jerk := 0.0
	var n := 240
	for i in n:
		var at := ViewRig.bob_offset(TAU * i / n)
		low = minf(low, at.y)
		wide = maxf(wide, absf(at.x))
		var before := ViewRig.bob_offset(TAU * (i - 1) / n)
		var after := ViewRig.bob_offset(TAU * (i + 1) / n)
		jerk = maxf(jerk, (after - at * 2.0 + before).length())
	check(low < -0.05 and low > -0.1 and wide > 0.03 and wide < 0.06, "a step moves the view %.1f cm down and %.1f cm across" % [-low * 100.0, wide * 100.0])
	check(jerk < 0.0002, "without a jolt anywhere in it")
	# The gun in hand goes down once for each time the view does.
	var hands := Viewmodel.new()
	root.add_child(hands)
	var st := PlayerState.new()
	PlayerSim.spawn(st, Vector3.ZERO, 0.0, WeaponDB.primaries[0], WeaponDB.sidearms[0], 0, 0)
	st.equip_left = 0.0
	st.on_floor = true
	var ahead := Vector3(0.0, 0.0, -PlayerMotor.WALK_SPEED)
	st.vel = ahead
	var gun_at: PackedVector2Array = []
	var view_at: PackedVector2Array = []
	var paces := 12.0
	var per_step := roundi(GameClient.STEP_LENGTH / PlayerMotor.WALK_SPEED * 240.0)
	for i in roundi(paces * per_step):
		var stride := PI * i / per_step
		hands.update(1.0 / 240.0, st, Vector2.ZERO, ahead, stride)
		if i >= 2 * per_step: # settled
			gun_at.append(Vector2(hands.position.x, hands.position.y))
			var at := ViewRig.bob_offset(stride)
			view_at.append(Vector2(at.x, at.y))
	var dips := func(path: PackedVector2Array) -> int:
		var found := 0
		for i in range(1, path.size() - 1):
			if path[i].y < path[i - 1].y and path[i].y <= path[i + 1].y:
				found += 1
		return found
	var gun_dips: int = dips.call(gun_at)
	var view_dips: int = dips.call(view_at)
	check(view_dips == 10 and gun_dips == view_dips, "and the gun goes down as often as the view does (%d and %d in 10 steps)" % [gun_dips, view_dips])
	hands.free()


func _test_server_help() -> void:
	print("server help")
	var main: Script = load("res://main.gd")
	var text: String = main.server_help()
	# Whatever _start_server() reads from the command line has to be listed.
	var source := FileAccess.get_file_as_string("res://main.gd")
	var from := source.find("func _start_server()")
	var body := source.substr(from, source.find("\nfunc ", from + 10) - from)
	var re := RegEx.create_from_string("CmdArgs\\.\\w+\\(\"([a-z-]+)\"")
	var read: PackedStringArray = []
	var missing: PackedStringArray = []
	for m in re.search_all(body):
		var option := m.get_string(1)
		if not read.has(option):
			read.append(option)
			if not text.contains("--" + option):
				missing.append(option)
	check(read.size() >= 14, "the server reads %d options from the command line" % read.size())
	check(missing.is_empty(), "--help lists every one of them%s" % ("" if missing.is_empty() else " (missing: %s)" % ", ".join(missing)))
	var maps_listed := true
	for map_name: String in MapDB.MAPS.keys():
		maps_listed = maps_listed and text.contains(map_name)
	check(maps_listed, "and every map")
	check(text.contains(str(NetConfig.DEFAULT_PORT)) and text.contains(BuildInfo.id()), "with the default port and this build's id")


func _test_bot_shotgun_range() -> void:
	print("bot shotgun range")
	var gun := WeaponDB.find("Bramble Shotgun")
	var fitted := func(barrel: String) -> int:
		if barrel == "":
			return 0
		var att := WeaponDB.find_attachment(barrel)
		return WeaponDB.with_mod(0, att.slot, att.index)
	var reach := func(barrel: String) -> float:
		return BotBrain.engage_range(WeaponDB.get_def(gun, fitted.call(barrel)))
	var bare: float = reach.call("")
	var duck: float = reach.call("Duckbill Choke")
	var half: float = reach.call("Half Choke")
	var full: float = reach.call("Full Choke")
	check(near(bare, 10.0, 0.5), "a bot fires a bare shotgun from %.1f m in" % bare)
	check(full > half and half > duck and duck > bare, "further with a choke: full %.1f m, half %.1f m, duckbill %.1f m" % [full, half, duck])
	var others_same := true
	for att: AttachmentDef in WeaponDB.options(WeaponDB.get_def(gun), AttachmentDef.SLOT_BARREL):
		if att != null and not att.display_name.ends_with("Choke") and not is_equal_approx(reach.call(att.display_name), bare):
			others_same = false
	check(others_same, "every other muzzle leaves it at the shortest range")
	check(full <= WeaponDB.get_def(gun).range_far, "never past the range where the pellets are spent")
	check(BotBrain.engage_range(WeaponDB.get_def(WeaponDB.find("Kestrel Carbine"))) == INF and BotBrain.engage_range(WeaponDB.get_def(WeaponDB.find("Goshawk Bolt Rifle"))) == INF, "other guns have no such limit")

	# A bot facing a standing enemy `dist` metres off for three seconds:
	# [shots it tried, ticks it sprinted, ticks it aimed].
	var face_off := func(barrel: String, dist: float) -> Array:
		var mods: int = fitted.call(barrel)
		var bot := ServerPlayer.new()
		bot.pid = 1
		bot.team = 0
		PlayerSim.spawn(bot.state, Vector3.ZERO, 0.0, gun, WeaponDB.sidearms[0], mods, 0)
		bot.state.equip_left = 0.0
		var foe := ServerPlayer.new()
		foe.pid = 2
		foe.team = 1
		PlayerSim.spawn(foe.state, Vector3(0.0, 0.0, -dist), PI, WeaponDB.primaries[0], WeaponDB.sidearms[0])
		var brain := BotBrain.new()
		brain.me = bot
		brain.skill = 1.0
		brain.rng.seed = 5
		brain.on_spawn()
		brain._target = foe
		var out := [0, 0, 0]
		# Ticks on which the bot does not look around (that needs a world).
		for i in 180:
			var cmd := brain.think(i * BotBrain.WATCH_EVERY)
			out[0] += 1 if cmd.buttons & InputCmd.FIRE else 0
			out[1] += 1 if cmd.buttons & InputCmd.SPRINT else 0
			out[2] += 1 if cmd.buttons & InputCmd.AIM else 0
		return out
	var close: Array = face_off.call("", bare - 2.0)
	var far: Array = face_off.call("", bare + 2.0)
	check(close[0] > 0, "inside its range the bot shoots (%d pulls in three seconds)" % close[0])
	check(far[0] == 0 and far[2] == 0, "two metres outside it holds its fire and keeps the sights down")
	var far_full: Array = face_off.call("Full Choke", bare + 2.0)
	check(far_full[0] > 0 and far_full[2] > 0, "with a full choke it shoots from there, sights up (%d pulls)" % far_full[0])
	var way_off: Array = face_off.call("Full Choke", 40.0)
	check(way_off[0] == 0 and way_off[1] == 180, "at 40 m even a full choke holds fire, and the bot runs in")
	var slugs: Array = face_off.call("Slugs", 40.0)
	check(slugs[0] > 0 and slugs[1] == 0 and slugs[2] > 100, "with slugs it shoots from 40 m, sights up, without running in (%d pulls)" % slugs[0])
	var point_blank: Array = face_off.call("", 4.0)
	check(point_blank[0] > 0 and point_blank[2] == 0, "up close it fires from the hip")


## Vehicles are as solid as they look, do not flicker, and stay light.
func _test_vehicles() -> void:
	print("vehicles")
	var most := 0
	var heaviest := ""
	var inside_out := 0
	var flickers: Array[String] = []
	var ghosts: Array[String] = []
	var unknown: Array[String] = []
	for kind in VehicleKit.kinds():
		var made := VehicleKit.make(kind)
		if made.triangles() > most:
			most = made.triangles()
			heaviest = kind
		var solid := AABB(made.solids[0].points[0], Vector3.ZERO)
		for shape in made.solids:
			for p in shape.points:
				solid = solid.expand(p)
		# Every face as [colour, corners], by the plane it is in.
		var planes := {}
		var drawn := AABB(solid.get_center(), Vector3.ZERO)
		for group: Dictionary in [made.faces, made.patches]:
			for color: String in group:
				if color != "" and not VehicleKit.PAINTS.has(color):
					unknown.append("%s on the %s" % [color, kind])
				var corners: PackedVector3Array = group[color][0]
				var normals: PackedVector3Array = group[color][1]
				for i in range(0, corners.size(), 4):
					var n := normals[i]
					inside_out += int((corners[i + 2] - corners[i]).cross(corners[i + 3] - corners[i + 1]).dot(n) <= 0.0)
					for k in 4:
						drawn = drawn.expand(corners[i + k])
					var key := Vector3i((n * 50.0).round())
					if not planes.has(key):
						planes[key] = []
					planes[key].append([color, corners.slice(i, i + 4), n.dot(corners[i]), n])
		for faces: Array in planes.values():
			for i in faces.size():
				for j in i:
					var f: Array = faces[i]
					var g: Array = faces[j]
					if f[0] != g[0] and absf(f[2] - g[2]) < 0.004 and _quads_overlap(f[1], g[1], f[3]):
						flickers.append("%s: %s on %s at %s" % [kind, f[0], g[0], f[1][0]])
		# Mirrors, bumpers and such stick out a little and stop nothing.
		if not solid.grow(0.36).encloses(drawn):
			ghosts.append("%s: %s solid, %s drawn" % [kind, solid, drawn])
	check(most <= 1000, "none of the %d vehicles has more than 1000 triangles (the %s has %d)" % [VehicleKit.kinds().size(), heaviest, most])
	check(unknown.is_empty(), "every colour on them is one there is %s" % ", ".join(unknown))
	check(inside_out == 0, "they are drawn from the outside")
	check(flickers.is_empty(), "nothing on them flickers into anything else (%d places)" % flickers.size())
	for line in flickers.slice(0, 12):
		print("          ", line)
	check(ghosts.is_empty(), "and they are about as large as they are solid %s" % ", ".join(ghosts))
	check(VehicleKit.make("van") == VehicleKit.make("van"), "each is made once")
	# What they are to a bullet: sheet metal with nothing inside, but for the engine.
	var odd: Array[String] = []
	var glazed := 0
	for kind in VehicleKit.kinds():
		var made := VehicleKit.make(kind)
		if made.solids.size() != made.planes.size() or made.solids.size() * 2 != made.made_of.size():
			odd.append("%s: %d solids, %d lists of faces, %d materials" % [kind, made.solids.size(), made.planes.size(), made.made_of.size() / 2])
			continue
		for i in made.solids.size():
			for p in made.solids[i].points:
				if made.planes[i].any(func(face: Plane) -> bool: return face.distance_to(p) > 0.002):
					odd.append("%s: a corner of solid %d is outside its own faces" % [kind, i])
					break
		glazed += int(not made.panes.is_empty())
		for pane: Array in made.panes:
			if not (pane[0] as Transform3D).basis.is_conformal() or (pane[0] as Transform3D).basis.determinant() < 0.9 or pane[1].x < 0.1 or pane[1].y < 0.2:
				odd.append("%s: a pane of %s at %s" % [kind, pane[1], pane[0]])
	check(odd.is_empty(), "each part of them knows what it is made of and where its faces are %s" % ", ".join(odd.slice(0, 6)))
	check(glazed == VehicleKit.kinds().size() - 3, "all of them with a cab have glass in it (%d)" % glazed)
	var lot := KitMap.new()
	lot.for_bots = false
	root.add_child(lot)
	lot.twin = KitMap.ALONE
	lot.vehicle("car", Vector3(0, 30, 0), 0.0, "red")
	lot.vehicle("bus", Vector3(20, 30, 0), 0.0, "red")
	var probe := MoveProbe.new()
	lot.add_child(probe)
	await physics_frame
	await physics_frame
	var across := func(x: float, y: float, z: float) -> float:
		var from := Vector3(x - 3.0, 30.0 + y, z)
		var sum := 0.0
		for i in 12:
			var met := probe.ray(from, Vector3(x + 3.0, 30.0 + y, z))
			if met.is_empty():
				return sum
			var way := probe.through(met, Vector3.RIGHT, 1000.0)
			sum += way.y
			from = met.position + Vector3.RIGHT * way.x
		return INF
	var doors: float = across.call(0.0, 0.7, -0.6)
	check(near(doors, 4.0 * VehicleKit.SHEET * 100.0 * Surface.TOUGHNESS[Surface.METAL] * 0.5, 0.15), "a shot through both doors of a car costs %.2f N s" % doors)
	check(across.call(0.0, 0.6, 1.5) > 40.0, "one through its engine %.0f" % across.call(0.0, 0.6, 1.5))
	check(across.call(0.0, 1.25, 0.0) == 0.0 and probe.glass_between(Vector3(-3, 31.25, 0.0), Vector3(3, 31.25, 0.0)).size() == 2, "one through its windows meets nothing but two panes of glass")
	check(across.call(20.0, 2.1, 0.0) == 0.0 and probe.glass_between(Vector3(17, 32.1, 0.0), Vector3(23, 32.1, 0.0)).size() == 2, "and so does one through those of a bus")
	check(probe.cast(Vector3(-3, 30.95, 0), Vector3(6, 0, 0), MoveProbe.PRONE), "nobody gets in through them")
	lot.queue_free()
	await process_frame


## Whether two four-cornered faces in one plane overlap by more than an edge.
func _quads_overlap(a: PackedVector3Array, b: PackedVector3Array, n: Vector3) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		for i in 4:
			var edge: Vector3 = pair[0][(i + 1) % 4] - pair[0][i]
			if edge.length() < 0.0001:
				continue
			var out := edge.cross(n).normalized()
			var beyond := true
			for p: Vector3 in pair[1]:
				beyond = beyond and (p - pair[0][i]).dot(out) > -0.002
			if beyond:
				return false
	return true


## Bots use a gun at the range it is for, and do not dance about in a fight.
func _test_bot_ranges() -> void:
	print("bot ranges")
	# A bot with `gun` in hand facing somebody `dist` metres off for `ticks`.
	var face_off := func(gun: String, dist: float, ticks: int, slot := 0) -> Dictionary:
		var bot := ServerPlayer.new()
		bot.pid = 1
		PlayerSim.spawn(bot.state, Vector3.ZERO, 0.0, WeaponDB.find(gun), WeaponDB.find("Pocket Nine"))
		bot.state.slot = slot
		bot.state.equip_left = 0.0
		var foe := ServerPlayer.new()
		foe.pid = 2
		foe.team = 1
		PlayerSim.spawn(foe.state, Vector3(0.0, 0.0, -dist), PI, WeaponDB.primaries[0], WeaponDB.sidearms[0])
		var brain := BotBrain.new()
		brain.me = bot
		brain.skill = 1.0
		brain.rng.seed = 5
		brain.on_spawn()
		brain._target = foe
		var out := {fired = 0, ran = 0, to_a = 0, to_b = 0, sides = []}
		for i in ticks:
			var cmd := brain.think(i * BotBrain.WATCH_EVERY)
			out.fired += int(cmd.buttons & InputCmd.FIRE != 0)
			out.ran += int(cmd.buttons & InputCmd.SPRINT != 0)
			out.to_a += int(cmd.buttons & InputCmd.SLOT_A != 0)
			out.to_b += int(cmd.buttons & InputCmd.SLOT_B != 0)
			out.sides.append(signi(cmd.move_x))
		return out
	var smg_from := BotBrain.engage_range(WeaponDB.get_def(WeaponDB.find("Wasp SMG")))
	check(smg_from > 20.0 and smg_from < 32.0, "a bot fires an SMG from %.0f m in" % smg_from)
	var close: Dictionary = face_off.call("Wasp SMG", smg_from - 3.0, 180)
	var far: Dictionary = face_off.call("Wasp SMG", 50.0, 180)
	check(close.fired > 0 and close.ran == 0 and far.fired == 0 and far.ran == 180, "and runs in from further off without a shot")
	close = face_off.call("Goshawk Bolt Rifle", 8.0, 60)
	far = face_off.call("Goshawk Bolt Rifle", 40.0, 60)
	check(close.to_b > 0 and close.to_a == 0 and far.to_b == 0, "with somebody 8 m away it puts a sniper rifle away for its sidearm")
	close = face_off.call("Goshawk Bolt Rifle", BotBrain.SNIPER_LEAST + 2.0, 60, 1)
	far = face_off.call("Goshawk Bolt Rifle", 40.0, 60, 1)
	check(close.to_a == 0 and far.to_a > 0 and far.to_b == 0, "and has it back out for somebody far off, not at once")
	check(face_off.call("Kestrel Carbine", 5.0, 60).to_b == 0, "other guns stay in its hands")
	# How soon does it step the other way? Its clock runs WATCH_EVERY times too fast here.
	var sides: Array = face_off.call("Kestrel Carbine", 20.0, 3000).sides
	var soonest := 1 << 30
	var changes := 0
	var last := 0
	var last_at := 0
	for i in sides.size():
		if sides[i] != 0:
			if last != 0 and sides[i] != last:
				changes += 1
				soonest = mini(soonest, i - last_at)
			last = sides[i]
			last_at = i
	check(changes > 10 and soonest * BotBrain.WATCH_EVERY >= BotBrain.STAND_TICKS[0] - BotBrain.WATCH_EVERY, "in a fight it steps to and fro without hurry: %.1f changes a minute, a stop of %.1f s or more between" % [changes / (3000.0 * BotBrain.WATCH_EVERY / 3600.0), soonest * BotBrain.WATCH_EVERY * DT])
	var running := PlayerState.new()
	running.sprint_t = 1.0
	running.vel = Vector3(0.0, 0.0, -7.0)
	check(BotBrain._without_sliding(running, InputCmd.CROUCH | InputCmd.FIRE) == InputCmd.FIRE and BotBrain._without_sliding(PlayerState.new(), InputCmd.CROUCH) == InputCmd.CROUCH, "it never ducks at a run, which would be a slide")


## Bots do not look for an enemy on every tick, and still see everybody.
func _test_bot_looking() -> void:
	print("bot looking")
	var server := GameServer.new()
	server.probe = _probe
	var up := Vector3(0.0, 500.0, 0.0) # nothing is in the way there
	var add := func(pid: int, team: int, pos: Vector3) -> ServerPlayer:
		var p := ServerPlayer.new()
		p.pid = pid
		p.team = team
		PlayerSim.spawn(p.state, up + pos, 0.0, WeaponDB.primaries[0], WeaponDB.sidearms[0])
		server.players[pid] = p
		return p
	var bot: ServerPlayer = add.call(1, 0, Vector3.ZERO)
	var far: ServerPlayer = add.call(2, 1, Vector3(2.0, 0.0, -40.0))
	var near: ServerPlayer = add.call(3, 1, Vector3(-2.0, 0.0, -20.0))
	add.call(4, 0, Vector3(0.0, 0.0, -8.0))
	var behind: ServerPlayer = add.call(5, 1, Vector3(0.0, 0.0, 12.0))
	var brain := BotBrain.new()
	brain.server = server
	brain.me = bot
	brain.on_spawn()
	var eye := bot.state.pos + Vector3(0.0, 1.6, 0.0)
	# Whom it turns to, given all the time it needs.
	var look := func() -> ServerPlayer:
		brain._look_around(100, eye)
		if brain._noticed != null:
			brain._engage()
		return brain._target
	check(look.call() == near, "of the enemies in front of it a bot goes for the nearest, not a friend and not one behind its back")
	near.state.alive = false
	brain._target = null
	check(look.call() == far, "and for the next one when that one is gone")
	near.state.alive = true
	near.state.pos = up + Vector3(-2.0, 0.0, -30.0)
	check(look.call() == far, "it stays on someone unless another is a good deal nearer")
	near.state.pos = up + Vector3(-2.0, 0.0, -15.0)
	brain._look_around(100, eye)
	check(brain._target == far and brain._noticed == near, "it goes on fighting while it takes in somebody nearer")
	check(look.call() == near, "and then turns to them")
	brain._lost_ticks = 0
	var looks := 0
	while brain._target != null and looks < 100:
		brain._keep_track(false)
		looks += 1
	check(absi(looks * BotBrain.WATCH_EVERY - BotBrain.FORGET_TICKS) <= BotBrain.WATCH_EVERY, "out of sight, it gives them up after %.1f s" % (looks * BotBrain.WATCH_EVERY * DT))
	behind.state.pos = up + Vector3(0.0, 0.0, 4.0)
	near.state.alive = false
	far.state.alive = false
	check(look.call() == behind, "someone right behind it is noticed")

	# On its way somewhere, with somebody coming into view or shooting it from
	# behind: the seconds until it starts to turn, and how fast it does.
	var turn := func(with_skill: float, shot: bool) -> Array:
		brain.skill = with_skill
		brain.on_spawn()
		brain._yaw = 0.0
		brain._has_goal = true
		brain._path = PackedVector3Array([bot.state.pos, bot.state.pos + Vector3(0.0, 0.0, -80.0)])
		brain._path_i = 1
		brain._repath_tick = 1 << 30
		behind.state.alive = not shot
		if shot:
			brain.on_hurt(behind.state.pos, 1000)
		var starts := INF
		var most := 0.0
		for i in 240:
			var from := brain._yaw
			brain.think(1000 + i)
			var by := absf(angle_difference(from, brain._yaw))
			if by > 0.001 and starts == INF:
				starts = i * DT
			most = maxf(most, by)
		return [starts, rad_to_deg(most) / DT]
	var slow: Array = turn.call(0.0, false)
	var quick: Array = turn.call(1.0, false)
	check(slow[0] >= 1.15 and slow[0] < 1.55 and quick[0] >= 0.15 and quick[0] < 0.55, "at no skill it goes on for %.1f s before it turns to somebody, at full skill for %.1f" % [slow[0], quick[0]])
	check(absf(slow[1] - 160.0) < 1.0 and absf(quick[1] - 520.0) < 1.0, "and turns at %.0f degrees a second at most, or %.0f" % [slow[1], quick[1]])
	slow = turn.call(0.0, true)
	quick = turn.call(1.0, true)
	check(slow[0] >= 1.15 and slow[0] < 1.45 and quick[0] >= 0.15 and quick[0] < 0.45, "the same when it is shot from behind (%.1f and %.1f s)" % [slow[0], quick[0]])
	brain.on_spawn()
	brain.skill = 0.0
	brain.on_hurt(behind.state.pos, 1000)
	var first := brain._alert_from
	brain.on_hurt(behind.state.pos, 1030)
	check(brain._alert_from == first, "more bullets do not make it wait longer")
	behind.state.alive = true
	brain._look_around(first + 10, eye)
	check(brain._noticed == behind and brain._react_tick == first + 10, "and once it has turned round it knows who to look for")
	server.free()


## What bots do from some skill on: the guns they carry, going for the head,
## keeping away from fires and grenades, the knife, and throwing grenades.
func _test_bot_skills() -> void:
	print("bot skills")
	var srv := GameServer.new()
	srv.port = 27978
	srv.map_name = "yard"
	srv.bot_mode = "still"
	root.add_child(srv)
	srv.set_physics_process(false)
	srv.bot_mode = ""
	var bot := srv._add_player("Ann", true, 0)
	var foe := srv._add_player("Bob", false, 0)
	bot.team = 0
	foe.team = 1
	var brain := bot.brain
	brain.rng.seed = 6

	# --- guns
	var carried := func(with_skill: float, slot: int) -> Array:
		brain.skill = with_skill
		var out := []
		for i in 600:
			srv._spawn(bot)
			var def := WeaponDB.get_def([bot.state.wpn_a, bot.state.wpn_b, bot.state.nade][slot])
			var kind := def.display_name if slot == 2 or with_skill == 0.0 else WeaponDef.CLASS_NAMES[def.weapon_class]
			if not out.has(kind):
				out.append(kind)
		out.sort()
		return out
	var begin: Array = carried.call(0.0, 0)
	check(begin == ["Kestrel Carbine", "Longreach DMR"], "at no skill bots carry %s" % " or ".join(PackedStringArray(begin)))
	var steps := [[0.14, 2], [0.15, 2], [0.25, 3], [0.35, 4], [0.4, 5], [0.5, 6]]
	var wrong: PackedStringArray = []
	var order := ["Marksman rifle", "Assault rifle", "Shotgun", "SMG", "Machine gun", "Sniper rifle"]
	for each: Array in steps:
		var want := order.slice(0, each[1])
		want.sort()
		var got: Array = carried.call(each[0], 0)
		if got != want:
			wrong.append("%.2f: %s" % [each[0], got])
	check(wrong.is_empty(), "then come shotguns, SMGs, machine guns and sniper rifles, each at its skill %s" % " ".join(wrong))
	var rifles := {}
	for with_skill: float in [0.14, 0.15]:
		brain.skill = with_skill
		rifles[with_skill] = {}
		for i in 400:
			rifles[with_skill][brain.pick_gun(WeaponDB.primaries)] = true
	check(rifles[0.14].size() == 2 and rifles[0.15].size() == 7, "the other assault rifles from 0.15 on")
	check(not carried.call(0.2, 1).has("Shotgun") and carried.call(0.25, 1) == ["Pistol", "Shotgun"], "a pocket shotgun counts as one")
	check(carried.call(0.75, 2) == ["Frag Grenade", "Smoke Grenade"], "bots that throw grenades carry frag or smoke")

	# --- the head
	var heads := func(with_skill: float) -> float:
		brain.skill = with_skill
		var n := 0
		for i in 4000:
			brain._noticed = foe
			brain._engage()
			n += int(brain._at_head)
		return n / 4000.0
	srv._spawn(foe)
	var shares := [heads.call(0.5), heads.call(0.75), heads.call(1.0)]
	check(shares[0] == 0.0 and absf(shares[1] - 0.125) < 0.02 and absf(shares[2] - 0.25) < 0.03, "a bot goes for the head in %.0f%% of its fights at half skill, %.0f%% at 0.75, %.0f%% at full skill" % [shares[0] * 100.0, shares[1] * 100.0, shares[2] * 100.0])
	const EAST := -PI * 0.5
	var put := func(p: ServerPlayer, pos: Vector3, yaw: float) -> void:
		PlayerSim.spawn(p.state, pos, yaw, WeaponDB.primaries[0], WeaponDB.sidearms[0], 0, 0, -1, WeaponDB.grenade_id)
		p.state.equip_left = 0.0
		p.protect_until = 0
		p.record(srv.tick)
		if p.is_bot:
			p.brain.on_spawn()
	var pitch_at := func(at_head: bool) -> float:
		put.call(bot, Vector3(-46, 0, 2), EAST)
		put.call(foe, Vector3(-36, 0, 2), -EAST)
		brain.skill = 1.0
		brain._target = foe
		brain._at_head = at_head
		brain._aim_err_until = 1 << 30
		brain._aim_err = Vector2.ZERO
		brain._aim_err_goal = Vector2.ZERO
		# A tick on which it does not look around.
		var quiet := srv.tick - (srv.tick + bot.pid) % 8 + 10
		for i in 60:
			brain.think(quiet)
		return bot.state.eye_pos().y + tan(brain._pitch) * 10.0
	var up_there: float = pitch_at.call(true)
	var middle: float = pitch_at.call(false)
	check(absf(up_there - Hitbox.head_y(0.0)) < 0.1 and absf(middle - Hitbox.chest_y(0.0)) < 0.1, "then its sights are on it, %.1f m up, and otherwise on the chest, at %.1f" % [up_there, middle])

	# --- fires and grenades. Somebody else's, with the bot walking along `way`.
	foe.state.alive = false
	var walk := func(with_skill: float, from: Vector3, way: Vector3, kind: String, at: Vector3, ticks: int) -> Dictionary:
		put.call(bot, from, atan2(-way.x, -way.z))
		brain.skill = with_skill
		brain._has_goal = true
		brain._path = PackedVector3Array([from, from + way])
		brain._path_i = 1
		brain._repath_tick = 1 << 30
		srv.grenades.clear()
		srv.probe.zones.clear()
		if WeaponDB.get_def(WeaponDB.find(kind)).effect == WeaponDef.EFFECT_FIRE:
			var fire := Zone.left_by(WeaponDB.find(kind), at, srv.probe, foe.pid, foe.team)
			fire.age = 60
			srv.probe.zones.append(fire)
		else:
			var g := Grenade.new()
			g.owner = foe.pid
			g.team = foe.team
			g.weapon = WeaponDB.find(kind)
			g.pos = at
			g.resting = true
			srv.grenades.append(g)
		var burnt := 0
		var nearest := INF
		for i in ticks:
			srv.tick += 1
			srv._sim(bot, brain.think(srv.tick))
			nearest = minf(nearest, bot.state.pos.distance_to(at))
			for z in srv.probe.zones:
				burnt += int(z.burns(bot.state.pos))
		return {"burnt": burnt, "nearest": nearest, "end": bot.state.pos.distance_to(at)}
	var fire_at := Vector3(-38, 0.1, 6)
	var wary: Dictionary = walk.call(0.71, Vector3(-38, 0, 16), Vector3(0, 0, -20), "Incendiary Grenade", fire_at, 240)
	var plain: Dictionary = walk.call(0.7, Vector3(-38, 0, 16), Vector3(0, 0, -20), "Incendiary Grenade", fire_at, 240)
	check(wary.burnt < 10 and plain.burnt > 50, "a bot better than 0.7 does not walk into a fire, others do (%d and %d ticks in it)" % [wary.burnt, plain.burnt])
	var frag_at := Vector3(-38, 0.1, 8)
	wary = walk.call(0.8, Vector3(-38, 0, 12), Vector3(0, 0, -20), "Frag Grenade", frag_at, 120)
	plain = walk.call(0.5, Vector3(-38, 0, 12), Vector3(0, 0, -20), "Frag Grenade", frag_at, 120)
	check(wary.end > 7.0 and plain.nearest < 1.0, "it runs from a live grenade, %.1f m in two seconds, and others walk over it" % wary.end)
	walk.call(0.8, Vector3(-38, 0, 12), Vector3(0, 0, -20), "Frag Grenade", frag_at, 0)
	srv.grenades[0].team = bot.team
	var nearest := INF
	for i in 60:
		srv.tick += 1
		srv._sim(bot, brain.think(srv.tick))
		nearest = minf(nearest, bot.state.pos.distance_to(frag_at))
	srv.grenades.clear()
	# Running past the next corner of its way, a little to the side of it.
	put.call(bot, Vector3(-41, 0, 12), 0.0)
	bot.state.vel = Vector3(0, 0, -5.6)
	brain.skill = 0.0
	brain._has_goal = true
	brain._repath_tick = 1 << 30
	brain._path = PackedVector3Array([Vector3(-41, 0, 16), Vector3(-42.1, 0, 12), Vector3(-42.1, 0, 2)])
	brain._path_i = 1
	var round_it := 0
	while brain._path_i == 1 and round_it < 300:
		srv.tick += 1
		round_it += 1
		srv._sim(bot, brain.think(srv.tick))
	check(round_it < 60, "one that turns slowly does not run rings round a corner of its way (there in %.1f s)" % (round_it / 60.0))
	check(nearest < 1.0, "one of its own team's does not bother it")
	var past := Vector3(0, 0, -14)
	var drawn: Dictionary = walk.call(0.0, Vector3(-38, 0, 18), past, "Frag Grenade", Vector3(-43, 0.1, 8), 150)
	var some: Dictionary = walk.call(0.1, Vector3(-38, 0, 18), past, "Frag Grenade", Vector3(-43, 0.1, 8), 150)
	var steady: Dictionary = walk.call(0.2, Vector3(-38, 0, 18), past, "Frag Grenade", Vector3(-43, 0.1, 8), 150)
	check(drawn.nearest < some.nearest - 0.05 and some.nearest < steady.nearest - 0.05 and drawn.nearest > 2.0, "a bot below 0.2 drifts towards one on its way past: %.1f m at no skill, %.1f at 0.1, %.1f from 0.2 on" % [drawn.nearest, some.nearest, steady.nearest])

	# --- the knife
	var draws := func(with_skill: float, dist: float, rounds: int) -> bool:
		put.call(bot, Vector3(-46, 0, 2), EAST)
		put.call(foe, Vector3(-46 + dist, 0, 2), -EAST)
		brain.skill = with_skill
		brain._target = foe
		bot.state.ammo_a = rounds
		for i in 30:
			srv.tick += 1
			srv._sim(bot, brain.think(srv.tick))
			if bot.state.slot == PlayerState.SLOT_MELEE:
				return true
		return false
	check(draws.call(0.6, 3.5, 0) and not draws.call(0.59, 3.5, 0), "with an empty gun a bot goes for somebody close with its melee weapon, from 0.6 on")
	check(not draws.call(1.0, 12.0, 0) and not draws.call(1.0, 3.5, 30), "but not from further off, and not with rounds left")
	put.call(foe, Vector3(-42.5, 0, 2), -EAST)
	draws.call(1.0, 3.5, 0)
	for i in 180:
		srv.tick += 1
		srv._sim(bot, brain.think(srv.tick))
		foe.record(srv.tick)
		srv._step_swings()
	check(not foe.state.alive, "and finishes them with it")

	# --- throwing
	var lives := 0
	for with_skill: float in [0.74, 0.75]:
		brain.skill = with_skill
		lives = 0
		for i in 4000:
			brain.on_spawn()
			lives += int(brain._wants_throw)
		if with_skill < BotBrain.GRENADE_SKILL:
			check(lives == 0, "below 0.75 no bot ever throws a grenade")
	check(absf(lives / 4000.0 - BotBrain.THROW_CHANCE) < 0.03, "from there on it wants to in one life out of %.0f" % (4000.0 / lives))
	var throws := func(kind: String, hidden: bool) -> Grenade:
		put.call(bot, Vector3(-46, 0, 2), EAST)
		put.call(foe, Vector3(-31, 0, 2), -EAST)
		bot.state.nade = WeaponDB.find(kind)
		bot.state.grenades = WeaponDB.get_def(bot.state.nade).reserve
		brain.skill = 0.9
		brain._wants_throw = true
		brain._target = foe
		brain._last_seen = foe.state.pos
		srv.grenades.clear()
		srv.probe.zones.clear()
		for i in 200:
			srv.tick += 1
			if brain._target != null:
				brain._lost_ticks = 4 if hidden else 0
			srv._sim(bot, brain.think(srv.tick))
			if not srv.grenades.is_empty():
				var g: Grenade = srv.grenades[0]
				while g.fuse > 0 and not g.resting:
					g.step(srv.probe, DT)
				return g
		return null
	var frag: Grenade = throws.call("Frag Grenade", true)
	check(frag != null and frag.pos.distance_to(foe.state.pos) < 3.5, "a frag lands %.1f m from somebody who has just hidden, 15 m away" % (frag.pos.distance_to(foe.state.pos) if frag else INF))
	brain.think(srv.tick + 1)
	check(not brain._wants_throw and bot.state.grenades == 2, "and one is enough")
	put.call(bot, Vector3(-46, 0, 2), EAST)
	brain._wants_throw = true
	brain._think_of_throwing(srv.tick, bot.state, foe.state.pos, true)
	check(brain._plan < 0, "somebody in plain view is shot at instead")
	var can: Grenade = throws.call("Smoke Grenade", false)
	check(can != null and can.pos.distance_to((bot.state.pos + foe.state.pos) * 0.5) < 3.5, "smoke goes half-way to somebody in view")
	srv.queue_free()


## Where bots go: they walk to a place and do not change their minds half-way up
## the stairs, and notice when they have come off their route.
func _test_bot_routes() -> void:
	print("bot routes")
	var server := GameServer.new()
	server.map = _map
	var bot := ServerPlayer.new()
	bot.pid = 1
	server.players[1] = bot
	PlayerSim.spawn(bot.state, _map.spawns[0][0][0], 0.0, WeaponDB.primaries[0], WeaponDB.sidearms[0])
	var brain := BotBrain.new()
	brain.server = server
	brain.me = bot
	brain.rng.seed = 3
	brain.on_spawn()
	# With nobody to hunt there are only places to go to.
	var kept := 0
	for i in 40:
		brain._pick_goal(1000)
		if brain._has_goal and brain._repath_tick == 1000 + BotBrain.TRIP_TICKS:
			kept += 1
	check(kept > 25, "a trip to a place on the map is kept up until the bot is there (%d of 40)" % kept)
	var foe := ServerPlayer.new()
	foe.pid = 2
	foe.team = 1
	server.players[2] = foe
	PlayerSim.spawn(foe.state, _map.spawns[1][0][0], 0.0, WeaponDB.primaries[0], WeaponDB.sidearms[0])
	var hunts := 0
	for i in 40:
		brain._pick_goal(1000)
		if brain._has_goal and brain._path[-1].distance_to(foe.state.pos) < 1.5 and brain._repath_tick <= 1000 + 420:
			hunts += 1
	check(hunts > 0, "a hunt for somebody is aimed afresh every few seconds (%d of 40)" % hunts)
	brain._path = PackedVector3Array([Vector3.ZERO, Vector3(0.3, 0.4, 0.0), Vector3(6.0, 0.4, 0.0)])
	brain._path_i = 1
	brain._has_goal = true
	check(brain._next_waypoint(Vector3.ZERO) == brain._path[2] and brain._has_goal, "at one corner of its route it goes on to the next")
	brain._path[1].y = 4.0
	brain._path_i = 1
	brain._next_waypoint(Vector3.ZERO)
	check(not brain._has_goal, "one storey below it, it looks for another way")
	server.map = null
	server.free()


## Every registered map, each in a world of its own: it must bake a navmesh,
## give both teams spawns that stand on it, and let a bot walk from one base
## to the other and to every hotspot.
const ONLY_SEEN := 1 << 10

func _test_maps() -> void:
	print("maps")
	var only := CmdArgs.get_string("maps", "") # --maps=<name>,<name> for just those
	for map_name: String in MapDB.MAPS.keys():
		if only != "" and not only.split(",").has(map_name):
			continue
		var world := SubViewport.new()
		world.own_world_3d = true
		world.size = Vector2i(16, 16)
		root.add_child(world)
		var map := MapDB.instantiate(map_name)
		var blocks := map as BlockoutMap
		if blocks:
			blocks.visual = true # what it draws is tested too
			blocks.merged = false
		world.add_child(map)
		# What is only there to be seen can hide a face as well.
		for body: StaticBody3D in map.find_children("*", "StaticBody3D", true, false):
			if body.collision_layer == 0:
				body.collision_layer = ONLY_SEEN
		for i in 4:
			await physics_frame
		check(MapDB.TITLES.has(map_name), "%s: has a title for the map picker" % map_name)
		check(map.nav_polygon_count() > 20, "%s: navmesh baked (%d polygons)" % [map_name, map.nav_polygon_count()])
		check(map.spawns[0].size() >= 4 and map.spawns[1].size() >= 4, "%s: both teams have spawns (%d and %d)" % [map_name, map.spawns[0].size(), map.spawns[1].size()])
		var off := 0
		var buried := 0
		var space := map.get_world_3d().direct_space_state
		var body := CapsuleShape3D.new()
		body.radius = PlayerMotor.RADIUS
		body.height = PlayerMotor.STAND_HEIGHT
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = body
		query.collision_mask = MoveProbe.WORLD_MASK
		for team in 2:
			for sp in map.spawns[team]:
				var at: Vector3 = sp[0]
				if map.closest_nav_point(at).distance_to(at) > 1.0:
					off += 1
				query.transform = Transform3D(Basis.IDENTITY, at + Vector3(0.0, PlayerMotor.STAND_HEIGHT * 0.5 + 0.05, 0.0))
				if not space.intersect_shape(query, 1).is_empty():
					buried += 1
		check(off == 0, "%s: every spawn sits on the navmesh (%d off it)" % [map_name, off])
		check(buried == 0, "%s: no spawn is inside something solid (%d are)" % [map_name, buried])
		if map.spawns[0].is_empty() or map.spawns[1].is_empty():
			world.queue_free()
			continue
		var from: Vector3 = map.spawns[0][0][0]
		var to: Vector3 = map.spawns[1][0][0]
		var path := map.find_path(from, to)
		check(path.size() >= 2 and path[path.size() - 1].distance_to(to) < 1.5, "%s: a path runs from base to base (%d points)" % [map_name, path.size()])
		var unreachable := 0
		for h in map.hotspots:
			var route := map.find_path(from, h)
			if route.size() < 2 or route[route.size() - 1].distance_to(h) > 2.0:
				unreachable += 1
				print("          ", h)
		check(unreachable == 0, "%s: every hotspot can be walked to (%d of %d cannot)" % [map_name, unreachable, map.hotspots.size()])
		_check_size(map_name, map)
		if blocks:
			_check_materials(map_name, blocks)
		_check_routes(map_name, map)
		_check_places(map_name, map)
		if map is KitMap:
			_check_doorways(map_name, map)
		if blocks:
			_check_beside_stairs(map_name, blocks)
			_check_railings(map_name, blocks)
			_check_faces(map_name, blocks)
			_check_merging(map_name, blocks)
			_check_flicker(map_name, blocks)
			await _check_stairs(map_name, blocks, world)
		await _check_ladders(map_name, map, world)
		await _check_windows(map_name, map, world)
		world.queue_free()
		await physics_frame


## No map is smaller than the owner wants them, and what it says it covers is
## covered: there is floor to walk on in most of it, and none outside.
const LEAST_AREA := 75000.0

func _check_size(map_name: String, map: MapBase) -> void:
	var mesh := map._nav_region.navigation_mesh
	var verts := mesh.get_vertices()
	var floors := {}
	var outside := 0
	for p in mesh.get_polygon_count():
		var poly := mesh.get_polygon(p)
		var from := Vector2(INF, INF)
		var to := -from
		for i in poly:
			from = from.min(Vector2(verts[i].x, verts[i].z))
			to = to.max(Vector2(verts[i].x, verts[i].z))
			outside += int(not map.area.grow(1.0).has_point(Vector2(verts[i].x, verts[i].z)))
		# In squares of 4 m, one on top of another counted once.
		for x in range(floori(from.x / 4.0), floori(to.x / 4.0) + 1):
			for z in range(floori(from.y / 4.0), floori(to.y / 4.0) + 1):
				floors[Vector2i(x, z)] = true
	var walked := floors.size() * 16.0
	check(map.area.get_area() >= LEAST_AREA, "%s: %.0f x %.0f m are %.0f m2, no less than %.0f" % [map_name, map.area.size.x, map.area.size.y, map.area.get_area(), LEAST_AREA])
	check(walked >= map.area.get_area() * 0.75 and outside == 0, "%s: and one can get to all parts of it (%.0f %%; %d corners of the floor are outside)" % [map_name, minf(walked / map.area.get_area() * 100.0, 100.0), outside])


## What things are made of can be told by looking at them: wood is brown, metal is
## black, dark grey or a strong colour, concrete is some other grey and always thick,
## and glass can be seen through.
func _check_materials(map_name: String, map: BlockoutMap) -> void:
	var wrong: Array[String] = []
	for paint: String in map._materials:
		if not map.palette.has(paint) or not map.made_of.has(paint):
			wrong.append("nobody has said what '%s' is" % paint)
			continue
		var shown: Color = (map.palette[paint] as Color).linear_to_srgb()
		var hue := shown.h * 360.0
		match int(map.made_of[paint]):
			Surface.WOOD:
				if hue < 14.0 or hue > 42.0 or shown.s < 0.3 or shown.v > 0.85:
					wrong.append("'%s' is wood and not brown" % paint)
			Surface.METAL:
				if shown.v > 0.36 and shown.s < 0.55 and not map.unlit.has(paint) and not paint.begins_with("auto_"):
					wrong.append("'%s' is metal and neither dark nor a strong colour" % paint)
			Surface.CONCRETE:
				if shown.s > 0.12 or shown.v < 0.4:
					wrong.append("'%s' is concrete and not grey" % paint)
			Surface.GLASS:
				if not paint.begins_with("auto_"):
					wrong.append("'%s' is paint, and glass is not painted" % paint)
	for paint: String in map.flight_colors:
		if map.made_of.get(paint, -1) == Surface.CONCRETE:
			wrong.append("stairs of concrete ('%s')" % paint)
	var solids := range(Surface.NAMES.size()).map(func(_m: int) -> int: return 0)
	for body: StaticBody3D in map.find_children("*", "StaticBody3D", true, false):
		if body is GlassPane:
			solids[Surface.GLASS] += 1
			if (body as GlassPane).tint.a > 0.8:
				wrong.append("a pane at %s nobody can see through" % body.position)
			continue
		if body.collision_layer & MoveProbe.WORLD_MASK == 0:
			continue
		if not body.has_meta(Surface.META):
			wrong.append("something of nothing at %s" % body.position)
			continue
		var many := body.get_shape_owners().size()
		for i in many:
			solids[Surface.of(body, i)] += 1
		if Surface.of(body) != Surface.CONCRETE:
			continue
		var shape := (body.get_child(0) as CollisionShape3D).shape
		if shape is BoxShape3D:
			var sides := [shape.size.x, shape.size.y, shape.size.z]
			sides.sort()
			if sides[0] < 0.199 or sides[1] < 0.295:
				wrong.append("thin concrete at %s, %s" % [body.position, shape.size])
	check(wrong.is_empty(), "%s: one can see what each thing is made of, and nothing thin is concrete (%d are wrong)" % [map_name, wrong.size()])
	for line in wrong.slice(0, 20):
		print("          ", line)
	print("          solids: %s" % ", ".join(range(solids.size()).filter(func(m: int) -> bool: return m != Surface.BODY).map(func(m: int) -> String: return "%d %s" % [solids[m], Surface.NAMES[m]])))


## From every place on the map one can walk to every other, and there is a floor
## under the way.
func _check_routes(map_name: String, map: MapBase) -> void:
	var places: Array[Vector3] = map.hotspots.duplicate()
	for side: Array in map.spawns:
		for i in range(0, side.size(), 4):
			places.append(side[i][0])
	var space := map.get_world_3d().direct_space_state
	var short := 0
	var points := 0
	var off := 0
	for a in places:
		for b in places:
			if a == b:
				continue
			var route := map.find_path(a, map.closest_nav_point(b))
			if route.is_empty() or route[-1].distance_to(b) > 2.0:
				short += 1
				continue
			for p in route:
				points += 1
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.1, p + Vector3.DOWN * 1.5, MoveProbe.WORLD_MASK)).is_empty():
					off += 1
	check(short == 0, "%s: from each of %d places one can walk to all the others (%d ways stop short)" % [map_name, places.size(), short])
	check(off * 200 <= points, "%s: the ways lie on the floor (%d of %d corners do not)" % [map_name, off, points])


## The places for points A, B and C and for the hill: each on open floor that
## can be walked to, with room in it, and about as far from one base as from the
## other in every round.
func _check_places(map_name: String, map: MapBase) -> void:
	var space := map.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = MoveProbe.WORLD_MASK
	var bases: Array[Vector3] = []
	for side: Array in map.spawns:
		var sum := Vector3.ZERO
		for sp: Array in side:
			sum += sp[0]
		bases.append(map.closest_nav_point(sum / side.size()))
	var bad: Array[String] = []
	var ways: Array = []
	for hill: bool in [false, true]:
		var mode := GameMode.HILL if hill else GameMode.POINT
		var spots := map.hill_spots if hill else map.point_spots
		for i in spots.size():
			var o := Objective.lay_out(mode, map, PackedInt32Array([i]))[0]
			var name := "%s %s" % ["hill" if hill else "point", o.pos]
			var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(o.pos + Vector3.UP * 0.3, o.pos + Vector3.DOWN, MoveProbe.WORLD_MASK))
			if under.is_empty() or absf(under.position.y - o.pos.y) > 0.15:
				bad.append(name + " is not on the floor")
			query.transform.origin = o.pos + Vector3.UP * 0.35
			if not space.intersect_shape(query, 1).is_empty():
				bad.append(name + " has its flare in something")
			var room := 0
			for x in range(-ceili(o.radius), ceili(o.radius) + 1):
				for z in range(-ceili(o.radius), ceili(o.radius) + 1):
					var at := o.pos + Vector3(x, 0.3, z)
					var walk := map.closest_nav_point(at)
					if o.has(o.pos + Vector3(x, 0.0, z)) and Vector2(walk.x - at.x, walk.z - at.z).length() < 0.45 and o.has(walk):
						room += 1
			if room < (70 if hill else 35):
				bad.append("%s has only %d m2" % [name, room])
			var way := [0.0, 0.0]
			for end in 2:
				var path := map.find_path(bases[end], map.closest_nav_point(o.pos))
				if path.is_empty() or path[-1].distance_to(o.pos) > 1.5:
					bad.append(name + " cannot be walked to")
				for j in range(1, path.size()):
					way[end] += path[j - 1].distance_to(path[j])
			if not hill:
				ways.append(way)
	# Range is for practice: the targets come in all over it.
	if map_name != "range":
		var near := INF
		for p in map.point_spots + map.hill_spots:
			near = minf(near, map.base_distance(p))
		check(near >= map.base_clearance(), "%s: no place to take within %.0f m of a spawn (nearest %.1f m)" % [map_name, map.base_clearance(), near])
	check(bad.is_empty(), "%s: %d places for points and %d for the hill, all on open floor%s" % [map_name, map.point_spots.size(), map.hill_spots.size(), "" if bad.is_empty() else " (%s)" % ", ".join(bad)])
	var worst := 0.0
	var used := {}
	for picks in map.point_draws():
		var sum := [0.0, 0.0]
		for i in picks:
			used[i] = true
			for end in 2:
				sum[end] += ways[i][end]
		worst = maxf(worst, absf(sum[0] - sum[1]) / (sum[0] + sum[1]))
	check(used.size() == map.point_spots.size() and worst < 0.25, "%s: %d ways to choose three of them, none much closer to one base (%.0f %% at worst)" % [map_name, map.point_draws().size(), worst * 100.0])


## Nothing stands in a doorway or right behind it: somebody a metre wide gets
## from the doorway to both sides, straight on or round a corner.
func _check_doorways(map_name: String, map: KitMap) -> void:
	const CELL := 0.1
	const BEYOND := 1.0 # how far on the other side counts as through
	var space := map.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = MoveProbe.WORLD_MASK
	var body := CapsuleShape3D.new()
	body.height = PlayerMotor.STAND_HEIGHT - PlayerMotor.STEP_HEIGHT - 0.04
	query.shape = body
	var blocked: Array[String] = []
	for door: Array in map.doorways:
		var sill: Vector3 = door[0]
		var half: float = door[1] * 0.5
		var along := Vector3.RIGHT if door[3] else Vector3.BACK
		var through := Vector3.BACK if door[3] else Vector3.RIGHT
		body.radius = minf(0.5, half - 0.03)
		var side := ceili((half + 1.5) / CELL)
		var deep := roundi((BEYOND + 0.4) / CELL)
		var open: Array[Vector2i] = []
		var seen := {}
		for i in range(-side, side + 1):
			if absf(i * CELL) < half:
				open.append(Vector2i(i, 0))
		var out := {}
		while not open.is_empty() and out.size() < 2:
			var at: Vector2i = open.pop_back()
			if seen.has(at) or absi(at.x) > side or absi(at.y) > deep:
				continue
			seen[at] = true
			# The floor may rise towards the door or behind it, in steps.
			var here := sill + along * at.x * CELL + through * at.y * CELL
			var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(here + Vector3.UP * 1.2, here, MoveProbe.WORLD_MASK))
			var up: float = 0.0 if ground.is_empty() else ground.position.y - sill.y
			if up > 0.45 and absf(ground.normal.y) > 0.999:
				continue # the top of something, not a slope
			query.transform = Transform3D(Basis.IDENTITY, here + Vector3.UP * (up + PlayerMotor.STEP_HEIGHT + 0.02 + body.height * 0.5))
			if not space.intersect_shape(query, 1).is_empty():
				continue
			var far := absf(at.y * CELL)
			if far >= BEYOND or (far > body.radius and absf(at.x * CELL) > half + body.radius):
				out[signi(at.y)] = true
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				open.append(at + step)
		if out.size() < 2:
			blocked.append("%s, %.1f m wide" % [sill, door[1]])
	check(blocked.is_empty(), "%s: nothing stands in the way in any of %d doorways (%d have something)" % [map_name, map.doorways.size(), blocked.size()])
	for line in blocked:
		print("          ", line)


## Stairs and ramps that run along a wall or a rail go right up to it.
func _check_beside_stairs(map_name: String, map: BlockoutMap) -> void:
	const INSIDE := 0.1
	var space := map.get_world_3d().direct_space_state
	var gaps: Array[String] = []
	for slope: Array in map.slopes:
		var way := Vector3(slope[1].x - slope[0].x, 0.0, slope[1].z - slope[0].z)
		if absf(slope[1].y - slope[0].y) < 0.5 or slope[2] < 0.7:
			continue
		var across := Vector3.UP.cross(way.normalized())
		for side: float in [1.0, -1.0]:
			var beside := 0
			var widest := 0.0
			for t: float in [0.1, 0.25, 0.4, 0.55, 0.7, 0.85]:
				var from: Vector3 = slope[0].lerp(slope[1], t) + across * side * (slope[2] * 0.5 - INSIDE) + Vector3.UP * 0.6
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + across * side * (INSIDE + 0.6), MoveProbe.WORLD_MASK))
				if not hit.is_empty():
					beside += 1
					widest = maxf(widest, hit.position.distance_to(from) - INSIDE)
			if beside >= 4 and widest > 0.05:
				gaps.append("%s to %s: %.2f m on the %s side" % [slope[0], slope[1], widest, across * side])
	check(gaps.is_empty(), "%s: no gap between a slope and the wall beside it (%d have one)" % [map_name, gaps.size()])
	for line in gaps:
		print("          ", line)


## Stairs with a rail down one side have it on the side one could fall off, not in
## the wall on the other, where its ends would stick out.
func _check_railings(map_name: String, map: BlockoutMap) -> void:
	const PLACES := 9
	var space := map.get_world_3d().direct_space_state
	var railed := func(at: Vector3) -> bool:
		return map.railings.any(func(r: Array) -> bool:
			return [at, map.counterpart(at)].any(func(p: Vector3) -> bool: return Geometry3D.get_closest_point_to_segment(p, r[0], r[1]).distance_to(p) < 0.25))
	var wrong: Array[String] = []
	var one_sided := 0
	for slope: Array in map.slopes:
		var way := Vector3(slope[1].x - slope[0].x, 0.0, slope[1].z - slope[0].z).normalized()
		if slope[1].y - slope[0].y < 1.0:
			continue
		var has := [0, 0]
		var falls := [0, 0]
		for side in 2:
			var out := Vector3.UP.cross(way) * (1.0 if side == 0 else -1.0)
			for i in PLACES:
				var at: Vector3 = slope[0].lerp(slope[1], 0.1 + 0.8 * i / (PLACES - 1.0)) + out * slope[2] * 0.5
				if railed.call(at + out * 0.06):
					has[side] += 1
					continue
				var beyond := at + out * 0.5 + Vector3.UP * 0.5
				var shut := [0.3, 0.6, 0.9].any(func(h: float) -> bool:
					return not space.intersect_ray(PhysicsRayQueryParameters3D.create(at - out * 0.1 + Vector3.UP * h, at + out * 0.6 + Vector3.UP * h, MoveProbe.WORLD_MASK)).is_empty())
				if not shut and space.intersect_ray(PhysicsRayQueryParameters3D.create(beyond, beyond + Vector3.DOWN * 1.5, MoveProbe.WORLD_MASK)).is_empty():
					falls[side] += 1
		for side in 2:
			if has[side] > PLACES / 2 and has[1 - side] == 0:
				one_sided += 1
				if falls[1 - side] > 2:
					wrong.append("%s to %s" % [slope[0], slope[1]])
	check(wrong.is_empty(), "%s: %d stairs have a rail down one side only, and it is the open one (%d have not)" % [map_name, one_sided, wrong.size()])
	for line in wrong:
		print("          ", line)


## No two blocks of different colours are drawn with a face in the same place,
## where they would flicker, and what is left out could not be seen.
func _check_faces(map_name: String, map: BlockoutMap) -> void:
	var facing := {}
	var drawn := map._drawn.size()
	var left_out := 0
	var missed: Array[String] = []
	var space := map.get_world_3d().direct_space_state
	var point := PhysicsPointQueryParameters3D.new()
	point.collision_mask = MoveProbe.WORLD_MASK | ONLY_SEEN
	for b in drawn:
		var mi := map._drawn[b]
		var xf := mi.global_transform
		for axis in 3:
			var u := xf.basis[(axis + 1) % 3] * 0.5
			var v := xf.basis[(axis + 2) % 3] * 0.5
			for end: float in [-0.5, 0.5]:
				var centre := xf.origin + xf.basis[axis] * end
				var n := xf.basis[axis].normalized() * signf(end)
				if map._unseen.get(b, 0) & (1 << (axis * 2 + (1 if end > 0.0 else 0))):
					left_out += 1
					for i in 9:
						point.position = centre + n * 0.01 + u * 0.98 * (i % 3 - 1) + v * 0.98 * (i / 3 - 1)
						point.exclude = [(mi.get_parent() as StaticBody3D).get_rid()]
						if not space.intersect_point(point, 4).any(func(hit: Dictionary) -> bool: return not hit.collider is GlassPane):
							missed.append(str(point.position))
					continue
				var key := Vector3i((n * 500.0 + Vector3.ONE * 0.3).round())
				if not facing.has(key):
					facing[key] = []
				facing[key].append([n.dot(centre), centre, u, v, mi.material_override])
	var same: Array[String] = []
	for faces: Array in facing.values():
		faces.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for i in faces.size():
			var a: Array = faces[i]
			for j in range(i + 1, faces.size()):
				var b: Array = faces[j]
				if b[0] - a[0] > 0.004:
					break
				if a[4] != b[4] and BlockoutMap.faces_overlap(a[1], a[2], a[3], b[1], b[2], b[3]):
					same.append("%s and %s" % [a[1], b[1]])
	check(drawn > 0 and same.is_empty(), "%s: no two of its %d blocks flicker into each other (%d places)" % [map_name, drawn, same.size()])
	for line in same.slice(0, 8):
		print("          ", line)
	check(missed.is_empty(), "%s: the %d faces it leaves out are all right behind another block (%d places are not)" % [map_name, left_out, missed.size()])
	for line in missed.slice(0, 8):
		print("          ", line)


## Of all there is to see, terrain, markings and small parts included: nothing lies in
## the very same place as something of another colour and looks the same way, where it
## would flicker. What nobody can get to see does not count, nor do specks. In metres.
const FLICKERS := 0.001
const SPECK := 0.01

func _check_flicker(map_name: String, map: BlockoutMap) -> void:
	# About where each triangle is and which way it looks -> [box, corners, colour, normal].
	var planes := {}
	for mi: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
		var arrays := mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = mi.global_transform * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var colors := PackedColorArray() if arrays[Mesh.ARRAY_COLOR] == null else arrays[Mesh.ARRAY_COLOR] as PackedColorArray
		var order := PackedInt32Array(range(verts.size())) if arrays[Mesh.ARRAY_INDEX] == null else arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
		var own := mi.material_override.get_instance_id() if mi.material_override != null else 0
		for i in range(0, order.size(), 3):
			var a := verts[order[i]]
			var b := verts[order[i + 1]]
			var c := verts[order[i + 2]]
			var n := (c - a).cross(b - a)
			if n.length() < SPECK:
				continue
			n = n.normalized()
			var tri := [AABB(a, Vector3.ZERO).expand(b).expand(c), [a, b, c], colors[order[i]].to_rgba32() if not colors.is_empty() else own, n]
			# In two layers, so that two that are next to each other meet in one of them.
			for half in 2:
				var key := [Vector3i((n * 200.0).round()), floori(n.dot(a) / 0.05 + half * 0.5), half]
				if not planes.has(key):
					planes[key] = []
				planes[key].append(tri)
	var space := map.get_world_3d().direct_space_state
	var point := PhysicsPointQueryParameters3D.new()
	point.collision_mask = MoveProbe.WORLD_MASK | ONLY_SEEN
	var found := {}
	for tris: Array in planes.values():
		if tris.size() < 2:
			continue
		var n: Vector3 = tris[0][3]
		var along := 2 if absf(n.x) > 0.7 else 0
		tris.sort_custom(func(a: Array, b: Array) -> bool: return a[0].position[along] < b[0].position[along])
		for i in tris.size():
			var a: Array = tris[i]
			var end: float = (a[0] as AABB).end[along]
			for j in range(i + 1, tris.size()):
				var b: Array = tris[j]
				if b[0].position[along] >= end:
					break
				if a[2] == b[2] or not (a[0] as AABB).grow(FLICKERS).intersects(b[0]):
					continue
				# From a corner of the one, because a plane is not exact that far out.
				n = a[3]
				var from: Vector3 = a[1][0]
				var u := n.cross(Vector3.RIGHT if absf(n.x) < 0.7 else Vector3.UP).normalized()
				var v := n.cross(u)
				var flat: Array[PackedVector2Array] = []
				for tri: Array in [a, b]:
					flat.append(PackedVector2Array((tri[1] as Array).map(func(p: Vector3) -> Vector2: return Vector2((p - from).dot(u), (p - from).dot(v)))))
				for both in Geometry2D.intersect_polygons(flat[0], flat[1]):
					var area := 0.0
					var mid := Vector2.ZERO
					for k in both.size():
						area += both[k].cross(both[(k + 1) % both.size()]) * 0.5
						mid += both[k] / both.size()
					var at := from + u * mid.x + v * mid.y
					if absf(area) < SPECK or absf((b[3] as Vector3).dot(at - b[1][0])) > FLICKERS:
						continue
					at += n * 0.02
					point.position = at
					if not space.intersect_point(point, 1).is_empty() or not space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + n * 0.1, point.collision_mask)).is_empty():
						continue
					# Nor has anybody ever seen the underside of what lies on the ground.
					if n.y < -0.9:
						var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + n * 40.0, MoveProbe.WORLD_MASK))
						if under.is_empty() or at.distance_to(under.position) < 0.5:
							continue
					found[at.snappedf(0.05)] = absf(area)
	var places := found.keys()
	places.sort_custom(func(a: Vector3, b: Vector3) -> bool: return found[a] > found[b])
	check(places.is_empty(), "%s: nothing one can see flickers into something else (%d places)" % [map_name, places.size()])
	for at: Vector3 in places.slice(0, 12):
		print("           %.2f m2 at %s" % [found[at], at])


## Put together into a few meshes, the map is made of the same triangles in the
## same places, except those that are left out.
func _check_merging(map_name: String, map: BlockoutMap) -> void:
	# [pieces, triangles, everything's bounds]
	var drawn := func() -> Array:
		var out := [0, 0, AABB()]
		for mi: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
			var arrays := mi.mesh.surface_get_arrays(0)
			var corners: int = arrays[Mesh.ARRAY_VERTEX].size() if arrays[Mesh.ARRAY_INDEX] == null else arrays[Mesh.ARRAY_INDEX].size()
			var box := mi.global_transform * mi.get_aabb()
			out[2] = box if out[0] == 0 else (out[2] as AABB).merge(box)
			out[0] += 1
			out[1] += corners / 3
		return out
	var solid := map.find_children("*", "CollisionShape3D", true, false).size()
	var unseen := 0
	for bits: int in map._unseen.values():
		for face in 6:
			unseen += 1 if bits & (1 << face) else 0
	var before: Array = drawn.call()
	map.merged = true
	map.finish_drawing()
	var after: Array = drawn.call()
	check(after[0] * 2 < before[0], "%s: put together, there is far less to draw one by one (%d pieces, then %d)" % [map_name, before[0], after[0]])
	var apart := maxf((before[2].position - after[2].position).length(), (before[2].end - after[2].end).length())
	check(before[1] - unseen * 2 == after[1] and apart < 0.021, "%s: and it is the same map (%d triangles, less %d that nobody sees, is %d; bounds %.3f m apart)" % [map_name, before[1], unseen * 2, after[1], apart])
	check(solid == map.find_children("*", "CollisionShape3D", true, false).size(), "%s: with everything as solid as before" % map_name)
	# Godot draws the side of a triangle its corners go round clockwise on.
	var inside_out := 0
	for mi: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
		if not mi.mesh is ArrayMesh or mi.has_meta(&"two_sided"):
			continue
		var parts := mi.mesh.surface_get_arrays(0)
		var at: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
		var out: PackedVector3Array = parts[Mesh.ARRAY_NORMAL]
		var corners: PackedInt32Array = parts[Mesh.ARRAY_INDEX]
		for i in range(0, corners.size(), 3):
			var a := at[corners[i]]
			if (at[corners[i + 2]] - a).cross(at[corners[i + 1]] - a).dot(out[corners[i]]) <= 0.0:
				inside_out += 1
				if inside_out < 5:
					print("          ", a, " ", at[corners[i + 1]], " ", at[corners[i + 2]])
	check(inside_out == 0, "%s: every triangle is drawn from the outside (%d are not)" % [map_name, inside_out])


## Every flight of stairs can be walked, up and down, the way a bot would: along
## the navmesh and without a jump. Neither end may be blocked by its own rail.
func _check_stairs(map_name: String, map: BlockoutMap, world: Node) -> void:
	if map.slopes.is_empty():
		return
	var probe := MoveProbe.new()
	world.add_child(probe)
	await physics_frame
	# Straight up and straight down every slope, in the middle and close along
	# either edge, and half a metre on to the floor at the end. On one as wide as
	# a road there may be something parked at the edge.
	var blocked: Array[String] = []
	var walked := 0
	for slope: Array in map.slopes:
		var way := Vector3(slope[1].x - slope[0].x, 0.0, slope[1].z - slope[0].z).normalized()
		if absf(slope[1].y - slope[0].y) < 0.1:
			continue
		var across := Vector3.UP.cross(way)
		var edge: float = slope[2] * 0.5 - PlayerMotor.RADIUS - 0.04
		for off: float in ([0.0, edge, -edge] if slope[2] < 4.1 else [0.0]):
			for up: bool in [true, false]:
				var start: Vector3 = (slope[0].lerp(slope[1], 0.08) if up else slope[1].lerp(slope[0], 0.08)) + across * off
				var goal: Vector3 = (slope[1] + way * 0.5 if up else slope[0] - way * 0.5) + across * off
				var st := make_state(start + Vector3(0.0, 0.1, 0.0))
				var to := goal - start
				st.yaw = atan2(-to.x, -to.z)
				var line := Vector2(to.x, to.z).normalized()
				var aside := 0.0
				var ticks := 0
				walked += 1
				while ticks < 600 and Vector2(goal.x - st.pos.x, goal.z - st.pos.z).dot(line) > 0.05:
					PlayerSim.step(st, make_cmd(st, 127), probe, DT, 0, [])
					aside = maxf(aside, absf(Vector2(st.pos.x - start.x, st.pos.z - start.z).cross(line)))
					ticks += 1
				if ticks >= 600 or aside > 0.1 or st.pos.y < goal.y - 0.3:
					blocked.append("%s to %s, %.2f m off the middle, %s: got to %s, %.2f m aside" % [slope[0], slope[1], off, "up" if up else "down", st.pos, aside])
	check(blocked.is_empty(), "%s: all %d slopes can be walked straight up and down, in the middle and along both edges (%d of %d times not)" % [map_name, map.slopes.size(), blocked.size(), walked])
	for line in blocked:
		print("          ", line)
	if map.flights.is_empty():
		return
	var bad: Array[String] = []
	var ways := 0
	for flight: Array in map.flights:
		var bottom: Vector3 = flight[0]
		var top: Vector3 = flight[1]
		var way := Vector3(top.x - bottom.x, 0.0, top.z - bottom.z).normalized()
		var length := bottom.distance_to(top)
		var foot := map.closest_nav_point(bottom - way * 0.6)
		var head := map.closest_nav_point(top + way * 0.6)
		if foot.distance_to(bottom) > 1.3 or head.distance_to(top) > 1.3:
			bad.append("%s: nowhere to stand at one end (%s, %s)" % [bottom, foot, head])
			continue
		var walks: Array = [[foot, head, length + 5.0], [head, foot, length + 5.0]]
		# To either end from the floor round about, and back off it.
		for end: Vector3 in [foot, head]:
			var tried := {}
			for i in 32:
				var out := Vector3(1.6 + 1.4 * (i % 2), 0.0, 0.0).rotated(Vector3.UP, TAU * i / 32.0)
				var near_by := map.closest_nav_point(end + out)
				if absf(near_by.y - end.y) > 0.15 or near_by.distance_to(end) < 0.8 or tried.has(near_by.snappedf(0.5)):
					continue
				tried[near_by.snappedf(0.5)] = true
				walks.append([near_by, end, 6.0])
				walks.append([end, near_by, 6.0])
		for walk: Array in walks:
			var path := map.find_path(walk[0], walk[1])
			var far := 0.0
			for i in range(1, path.size()):
				far += path[i - 1].distance_to(path[i])
			if far > walk[2] and walk[2] == 6.0:
				continue # the other side of something
			ways += 1
			var st := make_state(walk[0] + Vector3(0.0, 0.05, 0.0))
			var at := 1
			var ticks := 0
			while at < path.size() and ticks < 900:
				var to := path[at] - st.pos
				if Vector2(to.x, to.z).length() < 0.35:
					at += 1
					continue
				st.yaw = atan2(-to.x, -to.z)
				PlayerSim.step(st, make_cmd(st, 127), probe, DT, 0, [])
				ticks += 1
			if far > walk[2] or st.pos.distance_to(walk[1]) > 0.8:
				bad.append("%s to %s: a way of %.1f m, got to %s" % [walk[0], walk[1], far, st.pos])
	check(bad.is_empty(), "%s: all %d flights of stairs can be walked to, up, down and off (%d of %d ways cannot)" % [map_name, map.flights.size(), bad.size(), ways])
	for line in bad:
		print("          ", line)


## Every ladder can be climbed both ways, by walking at it and by a bot that has
## somewhere to be, and nothing sticks out in the way.
func _check_ladders(map_name: String, map: MapBase, world: Node) -> void:
	if map.ladders.is_empty():
		return
	var probe := MoveProbe.new()
	probe.ladders = map.ladders
	world.add_child(probe)
	await physics_frame
	var server := GameServer.new()
	server.map = map
	server.probe = probe
	var bad: Array[String] = []
	for l in map.ladders:
		var high := l.top - l.foot.y
		var limit := int((high / PlayerMotor.CLIMB_SPEED + 3.0) / DT)
		for off: float in [0.0, 0.35, -0.35]:
			for buttons: int in [0, InputCmd.SPRINT]:
				var st := make_state(l.foot + l.out * 1.1 + l.side() * off + Vector3(0.0, 0.05, 0.0), rad_to_deg(atan2(l.out.x, l.out.z)))
				var ticks := 0
				while ticks < limit and not (st.on_floor and st.pos.y > l.top - 0.1):
					PlayerSim.step(st, make_cmd(st, 127, 0, buttons), probe, DT, 0, [])
					ticks += 1
				if ticks >= limit or not near(st.pos.y, l.top, 0.15):
					bad.append("up %s, %.2f to the side%s: got to %s" % [l.foot, off, ", with sprint" if buttons else "", st.pos])
		for way: float in [1.0, -1.0]:
			# Over the edge face first, and backwards.
			var st := make_state(l.upper_end() + Vector3(0.0, 0.05, 0.0), rad_to_deg(atan2(-l.out.x * way, -l.out.z * way)))
			var held := false
			var ticks := 0
			while ticks < limit and not (st.on_floor and st.pos.y < l.foot.y + 0.1):
				PlayerSim.step(st, make_cmd(st, 127 * int(way)), probe, DT, 0, [])
				held = held or st.climbing
				ticks += 1
			if ticks >= limit or not held or not near(st.pos.y, l.foot.y, 0.15):
				bad.append("down %s, %s: got to %s, %s" % [l.foot, "forwards" if way > 0.0 else "backwards", st.pos, "holding on" if held else "falling"])
		for up: bool in [true, false]:
			var start := map.closest_nav_point(l.lower_end() + l.out * 0.8 if up else l.upper_end() - l.out * 0.5)
			var goal := map.closest_nav_point(l.upper_end() - l.out * 0.5 if up else l.lower_end() + l.out * 0.8)
			var bot := ServerPlayer.new()
			bot.pid = 1
			server.players[1] = bot
			PlayerSim.spawn(bot.state, start, 0.0, WeaponDB.primaries[0], WeaponDB.sidearms[0])
			var brain := BotBrain.new()
			brain.me = bot
			brain.server = server
			bot.brain = brain
			brain.on_spawn()
			brain._path = map.find_path(start, goal)
			brain._path_i = 1
			brain._has_goal = true
			brain._repath_tick = 1 << 30
			var far := 0.0
			for i in range(1, brain._path.size()):
				far += brain._path[i - 1].distance_to(brain._path[i])
			if far > high + 5.0:
				bad.append("%s: a bot takes %.0f m to go %s" % [l.foot, far, "up" if up else "down"])
				continue
			var ticks := 0
			var best := INF
			while ticks < limit + 240 and brain._has_goal and best > 1.0:
				PlayerSim.step(bot.state, brain.think(ticks), probe, DT, 1, [])
				best = minf(best, bot.state.pos.distance_to(goal))
				ticks += 1
			if best > 1.0:
				bad.append("%s: a bot going %s from %s to %s got to %s" % [l.foot, "up" if up else "down", start, goal, bot.state.pos])
	check(bad.is_empty(), "%s: all %d ladders can be climbed up and down, by bots too %s" % [map_name, map.ladders.size(), "" if bad.is_empty() else "(%d ways not)" % bad.size()])
	for line in bad:
		print("          ", line)
	server.map = null
	server.probe = null
	server.players.clear()
	server.free()


## Every window has glass thinner than its wall, and every one low and wide
## enough for a person can be vaulted from either side that has a floor.
func _check_windows(map_name: String, map: MapBase, world: Node) -> void:
	if map.panes.is_empty():
		return
	var probe := MoveProbe.new()
	world.add_child(probe)
	await physics_frame
	var thick := 0
	var loose := 0
	var tried := 0
	var stuck: Array[String] = []
	var escaped := 0
	var clip := PhysicsRayQueryParameters3D.new()
	clip.collision_mask = MapBase.CLIP_LAYER
	for pane in map.panes:
		if not pane.in_wall:
			continue
		var n := pane.normal()
		# The wall it sits in: feel for the sill just below the pane.
		var under := pane.position - Vector3(0.0, pane.size.y * 0.5 + 0.05, 0.0)
		var front := probe.ray(under + n * 0.6, under)
		var back := probe.ray(under - n * 0.6, under)
		if front.is_empty() or back.is_empty():
			loose += 1
		elif front.position.distance_to(back.position) < pane.size.z * 2.0:
			thick += 1
		if pane.width() < 0.75 or pane.size.y < PlayerMotor.CROUCH_HEIGHT + 0.03:
			continue
		for side: float in [1.0, -1.0]:
			var at := pane.position + n * side * 0.85
			var ground := probe.ray(at, at - Vector3(0.0, 4.0, 0.0))
			if ground.is_empty():
				continue
			var sill: float = pane.position.y - pane.size.y * 0.5 - ground.position.y
			if sill < PlayerMotor.LEDGE_MIN or sill > PlayerMotor.LEDGE_MAX:
				continue
			for off: float in [0.0, 0.4]:
				var from: Vector3 = ground.position + pane.along() * off + Vector3(0.0, 0.01, 0.0)
				if probe.cast(from, Vector3(0.0, 0.05, 0.0), false):
					continue # furniture in the way of standing here
				var facing := -n * side
				var st := make_state(from, rad_to_deg(atan2(-facing.x, -facing.z)))
				var r := _go_over(st, probe, 4, 0, 45)
				# An outside window of a map with nothing outside is closed off.
				clip.from = at
				clip.to = pane.position - n * side
				if not map.get_world_3d().direct_space_state.intersect_ray(clip).is_empty():
					escaped += 1 if (st.pos - pane.position).dot(facing) > 0.0 else 0
					continue
				tried += 1
				if not r.vaulted or (st.pos - pane.position).dot(facing) < 0.3 or not r.replayed:
					stuck.append("%s side %d off %.1f sill %.2f -> %s %s" % [pane.position, side, off, sill, st.pos, r])
	check(loose == 0 and thick == 0, "%s: all %d panes sit on a sill thicker than the glass (%d do not)" % [map_name, map.panes.size(), loose + thick])
	check(stuck.is_empty(), "%s: windows can be vaulted from both sides (%d of %d tries failed)" % [map_name, stuck.size(), tried])
	check(escaped == 0, "%s: no window lets anyone out of the map" % map_name)
	for line in stuck.slice(0, 12):
		print("          ", line)


# ---------------------------------------------------------------- transport

## A real connection over the loopback device. ENet's own congestion throttle
## must be off at both ends, or it drops inputs and snapshots in long runs.
func _test_transport() -> void:
	print("transport")
	var port := 27990 + OS.get_process_id() % 9
	var host := NetTransport.new()
	var guest := NetTransport.new()
	root.add_child(host)
	root.add_child(guest)
	var joined := [0]
	var got := [0]
	host.peer_connected.connect(func(id: int) -> void: joined[0] = id)
	host.packet.connect(func(_from: int, _data: PackedByteArray) -> void: got[0] += 1)
	if host.host(port, 4) != OK or guest.join("127.0.0.1", port) != OK:
		check(false, "could not open a loopback connection on port %d" % port)
		return
	var up := [false]
	guest.connected.connect(func() -> void: up[0] = true)
	for i in 180:
		host.poll()
		guest.poll()
		if joined[0] != 0 and up[0]:
			break
		await physics_frame
	check(joined[0] != 0 and up[0], "a client connects over loopback")
	if joined[0] == 0 or not up[0]:
		return
	# Give the setting time to reach the other end, with traffic flowing.
	var sent := 0
	for i in 60:
		for k in 4:
			guest.send(NetTransport.SERVER_PEER, PackedByteArray([1, 2, 3, 4]), false)
			sent += 1
		guest.flush()
		host.poll()
		guest.poll()
		await physics_frame
	for i in 10:
		host.poll()
		await physics_frame
	var ends := [guest._peer.get_peer(NetTransport.SERVER_PEER), host._peer.get_peer(joined[0])]
	for link: ENetPacketPeer in ends:
		check(link.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE_DECELERATION) == 0, "the packet throttle can never fall")
		check(link.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE) == ENetPacketPeer.PACKET_THROTTLE_SCALE, "and it is fully open")
	check(got[0] == sent, "every unreliable packet arrives (%d of %d)" % [got[0], sent])
	check(host.silence(joined[0]) < 1.0, "the server knows how long ago it heard from somebody")
	var trip := host.round_trip(joined[0])
	check(Door.is_here(host.address(joined[0])) and trip.x > 0.0 and trip.x + trip.y < 150.0, "where they are, and how far away (%.0f ms, up to %.0f more)" % [trip.x, trip.y])
	host.sim_lag_ms = 40.0
	check(near(host.round_trip(joined[0]).x, trip.x + 80.0, 5.0), "with the lag it makes up itself")
	host.sim_lag_ms = 0.0
	# Hanging up on purpose.
	var lost := [0]
	var last := [PackedByteArray()]
	host.peer_disconnected.connect(func(_id: int) -> void: lost[0] += 1)
	host.packet.connect(func(from: int, data: PackedByteArray) -> void:
		last[0] = data
		host.drop(from))
	guest.leave(PackedByteArray([9]))
	for i in 20:
		host.poll()
		await physics_frame
	check(last[0] == PackedByteArray([9]) and lost[0] == 0 and not guest.is_active(), "a goodbye arrives, and is not taken for a lost connection")
	host.kick(joined[0]) # prints an engine error if it reaches ENet
	check(not host._heard.has(joined[0]), "and the place is free at once")
	# Falling silent, at either end.
	var wait := int(NetConfig.GIVE_UP_SECONDS * 1000.0)
	up[0] = false
	joined[0] = 0
	check(guest.join("127.0.0.1", port) == OK, "and can be taken again")
	for i in 180:
		host.poll()
		guest.poll()
		if joined[0] != 0 and up[0]:
			break
		await physics_frame
	host._heard[joined[0]] -= wait - 2000
	host.poll()
	check(lost[0] == 0 and host._heard.has(joined[0]), "two seconds short of the limit nobody is given up")
	host._heard[joined[0]] -= 2000
	host.poll()
	check(lost[0] == 1 and host._heard.is_empty(), "somebody silent for %d seconds is" % NetConfig.GIVE_UP_SECONDS)
	host.poll()
	check(lost[0] == 1, "once")
	guest.close()
	up[0] = false
	joined[0] = 0
	guest.join("127.0.0.1", port)
	for i in 180:
		host.poll()
		guest.poll()
		if joined[0] != 0 and up[0]:
			break
		await physics_frame
	var silent := [0.0]
	guest.disconnected.connect(func(secs: float) -> void: silent[0] = secs)
	guest._heard[NetTransport.SERVER_PEER] -= wait
	guest.poll()
	check(silent[0] >= NetConfig.GIVE_UP_SECONDS and not guest.is_active(), "and so is a silent server")
	check(GameClient.lost_text(silent[0]).contains("nothing came from the server for 15 seconds") and GameClient.lost_text(0.1).contains("server closed"), "the menu says which of them it was")
	host.close()
	guest.queue_free()
	host.queue_free()
