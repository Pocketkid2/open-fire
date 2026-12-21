class_name GameClient
extends Node3D
## A player's view of a match.
##
## The three jobs that make a networked shooter feel local:
##
##   Prediction      Your own inputs are simulated immediately with the same code
##                   the server runs, so movement and firing never wait on the
##                   network.
##   Reconciliation  Each snapshot says which input the server has processed and
##                   the state it reached. If that differs from what was
##                   predicted, rewind to the server's state and replay the
##                   inputs sent since.
##   Interpolation   Everyone else is drawn a few ticks in the past, blended
##                   between real snapshots, so they move smoothly however
##                   packets arrive. The client tells the server how far back
##                   that was, and the server rewinds targets to match when it
##                   checks your shots.

signal joined
signal failed(reason: String)
signal closed(reason: String)

const DT := NetConfig.TICK_DT
const TICK_RATE := NetConfig.TICK_RATE
const CONNECT_TIMEOUT := 8.0
const MAX_PENDING := 90
const STEP_LENGTH := 2.3

# --- configuration, set before the node enters the tree
var address := "127.0.0.1"
var port := NetConfig.DEFAULT_PORT
var player_name := "Player"
var want_primary := 255
var use_autopilot := false
var autopilot_mode := ""
var net_lag_ms := 0.0
var net_jitter_ms := 0.0
var net_loss := 0.0

# --- world
var transport: NetTransport
var map: MapBase
var probe: MoveProbe
var input: ClientInput
var view: ViewRig
var hud: Hud
var fx: Fx
var sfx: Sfx

# --- match state
var in_game := false
var my_pid := -1
var my_team := 0
var players: Dictionary = {} # pid -> ClientPlayer, including this client
var phase := Protocol.PHASE_PLAYING
var scores: Array[int] = [0, 0]
var time_left := 0
var killed_by := ""
## Who eliminated the local player and how, for the view of them that plays
## until the respawn. killer_pid is -1 when there is nobody to show.
var killer_pid := -1
var killed_with := 0
var killed_headshot := false
var respawn_at := 0.0

# --- prediction
var state := PlayerState.new()
var prev_state := PlayerState.new()
## Offset added to the camera after a correction and faded out, so a rewind is
## seen as a brief glide instead of a snap.
var smooth_offset := Vector3.ZERO

# --- timing
var server_tick := 0.0 ## estimate of the newest tick we have heard about
var render_tick := 0.0 ## the tick remote players are drawn at
var ping_ms := 0.0

# --- stats, for the F3 overlay and automated tests
var stat_ticks := 0
var stat_snapshots := 0
var stat_corrections := 0
var stat_correction_max := 0.0
var stat_correction_sum := 0.0
var stat_shots := 0
var stat_hits := 0
var stat_headshots := 0
var stat_kills := 0
var stat_deaths := 0
var stat_pending_max := 0
var stat_distance := 0.0
var stat_frames := 0
var stat_frame_time := 0.0
var stat_frame_max := 0.0

var _seq := 0
var _pending: Array[InputCmd] = []
var _predicted: Dictionary = {} # seq -> PlayerState reached after that command
var _srv := PlayerState.new()
var _srv_ack := -1
var _srv_fresh := false
var _last_snap_tick := -1
var _last_snap_usec := 0
var _have_time := false
var _shots: Array = []
var _scratch: Array = []
var _connect_time := 0.0
var _ping_timer := 0.0
var _step_acc := 0.0
var _closed := false
var _snap_rate := 0.0
var _snap_count := 0
var _rate_timer := 0.0
var _bytes_in_last := 0
var _kbps_in := 0.0


