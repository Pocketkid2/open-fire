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

## The version of the server, once it has turned us away for having another.
var server_build := ""
## Set if we are turned away for not knowing the server's password.
var wants_password := false

const DT := NetConfig.TICK_DT
const TICK_RATE := NetConfig.TICK_RATE
const CONNECT_TIMEOUT := 8.0
## Seconds without a word from the server after which the player is told.
const SILENCE_SHOWN := 3.0
const MAX_PENDING := 90
## Coming down slower than this makes no sound: jumps and vaults are silent from
## start to finish, and only a real drop is heard.
const PIN_HEARD := WeaponSim.PIN_TIME * 0.45 ## of pulling a pin, what is left when it clicks
const HEARD_LANDING := PlayerMotor.JUMP_SPEED + 0.5
## Metres the player covers with each step. The view, the gun in hand and the
## sound of the foot coming down all go by this.
const STEP_LENGTH := 2.3
## The same crawling.
const CRAWL_LENGTH := 0.8
const CLIMB_LENGTH := 0.9 ## three rungs
## In dB, on everything feet do, anybody's: steps, landings and slides. The one
## number to change for more or less of it.
const FEET := -6.0
## How loud somebody else's boots are, and yours: running, and the rest of the time.
const STEPS_HEARD: Array[float] = [-3.0, -6.5]
const OWN_STEPS: Array[float] = [-6.0, -9.0]
## Ticks to keep asking for room to lie down in before giving up.
const NO_ROOM_TICKS := 20
## Metres between others' footstep sounds: the same as one turn of the figure's legs,
## about two and a half steps a second at a run.
const FOOTFALL := 1.9
## Bodies lying about at once. The oldest sinks away when another falls.
const MAX_CORPSES := 8
## Hit sounds played for shots that land together.
const HIT_SOUNDS := 5
## Another kill within this many seconds of the last sounds a step higher.
const KILL_RUN := 4.0
## Somebody shot in mid-jump is still on the space bar: it asks for a spawn only
## this many seconds later.
const SPAWN_KEY_AFTER := 0.7
## Loss is measured over this many snapshots, about five seconds of them.
const LOSS_SNAPSHOTS := 150

# --- configuration, set before the node enters the tree
var address := "127.0.0.1"
var port := NetConfig.DEFAULT_PORT
var player_name := "Player"
## What was typed in to be let in, "" for nothing.
var password := ""
## Weapons and attachments asked for: [primary, mods, sidearm, mods]. A weapon
## of 255 lets the server choose.
var loadout := PackedInt32Array([255, 0, 255, 0, 255, 255])
## The side asked for on joining: 0, 1 or Protocol.ANY_TEAM.
var wish_team := Protocol.ANY_TEAM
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
var tags: NameTags
var marks: ObjectiveMarks
var tracker: BallisticsTracker
var shot_report: ShotReport = null ## only where somebody wants to know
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
var map_name := ""
## Votes for the next map, one count per map of MapDB.ballot(), and which of
## them is ours (-1 when we have not voted).
var votes := PackedInt32Array()
var my_vote := -1
## The same for the next GameMode.
var mode_votes := PackedInt32Array()
var my_mode_vote := -1
## What this round is about, the team score that ends it, and the points or the
## hill it is fought over.
var mode := GameMode.DEATHMATCH
var limit := 0
var objectives: Array[Objective] = []
var _picks := PackedInt32Array()
var _looks: Array[ObjectiveLook] = []
## Whether we have heard whose they are yet: before that it is no news.
var _objectives_known := false
## Whether we may kick and ban here, what the server last said about that, and
## whom it has banned: [key, name, day] of each.
var admin := false
var watching := -1 ## pid of whom we watch, as an admin, instead of playing
var admin_note := ""
var bans: Array[PackedStringArray] = []
var _asked := PackedByteArray()
var _word_tried := ""
var _keys: Array[String] = [] # passwords that are left to try
var _key := "" # the one we said hello with
## Enemies our side has spotted, by pid, with the time (in msec) at which the
## mark wears off, or 0 while somebody has them in view. And whether their side
## has spotted us.
var spotted := {}
var exposed := false
var killed_by := ""
var _noted := "nothing"
var _noted_msec := 0
## Who eliminated the local player and how, for the view of them that plays
## until the respawn. killer_pid is -1 when there is nobody to show.
var killer_pid := -1
var killed_with := 0
var killed_headshot := false
var killed_from := 0.0 ## metres; 0 when it was not a bullet
var respawn_at := 0.0
## Whether the server has been told to put us in, this once.
var spawn_asked := false
## Whether we have been in the field since joining. Until then the menu is up,
## and the view is from one of our spawn points: which map and side that was
## chosen for, and the ticks until it is (a new map takes one to be solid).
var entered := false
## The wait after a death ran out and nobody asked to go in, so it is back to
## the menu and to that same view.
var sent_back := false
var _lookout := Vector2i(-1, -1)
var _lookout_in := 0
var _hits_from := 0
var _hits_heard := 0
var _kill_msec := -100000
var _kills_running := 0
## True from changing sides until the next spawn: out of the field, but nobody's kill.
var switched := false
## Ammunition lying where players fell, by id, and the weapon marking each.
var drops: Dictionary = {} # id -> AmmoDrop
var guns: Dictionary = {} # id -> DroppedGun
## The drop the local player could take from right now, and what they would
## get for their primary and sidearm. Null when there is nothing in reach.
var loot_drop: AmmoDrop
## True when jumping now would carry the local player over or onto the ledge
## in front of them. The HUD marks it by the crosshair.
var ledge_ahead := false
## Grenades in the air or on the ground: id -> [Grenade, its node, where it was a tick ago].
var grenades: Dictionary = {}

# --- prediction
var state := PlayerState.new()
var prev_state := PlayerState.new()
## Offset added to the camera after a correction and faded out, so a rewind is
## seen as a brief glide instead of a snap.
var smooth_offset := Vector3.ZERO

# --- timing
var server_tick := 0.0 ## estimate of the newest tick we have heard about
var render_tick := 0.0 ## the tick remote players are drawn at
var clock := DayClock.new() ## the time of day on the map
var ping_ms := 0.0
var jitter_ms := 0.0 ## how far a round trip is from that, on average

# --- stats, for the stats bar and automated tests
var stat_ticks := 0
var stat_snapshots := 0
var stat_corrections := 0
var stat_correction_max := 0.0
var stat_correction_sum := 0.0
var stat_shots := 0
var stat_hits := 0
var stat_headshots := 0
var stat_kills := 0
var stat_score := 0
var stat_assists := 0
var stat_deaths := 0
var stat_pending_max := 0
var stat_distance := 0.0
var stat_frames := 0
var stat_frame_time := 0.0
var stat_frame_max := 0.0
var stat_looted := 0
var stat_swaps := 0
var stat_blasts := 0
var stat_panes := 0
var stat_vaults := 0
var stat_switches := 0
var stat_maps := 0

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
## Steps taken so far, and how many that was a tick ago. The foot comes down,
## and the view is at its lowest, half-way through each.
var steps := 0.0
var prev_steps := 0.0
var _slide_voice: AudioStreamPlayer
var _no_room := 0
var _closed := false
var _auto_told := false ## what the server thinks of auto_respawn()
var _snap_rate := 0.0
var _snap_count := 0
var _rate_timer := 0.0
var _bytes_in_last := 0
var _bytes_out_last := 0
var _kbps_in := 0.0
var _kbps_out := 0.0
var _snaps_heard := PackedInt32Array() # ticks of the snapshots of the last few seconds
var _corpses: Array[Ragdoll] = []
var _loot_timer := 0.0
var _blast_pos := Vector3.INF
## Seconds until a flash has worn off altogether, and how long it was to begin
## with. The last DAZZLE_FADE of it is spent coming back.
const DAZZLE_FADE := 1.3
var dazzle_left := 0.0
var dazzle_total := 0.0
var _blast_usec := 0


func _ready() -> void:
	WeaponDB.load_all()
	transport = NetTransport.new()
	transport.sim_lag_ms = net_lag_ms
	transport.sim_jitter_ms = net_jitter_ms
	transport.sim_loss = net_loss
	add_child(transport)
	transport.connected.connect(_on_connected)
	transport.connection_failed.connect(func() -> void: _fail("Could not reach %s:%d." % [address, port]))
	transport.disconnected.connect(func(silent: float) -> void: _close(lost_text(silent)))
	transport.packet.connect(_on_packet)
	var err := transport.join(address, port)
	if err != OK:
		_fail.call_deferred("Could not start a connection to %s:%d." % [address, port])


## What the menu says after a connection that nobody meant to end.
static func lost_text(silent: float) -> String:
	if silent < NetConfig.GIVE_UP_SECONDS * 0.5:
		return "The server closed the connection. Either it was stopped, or it heard nothing from you for %d seconds." % NetConfig.GIVE_UP_SECONDS
	return "Lost connection: nothing came from the server for %d seconds." % silent