func _ready() -> void:
	WeaponDB.load_all()
	transport = NetTransport.new()
	transport.sim_lag_ms = net_lag_ms
	transport.sim_jitter_ms = net_jitter_ms
	transport.sim_loss = net_loss
	add_child(transport)
	transport.connected.connect(_on_connected)
	transport.connection_failed.connect(func() -> void: _fail("Could not reach %s:%d." % [address, port]))
	transport.disconnected.connect(func() -> void: _close("Lost connection to the server."))
	transport.packet.connect(_on_packet)
	var err := transport.join(address, port)
	if err != OK:
		_fail.call_deferred("Could not start a connection to %s:%d." % [address, port])


func leave() -> void:
	_closed = true
	in_game = false
	if transport:
		transport.close()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _fail(reason: String) -> void:
	if _closed:
		return
	_closed = true
	transport.close()
	failed.emit(reason)


func _close(reason: String) -> void:
	if _closed:
		return
	_closed = true
	in_game = false
	transport.close()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	closed.emit(reason)


func _on_connected() -> void:
	var w := Protocol.writer(Protocol.C_HELLO)
	w.put_u16(NetConfig.PROTOCOL_VERSION)
	w.put_utf8_string(player_name)
	w.put_u8(want_primary)
	transport.send(NetTransport.SERVER_PEER, w.data_array, true)
	transport.flush()


# ------------------------------------------------------------------ frame

func _process(delta: float) -> void:
	if _closed:
		return
	transport.poll()
	if not in_game:
		_connect_time += delta
		if _connect_time > CONNECT_TIMEOUT:
			_fail("No answer from %s:%d." % [address, port])
		return

	stat_frames += 1
	stat_frame_time += delta
	if stat_frames > 30:
		stat_frame_max = maxf(stat_frame_max, delta)
		if delta > 0.03 and CmdArgs.has("hitch-log"):
			print("HITCH %.0f ms at frame %d t=%.2f shots=%d alive=%s" % [delta * 1000.0, stat_frames, stat_frame_time, stat_shots, state.alive])

	# Follow the server's clock: run forward locally, nudged towards what the
	# newest snapshot implies, so one late packet cannot jerk the timeline.
	server_tick += delta * TICK_RATE
	if _have_time:
		var target := _last_snap_tick + (Time.get_ticks_usec() - _last_snap_usec) / 1000000.0 * TICK_RATE
		var err := target - server_tick
		if absf(err) > 15.0:
			server_tick = target
		else:
			server_tick += err * minf(delta * 2.5, 1.0)
	render_tick = server_tick - NetConfig.INTERP_TICKS

	smooth_offset *= exp(-delta * 14.0)

	for p: ClientPlayer in players.values():
		if p.pid == my_pid:
			continue
		p.sample(render_tick)
		if p.model == null:
			continue
		if p.has_data:
			p.model.set_weapon(p.weapon)
			p.model.apply(delta, p.pos, p.vel, p.yaw, p.pitch, p.flags, p.crouch_t, p.alive)
			if p.alive and p.step_distance > STEP_LENGTH:
				p.step_distance = 0.0
				if p.flags & PlayerState.F_CROUCHED == 0:
					sfx.play_at(sfx.step_name(), p.pos, -9.0, randf_range(0.9, 1.1))
		else:
			p.model.visible = false

	if view:
		view.update(delta, Engine.get_physics_interpolation_fraction())
	if hud:
		hud.update(delta)

	_rate_timer += delta
	if _rate_timer >= 1.0:
		_snap_rate = _snap_count / _rate_timer
		_kbps_in = (transport.bytes_in - _bytes_in_last) / _rate_timer / 1024.0
		_bytes_in_last = transport.bytes_in
		_snap_count = 0
		_rate_timer = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not in_game or use_autopilot or hud == null:
		return
	if event.is_action_pressed("ui_cancel"):
		_set_paused(not hud.paused)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and not hud.paused and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# Clicking the window takes the mouse back (browsers and some window
		# managers release it on their own).
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _set_paused(p: bool) -> void:
	hud.set_paused(p)
	input.enabled = not p
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_CAPTURED


# ------------------------------------------------------------------ tick

func _physics_process(_delta: float) -> void:
	if not in_game or _closed:
		return
	transport.poll()
	if not in_game:
		return
	_reconcile()
	stat_ticks += 1

	_seq += 1
	var cmd := input.sample(_seq, maxf(render_tick, 0.0))
	prev_state.copy_from(state)
	_shots.clear()
	if phase == Protocol.PHASE_PLAYING:
		PlayerSim.step(state, cmd, probe, DT, my_pid, _shots)
		_pending.append(cmd)
		_predicted[cmd.seq] = state.clone()
		if _pending.size() > MAX_PENDING:
			_predicted.erase(_pending[0].seq)
			_pending.remove_at(0)
		stat_pending_max = maxi(stat_pending_max, _pending.size())
		_after_tick(cmd)
	else:
		_pending.append(cmd)
		if _pending.size() > NetConfig.INPUT_REDUNDANCY:
			_pending.remove_at(0)

	# Send the newest command plus a couple of older ones in case a packet is lost.
	var n := mini(_pending.size(), NetConfig.INPUT_REDUNDANCY)
	var w := Protocol.writer(Protocol.C_INPUT)
	w.put_u32(cmd.seq)
	w.put_u8(n)
	for i in n:
		_pending[_pending.size() - 1 - i].write(w)
	transport.send(NetTransport.SERVER_PEER, w.data_array, false)

	_ping_timer -= DT
	if _ping_timer <= 0.0:
		_ping_timer = 0.5
		var pw := Protocol.writer(Protocol.C_PING)
		pw.put_u32(Time.get_ticks_msec() & 0xFFFFFFFF)
		pw.put_u16(clampi(roundi(ping_ms), 0, 65535))
		transport.send(NetTransport.SERVER_PEER, pw.data_array, false)
	transport.flush()


## Compare the server's verdict with what we predicted; rewind and replay if they differ.
func _reconcile() -> void:
	if not _srv_fresh:
		return
	_srv_fresh = false
	while not _pending.is_empty() and _pending[0].seq <= _srv_ack:
		_pending.remove_at(0)
	var was: PlayerState = _predicted.get(_srv_ack)
	for key: int in _predicted.keys():
		if key <= _srv_ack:
			_predicted.erase(key)

	var respawned := _srv.spawn_count != state.spawn_count or _srv.alive != state.alive
	var died := state.alive and not _srv.alive
	var spawned := _srv.alive and (not state.alive or _srv.spawn_count != state.spawn_count)

	if was != null and not respawned and not was.mispredicted(_srv):
		# Prediction was right. Only take the things the server alone decides.
		state.health = _srv.health
		return

	var before := state.pos
	state.copy_from(_srv)
	for cmd in _pending:
		PlayerSim.step(state, cmd, probe, DT, my_pid, _scratch)
		_predicted[cmd.seq] = state.clone()
	_scratch.clear()

	if respawned or was == null:
		prev_state.copy_from(state)
		smooth_offset = Vector3.ZERO
		if spawned:
			_on_spawned()
		elif died:
			_on_died()
	else:
		var error := before.distance_to(state.pos)
		stat_corrections += 1
		stat_correction_sum += error
		stat_correction_max = maxf(stat_correction_max, error)
		if error < 3.0:
			smooth_offset += before - state.pos
			prev_state.pos += state.pos - before
		else:
			smooth_offset = Vector3.ZERO
			prev_state.copy_from(state)


func _on_spawned() -> void:
	input.face(state.yaw, 0.0)
	killed_by = ""
	killer_pid = -1
	_step_acc = 0.0
	if view:
		view.on_spawn()
		view.viewmodel.set_look(my_pid)
	if hud:
		hud.mark_loadout(state.wpn_a)
	sfx.play("equip", -6.0)


func _on_died() -> void:
	stat_deaths += 1
	respawn_at = Time.get_ticks_msec() / 1000.0 + float(GameServer.RESPAWN_TICKS) / TICK_RATE