func leave() -> void:
	_closed = true
	in_game = false
	if transport:
		transport.leave(Protocol.writer(Protocol.C_LEAVE).data_array)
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


## Remembers the newest thing that happened, so --hitch-log can say what a
## slow frame came after.
func _note(what: String) -> void:
	_noted = what
	_noted_msec = Time.get_ticks_msec()


func _on_connected() -> void:
	for known: String in [password, str(Settings.passwords.get(_server_name(), "")), known_word()]:
		if known != "" and not _keys.has(known):
			_keys.append(known)
	_say_hello()


func _say_hello(proof := PackedByteArray()) -> void:
	var w := Protocol.writer(Protocol.C_HELLO)
	w.put_u16(NetConfig.PROTOCOL_VERSION)
	w.put_utf8_string(BuildInfo.id())
	w.put_utf8_string(player_name)
	Protocol.put_loadout(w, loadout)
	w.put_u8(wish_team)
	w.put_utf8_string(Settings.player_id)
	w.put_data(proof)
	transport.send(NetTransport.SERVER_PEER, w.data_array, true)
	transport.flush()


## The server wants a password: say hello again with one we know. It is never sent
## itself, only what proves that we have it.
func _on_password(r: StreamPeerBuffer) -> void:
	if in_game or _closed:
		return
	var to_answer: PackedByteArray = r.get_data(16)[1]
	if r.get_u8() == 1 and Settings.passwords.get(_server_name(), "") == _key:
		Settings.passwords.erase(_server_name())
	if _keys.is_empty():
		wants_password = true
		_fail("This server needs a password." if password == "" else "That is not this server's password.")
		return
	_key = _keys.pop_front()
	_say_hello(Door.answer(to_answer, _key))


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

	var silent := transport.silence(NetTransport.SERVER_PEER)
	if silent > SILENCE_SHOWN and hud:
		hud.banner("No contact with the server", "Giving up in %d seconds" % ceilf(NetConfig.GIVE_UP_SECONDS - silent), 0.2)

	stat_frames += 1
	stat_frame_time += delta
	if stat_frames > 30:
		stat_frame_max = maxf(stat_frame_max, delta)
		if delta > 0.03 and CmdArgs.has("hitch-log"):
			print("HITCH %.0f ms at frame %d t=%.2f shots=%d alive=%s after %s (%d ms ago)" % [delta * 1000.0, stat_frames, stat_frame_time, stat_shots,
					state.alive, _noted, Time.get_ticks_msec() - _noted_msec])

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
	if clock.running:
		_light_map()

	smooth_offset *= exp(-delta * 14.0)

	for p: ClientPlayer in players.values():
		if p.pid == my_pid:
			continue
		p.sample(render_tick)
		if p.model == null:
			continue
		if p.has_data:
			if not p.alive and p.model.visible and p.model.posed():
				# The figure goes limp where it stands and lets go of its gun.
				_drop_body(p.model, p.vel, p.death_from, p.death_weapon, p.death_headshot, p.death_drop, p.held_def())
				p.death_from = Vector3.INF
				p.death_drop = 0
			p.model.set_weapon(p.weapon, p.mods_for(p.weapon))
			if p.flags & PlayerState.F_CLIMBING != 0:
				var ladder := probe.ladder_at(p.pos)
				if ladder != null:
					p.model.rungs = -ladder.out
			p.model.apply(delta, p.pos, p.vel, p.yaw, p.pitch, p.flags, p.crouch_t, p.alive, p.lie_tilt)
			if p.alive and p.step_distance > FOOTFALL:
				p.step_distance = 0.0
				if p.flags & PlayerState.F_CLIMBING != 0:
					sfx.play_at("rung", p.pos, -7.0, randf_range(0.9, 1.1))
				elif p.flags & PlayerState.F_CROUCHED == 0:
					var running := p.flags & PlayerState.F_SPRINTING != 0
					sfx.play_at(sfx.step_name(running), p.pos, FEET + STEPS_HEARD[0 if running else 1], randf_range(0.93, 1.07))
			var sliding := p.alive and p.flags & PlayerState.F_SLIDING != 0
			if sliding and not p.was_sliding:
				sfx.play_at("slide", p.pos, FEET - 5.0, randf_range(0.94, 1.06))
			p.was_sliding = sliding
		else:
			p.model.visible = false

	var frac := Engine.get_physics_interpolation_fraction()
	for entry: Array in grenades.values():
		var g: Grenade = entry[0]
		var node: Node3D = entry[1]
		if node != null:
			var from: Vector3 = entry[2]
			node.global_position = from.lerp(g.pos, frac)
			if WeaponDB.get_def(g.weapon).launches():
				# Out of a rifled barrel: nose first.
				if g.vel.length_squared() > 1.0 and absf(g.vel.normalized().y) < 0.99:
					node.basis = Basis.looking_at(g.vel)
			elif not g.resting:
				node.rotate_object_local(Vector3(0.6, 0.3, 0.7).normalized(), delta * minf(g.vel.length(), 14.0))

	_loot_timer -= delta
	if _loot_timer <= 0.0:
		_loot_timer = 0.1
		_update_loot()
		_look_for_ledge()

	input.recoil = state.recoil_in(frac)[0] if state.alive else Vector2.ZERO
	if view:
		view.update(delta, frac)
		tags.update()
		marks.update()
		tracker.update()
		if shot_report != null:
			shot_report.update()
	if hud:
		hud.update(delta)

	_rate_timer += delta
	if _rate_timer >= 1.0:
		_snap_rate = _snap_count / _rate_timer
		_kbps_in = (transport.bytes_in - _bytes_in_last) / _rate_timer / 1024.0
		_bytes_in_last = transport.bytes_in
		_kbps_out = (transport.bytes_out - _bytes_out_last) / _rate_timer / 1024.0
		_bytes_out_last = transport.bytes_out
		_snap_count = 0
		_rate_timer = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not in_game or use_autopilot or hud == null:
		return
	if event.is_action_pressed("ui_cancel"):
		_set_paused(not hud.paused)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("jump") and waiting_to_spawn() and dead_for() > SPAWN_KEY_AFTER:
		if hud.paused:
			_on_resume()
		else:
			ask_spawn()
	elif not hud.paused and _six_and_nine(event):
		BallisticsTracker.on = not BallisticsTracker.on
		hud.note("Ballistics tracker on" if BallisticsTracker.on else "Ballistics tracker off")
	elif event is InputEventMouseButton and event.pressed and not hud.paused and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# Clicking the window takes the mouse back (browsers and some window
		# managers release it on their own).
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Whether this is one of the two keys going down while the other is held.
func _six_and_nine(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	return key.physical_keycode == KEY_6 and Input.is_physical_key_pressed(KEY_9) 			or key.physical_keycode == KEY_9 and Input.is_physical_key_pressed(KEY_6)


## The big button in the pause menu: back to the game, and into it when we are
## waiting to be told.
func _on_resume() -> void:
	if waiting_to_spawn():
		ask_spawn()
	_set_paused(false)


func auto_respawn() -> bool:
	return Settings.auto_respawn or use_autopilot


## Whether the server should put us in without being asked. Turning that on in
## the menu we joined to, or were sent back to, is no reason to be thrown out of
## it.
func _goes_in_alone() -> bool:
	return auto_respawn() and (entered and not sent_back or hud == null or not hud.paused)


## How much of the mark on a spotted enemy is left: 1 while somebody has them in
## view, then down to 0.
func mark_left(pid: int) -> float:
	var ends: int = spotted.get(pid, 0)
	return 1.0 if ends == 0 else clampf((ends - Time.get_ticks_msec()) / (1000.0 * Spotting.LAST_TICKS / TICK_RATE), 0.0, 1.0)


## Out of the field, and staying there until we say otherwise.
func waiting_to_spawn() -> bool:
	return in_game and not state.alive and not spawn_asked and not _goes_in_alone()


## Whether we have watched our killer for as long as a respawn takes and still
## not asked for one. Between rounds the result is on, and then everyone goes in.
func done_watching() -> bool:
	return entered and not sent_back and watching < 0 and waiting_to_spawn() and phase == Protocol.PHASE_PLAYING \
			and dead_for() * TICK_RATE >= GameServer.RESPAWN_TICKS


## Back to the menu, as on joining. Whoever closes it stays with the view of
## the map, and is not sent back a second time.
func _send_back() -> void:
	sent_back = true
	killed_by = ""
	killer_pid = -1
	_lookout = Vector2i(-1, -1)
	if hud and not hud.paused:
		_set_paused(true)


## Go in as soon as the wait is over.
func ask_spawn() -> void:
	spawn_asked = true
	_send_spawn(Protocol.SPAWN_NOW)


func _send_spawn(extra := 0) -> void:
	_auto_told = _goes_in_alone()
	var w := Protocol.writer(Protocol.C_SPAWN)
	w.put_u8((Protocol.SPAWN_AUTO if _auto_told else 0) | extra)
	transport.send(NetTransport.SERVER_PEER, w.data_array, true)


## While in the menu we joined to, or were sent back to, watch from whichever of
## our spawn points sees furthest.
func _look_on() -> void:
	var want := Vector2i(map.get_instance_id() & 0x7FFFFFFF, my_team)
	if want != _lookout:
		_lookout = want
		_lookout_in = 3
	if _lookout_in <= 0:
		return
	_lookout_in -= 1
	if _lookout_in > 0:
		return
	const EYE := Vector3(0.0, 1.6, 0.0)
	var chosen := map.lookout_of(my_team)
	if not chosen.is_empty():
		view.look_on(chosen[0], chosen[1])
		return
	var best: Array = []
	var furthest := -1.0
	for spot: Array in map.spawns_of(my_team):
		var from: Vector3 = spot[0] + EYE
		var to := from + Basis(Vector3.UP, spot[1]) * Vector3(0.0, 0.0, -120.0)
		var hit := probe.ray(from, to)
		var sees := from.distance_to(hit.position) if not hit.is_empty() else 120.0
		if sees > furthest:
			furthest = sees
			best = spot
	if not best.is_empty():
		view.look_on(best[0] + EYE, best[1])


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
	if _goes_in_alone() != _auto_told:
		_send_spawn()
	if done_watching():
		_send_back()
	if view and not state.alive and watching < 0 and (sent_back or not entered):
		_look_on()

	_seq += 1
	input.slot = state.slot
	input.has_grenade = state.grenades > 0
	var cmd := input.sample(_seq, maxf(render_tick, 0.0))
	prev_state.copy_from(state)
	prev_steps = steps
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
		var now := state.recoil_in(1.0) # it settles, but nothing else moves
		state.recoil = now[0]
		state.recoil_vel = now[1]
		_pending.append(cmd)
		if _pending.size() > NetConfig.INPUT_REDUNDANCY:
			_pending.remove_at(0)
	_step_grenades()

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
	# Picked-up ammunition and a gun swapped for one on the ground are also
	# the server's decisions: the replay below brings them in, and they are
	# not prediction errors.
	var gift := was != null and (_srv.reserve_a > was.reserve_a or _srv.reserve_b > was.reserve_b
			or _srv.wpn_a != was.wpn_a or _srv.wpn_b != was.wpn_b or _srv.mods_a != was.mods_a or _srv.mods_b != was.mods_b)
	if was != null and not respawned and CmdArgs.has("hitch-log"):
		print("%s ack=%d pending=%d  pos %.3f  vel %.3f  ammo %d/%d  shots %d/%d  cooldown %.4f/%.4f  reload %.3f/%.3f  equip %.3f/%.3f  slot %d/%d  nades %d/%d  throw %.3f/%.3f  (ours/server)" % [
				"AMMO_TAKEN" if gift else "MISPREDICT", _srv_ack, _pending.size(), was.pos.distance_to(_srv.pos), was.vel.distance_to(_srv.vel), was.ammo(), _srv.ammo(), was.shots, _srv.shots,
				was.cooldown, _srv.cooldown, was.reload_left, _srv.reload_left, was.equip_left, _srv.equip_left, was.slot, _srv.slot,
				was.grenades, _srv.grenades, was.throw_left, _srv.throw_left])

	var before := state.pos
	var kicked := [state.recoil, state.recoil_vel]
	state.copy_from(_srv)
	if phase != Protocol.PHASE_PLAYING and not respawned:
		state.recoil = kicked[0]
		state.recoil_vel = kicked[1]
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
		if not gift or error > 0.001:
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
	entered = true
	sent_back = false
	watching = -1
	input.face(state.yaw, 0.0)
	killed_by = ""
	killer_pid = -1
	switched = false
	steps = 0.0
	prev_steps = 0.0
	if view:
		view.on_spawn()
	sfx.play("equip", -6.0)


func _on_died() -> void:
	spawn_asked = false
	sent_back = false
	if not switched:
		stat_deaths += 1
	respawn_at = Time.get_ticks_msec() / 1000.0 + float(GameServer.RESPAWN_TICKS) / TICK_RATE


## Sounds and weapon motion for the tick that was just predicted.
func _after_tick(cmd: InputCmd) -> void:
	var st := state
	var prev := prev_state
	if not st.alive:
		return
	stat_distance += Vector2(st.pos.x - prev.pos.x, st.pos.z - prev.pos.z).length()
	if not st.on_floor and not st.climbing and not map.panes.is_empty():
		for pane in probe.glass_around(st.pos):
			shatter(pane.index, pane.nearest(st.pos + Vector3(0.0, 0.6, 0.0)), st.vel)

	var def := st.def()
	if st.pin_left < PIN_HEARD and prev.pin_left >= PIN_HEARD:
		# As it starts to come out, or the lighter is struck; nobody else hears it.
		sfx.play("lighter" if WeaponDB.get_def(st.nade).casing == WeaponDef.CASING_BOTTLE else "pin", -7.0)
	if not _shots.is_empty() and _shots[0].throw:
		# The grenade itself appears when the server says it is in the air.
		if def.launches():
			stat_shots += 1
			if view:
				view.viewmodel.on_shot(st.aim_t, lerpf(1.0, WeaponSim.steadied(st, def), 0.5))
			sfx.play_shot(def, -3.0, randf_range(0.97, 1.03))
		elif not _shots[0].dir.is_zero_approx():
			sfx.play("throw", -6.0, randf_range(0.95, 1.05))
	elif not _shots.is_empty() and WeaponDB.get_def(_shots[0].weapon).is_melee():
		stat_shots += 1
		if view and def.is_melee():
			view.viewmodel.on_shot(0.0)
		sfx.play("swing", -6.0, randf_range(0.92, 1.08))
	elif not _shots.is_empty():
		stat_shots += 1
		var muzzle := st.eye_pos()
		if view:
			view.viewmodel.on_shot(st.aim_t, lerpf(1.0, WeaponSim.steadied(st, def), 0.5))
			muzzle = view.viewmodel.muzzle_position()
		for ev: ShotEvent in _shots:
			fx.tracer(ev, my_pid, my_team, muzzle)
		sfx.play_shot(def, -3.0, randf_range(0.97, 1.03))
	elif (cmd.buttons & InputCmd.FIRE) != 0 and (prev.prev_buttons & InputCmd.FIRE) == 0 \
			and st.ammo() == 0 and st.reload_left <= 0.0 and not def.is_grenade():
		sfx.play("dry", -8.0)

	if prev.on_floor and not st.on_floor and st.vel.y > 3.0:
		if view:
			view.viewmodel.on_jump()
	elif not prev.on_floor and st.on_floor and (prev.mantle_left <= 0.0 or prev.vaulting):
		var speed := maxf(-prev.vel.y, 0.0)
		if speed > 2.0 or prev.vaulting:
			if speed > HEARD_LANDING:
				sfx.play("land", FEET + minf(-25.0 + speed * 1.4, -9.0), randf_range(0.95, 1.05))
			if view:
				view.on_land(speed)
	if st.sliding and not prev.sliding:
		_slide_voice = sfx.play("slide", FEET - 9.0, randf_range(0.94, 1.06))
	elif prev.sliding and not st.sliding:
		sfx.hush(_slide_voice, "slide")
	if st.vaulting and st.mantle_left > 0.0 and prev.mantle_left <= 0.0:
		stat_vaults += 1
	if st.slot != prev.slot:
		sfx.play("equip", -6.0)
	elif st.under != prev.under:
		sfx.play("equip", -11.0, 1.15)
	elif cmd.buttons & ~prev.prev_buttons & InputCmd.UNDER != 0 and not st.under and st.held_def().under != null and st.ammo_u + st.reserve_u == 0:
		sfx.play("dry", -8.0)
	if st.spot_wait > prev.spot_wait and view:
		view.viewmodel.on_spot(st)

	# Reload sounds follow the same timeline the viewmodel animates to.
	var handling := sfx.handling_pitch(def)
	if st.reload_left > 0.0:
		var p := WeaponSim.reload_progress(st, def)
		var p0 := 0.0
		if prev.reload_left > 0.0:
			# Cut short by the trigger, it is further along all at once.
			p0 = WeaponSim.reload_progress(prev, def) if prev.load_count == st.load_count else p
		for cue: Array in ReloadMotion.cues(def, WeaponSim.reload_chambers(st), st.load_count):
			if p0 < cue[0] and p >= cue[0]:
				sfx.play(sfx.action_name(def) if cue[1] == "action" else sfx.handling(cue[1], def), cue[2], handling)
	elif def.action != 0 and st.cooldown > 0.0 and st.ammo() > 0 and st.equip_left <= 0.0:
		# Bolt and pump guns are worked by hand between shots.
		var interval := def.shot_interval()
		var c := 1.0 - st.cooldown / interval
		var c0 := 1.0 - prev.cooldown / interval if prev.cooldown > 0.0 and prev.slot == st.slot else 0.0
		if c0 < Viewmodel.CYCLE_START and c >= Viewmodel.CYCLE_START:
			sfx.play(sfx.action_name(def), -3.0, handling)

	if st.on_floor and not st.sliding:
		steps += Vector2(st.pos.x - prev.pos.x, st.pos.z - prev.pos.z).length() / (CRAWL_LENGTH if st.prone else STEP_LENGTH)
		if roundf(steps) > roundf(prev_steps):
			var running := st.sprint_t > 0.5
			sfx.play(sfx.step_name(running), FEET + (-20.0 if st.prone else (-16.0 if st.crouched else OWN_STEPS[0 if running else 1])), randf_range(0.94, 1.06))
	elif st.climbing:
		steps += absf(st.pos.y - prev.pos.y) / CLIMB_LENGTH
		if roundf(steps) > roundf(prev_steps):
			sfx.play("rung", -9.0, randf_range(0.92, 1.08))

	# Down as asked, or no room for it?
	if cmd.buttons & InputCmd.PRONE != 0 and not st.prone and st.on_floor and st.mantle_left <= 0.0:
		_no_room += 1
		if _no_room == NO_ROOM_TICKS:
			input.get_up()
			if hud and not use_autopilot:
				hud.note("No room to lie down here")
	else:
		_no_room = 0


# ------------------------------------------------------------------ packets

func _on_packet(_peer: int, data: PackedByteArray) -> void:
	if data.is_empty():
		return
	var r := Protocol.reader(data)
	match r.get_u8():
		Protocol.S_WELCOME:
			_on_welcome(r)
		Protocol.S_PASSWORD:
			_on_password(r)
		Protocol.S_REJECT:
			var why := r.get_utf8_string()
			if r.get_available_bytes() > 4:
				server_build = BuildInfo.tidy(r.get_utf8_string())
			_fail(why)
		Protocol.S_SNAPSHOT:
			if in_game:
				_on_snapshot(r)
		Protocol.S_JOIN:
			_read_roster_entry(r)
		Protocol.S_LEAVE:
			var gone := r.get_u8()
			var how := r.get_u8()
			if hud and how != Protocol.LEFT and players.has(gone):
				hud.note("%s was %s" % [players[gone].name, "banned" if how == Protocol.BANNED else "kicked"], 4.0)
			_remove_player(gone)
		Protocol.S_ADMIN:
			_on_admin(r)
		Protocol.S_AIM:
			_on_aim(r)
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
				if ping_ms > 0.0:
					jitter_ms = lerpf(jitter_ms, absf(rtt - ping_ms), 0.2)
				ping_ms = rtt if ping_ms <= 0.0 else lerpf(ping_ms, rtt, 0.2)
		Protocol.S_SCORES:
			var n := r.get_u8()
			for i in n:
				var pid := r.get_u8()
				var score := r.get_u16()
				var kills := r.get_u16()
				var deaths := r.get_u16()
				var ping := r.get_u16()
				var p: ClientPlayer = players.get(pid)
				if p:
					p.score = score
					p.kills = kills
					p.deaths = deaths
					p.ping = ping
		Protocol.S_ROUND:
			_on_round(r)
		Protocol.S_AWARD:
			if in_game:
				var reason := r.get_u8()
				var points := r.get_u16()
				var about: ClientPlayer = players.get(r.get_u8())
				var flown := Protocol.get_distance(r)
				if reason != Protocol.AWARD_TEAM:
					stat_score += points
				if reason == Protocol.AWARD_ASSIST:
					stat_assists += 1
				if hud:
					hud.award(reason, points, about, flown)
		Protocol.S_LOADOUT:
			var pid := r.get_u8()
			_player(pid).set_loadout(Protocol.get_loadout(r))
		Protocol.S_LOOT:
			if in_game:
				_on_loot(r)
		Protocol.S_SWAP:
			if in_game:
				_on_swap(r)
		Protocol.S_DROP_GONE:
			if in_game:
				_forget_drop(r.get_u16())
		Protocol.S_GLASS:
			if in_game:
				var index := r.get_u16()
				var at := Protocol.get_v3(r)
				shatter(index, at, Protocol.get_dir(r))
		Protocol.S_TEAM:
			if in_game:
				_on_team_answer(r.get_u8(), r.get_utf8_string())
		Protocol.S_VOTES:
			var mine := r.get_u8()
			my_vote = mine if mine != Protocol.NO_VOTE else -1
			votes.resize(r.get_u8())
			for i in votes.size():
				votes[i] = r.get_u8()
			mine = r.get_u8()
			my_mode_vote = mine if mine != Protocol.NO_VOTE else -1
			mode_votes.resize(r.get_u8())
			for i in mode_votes.size():
				mode_votes[i] = r.get_u8()
			if hud:
				hud.refresh_votes()
		Protocol.S_SPOTTED:
			exposed = r.get_u8() == 1
			spotted.clear()
			for i in r.get_u8():
				var pid := r.get_u8()
				var left := r.get_u8()
				spotted[pid] = 0 if left == Protocol.MARK_HELD else Time.get_ticks_msec() + left * 2000 / TICK_RATE
		Protocol.S_POINT:
			var who: ClientPlayer = players.get(r.get_u8())
			if who != null and who.model and who.model.visible:
				who.model.point()
		Protocol.S_MAP:
			if in_game:
				var to := r.get_utf8_string()
				var ends := r.get_u8() == 1
				var seconds := r.get_u8()
				_on_map(to, ends, seconds, r.get_u8())
		Protocol.S_GRENADE:
			if in_game:
				_on_grenade(r)
		Protocol.S_EXPLODE:
			if in_game:
				_on_explode(r)
		Protocol.S_STUCK:
			if in_game:
				_on_stuck(r)
		Protocol.S_DAZZLED:
			if in_game:
				_on_dazzled(r)


func _on_welcome(r: StreamPeerBuffer) -> void:
	if in_game:
		return
	var version := r.get_u16()
	if version != NetConfig.PROTOCOL_VERSION:
		_fail("Version mismatch with the server.")
		return
	my_pid = r.get_u8()
	var tick := r.get_u32()
	map_name = r.get_utf8_string()
	var ends := r.get_u8() == 1
	server_tick = tick
	render_tick = tick
	clock.read(r)
	_read_rules(r)
	# What this server has made of the world, so that the shots drawn here stop
	# where its bullets do.
	for i in Surface.toughness.size():
		Surface.toughness[i] = r.get_float()
	_asked = r.get_data(16)[1]

	map = MapDB.instantiate(map_name)
	map.swapped = ends
	map.for_bots = false
	add_child(map)
	_light_map()
	probe = MoveProbe.new()
	probe.ladders = map.ladders
	add_child(probe)
	sfx = Sfx.new()
	add_child(sfx)
	_new_fx()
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
	for i in r.get_u8():
		var drop := AmmoDrop.read(r, tick)
		drops[drop.id] = drop
	var burning: Array[Zone] = []
	for i in r.get_u8():
		burning.append(Zone.read(r))
	# Windows broken before we got here.
	for i in r.get_u16():
		map.break_pane(r.get_u16())
	for p: ClientPlayer in players.values():
		if p.model == null:
			_make_model(p)

	if MapBase.is_visual():
		view = ViewRig.new()
		view.client = self
		add_child(view)
		view.viewmodel.case_thrown.connect(func(gun: WeaponDef, port: Transform3D) -> void: fx.brass.throw(gun, port, state.vel))
		tags = NameTags.new()
		tags.client = self
		add_child(tags)
		marks = ObjectiveMarks.new()
		marks.client = self
		add_child(marks)
		tracker = BallisticsTracker.new()
		tracker.client = self
		add_child(tracker)
		if ShotReport.wanted(map_name):
			shot_report = ShotReport.new()
			shot_report.client = self
			add_child(shot_report)
		hud = Hud.new()
		hud.client = self
		hud.resume_requested.connect(_on_resume)
		add_child(hud)
		if wish_team <= 1 and wish_team != my_team:
			hud.note("%s was full, so you are on %s" % [NetConfig.TEAM_NAMES[wish_team], NetConfig.TEAM_NAMES[my_team]], 5.0)
		_prewarm()
	in_game = true
	_set_objectives()
	_find_zones(burning)
	# Pick a side, a gun and a map first; the button there puts us in.
	if hud and not use_autopilot:
		_set_paused(not auto_respawn())
	# Weapons already lying about when we arrived.
	for drop: AmmoDrop in drops.values():
		_drop_gun(WeaponDB.get_def(drop.held_weapon(), drop.held_mods),
				Transform3D(Basis(Vector3.UP, randf() * TAU), drop.pos + Vector3(0.0, 0.5, 0.0)), Vector3.ZERO, drop.id)
	joined.emit()
	var word := known_word()
	if word != "":
		prove(word)
	if _key != "" and _key != word and Settings.passwords.get(_server_name(), "") != _key:
		Settings.passwords[_server_name()] = _key
		Settings.save_settings()


# ------------------------------------------------------------------ kicking and banning

## This server's admin word, if we have it: from the last time we typed it in, or
## because the server runs on this very computer.
func known_word() -> String:
	if Door.is_here(address) or IP.get_local_addresses().has(address):
		return Door.read_word("user://")
	return str(Settings.admin_words.get(_server_name(), ""))


func _server_name() -> String:
	return "%s:%d" % [address, port]


## Show the server that we know its admin word, without saying it.
func prove(word: String) -> void:
	_word_tried = word.strip_edges()
	var w := Protocol.writer(Protocol.C_ADMIN)
	w.put_u8(Protocol.ADMIN_PROVE)
	w.put_data(Door.answer(_asked, _word_tried))
	transport.send(NetTransport.SERVER_PEER, w.data_array, true)


## Kick or ban somebody: `how` is Protocol.KICKED or BANNED.
func throw_out(pid: int, named: String, how: int) -> void:
	var w := Protocol.writer(Protocol.C_ADMIN)
	w.put_u8(how)
	w.put_u8(pid)
	w.put_utf8_string(named)
	transport.send(NetTransport.SERVER_PEER, w.data_array, true)


func lift_ban(key: String) -> void:
	var w := Protocol.writer(Protocol.C_ADMIN)
	w.put_u8(Protocol.ADMIN_LIFT)
	w.put_utf8_string(key)
	transport.send(NetTransport.SERVER_PEER, w.data_array, true)


## Leave the field and see what player `pid` sees, or stop that with -1.
func watch(pid: int) -> void:
	var was := watching
	watching = pid if players.has(pid) and pid != my_pid else -1
	var w := Protocol.writer(Protocol.C_ADMIN)
	w.put_u8(Protocol.ADMIN_WATCH)
	w.put_u8(watching if watching >= 0 else Protocol.NO_PLAYER)
	transport.send(NetTransport.SERVER_PEER, w.data_array, true)
	if watching >= 0:
		entered = true
		spawn_asked = false
		killed_by = ""
		killer_pid = -1
		if hud:
			_set_paused(false)
	elif was >= 0 and not state.alive:
		_send_back()


## Whose eyes we look through, or null.
func watched() -> ClientPlayer:
	return players.get(watching) if watching >= 0 and not state.alive else null


func _on_aim(r: StreamPeerBuffer) -> void:
	for i in r.get_u8():
		var p: ClientPlayer = players.get(r.get_u8())
		var now := PackedInt32Array([r.get_u32(), r.get_u8(), r.get_u8(), r.get_u8()])
		if p == null:
			continue
		if hud and now[3] != 0 and (p.shooting.is_empty() or p.shooting[3] == 0) and p.pid != my_pid:
			hud.note("%s may be cheating: see Players in the menu" % p.name, 6.0)
		p.shooting = now


func _on_admin(r: StreamPeerBuffer) -> void:
	var was := admin
	admin = r.get_u8() == 1
	admin_note = r.get_utf8_string()
	bans.clear()
	for i in r.get_u8():
		bans.append(PackedStringArray([r.get_utf8_string(), r.get_utf8_string(), r.get_utf8_string()]))
	if admin and not was and not Door.is_here(address):
		Settings.admin_words[_server_name()] = _word_tried
	elif not admin:
		Settings.admin_words.erase(_server_name())
	if hud:
		hud.players_page.refresh_admin()


# ------------------------------------------------------------------ the map

## The sun goes where the server's clock says, ten times a second: each time the
## sky has to be drawn again, and the shadows move by no more than you can see.
func _light_map() -> void:
	if map.light == null:
		return
	var to := clock.hour(render_tick, map.own_hour())
	if absf(to - map.light.hour) >= DayClock.STEP:
		map.light.set_hour(to)


func _new_fx() -> void:
	if fx != null:
		fx.queue_free()
	fx = Fx.new()
	fx.client = self
	add_child(fx)


## The next round is on another map, or on this one from the other end: load it
## now, while the scoreboard is up and nobody moves. Nothing left lying on the old
## one comes along.
func _on_map(to: String, ends: bool, seconds: int, next_mode: int) -> void:
	_note("on_map")
	if hud:
		hud.curtain(true)
	for child in get_children():
		if child is Ragdoll or child is DroppedGun:
			child.queue_free()
	_corpses.clear()
	_new_fx()
	_clear_objectives()
	var same := to == map_name
	map_name = to
	remove_child(map)
	probe.zones.clear()
	map.free()
	map = MapDB.instantiate(map_name)
	map.swapped = ends
	map.for_bots = false
	add_child(map)
	probe.ladders = map.ladders
	_light_map()
	stat_maps += 1
	if hud:
		var title := GameMode.title(next_mode)
		hud.banner("Next: %s on %s again, from the other end" % [title, map.display_name] if same else "Next: %s on %s" % [title, map.display_name],
				"Starting in %d seconds" % seconds, float(seconds) + 1.0)
		hud.refresh_votes()


## Vote for a place in MapDB.ballot() as the next map. The same one again
## takes the vote back.
func vote_map(choice: int) -> void:
	my_vote = choice if choice != my_vote else -1
	_send_vote(Protocol.VOTE_MAP, my_vote)


## And for a GameMode as the next.
func vote_mode(choice: int) -> void:
	my_mode_vote = choice if choice != my_mode_vote else -1
	_send_vote(Protocol.VOTE_MODE, my_mode_vote)


func _send_vote(what: int, choice: int) -> void:
	var w := Protocol.writer(Protocol.C_VOTE)
	w.put_u8(what)
	w.put_u8(choice if choice >= 0 else Protocol.NO_VOTE)
	transport.send(NetTransport.SERVER_PEER, w.data_array, true)


# ------------------------------------------------------------------ points and the hill

## What the round is about, as the server wrote it at the end of S_ROUND.
func _read_rules(r: StreamPeerBuffer) -> void:
	mode = clampi(r.get_u8(), 0, GameMode.NAMES.size() - 1)
	limit = r.get_u16()
	_picks = PackedInt32Array()
	for i in r.get_u8():
		_picks.append(r.get_u8())


func _set_objectives() -> void:
	_clear_objectives()
	objectives = Objective.lay_out(mode, map, _picks)
	if not MapBase.is_visual():
		return
	for o in objectives:
		var look := ObjectiveLook.new(self, o)
		add_child(look)
		_looks.append(look)


func _clear_objectives() -> void:
	objectives = []
	_objectives_known = false
	for look in _looks:
		look.queue_free()
	_looks.clear()


## Whose they are and who is in them, out of a snapshot. `now` is false for one
## that is from another round than the one we are in.
func _read_objectives(r: StreamPeerBuffer, now: bool) -> void:
	var n := r.get_u8()
	var spare := Objective.new()
	for i in n:
		var o := objectives[i] if now and n == objectives.size() else spare
		var had := o.owner
		if o.read(r) and o != spare and _objectives_known:
			_changed_hands(o, had)
	_objectives_known = _objectives_known or now and n == objectives.size()


func _changed_hands(o: Objective, had: int) -> void:
	var ours := o.owner == my_team
	if o.owner != Objective.NOBODY:
		sfx.play("taken" if ours else "lost", -6.0)
	elif had == my_team:
		sfx.play("lost", -10.0, 1.12)
	if hud:
		hud.objective_news(o, had)


## Draw one of everything in front of the camera for a moment, behind the join
## fade. The renderer compiles a shader the first time something needs it;
## without this the first shot, the first enemy in view and the first hit each
## cost a frame of 70 to 150 ms.
func _prewarm() -> void:
	const HOLD := 0.2
	# The cover outlasts the props by enough for the particle burst to finish.
	hud.cover(HOLD + 0.3)
	# Every gun's meshes, a millisecond or two each, so that nobody turning up
	# with a new one costs a frame later.
	for def: WeaponDef in WeaponDB.defs:
		if def.slot_type != WeaponDef.SLOT_GRENADE:
			GunBuilder.build(def).free()
			GunBuilder.build(def, true).free()
	var rig := Node3D.new()
	view.camera.add_child(rig)
	rig.position = Vector3(0.0, -1.0, -6.0)
	for team in 2:
		var model := CharacterModel.new(team)
		rig.add_child(model)
		model.position.x = team * 1.4 - 0.7
		model.set_weapon(0 if team == 0 else WeaponDB.melee_id)
		model.flash()
	for i in WeaponDB.grenades.size():
		var nade := GunBuilder.grenade(WeaponDB.get_def(WeaponDB.grenades[i]))
		nade.position = Vector3(i * 0.2 - 0.5, 2.3, 0.0)
		rig.add_child(nade)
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
	var score := r.get_u16()
	var kills := r.get_u16()
	var deaths := r.get_u16()
	var lo := Protocol.get_loadout(r)
	var p := _player(pid)
	p.set_loadout(lo)
	p.name = pname
	p.is_bot = is_bot
	p.score = score
	p.kills = kills
	p.deaths = deaths
	if p.team != team or (p.model == null and pid != my_pid):
		if p.known and p.team != team:
			# Changed sides: gone from where they stood until they start again.
			p.mark_dead()
		p.team = team
		_make_model(p)
	p.known = true
	if pid == my_pid and team != my_team:
		my_team = team
		if in_game:
			_on_switched()


## The local player is on the other side now, and out of the field until the
## next spawn.
func _on_switched() -> void:
	if view and (state.alive or dead_for() < 0.5):
		view.on_death(state.pos + Basis(Vector3.UP, state.yaw) * Vector3.FORWARD)
	switched = true
	killed_by = ""
	killer_pid = -1
	stat_switches += 1
	if hud:
		hud.refresh_team()


## Seconds since we were last taken out of the field.
func dead_for() -> float:
	return Time.get_ticks_msec() / 1000.0 - respawn_at + float(GameServer.RESPAWN_TICKS) / TICK_RATE


## Ask to play for the other side. The server answers either way.
func ask_team(team: int) -> void:
	var w := Protocol.writer(Protocol.C_TEAM)
	w.put_u8(team)
	transport.send(NetTransport.SERVER_PEER, w.data_array, true)


func _on_team_answer(_team: int, refused: String) -> void:
	if hud:
		hud.team_answer(refused)


## Whether the other side has room for the local player, as far as this client
## can tell: a bot there to trade places with, or fewer players than here.
func other_side_open() -> bool:
	var here := 0
	var there := 0
	for p: ClientPlayer in players.values():
		if p.team == my_team:
			here += 1
		elif p.is_bot:
			return true
		else:
			there += 1
	return there < here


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
	p.model = CharacterModel.new(p.team)
	p.model.visible = false
	add_child(p.model)


func _remove_player(pid: int) -> void:
	var p: ClientPlayer = players.get(pid)
	if p == null:
		return
	if p.model:
		p.model.queue_free()
	players.erase(pid)
	if pid == watching:
		watching = -1
		if not state.alive:
			_send_back()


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
	_snaps_heard.append(tick)
	if _snaps_heard.size() > LOSS_SNAPSHOTS:
		_snaps_heard.remove_at(0)
	phase = new_phase
	scores[0] = s0
	scores[1] = s1
	time_left = left
	_read_objectives(r, new_phase == Protocol.PHASE_PLAYING)

	_srv.read(r)
	_srv_ack = ack
	_srv_fresh = true

	var n := r.get_u8()
	var there := {}
	for i in n:
		var pid := r.get_u8()
		var flags := r.get_u16()
		var pos := Protocol.get_v3(r)
		var vx := r.get_16() / 100.0
		var vy := r.get_16() / 100.0
		var vz := r.get_16() / 100.0
		var yaw := r.get_u16() / 65535.0 * TAU
		var pitch := r.get_16() / 32767.0 * PI * 0.5
		var health := r.get_u8()
		var weapon := r.get_u8()
		var crouch := r.get_u8() / Protocol.CROUCH_STEPS
		var tilt := r.get_8() / Protocol.TILT_STEPS
		var aim := r.get_u8() / 255.0
		var spawn := r.get_u8()
		var p := _player(pid)
		if p.model == null and pid != my_pid:
			_make_model(p)
		p.health = health if health != Protocol.NOT_SAID else -1
		p.weapon = weapon
		p.push(tick, pos, Vector3(vx, vy, vz), yaw, pitch, flags, crouch, tilt, aim, spawn)
		there[pid] = true
	for p: ClientPlayer in players.values():
		if not there.has(p.pid):
			p.miss(tick)


func _on_shot(r: StreamPeerBuffer) -> void:
	var pid := r.get_u8()
	var weapon := r.get_u8()
	var origin := Protocol.get_v3(r)
	var n := r.get_u8()
	var p: ClientPlayer = players.get(pid)
	if p == null or pid == my_pid:
		return
	var from := origin
	var def := WeaponDB.get_def(weapon, p.mods_for(weapon))
	if def.is_melee():
		if p.model and p.model.visible:
			p.model.swing(def)
		sfx.play_at("swing", origin, -4.0, randf_range(0.92, 1.08))
		return
	if p.model and p.model.visible:
		from = p.model.muzzle_position()
		p.model.flash()
		fx.brass.throw_from(p.model, def)
	for i in n:
		var ev := ShotEvent.new()
		ev.origin = origin
		ev.dir = Protocol.get_dir(r)
		ev.weapon = weapon
		ev.mods = def.mods
		fx.tracer(ev, pid, p.team, from)
	sfx.play_shot_at(def, from, -3.0 if def.suppressed else 2.0, randf_range(0.96, 1.04))


func _on_hit(r: StreamPeerBuffer) -> void:
	_note("on_hit")
	r.get_u8() # victim
	r.get_u8() # damage
	var zone := r.get_u8()
	var killed := r.get_u8() == 1
	stat_hits += 1
	if zone == Hitbox.ZONE_HEAD:
		stat_headshots += 1
	if hud:
		hud.hit_marker(zone == Hitbox.ZONE_HEAD, killed)
	# A shell full of pellets lands all at once. A few clicks say so; two dozen
	# would only push every other sound out.
	var now := Time.get_ticks_msec()
	if now - _hits_from > 30:
		_hits_from = now
		_hits_heard = 0
	_hits_heard += 1
	if killed:
		_kills_running = _kills_running + 1 if now - _kill_msec < KILL_RUN * 1000.0 else 0
		_kill_msec = now
		sfx.play_kill(zone == Hitbox.ZONE_HEAD, _kills_running)
	elif _hits_heard <= HIT_SOUNDS:
		sfx.play("headshot" if zone == Hitbox.ZONE_HEAD else "hit", -7.0)


func _on_death(r: StreamPeerBuffer) -> void:
	_note("on_death")
	var victim_id := r.get_u8()
	var killer_id := r.get_u8()
	var weapon := r.get_u8()
	var headshot := r.get_u8() == 1
	var flown := Protocol.get_distance(r)
	var drop: AmmoDrop = null
	if r.get_u8() == 1:
		drop = AmmoDrop.read(r, _last_snap_tick)
		drops[drop.id] = drop
	var victim: ClientPlayer = players.get(victim_id)
	var killer: ClientPlayer = players.get(killer_id) if killer_id != Protocol.NO_PLAYER else null
	if victim == null:
		return
	var from := Vector3.INF
	if WeaponDB.get_def(weapon).is_explosive() and _blast_pos.is_finite() and Time.get_ticks_usec() - _blast_usec < 1000000:
		# Thrown away from the blast, not from whoever threw the grenade.
		from = _blast_pos + Vector3(0.0, -0.4, 0.0)
	elif killer != null and killer_id != victim_id:
		if killer_id == my_pid:
			from = state.pos
		elif killer.has_data:
			from = killer.pos
	if victim_id != my_pid:
		if victim.model != null and victim.model.visible and victim.model.posed():
			# The body falls when the figure on screen catches up with the news.
			victim.death_from = from
			victim.death_weapon = weapon
			victim.death_headshot = headshot
			victim.death_drop = drop.id if drop else 0
		elif drop != null:
			# Nobody to watch fall, but the weapon still marks the ammunition.
			_drop_gun(WeaponDB.get_def(drop.held_weapon(), drop.held_mods),
					Transform3D(Basis(Vector3.UP, randf() * TAU), drop.pos + Vector3(0.0, 0.9, 0.0)), Vector3.ZERO, drop.id)
	if hud:
		hud.feed(killer, victim, weapon, headshot, flown)
	victim.mark_dead()
	if killer_id == my_pid and victim_id != my_pid:
		stat_kills += 1
	if victim_id == my_pid:
		killed_by = killer.label() if killer else ""
		if killer_id == my_pid:
			killed_by = "your own " + WeaponDB.get_def(weapon).display_name.to_lower()
		killer_pid = killer_id if killer != null and killer_id != my_pid else -1
		killed_with = weapon
		killed_headshot = headshot
		killed_from = flown
		if view:
			# Leave our own body behind too: stand a figure where we were for
			# an instant, just long enough to hand its pose to the ragdoll.
			var body := CharacterModel.new(my_team)
			add_child(body)
			body.set_weapon(state.weapon_id(), state.weapon_mods())
			body.apply(0.0, state.pos, state.vel, state.yaw, state.pitch, state.flags(), state.crouch_t, true, state.lie_tilt)
			_drop_body(body, state.vel, from, weapon, headshot, drop.id if drop else 0, state.def())
			body.free()
		if view:
			var look := state.pos + Vector3(0.0, 0.0, -1.0)
			if killer_id == my_pid:
				look = state.pos
			elif killer and killer.has_data:
				look = killer.pos
			view.on_death(look)


func _on_round(r: StreamPeerBuffer) -> void:
	_note("on_round")
	var new_phase := r.get_u8()
	var winner := r.get_u8()
	var seconds := r.get_u16()
	clock.read(r)
	_read_rules(r)
	phase = new_phase
	_pending.clear()
	_predicted.clear()
	smooth_offset = Vector3.ZERO
	# A new phase clears the field.
	for id: int in drops.keys():
		_forget_drop(id)
	for id: int in grenades.keys():
		_forget_grenade(id)
	probe.zones.clear()
	if new_phase == Protocol.PHASE_INTERMISSION:
		sfx.play("round", -4.0)
		if hud:
			var title := "Draw"
			if winner != Protocol.NO_PLAYER:
				title = "%s wins" % NetConfig.TEAM_NAMES[winner]
				if winner == my_team:
					title = "Victory — " + title
			hud.banner(title, "Next round in %d seconds" % seconds, float(seconds))
	else:
		map.restore_glass()
		_set_objectives()
		if hud:
			hud.curtain(false)
			hud.banner("%s · %s" % [GameMode.title(mode), map.display_name], "%s First to %d wins." % [GameMode.ABOUT[mode], limit], 4.0)


## Ask for these weapons and attachments from the next spawn on.
func choose_loadout(lo: PackedInt32Array) -> void:
	loadout = lo
	var w := Protocol.writer(Protocol.C_LOADOUT)
	Protocol.put_loadout(w, lo)
	transport.send(NetTransport.SERVER_PEER, w.data_array, true)


## Break a window: the pane goes, pieces fall, it makes its noise. Called when
## the server says so and also the moment one of the bullets drawn here (or the
## local player) goes through the glass, so your own shot breaks it without
## waiting on the network. Nothing in the game depends on whether a pane is
## whole, so being early costs nothing.
func shatter(index: int, at: Vector3, along: Vector3) -> void:
	var pane := map.break_pane(index)
	if pane == null:
		return
	stat_panes += 1
	fx.shatter(pane, at, along)
	sfx.play_long_at("glass", at, 0.0, randf_range(0.92, 1.08))


# ------------------------------------------------------------------ grenades

func _on_grenade(r: StreamPeerBuffer) -> void:
	_note("on_grenade")
	var g := Grenade.read(r)
	var node: Node3D = null
	if MapBase.is_visual():
		node = GunBuilder.grenade(WeaponDB.get_def(g.weapon))
		add_child(node)
		node.global_position = g.pos
	grenades[g.id] = [g, node, g.pos]
	var p: ClientPlayer = players.get(g.owner)
	# One that fell from a dead hand, or went off in a live one, was not thrown.
	var def := WeaponDB.get_def(g.weapon)
	if p != null and g.owner != my_pid and def.launches():
		if p.model and p.model.visible:
			p.model.flash()
		sfx.play_shot_at(def, g.pos, 2.0, randf_range(0.96, 1.04))
	elif p != null and g.owner != my_pid and g.fuse > 0 and p.model and p.model.visible:
		p.model.throw()
		sfx.play_at("throw", g.pos, -6.0)


## Move every grenade one tick, the same way the server does.
func _step_grenades() -> void:
	Zone.step(probe.zones)
	dazzle_left = maxf(dazzle_left - DT, 0.0) if state.alive else 0.0
	for id: int in grenades.keys():
		var entry: Array = grenades[id]
		var g: Grenade = entry[0]
		entry[2] = g.pos
		var carrier: ClientPlayer = players.get(g.host)
		if carrier != null and g.host != my_pid:
			g.ride(carrier.pos, carrier.yaw)
		elif carrier != null:
			g.ride(state.pos, state.yaw)
		g.step(probe, DT)
		if g.resting and g.bounced > 0.0 and g.fuse > 0 and WeaponDB.get_def(g.weapon).contact == WeaponDef.CONTACT_STICKS:
			sfx.play_at("stick", g.pos, -2.0, randf_range(0.95, 1.05))
		elif g.bounced > 1.2:
			sfx.play_at("bounce", g.pos, clampf(-16.0 + g.bounced * 1.3, -16.0, -3.0), randf_range(0.9, 1.1) * (1.35 if WeaponDB.get_def(g.weapon).casing == WeaponDef.CASING_BALL else 1.0))
		# The server's word is what sets it off; this is only for one it never mentioned again.
		if g.fuse < -2 * TICK_RATE:
			_forget_grenade(id)


func _forget_grenade(id: int) -> void:
	var entry: Array = grenades.get(id, [])
	if not entry.is_empty() and entry[1] != null:
		entry[1].queue_free()
	grenades.erase(id)


func _on_explode(r: StreamPeerBuffer) -> void:
	_note("on_explode")
	_forget_grenade(r.get_u16())
	var weapon := r.get_u8()
	var owner_pid := r.get_u8()
	var team := r.get_u8()
	var pos := Protocol.get_v3(r)
	var def := WeaponDB.get_def(weapon)
	stat_blasts += 1
	match def.effect:
		WeaponDef.EFFECT_BLAST:
			var size := def.range_far / 7.0
			_blast_pos = pos
			_blast_usec = Time.get_ticks_usec()
			fx.explosion(pos, size)
			# Hardly any higher for a small one: played faster it would lose its thump.
			sfx.play_blast(pos, 8.0, randf_range(0.95, 1.05) / pow(size, 0.15), "explosion_40mm" if def.launches() else "explosion")
			if view and state.alive:
				var d := state.eye_pos().distance_to(pos)
				if d < 16.0 * size:
					view.shake((1.0 - d / (16.0 * size)) * size)
		WeaponDef.EFFECT_FLASH:
			fx.flash(pos)
			sfx.play_long_at("flashbang", pos, 5.0, randf_range(0.96, 1.04))
		_:
			_add_zone(Zone.left_by(weapon, pos, probe, owner_pid, team))
			if def.effect == WeaponDef.EFFECT_SMOKE:
				sfx.play_long_at("smoke", pos, -2.0, randf_range(0.95, 1.05))
			else:
				fx.firebomb(pos, def.range_far)
				sfx.play_long_at("ignite", pos, 2.0, randf_range(0.95, 1.05))
				if def.casing == WeaponDef.CASING_BOTTLE:
					sfx.play_long_at("glass", pos, -4.0, 1.25)


## Smoke or fire, from now on or, for whoever joins late, for a while already.
func _add_zone(z: Zone) -> void:
	Zone.add(probe.zones, z)
	fx.zone(z)


## What was burning or smoking before we got here. The map only answers where its
## walls are once the physics has seen it.
func _find_zones(found: Array[Zone]) -> void:
	if found.is_empty():
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	if _closed:
		return
	for z in found:
		z.fill(probe)
		if not z.over():
			_add_zone(z)


## Something sticky has taken hold of somebody, or lost them.
func _on_stuck(r: StreamPeerBuffer) -> void:
	var entry: Array = grenades.get(r.get_u16(), [])
	var pid := r.get_u8()
	var at := Protocol.get_v3(r)
	if entry.is_empty():
		return
	var g: Grenade = entry[0]
	if pid == Protocol.NO_PLAYER:
		g.fall_from(at)
	else:
		g.host = pid
		g.hold = at
		g.resting = true
		if pid == my_pid and hud:
			hud.note("%s on you" % WeaponDB.get_def(g.weapon).display_name)
		sfx.play_at("stick", g.pos, 0.0)
	if entry[1] != null:
		# On our own chest it would only be in the way.
		entry[1].visible = pid != my_pid


## A flash went off in front of us: how long for is the server's word.
func _on_dazzled(r: StreamPeerBuffer) -> void:
	var seconds := r.get_u8() / 50.0
	if seconds > dazzle_left:
		dazzle_left = seconds
		dazzle_total = seconds
		sfx.play("ringing", -13.0 + 2.0 * minf(seconds, 3.0))


## How much of the screen a flash has taken, 0 to 1.
func blinded() -> float:
	return clampf(dazzle_left / minf(maxf(dazzle_total, 0.01), DAZZLE_FADE), 0.0, 1.0) if state.alive else 0.0


## How thick the smoke around the camera is, 0 to 1.
func in_smoke() -> float:
	var thick := 0.0
	if view:
		for z in probe.zones:
			thick = maxf(thick, z.around(view.camera.global_position, Engine.get_physics_interpolation_fraction()))
	return thick


# ------------------------------------------------------------------ bodies and loot

## Replace a posed figure with a ragdoll and drop its weapon beside it.
## `from` is where the killing shot came from, or INF when nothing shoved it.
func _drop_body(model: CharacterModel, vel: Vector3, from: Vector3, weapon: int, headshot: bool, drop_id: int, held: WeaponDef) -> void:
	_note("drop_body")
	var push := Vector3.ZERO
	if from.is_finite():
		var away := model.global_position - from
		away.y = 0.0
		if away.length_squared() > 0.01:
			# Heavier hits throw the body further.
			var hit := WeaponDB.get_def(weapon)
			var force := clampf(hit.damage_near * (1.0 + 0.2 * (hit.pellets - 1)) / 24.0, 1.0, 4.0)
			# A blast lifts as well as shoves.
			var lift := 0.9 if hit.is_explosive() else 0.2
			push = away.normalized() * force + Vector3(0.0, force * lift, 0.0)
	var rag := Ragdoll.new()
	add_child(rag)
	rag.build(model, vel, push, headshot)
	_corpses.append(rag)
	var i := 0
	while i < _corpses.size():
		if not is_instance_valid(_corpses[i]):
			_corpses.remove_at(i)
		else:
			i += 1
	if _corpses.size() > MAX_CORPSES:
		_corpses[0].retire()
		_corpses.remove_at(0)
	_drop_gun(held, model.gun_transform(), vel + push * 0.3, drop_id)


func _drop_gun(def: WeaponDef, xf: Transform3D, vel: Vector3, drop_id: int) -> void:
	_note("drop_gun")
	if not MapBase.is_visual():
		return
	if drop_id != 0 and (guns.has(drop_id) or not drops.has(drop_id)):
		return
	var gun := DroppedGun.new()
	gun.drop_id = drop_id
	add_child(gun)
	gun.build(def, xf, vel)
	if drop_id != 0:
		guns[drop_id] = gun


func _forget_drop(id: int) -> void:
	drops.erase(id)
	var gun: DroppedGun = guns.get(id)
	if gun != null and is_instance_valid(gun):
		gun.remove()
	guns.erase(id)
	if loot_drop != null and loot_drop.id == id:
		loot_drop = null


func _on_loot(r: StreamPeerBuffer) -> void:
	_note("on_loot")
	var id := r.get_u16()
	var left_a := r.get_u16()
	var left_b := r.get_u16()
	var pid := r.get_u8()
	var got_a := r.get_u16()
	var got_b := r.get_u16()
	var drop: AmmoDrop = drops.get(id)
	if drop != null:
		# The gun stays on the ground with nothing loose beside it.
		drop.rounds = PackedInt32Array([left_a, left_b])
	if pid == my_pid and got_a + got_b > 0:
		stat_looted += got_a + got_b
		# Said in writing only: it happens too often to be worth a noise.
		if hud:
			hud.note(_ammo_text(got_a, got_b))
	_loot_timer = 0.0


## Somebody exchanged the gun in their hands for one on the ground.
func _on_swap(r: StreamPeerBuffer) -> void:
	_note("on_swap")
	var pid := r.get_u8()
	var lo := Protocol.get_loadout(r)
	var drop := AmmoDrop.read(r, _last_snap_tick)
	var p: ClientPlayer = players.get(pid)
	# Which of the two they carry is the new one.
	var taken := WeaponDB.get_def(lo[0], lo[1])
	if p != null:
		if lo[0] == p.wpn_a and lo[1] == p.mods_a:
			taken = WeaponDB.get_def(lo[2], lo[3])
		p.set_loadout(lo)
	# The gun that was lying there is in their hands now; theirs takes its place.
	var old: DroppedGun = guns.get(drop.id)
	if old != null and is_instance_valid(old):
		old.remove()
	guns.erase(drop.id)
	drops[drop.id] = drop
	var put_down := WeaponDB.get_def(drop.held_weapon(), drop.held_mods)
	var at := Transform3D(Basis(Vector3.UP, randf() * TAU), drop.pos + Vector3(0.0, 0.9, 0.0))
	var vel := Vector3.ZERO
	if pid == my_pid:
		# Let go of it just ahead of where we stand.
		var ahead := Basis(Vector3.UP, state.yaw) * Vector3(0.0, 0.0, -1.0)
		at = Transform3D(Basis(Vector3.UP, state.yaw), state.pos + Vector3(0.0, 1.0, 0.0) + ahead * 0.5)
		vel = state.vel + ahead * 1.5
		stat_swaps += 1
		sfx.play("ammo", -4.0)
		if hud:
			hud.note("Picked up %s" % taken.display_name)
	elif p != null and p.model != null and p.model.visible and p.model.posed():
		at = p.model.gun_transform()
		vel = p.vel
	_drop_gun(put_down, at, vel, drop.id)
	_loot_timer = 0.0


## "+38 5.56 mm" for rounds going to the primary and the sidearm.
func _ammo_text(for_a: int, for_b: int) -> String:
	var parts: PackedStringArray = []
	if for_a > 0:
		parts.append("+%d %s" % [for_a, WeaponDB.get_def(state.wpn_a).ammo_type])
	if for_b > 0:
		parts.append("+%d %s" % [for_b, WeaponDB.get_def(state.wpn_b).ammo_type])
	return "  ".join(parts)


## The gun on the ground the "use" key would swap for.
func loot_text() -> String:
	if loot_drop == null:
		return ""
	return WeaponDB.get_def(loot_drop.held_weapon(), loot_drop.held_mods).display_name


## Forget drops whose time is up and find the gun in reach that the local
## player could swap for. Loose rounds need no prompt: walking over them is
## enough.
func _update_loot() -> void:
	loot_drop = null
	var now := int(server_tick)
	var best := INF
	for id: int in drops.keys():
		var drop: AmmoDrop = drops[id]
		if drop.expired(now):
			_forget_drop(id)
			continue
		if drop.in_reach(state.pos) and drop.can_swap(state):
			var d := drop.pos.distance_squared_to(state.pos)
			if d < best:
				best = d
				loot_drop = drop


## Feel for a ledge the way the simulation will when jump is pressed.
func _look_for_ledge() -> void:
	ledge_ahead = false
	if not state.alive or not state.on_floor or state.sliding or state.mantle_left > 0.0 or phase != Protocol.PHASE_PLAYING:
		return
	var ahead := Basis(Vector3.UP, state.yaw) * Vector3.FORWARD
	var speed := maxf(state.vel.dot(ahead), 0.0)
	var reach := PlayerMotor.LEDGE_REACH + speed * PlayerMotor.LEDGE_REACH_TIME + 0.15
	ledge_ahead = PlayerMotor.find_ledge(state.pos, ahead, probe, reach) != PlayerMotor.LEDGE_NONE


## The connection as numbers, for the stats bar.
func connection_stats() -> Dictionary:
	return {
		"ping": ping_ms,
		"jitter": jitter_ms,
		"loss": missing_share(_snaps_heard) * 100.0,
		"down": _kbps_in,
		"up": _kbps_out,
		"updates": _snap_rate,
		"fixes": float(stat_corrections),
	}


## How many of the server's snapshots never came, or came too late to use, out
## of those there must have been between the first and the last of `ticks`.
static func missing_share(ticks: PackedInt32Array) -> float:
	if ticks.size() < 2:
		return 0.0
	var sent := (ticks[ticks.size() - 1] - ticks[0]) / NetConfig.SNAPSHOT_INTERVAL + 1
	return clampf(1.0 - ticks.size() / float(sent), 0.0, 1.0)


## One line of numbers for automated tests to parse.
func stats_line() -> String:
	return "CLIENT_STATS name=%s ticks=%d snapshots=%d corrections=%d corr_avg=%.4f corr_max=%.4f pending_max=%d shots=%d hits=%d headshots=%d kills=%d deaths=%d distance=%.1f ping=%.0f fps=%.0f worst_frame_ms=%.1f looted=%d blasts=%d score=%d assists=%d swaps=%d panes=%d vaults=%d switches=%d" % [
		player_name, stat_ticks, stat_snapshots, stat_corrections, stat_correction_sum / maxi(stat_corrections, 1),
		stat_correction_max, stat_pending_max, stat_shots, stat_hits, stat_headshots, stat_kills, stat_deaths, stat_distance, ping_ms,
		stat_frames / maxf(stat_frame_time, 0.001), stat_frame_max * 1000.0, stat_looted, stat_blasts,
		stat_score, stat_assists, stat_swaps, stat_panes, stat_vaults, stat_switches]