## Sounds and weapon motion for the tick that was just predicted.
func _after_tick(cmd: InputCmd) -> void:
	var st := state
	var prev := prev_state
	if not st.alive:
		return
	stat_distance += Vector2(st.pos.x - prev.pos.x, st.pos.z - prev.pos.z).length()

	if not _shots.is_empty():
		stat_shots += 1
		var def := WeaponDB.get_def(_shots[0].weapon)
		input.kick(def, st.aim_t)
		var muzzle := st.eye_pos()
		if view:
			view.viewmodel.on_shot(st.aim_t)
			muzzle = view.viewmodel.muzzle_position()
		for ev: ShotEvent in _shots:
			fx.tracer(ev, my_pid, my_team, muzzle)
		sfx.play(sfx.shot_name(def.id), -3.0, randf_range(0.97, 1.03))
	elif (cmd.buttons & InputCmd.FIRE) != 0 and (prev.prev_buttons & InputCmd.FIRE) == 0 \
			and st.ammo() == 0 and st.reload_left <= 0.0:
		sfx.play("dry", -8.0)

	if prev.on_floor and not st.on_floor and st.vel.y > 3.0:
		sfx.play("jump", -12.0)
		if view:
			view.viewmodel.on_jump()
	elif not prev.on_floor and st.on_floor and prev.mantle_left <= 0.0:
		var speed := maxf(-prev.vel.y, 0.0)
		if speed > 2.0:
			sfx.play("land", clampf(-20.0 + speed * 1.4, -20.0, -4.0))
			if view:
				view.on_land(speed)
	if st.sliding and not prev.sliding:
		sfx.play("slide", -8.0)
	if st.mantle_left > 0.0 and prev.mantle_left <= 0.0:
		sfx.play("mantle", -8.0)
	if st.slot != prev.slot:
		sfx.play("equip", -6.0)

	# Reload sounds follow the same timeline the viewmodel animates to.
	if st.reload_left > 0.0:
		var def := WeaponDB.get_def(st.weapon_id())
		var p := 1.0 - st.reload_left / def.reload_time
		var p0 := 1.0 - prev.reload_left / def.reload_time if prev.reload_left > 0.0 else 0.0
		if p0 < 0.16 and p >= 0.16:
			sfx.play("mag_out", -8.0)
		if p0 < 0.66 and p >= 0.66:
			sfx.play("mag_in", -7.0)
		# Only a reload from empty has a round to chamber.
		if p0 < 0.86 and p >= 0.86 and WeaponSim.reload_chambers(st):
			sfx.play("bolt", -6.0)

	if st.on_floor and not st.sliding:
		_step_acc += Vector2(st.pos.x - prev.pos.x, st.pos.z - prev.pos.z).length()
		var stride := STEP_LENGTH * (1.2 if st.sprinting else 1.0)
		if _step_acc >= stride:
			_step_acc = 0.0
			sfx.play(sfx.step_name(), -22.0 if st.crouched else -14.0, randf_range(0.92, 1.08))


# ------------------------------------------------------------------ packets

func _on_packet(_peer: int, data: PackedByteArray) -> void:
	if data.is_empty():
		return
	var r := Protocol.reader(data)
	match r.get_u8():
		Protocol.S_WELCOME:
			_on_welcome(r)
		Protocol.S_REJECT:
			_fail(r.get_utf8_string())
		Protocol.S_SNAPSHOT:
			if in_game:
				_on_snapshot(r)
		Protocol.S_JOIN:
			_read_roster_entry(r)
		Protocol.S_LEAVE:
			_remove_player(r.get_u8())
		Protocol.S_SHOT:
			if in_game:
				_on_shot(r)
		Protocol.S_HIT:
			if in_game:
				_on_hit(r)
		Protocol.S_HURT:
			if in_game:
				var attacker := r.get_u8()
				var amount := r.get_u8()
				var from := Protocol.get_v3(r)
				if hud and attacker != Protocol.NO_PLAYER:
					hud.damage_from(from, amount)
				sfx.play("hurt", -5.0, randf_range(0.9, 1.1))
		Protocol.S_DEATH:
			if in_game:
				_on_death(r)
		Protocol.S_PONG:
			var sent := r.get_u32()
			var rtt := float((Time.get_ticks_msec() & 0xFFFFFFFF) - sent)
			if rtt >= 0.0 and rtt < 5000.0:
				ping_ms = rtt if ping_ms <= 0.0 else lerpf(ping_ms, rtt, 0.2)
		Protocol.S_SCORES:
			var n := r.get_u8()
			for i in n:
				var pid := r.get_u8()
				var kills := r.get_u16()
				var deaths := r.get_u16()
				var ping := r.get_u16()
				var p: ClientPlayer = players.get(pid)
				if p:
					p.kills = kills
					p.deaths = deaths
					p.ping = ping
		Protocol.S_ROUND:
			_on_round(r)


func _on_welcome(r: StreamPeerBuffer) -> void:
	if in_game:
		return
	var version := r.get_u16()
	if version != NetConfig.PROTOCOL_VERSION:
		_fail("Version mismatch with the server.")
		return
	my_pid = r.get_u8()
	var tick := r.get_u32()
	var map_name := r.get_utf8_string()
	server_tick = tick
	render_tick = tick

	map = MapDB.instantiate(map_name)
	add_child(map)
	probe = MoveProbe.new()
	add_child(probe)
	sfx = Sfx.new()
	add_child(sfx)
	fx = Fx.new()
	fx.client = self
	add_child(fx)
	input = ClientInput.new()
	add_child(input)
	if use_autopilot:
		input.autopilot = Autopilot.new()
		input.autopilot.client = self
		input.autopilot.stationary = autopilot_mode == "range"
		input.autopilot.rng.seed = hash(player_name)

	var n := r.get_u8()
	for i in n:
		_read_roster_entry(r)
	var me: ClientPlayer = players.get(my_pid)
	my_team = me.team if me else 0
	# Teammates get name tags; that needs our own team, known only now.
	for p: ClientPlayer in players.values():
		_refresh_tag(p)

	if MapBase.is_visual():
		view = ViewRig.new()
		view.client = self
		add_child(view)
		view.viewmodel.set_look(my_pid)
		hud = Hud.new()
		hud.client = self
		add_child(hud)
		if not use_autopilot:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_prewarm()
	in_game = true
	joined.emit()


## Draw one of everything in front of the camera for a moment, behind the join
## fade. The renderer compiles a shader the first time something needs it;
## without this the first shot, the first enemy in view and the first hit each
## cost a frame of 70 to 150 ms.
func _prewarm() -> void:
	const HOLD := 0.2
	# The cover outlasts the props by enough for the particle burst to finish.
	hud.cover(HOLD + 0.3)
	var rig := Node3D.new()
	view.camera.add_child(rig)
	rig.position = Vector3(0.0, -1.0, -6.0)
	for team in 2:
		var model := CharacterModel.new(team)
		rig.add_child(model)
		model.position.x = team * 1.4 - 0.7
		model.set_weapon(0)
		model.set_tag("Open Fire", true)
		model.flash()
	var glow := MeshInstance3D.new()
	var glow_mesh := BoxMesh.new()
	glow_mesh.size = Vector3(0.1, 0.1, 0.1)
	glow.mesh = glow_mesh
	glow.material_override = Viewmodel.flash_material()
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.position.y = 2.6
	rig.add_child(glow)
	# The effects are placed once the camera has moved to the player.
	await get_tree().process_frame
	await get_tree().process_frame
	if _closed or not is_instance_valid(rig):
		return
	fx.prewarm(rig.global_position + Vector3(0.0, 2.2, 0.0))
	await get_tree().create_timer(HOLD).timeout
	if _closed:
		return
	if is_instance_valid(rig):
		rig.queue_free()
	fx.end_prewarm()


func _read_roster_entry(r: StreamPeerBuffer) -> void:
	var pid := r.get_u8()
	var team := r.get_u8()
	var is_bot := r.get_u8() == 1
	var pname := r.get_utf8_string()
	var kills := r.get_u16()
	var deaths := r.get_u16()
	var p := _player(pid)
	p.name = pname
	p.is_bot = is_bot
	p.kills = kills
	p.deaths = deaths
	if p.team != team or (p.model == null and pid != my_pid):
		p.team = team
		_make_model(p)
	_refresh_tag(p)


func _player(pid: int) -> ClientPlayer:
	var p: ClientPlayer = players.get(pid)
	if p == null:
		p = ClientPlayer.new()
		p.pid = pid
		players[pid] = p
	return p


func _make_model(p: ClientPlayer) -> void:
	if p.model:
		p.model.queue_free()
		p.model = null
	if p.pid == my_pid or map == null or not MapBase.is_visual():
		return
	p.model = CharacterModel.new(p.team, p.pid)
	p.model.visible = false
	add_child(p.model)


func _refresh_tag(p: ClientPlayer) -> void:
	if p.model == null and p.pid != my_pid and map != null:
		_make_model(p)
	if p.model:
		p.model.set_tag(p.label(), p.team == my_team)


func _remove_player(pid: int) -> void:
	var p: ClientPlayer = players.get(pid)
	if p == null:
		return
	if p.model:
		p.model.queue_free()
	players.erase(pid)


func _on_snapshot(r: StreamPeerBuffer) -> void:
	var tick := r.get_u32()
	var ack := r.get_32()
	var new_phase := r.get_u8()
	var s0 := r.get_u16()
	var s1 := r.get_u16()
	var left := r.get_u16()
	if tick <= _last_snap_tick:
		return # out of order or duplicate
	_last_snap_tick = tick
	_last_snap_usec = Time.get_ticks_usec()
	if not _have_time:
		_have_time = true
		server_tick = tick
	stat_snapshots += 1
	_snap_count += 1
	phase = new_phase
	scores[0] = s0
	scores[1] = s1
	time_left = left

	_srv.read(r)
	_srv_ack = ack
	_srv_fresh = true

	var n := r.get_u8()
	for i in n:
		var pid := r.get_u8()
		var flags := r.get_u8()
		var pos := Protocol.get_v3(r)
		var vx := r.get_16() / 100.0
		var vy := r.get_16() / 100.0
		var vz := r.get_16() / 100.0
		var yaw := r.get_u16() / 65535.0 * TAU
		var pitch := r.get_8() / 127.0 * PI * 0.5
		var health := r.get_u8()
		var weapon := r.get_u8()
		var crouch := r.get_u8() / 255.0
		var aim := r.get_u8() / 255.0
		var spawn := r.get_u8()
		var p := _player(pid)
		if p.model == null and pid != my_pid:
			_make_model(p)
		p.health = health
		p.weapon = weapon
		p.push(tick, pos, Vector3(vx, vy, vz), yaw, pitch, flags, crouch, aim, spawn)


func _on_shot(r: StreamPeerBuffer) -> void:
	var pid := r.get_u8()
	var weapon := r.get_u8()
	var origin := Protocol.get_v3(r)
	var n := r.get_u8()
	var p: ClientPlayer = players.get(pid)
	if p == null or pid == my_pid:
		return
	var from := origin
	if p.model and p.model.visible:
		from = p.model.muzzle_position()
		p.model.flash()
	for i in n:
		var ev := ShotEvent.new()
		ev.origin = origin
		ev.dir = Protocol.get_dir(r)
		ev.weapon = weapon
		fx.tracer(ev, pid, p.team, from)
	sfx.play_at(sfx.shot_name(weapon), from, 2.0, randf_range(0.96, 1.04))


func _on_hit(r: StreamPeerBuffer) -> void:
	r.get_u8() # victim
	r.get_u8() # damage
	var zone := r.get_u8()
	var killed := r.get_u8() == 1
	stat_hits += 1
	if zone == Hitbox.ZONE_HEAD:
		stat_headshots += 1
	if hud:
		hud.hit_marker(zone == Hitbox.ZONE_HEAD, killed)
	if killed:
		sfx.play("kill", -5.0)
	else:
		sfx.play("headshot" if zone == Hitbox.ZONE_HEAD else "hit", -7.0)


func _on_death(r: StreamPeerBuffer) -> void:
	var victim_id := r.get_u8()
	var killer_id := r.get_u8()
	var weapon := r.get_u8()
	var headshot := r.get_u8() == 1
	var victim: ClientPlayer = players.get(victim_id)
	var killer: ClientPlayer = players.get(killer_id) if killer_id != Protocol.NO_PLAYER else null
	if victim == null:
		return
	if hud:
		hud.feed(killer, victim, weapon, headshot)
	victim.mark_dead()
	if killer_id == my_pid and victim_id != my_pid:
		stat_kills += 1
	if victim_id == my_pid:
		killed_by = killer.label() if killer else ""
		killer_pid = killer_id if killer != null and killer_id != my_pid else -1
		killed_with = weapon
		killed_headshot = headshot
		if view:
			var look := state.pos + Vector3(0.0, 0.0, -1.0)
			if killer_id == my_pid:
				look = state.pos
			elif killer:
				look = killer.pos
			view.on_death(look)


func _on_round(r: StreamPeerBuffer) -> void:
	var new_phase := r.get_u8()
	var winner := r.get_u8()
	var seconds := r.get_u16()
	phase = new_phase
	_pending.clear()
	_predicted.clear()
	smooth_offset = Vector3.ZERO
	if new_phase == Protocol.PHASE_INTERMISSION:
		sfx.play("round", -4.0)
		if hud:
			var title := "Draw"
			if winner != Protocol.NO_PLAYER:
				title = "%s wins" % NetConfig.TEAM_NAMES[winner]
				if winner == my_team:
					title = "Victory — " + title
			hud.banner(title, "Next round in %d seconds" % seconds, float(seconds))
	elif hud:
		hud.banner("Round start", "First to the score limit wins", 2.5)


func choose_primary(weapon_id: int) -> void:
	want_primary = weapon_id
	Settings.primary = WeaponDB.get_def(weapon_id).display_name
	var w := Protocol.writer(Protocol.C_LOADOUT)
	w.put_u8(weapon_id)
	transport.send(NetTransport.SERVER_PEER, w.data_array, true)


func debug_text() -> String:
	var avg := stat_correction_sum / maxi(stat_corrections, 1)
	return "ping %d ms   fps %d\nsnapshots %.0f/s   in %.1f KB/s\npending inputs %d   interp %.0f ms\ncorrections %d (avg %.3f m, max %.3f m)\nspeed %.1f m/s   %s" % [
		roundi(ping_ms), Engine.get_frames_per_second(), _snap_rate, _kbps_in, _pending.size(),
		NetConfig.INTERP_TICKS * DT * 1000.0, stat_corrections, avg, stat_correction_max,
		Vector2(state.vel.x, state.vel.z).length(), map.display_name if map else ""]


## One line of numbers for automated tests to parse.
func stats_line() -> String:
	return "CLIENT_STATS name=%s ticks=%d snapshots=%d corrections=%d corr_avg=%.4f corr_max=%.4f pending_max=%d shots=%d hits=%d headshots=%d kills=%d deaths=%d distance=%.1f ping=%.0f fps=%.0f worst_frame_ms=%.1f" % [
		player_name, stat_ticks, stat_snapshots, stat_corrections, stat_correction_sum / maxi(stat_corrections, 1),
		stat_correction_max, stat_pending_max, stat_shots, stat_hits, stat_headshots, stat_kills, stat_deaths, stat_distance, ping_ms,
		stat_frames / maxf(stat_frame_time, 0.001), stat_frame_max * 1000.0]
