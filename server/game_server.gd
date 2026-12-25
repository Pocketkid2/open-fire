class_name GameServer
extends Node
## The authoritative game: owns every player's state, simulates bullets, runs
## the match and tells clients what happened.
##
## One tick: read packets, advance each player by their queued input, move
## bullets and test them against where targets were from the shooter's point of
## view, update the match, then send snapshots.

const DT := NetConfig.TICK_DT
const TICK_RATE := NetConfig.TICK_RATE

const RESPAWN_TICKS := 5 * TICK_RATE
const SPAWN_PROTECT_TICKS := TICK_RATE
const REGEN_DELAY_TICKS := 5 * TICK_RATE
const REGEN_PER_SECOND := 20.0
const INTERMISSION_SECONDS := 8
## Added to that when the next round is on another map, for everyone to load it.
const MAP_LOAD_SECONDS := 3
## Vote counts go out at most this often, however fast people change their minds.
const VOTES_INTERVAL := 6
## How long after changing sides a player has to stay there.
const SWITCH_TICKS := 10 * TICK_RATE
const MAX_QUEUED_INPUTS := 20
## Whoever connects has this many seconds to say who they are, and whoever was
## turned away as many to go.
const HELLO_SECONDS := 5
const GOING_SECONDS := 3
const HEAR_RANGE := 38.0
const HEAR_RANGE_SUPPRESSED := 12.0
const MAX_DROPS := 32
const MAX_GRENADES := 48
## A grenade blows out windows this close, in metres.
const GLASS_BLAST_RANGE := 7.0
## Points for the player who gets a kill, and for each other player who hurt
## the victim first: one point per health they took, within these limits.
const KILL_POINTS := 100
const ASSIST_MIN := 10
const ASSIST_MAX := 80
const SPOT_POINTS := 10 ## for having spotted someone another player then killed
## Extra points for a kill from far off: LONGSHOT_POINTS from LONGSHOT_FROM
## metres and as much again for every LONGSHOT_STEP further, up to
## LONGSHOT_FULL. From SNIPE_FROM on it is a snipe, which pays its own bonus
## in place of that one.
const LONGSHOT_FROM := 75
const LONGSHOT_STEP := 25
const LONGSHOT_FULL := 150
const LONGSHOT_POINTS := 25
const SNIPE_FROM := 200
const SNIPE_POINTS := 200
const HEADSHOT_POINTS := 50
const MELEE_POINTS := 50
## For each kill after the first with a single shot.
const COLLATERAL_POINTS := 100
## For taking a point, and the hill: shared evenly by everybody of the team who
## is in it at that moment, but nobody gets less than TAKEN_LEAST.
const TAKEN_POINTS := 300
const HILL_TAKEN_POINTS := 500
const TAKEN_LEAST := 50
## For being in a place your team has: HOLD_POINTS every HOLD_SLOW seconds at
## first, and ever more often until it is every HOLD_FAST after HOLD_RAMP
## seconds. Whoever is out of it for longer than HOLD_GRACE starts over.
const HOLD_POINTS := 10
const HOLD_SLOW := 5.0
const HOLD_FAST := 2.0
const HOLD_RAMP := 60.0
const HOLD_GRACE := 3.0
## Extra for a kill in defence of a place your team has: from inside it, on
## somebody no further than DEFEND_RANGE from the middle, or from anywhere, on
## somebody who is in it to take it. Once a kill, also when it is both.
const DEFEND_POINTS := 50
const DEFEND_RANGE := 20.0
## How far down and up `damage_mult` goes.
const DAMAGE_LEAST := 0.5
const DAMAGE_MOST := 2.0

# --- configuration, set before the node enters the tree
var port := NetConfig.DEFAULT_PORT
var max_players := 16
## Connections let in from one internet address, which people in one household,
## or one school, share. This computer itself has no limit.
var per_address := 8
## Who may come in, and who may throw others out.
var door: Door = null
## Bots top the server up to this many players and leave as humans join.
var fill := 0
var bot_skill := 0.5
## Everything that hurts does this many times its damage. For trying things out.
var damage_mult := 1.0
var map_name := "" ## the first one, or "" for any of MapDB.ballot()
var mode := GameMode.DEATHMATCH ## of the first round
## The team score that ends a round, for each GameMode.
var limits: Array[int] = GameMode.LIMITS.duplicate()
var clock := DayClock.new()
var round_seconds := 600
var print_stats := false
## Shut down once every human has left. Used by servers a client starts for itself.
var quit_when_empty := false
## Pause the match while nobody is connected, bots or not, and look only a few
## times a second whether somebody is at the door. Off unless asked for, so that
## tests can step an empty server.
var hibernates := false
var net_lag_ms := 0.0
var net_jitter_ms := 0.0
var net_loss := 0.0
## Test switches. bot_mode "" is normal play; "still" and "strafe" turn bots
## into target dummies. bot_team forces every bot onto one team and every
## human onto the other. lag_compensation off shows what it is worth.
var bot_mode := ""
var bot_team := -1
var lag_compensation := true
## Let the shooter's game know where in its cone every bullet goes. On the Range it
## does, so that its panel can say what each shot really went through.
var known_spread := false

# --- state
var transport: NetTransport
var map: MapBase
var probe: MoveProbe
var tick := 0
var players: Dictionary = {} # pid -> ServerPlayer
var projectiles: Array[Projectile] = []
## Ammunition lying where players fell, oldest first.
var drops: Array[AmmoDrop] = []
var grenades: Array[Grenade] = []
var scores: Array[int] = [0, 0]
var phase := Protocol.PHASE_PLAYING
var phase_end_tick := 0
## True while the next round is waiting for everyone to load its map.
var map_chosen := false
var next_mode := GameMode.DEATHMATCH
## The points or the hill of this round, and which of the map's places they are.
var objectives: Array[Objective] = []
var picks := PackedInt32Array()
var rng := RandomNumberGenerator.new()
var _dice := RandomNumberGenerator.new() ## where bullets go: for nothing else, so that nothing else gives it away
var spotting := Spotting.new()
var sight := Sight.new()

var _peer_pid: Dictionary = {} # ENet peer -> pid
## Peers that are not in the match, or no longer: by when, in msec, they have to
## be, or to be gone. Those turned away are not listened to any more.
var _waiting: Dictionary = {}
var _refused: Dictionary = {}
var _asked: Dictionary = {} ## those asked for the password -> [what has to be answered, how often]
## When the clock on the wall and the ticks last agreed, in microseconds.
var _tick_zero := 0
var _shots: Array = []
var _regen_acc := 0.0
var _next_drop_id := 1
const HIBERNATE_AFTER := 5 * TICK_RATE ## ticks without anybody connected
const HIBERNATE_RATE := 10 ## looks at the door per second
var hibernating := false
var _alone_ticks := 0
var _awake_fps := 0

var _next_grenade_id := 1
var _empty_seconds := 0
var _votes_changed := false
var _started := false

# stats
var total_kills := 0
var total_shots := 0
var total_hits := 0
var total_thrown := 0
var total_dazzled := 0
var total_refused := 0
var total_thrown_out := 0
var total_looted := 0
var total_swapped := 0
var total_panes := 0
var total_switches := 0
var total_taken := 0
## Deaths by what caused them: gun, melee, grenade, fall.
var total_deaths_by := PackedInt32Array([0, 0, 0, 0])
var _tick_usec_sum := 0
var _tick_usec_max := 0
var _tick_count := 0
var _stats_bytes := 0
var _stats_time := 0


func _ready() -> void:
	rng.randomize()
	_dice.randomize()
	spotting.server = self
	sight.server = self
	if door == null:
		door = Door.new()
	WeaponDB.load_all()
	if map_name != "" and not MapDB.has(map_name):
		print("There is no map called %s." % map_name)
	map_name = MapDB.pick(map_name, rng)
	known_spread = known_spread or map_name == "range"
	clock.new_round(0, rng)
	map = MapDB.instantiate(map_name)
	map.swapped = _draw_ends(map)
	add_child(map)
	probe = MoveProbe.new()
	probe.ladders = map.ladders
	add_child(probe)
	next_mode = mode
	_set_objectives()

	transport = NetTransport.new()
	transport.sim_lag_ms = net_lag_ms
	transport.sim_jitter_ms = net_jitter_ms
	transport.sim_loss = net_loss
	add_child(transport)
	var err := transport.host(port, NetConfig.MAX_PLAYERS)
	if err != OK:
		push_error("Server: cannot listen on UDP port %d (%s)" % [port, error_string(err)])
		get_tree().quit(1)
		return
	transport.peer_connected.connect(_on_peer_connected)
	transport.peer_disconnected.connect(_on_peer_disconnected)
	transport.packet.connect(_on_packet)

	phase_end_tick = round_seconds * TICK_RATE
	_stats_time = Time.get_ticks_msec()
	_tick_zero = Time.get_ticks_usec()
	_started = true
	print("Open Fire server %s: %s on %s, UDP port %d, %d Hz, bots fill to %d, navmesh %d polygons" % [
		BuildInfo.id(), GameMode.title(mode), map.display_name, port, TICK_RATE, fill, map.nav_polygon_count()])
	print("Only clients running build %s can join%s." % [BuildInfo.id(), "" if door.password == "" else ", and only with the password"])
	if damage_mult != 1.0:
		print("Damage is multiplied by %.2f." % damage_mult)
	_balance_bots()


func _physics_process(_delta: float) -> void:
	if not _started:
		return
	var t0 := Time.get_ticks_usec()
	transport.poll()
	if tick % TICK_RATE == 0:
		_clear_the_door()
	if hibernates and _hibernate():
		return
	tick += 1
	_make_up_time()
	if tick % 10 == 0:
		_measure()

	if phase == Protocol.PHASE_PLAYING:
		for p: ServerPlayer in players.values():
			if p.is_bot:
				_sim(p, p.brain.think(tick))
			else:
				_run_inputs(p)
		for p: ServerPlayer in players.values():
			p.record(tick)
		_step_projectiles()
		_step_swings()
		_step_grenades()
		_step_zones()
		_upkeep()
		_step_objectives()
		spotting.update()
		if tick >= phase_end_tick or scores.max() >= limits[mode]:
			_end_round()
	else:
		# Intermission: nobody moves, but keep acknowledging inputs.
		for p: ServerPlayer in players.values():
			if not p.inputs.is_empty():
				p.last_seq = p.inputs[p.inputs.size() - 1].seq
				p.inputs.clear()
			p.record(tick)
		if tick >= phase_end_tick:
			if map_chosen:
				_start_round()
			else:
				_choose_map()

	sight.update()
	if _votes_changed and tick % VOTES_INTERVAL == 0:
		_send_votes()
	if tick % NetConfig.SNAPSHOT_INTERVAL == 0:
		_send_snapshots()
	if tick % TICK_RATE == 0:
		_send_scores()
		_tell_aim()
	transport.flush()

	var used := Time.get_ticks_usec() - t0
	_tick_usec_sum += used
	_tick_usec_max = maxi(_tick_usec_max, used)
	_tick_count += 1
	if print_stats and tick % (5 * TICK_RATE) == 0:
		_print_stats()
	if quit_when_empty and tick % TICK_RATE == 0:
		_empty_seconds = 0 if not _peer_pid.is_empty() else _empty_seconds + 1
		if _empty_seconds > 20:
			print("No players left, shutting down.")
			get_tree().quit()


## Whether there is nothing to do for want of anybody to do it for.
func _hibernate() -> bool:
	if transport.peer_count() > 0:
		_alone_ticks = 0
		_wake()
		return false
	if not hibernating:
		_alone_ticks += 1
		if _alone_ticks < HIBERNATE_AFTER:
			return false
		hibernating = true
		_awake_fps = Engine.max_fps
		Engine.max_fps = HIBERNATE_RATE
		Engine.physics_ticks_per_second = HIBERNATE_RATE
		print("Nobody is here. The match is paused until somebody connects.")
	return true


## The match goes on where it stopped, or the server ends.
func _wake(leaving := false) -> void:
	if not hibernating:
		return
	hibernating = false
	Engine.max_fps = _awake_fps
	Engine.physics_ticks_per_second = TICK_RATE
	_tick_zero = Time.get_ticks_usec() - tick * 1000000 / TICK_RATE
	_stats_time = Time.get_ticks_msec()
	_stats_bytes = transport.bytes_out
	if not leaving:
		print("Somebody is connecting. The match goes on.")


func _exit_tree() -> void:
	_wake(true)


# ------------------------------------------------------------------ players

func _run_inputs(p: ServerPlayer) -> void:
	var q := p.inputs
	if q.is_empty():
		p.starved_ticks += 1
		p.owed = minf(p.owed + 1.0, MAX_QUEUED_INPUTS)
		return
	# After a long stall, skip ahead rather than fast-forwarding the player.
	while q.size() > MAX_QUEUED_INPUTS:
		p.last_seq = q[0].seq
		q.remove_at(0)
		p.skipped += 1
	# Normally one command per tick. If a small backlog builds (the client's
	# clock runs a touch fast, or packets bunched up), work it off two at a time,
	# but only for as many ticks as went by without any command from them:
	# somebody who just sends more of them moves and fires no faster.
	p.owed = move_toward(p.owed, ServerPlayer.OWED_FREE, ServerPlayer.CATCH_UP if p.owed < ServerPlayer.OWED_FREE else ServerPlayer.LAPSE)
	var budget := 1
	if q.size() > 2 and p.owed >= 1.0:
		p.owed -= 1.0
		budget = 2
	while budget > 0 and not q.is_empty():
		var cmd: InputCmd = q[0]
		q.remove_at(0)
		_sim(p, cmd)
		p.last_seq = cmd.seq
		budget -= 1


## Ticks the server itself has lost, because it was held up for longer than the
## engine catches up with, are owed to everybody: the players' own went on.
func _make_up_time() -> void:
	var behind := (Time.get_ticks_usec() - _tick_zero) * TICK_RATE / 1000000 - tick
	var lost := behind - Engine.max_physics_steps_per_frame
	if lost <= 0:
		return
	_tick_zero += lost * 1000000 / TICK_RATE
	for p: ServerPlayer in players.values():
		p.owed = minf(p.owed + lost, MAX_QUEUED_INPUTS)


## How long the way to each player and back is, and with that how far in the
## past they can have been looking. What they say themselves is not asked for.
func _measure() -> void:
	for p: ServerPlayer in players.values():
		if p.is_bot:
			continue
		transport.ping(p.peer)
		var there_and_back := transport.round_trip(p.peer)
		p.ping_ms = roundi(there_and_back.x)
		p.rewind = minf((there_and_back.x + there_and_back.y) * TICK_RATE / 1000.0 + NetConfig.INTERP_TICKS + NetConfig.REWIND_SLACK, NetConfig.MAX_REWIND_TICKS)


func _sim(p: ServerPlayer, cmd: InputCmd) -> void:
	_shots.clear()
	var pressed := cmd.buttons & ~p.state.prev_buttons
	# How far in the past was this player seeing everyone else?
	var lag := 0.0
	if not p.is_bot and lag_compensation:
		lag = clampf(tick - cmd.render_tick, 0.0, p.rewind)
	p.lag = lag
	var spot_wait := p.state.spot_wait
	PlayerSim.step(p.state, cmd, probe, DT, p.pid, _shots, -1 if known_spread else _dice.randi())
	p.last_cmd = cmd
	if p.is_bot:
		# How badly bots aim, and the kick with it, is up to BotBrain.
		p.state.recoil = Vector2.ZERO
		p.state.recoil_vel = Vector2.ZERO
	elif p.state.alive:
		p.aim.tick(Vector2(cmd.pitch, cmd.yaw), p.state.recoil)
	if p.state.alive and not drops.is_empty():
		if pressed & InputCmd.USE != 0:
			_swap(p)
		_pick_up(p)
	if p.state.spot_wait > spot_wait:
		spotting.spot(p, lag)
		_broadcast(PackedByteArray([Protocol.S_POINT, p.pid]), false, p.peer)
	if not _shots.is_empty() and _shots[0].throw:
		_throw(p, _shots[0])
		p.shot_tick = tick
		if WeaponDB.get_def(_shots[0].weapon).launches():
			_alert_bots(p, false)
	elif not _shots.is_empty():
		var w := Protocol.writer(Protocol.S_SHOT)
		w.put_u8(p.pid)
		w.put_u8(_shots[0].weapon)
		Protocol.put_v3(w, _shots[0].origin)
		w.put_u8(_shots.size())
		var used := WeaponDB.get_def(_shots[0].weapon, _shots[0].mods)
		if used.is_melee():
			p.swing = MeleeSwing.start(used, p.state.slot != PlayerState.SLOT_MELEE)
		var felled: Array = []
		var record: AimRecord.Shot = null
		if not p.is_bot and not used.is_melee():
			record = p.aim.shoot(_far_off(p, lag))
		for ev: ShotEvent in _shots:
			if not used.is_melee():
				var b := Projectile.from_shot(ev, p.pid, p.team, lag)
				b.felled = felled
				b.record = record
				projectiles.append(b)
			Protocol.put_dir(w, ev.dir)
		total_shots += 1
		p.shot_tick = tick
		_broadcast(w.data_array, false, p.peer)
		_alert_bots(p, used.suppressed or used.is_melee())
	if p.state.alive and not p.state.on_floor and not p.state.climbing and not map.panes.is_empty():
		# Diving or vaulting through a window takes the glass with it.
		for pane in probe.glass_around(p.state.pos):
			_shatter(pane, pane.nearest(p.state.pos + Vector3(0.0, 0.6, 0.0)), p.state.vel)
	if p.state.alive and p.state.pos.y < MapBase.KILL_Y:
		_kill(p, null, 0, false)


## Whether `p` is looking close by an enemy who is some way off, going by where they
## all were `lag` ticks ago.
func _far_off(p: ServerPlayer, lag: float) -> bool:
	var eye := p.state.eye_pos()
	var ahead := DetRng.cone(p.state.yaw, p.state.pitch, 0.0, 0)
	for q: ServerPlayer in players.values():
		if q.team == p.team:
			continue
		q.history_at(tick - lag)
		var to := q.hist_pos + Vector3(0.0, Hitbox.chest_y(q.hist_crouch), 0.0) - eye
		if q.hist_alive and to.length() > AimRecord.FAR and ahead.angle_to(to) < AimRecord.CLOSE:
			return true
	return false


func _alert_bots(shooter: ServerPlayer, quiet: bool) -> void:
	var hear := HEAR_RANGE_SUPPRESSED if quiet else HEAR_RANGE
	for q: ServerPlayer in players.values():
		if q.is_bot and q.team != shooter.team and q.state.alive:
			if q.state.pos.distance_squared_to(shooter.state.pos) < hear * hear and rng.randf() < 0.25:
				q.brain.on_heard(shooter.state.pos, tick)


func _upkeep() -> void:
	_regen_acc += REGEN_PER_SECOND * DT
	var regen := int(_regen_acc)
	_regen_acc -= regen
	for p: ServerPlayer in players.values():
		var st := p.state
		if st.alive:
			if regen > 0 and st.health < PlayerState.MAX_HEALTH and tick - p.last_damage_tick > REGEN_DELAY_TICKS:
				p.healed(regen, st.health)
				st.health = mini(st.health + regen, PlayerState.MAX_HEALTH)
		elif tick >= p.respawn_tick and (p.is_bot or p.spawn_asked or p.auto_spawn and p.watching < 0):
			_spawn(p)
	while not drops.is_empty() and drops[0].expired(tick):
		drops.remove_at(0)


func _spawn(p: ServerPlayer) -> void:
	var primary := p.want_primary
	var primary_mods := p.want_primary_mods
	var sidearm := p.want_sidearm
	var sidearm_mods := p.want_sidearm_mods
	var melee := p.want_melee
	var nade := p.want_nade
	if p.is_bot:
		melee = WeaponDB.melees[rng.randi() % WeaponDB.melees.size()]
		nade = p.brain.pick_grenade()
		primary = p.brain.pick_gun(WeaponDB.primaries)
		primary_mods = WeaponDB.random_mods(primary, rng)
		sidearm = p.brain.pick_gun(WeaponDB.sidearms)
		sidearm_mods = WeaponDB.random_mods(sidearm, rng)
	if primary < 0:
		primary = WeaponDB.primaries[0]
		primary_mods = WeaponDB.default_mods(primary)
	if sidearm < 0:
		sidearm = WeaponDB.sidearms[0]
		sidearm_mods = WeaponDB.default_mods(sidearm)
	p.spawn_asked = false
	p.entered = true
	p.killer = -1
	p.watching = -1
	p.aim.moved()
	sight.renew(p)
	var spot := _pick_spawn(p.team)
	PlayerSim.spawn(p.state, spot[0], spot[1], primary, sidearm, primary_mods, sidearm_mods, melee, nade)
	p.swing = null
	p.hurt_by.clear()
	p.dazzled_until = 0
	var lw := Protocol.writer(Protocol.S_LOADOUT)
	lw.put_u8(p.pid)
	Protocol.put_loadout(lw, p.state.loadout())
	_broadcast(lw.data_array, true)
	# Target dummies get no spawn protection, so tests count every hit.
	p.protect_until = tick + (SPAWN_PROTECT_TICKS if bot_mode == "" else 0)
	p.last_damage_tick = -100000
	if p.is_bot:
		p.brain.on_spawn()


## The team spawn point farthest from any living enemy, with a little randomness.
func _pick_spawn(team: int) -> Array:
	var spots := map.spawns_of(team)
	var best: Array = spots[0]
	var best_score := -INF
	for s: Array in spots:
		var pos: Vector3 = s[0]
		var nearest_enemy := 200.0
		var crowded := 0.0
		for q: ServerPlayer in players.values():
			if not q.state.alive:
				continue
			var d := q.state.pos.distance_to(pos)
			if q.team != team:
				nearest_enemy = minf(nearest_enemy, d)
			elif d < 1.2:
				crowded = 100.0
		var score := minf(nearest_enemy, 40.0) - crowded + rng.randf() * 6.0
		if score > best_score:
			best_score = score
			best = s
	return best


# ------------------------------------------------------------------ bullets

func _step_projectiles() -> void:
	var i := 0
	while i < projectiles.size():
		var b := projectiles[i]
		b.advance(DT)
		if not b.dead:
			_collide(b)
		if b.dead:
			projectiles[i] = projectiles[projectiles.size() - 1]
			projectiles.pop_back()
		else:
			i += 1


## Follow a bullet along the segment it flew this tick, through whatever it can
## go through on the way.
func _collide(b: Projectile) -> void:
	while _hit_next(b):
		pass


## Find the first thing in the way of a bullet and deal with it. Returns true if
## it got through and there may be more.
func _hit_next(b: Projectile) -> bool:
	var a := b.seg_from
	var c := b.seg_to
	var seg_len := a.distance_to(c)
	if seg_len < 0.0001:
		return false
	var limit := seg_len
	var world := probe.ray(a, c)
	if not world.is_empty():
		limit = a.distance_to(world.position)

	# Test against where each enemy was when the shooter saw them.
	var def := WeaponDB.get_def(b.weapon, b.mods)
	var dir := (c - a) / seg_len
	var when := tick - b.lag
	var victim: ServerPlayer = null
	var zone := Hitbox.ZONE_TORSO
	for q: ServerPlayer in players.values():
		if q.team == b.team or q.pid == b.owner or b.passed.has(q.pid):
			continue
		q.history_at(when)
		if not q.hist_alive:
			continue
		var t := Hitbox.test(q.hist_pos, q.hist_crouch, a, c, q.hist_yaw, q.hist_tilt)
		if t >= 0.0 and t < limit:
			limit = t
			victim = q
			zone = Hitbox.hit_zone
	# A pane of glass on the way comes down and slows the bullet a little, so what
	# lies beyond has to be looked at again.
	if not map.panes.is_empty():
		for found: Array in probe.glass_between(a, a + dir * limit):
			_shatter(found[0], found[1], b.vel)
			return b.through_glass(a.distance_to(found[1]), found[0])
	if victim != null:
		var dmg := def.damage_at(b.distance + limit) * b.kept
		if zone == Hitbox.ZONE_HEAD:
			dmg *= def.head_mult
		elif zone == Hitbox.ZONE_LEGS:
			dmg *= def.legs_mult
		if b.record != null:
			b.record.landed(zone == Hitbox.ZONE_HEAD)
		_damage(victim, players.get(b.owner), dmg, zone, b.weapon, Vector3.INF, b.distance + limit, b.felled)
		if victim.is_bot and bot_mode != "":
			# Target dummies stop every bullet, so tests count one hit a shot.
			b.dead = true
			return false
		# It carries on from where it went in, so a wall they lean on still counts.
		b.passed.append(victim.pid)
		var thick := Hitbox.depth(victim.hist_pos, victim.hist_crouch, a + dir * limit, dir, victim.hist_yaw, victim.hist_tilt)
		b.note(Surface.BODY, thick, Surface.cost(Surface.BODY, thick), limit)
		return b.go_through(limit, 0.0, Surface.cost(Surface.BODY, thick))
	if not world.is_empty():
		var solid := probe.through(world, dir, b.punch())
		b.note(Surface.of(world.collider, world.shape), solid.x, solid.y, limit)
		return b.go_through(limit, solid.x, solid.y)
	b.distance += seg_len
	return false


# ------------------------------------------------------------------ melee

func _step_swings() -> void:
	for p: ServerPlayer in players.values():
		if p.swing == null:
			continue
		if not p.state.alive or _cut(p, p.swing) or p.swing.ticks_left <= 1:
			p.swing = null
		else:
			p.swing.ticks_left -= 1


## One tick of a swing, from where the player stands and looks by now. Returns true
## if it hit somebody, which ends it.
func _cut(p: ServerPlayer, swing: MeleeSwing) -> bool:
	var def := WeaponDB.get_def(swing.weapon)
	var eye := p.state.eye_pos()
	var view := Basis.from_euler(Vector3(p.state.pitch, p.state.yaw, 0.0))
	var ahead := view * Vector3.FORWARD
	if swing.fresh:
		swing.fresh = false
		var wall := probe.ray(eye, eye + ahead * def.reach)
		_smash(eye, wall.position if not wall.is_empty() else eye + ahead * def.reach)
	var fan := MeleeSwing.fan(def, swing.left_handed)
	var when := tick - p.lag
	var far := def.reach + 2.0 # nobody is longer than that, even lying down
	var nearest := fan.size()
	var victim: ServerPlayer = null
	var zone := Hitbox.ZONE_TORSO
	var at := Vector3.ZERO
	for q: ServerPlayer in players.values():
		if q.team == p.team or q.pid == p.pid:
			continue
		# Where they were when the one swinging saw them, as with bullets.
		q.history_at(when)
		if not q.hist_alive or q.hist_pos.distance_squared_to(eye) > far * far:
			continue
		for i in nearest:
			var line := view * fan[i]
			var t := Hitbox.test(q.hist_pos, q.hist_crouch, eye, eye + line * def.reach, q.hist_yaw, q.hist_tilt, MeleeSwing.EDGE)
			if t < 0.0:
				continue
			var hit_zone := Hitbox.hit_zone
			if not probe.ray(eye, eye + line * t).is_empty():
				continue # there is a wall between
			nearest = i
			victim = q
			zone = hit_zone
			at = eye + line * t
			break
	if victim == null:
		return false
	_smash(eye, at)
	var dmg := def.damage_near
	if zone == Hitbox.ZONE_HEAD:
		dmg *= def.head_mult
	elif zone == Hitbox.ZONE_LEGS:
		dmg *= def.legs_mult
	# From behind: they are looking the same way as whoever hits them.
	var to_them := victim.hist_pos - p.state.pos
	to_them.y = 0.0
	if to_them.length_squared() < 0.01:
		to_them = Vector3(ahead.x, 0.0, ahead.z)
	if to_them.normalized().dot(Basis(Vector3.UP, victim.hist_yaw) * Vector3.FORWARD) > 0.5:
		dmg *= def.back_mult
	_damage(victim, p, dmg, zone, swing.weapon, Vector3.INF, 0.0, [])
	return true


## Break the windows between two points, if there are any.
func _smash(from: Vector3, to: Vector3) -> void:
	if not map.panes.is_empty():
		for found: Array in probe.glass_between(from, to):
			_shatter(found[0], found[1], to - from)


# ------------------------------------------------------------------ glass

## Break a window and tell everyone. `along` is which way whatever broke it
## was going: the pieces are thrown that way.
func _shatter(pane: GlassPane, at: Vector3, along: Vector3) -> void:
	if map.break_pane(pane.index) == null:
		return
	total_panes += 1
	var w := Protocol.writer(Protocol.S_GLASS)
	w.put_u16(pane.index)
	Protocol.put_v3(w, at)
	Protocol.put_dir(w, along.normalized() if along.length_squared() > 0.0001 else pane.normal())
	_broadcast(w.data_array, true)


# ------------------------------------------------------------------ grenades

func _throw(p: ServerPlayer, ev: ShotEvent) -> void:
	var g := Grenade.thrown(ev, p.state.vel, probe, _next_grenade_id, p.pid, p.team)
	_next_grenade_id = (_next_grenade_id % 65535) + 1
	grenades.append(g)
	total_thrown += 1
	if grenades.size() > MAX_GRENADES:
		grenades.remove_at(0)
	var w := Protocol.writer(Protocol.S_GRENADE)
	g.write(w)
	_broadcast(w.data_array, true)


func _step_grenades() -> void:
	var i := 0
	while i < grenades.size():
		var g := grenades[i]
		if g.host >= 0:
			_carry(g)
		var was := g.pos
		var loose := not g.resting
		g.step(probe, DT)
		if loose and WeaponDB.get_def(g.weapon).contact != WeaponDef.CONTACT_BOUNCES:
			_meet_somebody(g, was)
		if not g.resting and not map.panes.is_empty():
			for found: Array in probe.glass_between(was, g.pos):
				_shatter(found[0], found[1], g.vel)
		if g.fuse <= 0:
			grenades.remove_at(i)
			_explode(g)
		else:
			i += 1


## One of those that do not bounce has flown on from `was`: the first enemy on
## the way stops it.
func _meet_somebody(g: Grenade, was: Vector3) -> void:
	var victim: ServerPlayer = null
	var nearest := INF
	for q: ServerPlayer in players.values():
		if q.team == g.team or not q.state.alive:
			continue
		var t := g.reaches(was, q.state)
		if t >= 0.0 and t < nearest:
			nearest = t
			victim = q
	if victim == null:
		return
	g.meet(was + (g.pos - was).normalized() * nearest)
	if g.fuse > 0:
		g.stick_to(victim.pid, victim.state.pos, victim.state.yaw)
		_send_stuck(g)


## One that is stuck to somebody goes with them, and falls off when they do.
func _carry(g: Grenade) -> void:
	var q: ServerPlayer = players.get(g.host)
	if q != null and q.state.alive:
		g.ride(q.state.pos, q.state.yaw)
		return
	g.fall_from(g.pos)
	_send_stuck(g)


func _send_stuck(g: Grenade) -> void:
	var w := Protocol.writer(Protocol.S_STUCK)
	w.put_u16(g.id)
	w.put_u8(g.host if g.host >= 0 else Protocol.NO_PLAYER)
	Protocol.put_v3(w, g.hold if g.host >= 0 else g.pos)
	_broadcast(w.data_array, true)


## Whom a grenade does something to: enemies and whoever threw it, not their team.
static func _minds(q: ServerPlayer, team: int, owner: int) -> bool:
	return q.state.alive and (q.team != team or q.pid == owner)


func _explode(g: Grenade) -> void:
	var w := Protocol.writer(Protocol.S_EXPLODE)
	w.put_u16(g.id)
	Zone.write_blast(w, g.weapon, g.owner, g.team, g.pos)
	_broadcast(w.data_array, true)
	var def := WeaponDB.get_def(g.weapon)
	# Lifted a little so a grenade lying on the floor is not shielded by it.
	var centre := g.pos + Vector3(0.0, 0.12, 0.0)
	match def.effect:
		WeaponDef.EFFECT_BLAST:
			_blast(g, def, centre)
		WeaponDef.EFFECT_FLASH:
			_flash(g, def, centre)
		_:
			var zone := Zone.left_by(g.weapon, g.pos, probe, g.owner, g.team)
			zone.dud = g.dud
			Zone.add(probe.zones, zone)
			if zone.smoke:
				return
	# Everyone nearby heard that.
	var thrower: ServerPlayer = players.get(g.owner)
	for q: ServerPlayer in players.values():
		if q.is_bot and q.state.alive and q.team != g.team and rng.randf() < 0.5:
			if q.state.pos.distance_squared_to(g.pos) < HEAR_RANGE * HEAR_RANGE:
				q.brain.on_heard(thrower.state.pos if thrower else g.pos, tick)


## Blind everybody who can see it, for as long as they were looking its way.
func _flash(g: Grenade, def: WeaponDef, centre: Vector3) -> void:
	for q: ServerPlayer in players.values():
		if g.dud or not _minds(q, g.team, g.owner) or tick < q.protect_until:
			continue
		var eye := q.state.eye_pos()
		var seconds := Grenade.dazzle(def, centre, eye, q.state.yaw, q.state.pitch)
		if seconds <= 0.0 or not probe.view_clear(centre, eye):
			continue
		q.dazzled_until = maxi(q.dazzled_until, tick + roundi(seconds * TICK_RATE))
		q.dazzled_by = g.owner
		total_dazzled += 1
		if not q.is_bot:
			var w := Protocol.writer(Protocol.S_DAZZLED)
			w.put_u8(clampi(roundi(seconds * 50.0), 0, 255))
			transport.send(q.peer, w.data_array, true)


## Smoke hangs, fires burn whoever stands in them, and both come to an end.
func _step_zones() -> void:
	Zone.step(probe.zones)
	for z in probe.zones:
		if z.smoke or z.dud or z.age % Zone.BURN_EVERY != 0:
			continue
		var bite := WeaponDB.get_def(z.weapon).damage_near
		for q: ServerPlayer in players.values():
			if _minds(q, z.team, z.owner) and z.burns(q.state.pos):
				_damage(q, players.get(z.owner), bite, Hitbox.ZONE_LEGS, z.weapon, z.pos)


func _blast(g: Grenade, def: WeaponDef, centre: Vector3) -> void:
	var thrower: ServerPlayer = players.get(g.owner)
	for q: ServerPlayer in players.values():
		if g.dud or not _minds(q, g.team, g.owner):
			continue
		var st := q.state
		var near := Hitbox.nearest(st.pos, st.crouch_t, st.yaw, st.lie_tilt, centre)
		var dmg := Grenade.blast_damage(def, near.distance_to(centre))
		if dmg < 1.0:
			continue
		# Cover works: something solid between the blast and all of you stops it.
		var exposed := false
		for at: Vector3 in [Hitbox.chest(st.pos, st.crouch_t, st.yaw, st.lie_tilt), st.pos + Vector3(0.0, Hitbox.head_y(st.crouch_t), 0.0),
				Hitbox.foot(st.pos, st.crouch_t, st.yaw, st.lie_tilt)]:
			if probe.line_clear(centre, at):
				exposed = true
				break
		if exposed:
			_damage(q, thrower, dmg, Hitbox.ZONE_TORSO, g.weapon, g.pos)
	# Windows it can reach are blown out.
	for pane in map.panes:
		if pane.broken:
			continue
		var near := pane.nearest(centre)
		if near.distance_to(centre) < GLASS_BLAST_RANGE and probe.line_clear(centre, near):
			_shatter(pane, near, near - centre)


## `origin` is where the damage came from when that is not where the attacker
## stands. `flown` is how many metres the bullet had flown, 0 for anything else.
func _damage(victim: ServerPlayer, attacker: ServerPlayer, full: float, zone: int, weapon: int, origin := Vector3.INF, flown := 0.0, felled: Array = []) -> void:
	if not victim.state.alive or tick < victim.protect_until:
		return
	total_hits += 1
	var amount := maxi(1, roundi(full * damage_mult))
	# Target dummies report hits but never die, so tests measure registration alone.
	if not (victim.is_bot and bot_mode != ""):
		if attacker:
			victim.took_from(attacker.pid, mini(amount, victim.state.health))
		victim.state.health -= amount
	victim.last_damage_tick = tick
	var killed := victim.state.health <= 0
	var from := attacker.state.pos if attacker else victim.state.pos
	if origin.is_finite():
		from = origin
	if attacker and not attacker.is_bot and attacker != victim:
		var w := Protocol.writer(Protocol.S_HIT)
		w.put_u8(victim.pid)
		w.put_u8(mini(amount, 255))
		w.put_u8(zone)
		w.put_u8(1 if killed else 0)
		transport.send(attacker.peer, w.data_array, true)
	if victim.is_bot:
		victim.brain.on_hurt(from, tick)
	else:
		var w := Protocol.writer(Protocol.S_HURT)
		w.put_u8(attacker.pid if attacker else Protocol.NO_PLAYER)
		w.put_u8(mini(amount, 255))
		Protocol.put_v3(w, from)
		transport.send(victim.peer, w.data_array, true)
	if killed:
		_kill(victim, attacker, weapon, zone == Hitbox.ZONE_HEAD, flown, not felled.is_empty())
		felled.append(victim.pid)


func _kill(victim: ServerPlayer, killer: ServerPlayer, weapon: int, headshot: bool, flown := 0.0, collateral := false) -> void:
	victim.state.alive = false
	victim.state.health = 0
	victim.deaths += 1
	victim.respawn_tick = tick + RESPAWN_TICKS
	victim.killer = killer.pid if killer != null and killer != victim else -1
	victim.looked = tick - Sight.EVERY
	var cause := 3
	if killer != null:
		var used := WeaponDB.get_def(weapon)
		cause = 2 if used.launches() else 0 if used.slot_type == WeaponDef.SLOT_UNDER else clampi(used.slot_type - 1, 0, 2)
	total_deaths_by[cause] += 1
	var credited: ServerPlayer = killer if killer != victim else null
	if credited:
		credited.kills += 1
		total_kills += 1
		_award(credited, Protocol.AWARD_KILL, KILL_POINTS, victim, flown)
		for bonus: Array in kill_bonuses(weapon, headshot, flown, collateral):
			_award(credited, bonus[0], bonus[1], victim, flown)
		if defends(credited, victim):
			_award(credited, Protocol.AWARD_DEFEND, DEFEND_POINTS, victim, flown)
		if mode == GameMode.DEATHMATCH:
			scores[credited.team] += 1
			_award(credited, Protocol.AWARD_TEAM, 1, victim)
	# Whoever had blinded them helped, even without a scratch.
	if tick < victim.dazzled_until and victim.dazzled_by != victim.pid:
		victim.took_from(victim.dazzled_by, ASSIST_MIN)
	# Everyone else on the other side who had hurt them gets an assist, worth
	# what they took. That holds when the victim finished the job themselves.
	for pid: int in victim.hurt_by:
		var helper: ServerPlayer = players.get(pid)
		if helper == null or helper == credited or helper.team == victim.team or victim.hurt_by[pid] < 1.0:
			continue
		_award(helper, Protocol.AWARD_ASSIST, clampi(roundi(victim.hurt_by[pid]), ASSIST_MIN, ASSIST_MAX), victim)
	victim.hurt_by.clear()
	# Whoever pointed them out shares in somebody else's kill, not in an accident.
	var spotter := spotting.spotter_of(victim)
	if credited != null and spotter != null and spotter != credited:
		_award(spotter, Protocol.AWARD_SPOT, SPOT_POINTS, victim)
	var w := Protocol.writer(Protocol.S_DEATH)
	w.put_u8(victim.pid)
	w.put_u8(killer.pid if killer else Protocol.NO_PLAYER)
	w.put_u8(weapon)
	w.put_u8(1 if headshot else 0)
	Protocol.put_distance(w, flown)
	# Whatever they were carrying stays where they fell, unless they fell off the map.
	var drop: AmmoDrop = null
	if victim.state.pos.y > MapBase.KILL_Y:
		drop = AmmoDrop.from_state(victim.state, _next_drop_id, tick)
		_next_drop_id = (_next_drop_id % 65535) + 1
		drops.append(drop)
		while drops.size() > MAX_DROPS:
			_remove_drop(drops[0])
	w.put_u8(1 if drop != null else 0)
	if drop != null:
		drop.write(w, tick)
	_broadcast(w.data_array, true)
	# A grenade with its pin out, or on the way out, falls from the hand live.
	if victim.state.cook > 0 or victim.state.pin_left > 0.0:
		_throw(victim, WeaponSim.fumble(victim.state))


## Walking over a drop is enough: `p` gets the loose rounds that fit their weapons.
func _pick_up(p: ServerPlayer) -> void:
	for d in drops:
		if d.empty() or not d.in_reach(p.state.pos):
			continue
		var got := d.take(p.state)
		if got[0] + got[1] > 0:
			total_looted += 1
			_send_loot(d, p.pid, got[0], got[1])


## The "use" key: exchange the gun in `p`'s hands for the nearest one lying in reach.
func _swap(p: ServerPlayer) -> void:
	var best: AmmoDrop = null
	var best_d := INF
	for d in drops:
		var dist := d.pos.distance_squared_to(p.state.pos)
		if dist < best_d and d.in_reach(p.state.pos) and d.can_swap(p.state):
			best = d
			best_d = dist
	if best == null:
		return
	best.swap(p.state, tick)
	# Its time on the ground starts again, so it goes to the back of the queue.
	drops.erase(best)
	drops.append(best)
	total_swapped += 1
	var w := Protocol.writer(Protocol.S_SWAP)
	w.put_u8(p.pid)
	Protocol.put_loadout(w, p.state.loadout())
	best.write(w, tick)
	_broadcast(w.data_array, true)


func _remove_drop(d: AmmoDrop) -> void:
	drops.erase(d)
	var w := Protocol.writer(Protocol.S_DROP_GONE)
	w.put_u16(d.id)
	_broadcast(w.data_array, true)


func _send_loot(d: AmmoDrop, pid: int, got_a: int, got_b: int) -> void:
	var w := Protocol.writer(Protocol.S_LOOT)
	w.put_u16(d.id)
	w.put_u16(d.rounds[0])
	w.put_u16(d.rounds[1])
	w.put_u8(pid)
	w.put_u16(got_a)
	w.put_u16(got_b)
	_broadcast(w.data_array, true)


# ------------------------------------------------------------------ match

func _end_round() -> void:
	phase = Protocol.PHASE_INTERMISSION
	phase_end_tick = tick + INTERMISSION_SECONDS * TICK_RATE
	projectiles.clear()
	drops.clear()
	grenades.clear()
	probe.zones.clear()
	spotting.clear()
	var winner := Protocol.NO_PLAYER
	if scores[0] != scores[1]:
		winner = 0 if scores[0] > scores[1] else 1
	_send_round(winner)
	print("Round over, %s: %s %d - %d %s" % [GameMode.title(mode), NetConfig.TEAM_NAMES[0], scores[0], scores[1], NetConfig.TEAM_NAMES[1]])


func _start_round() -> void:
	map_chosen = false
	phase = Protocol.PHASE_PLAYING
	phase_end_tick = tick + round_seconds * TICK_RATE
	clock.new_round(tick, rng)
	scores = [0, 0]
	drops.clear()
	grenades.clear()
	probe.zones.clear()
	map.restore_glass()
	_set_objectives()
	for p: ServerPlayer in players.values():
		p.score = 0
		p.kills = 0
		p.deaths = 0
		# Whoever is still in the menu they joined to stays there.
		if p.is_bot or p.watching < 0 and (p.entered or p.auto_spawn or p.spawn_asked):
			_spawn(p)
	_send_round(Protocol.NO_PLAYER)
	_send_scores()


## Begin a round of `next_mode`: where its points or its hill are is drawn
## afresh. A map without places for it gets a deathmatch.
func _set_objectives() -> void:
	mode = next_mode if GameMode.fits(next_mode, map) else GameMode.DEATHMATCH
	picks = PackedInt32Array()
	if mode == GameMode.POINT:
		var draws := map.point_draws()
		picks = draws[rng.randi() % draws.size()].duplicate()
	elif mode == GameMode.HILL:
		picks.append(rng.randi() % map.hill_spots.size())
	objectives = Objective.lay_out(mode, map, picks)


func _step_objectives() -> void:
	for o in objectives:
		o.inside.fill(0)
		for p: ServerPlayer in players.values():
			if p.state.alive and o.has(p.state.pos):
				o.inside[p.team] += 1
		if o.step(DT) == Objective.TAKEN:
			total_taken += 1
			var takers := players.values().filter(func(p: ServerPlayer) -> bool: return p.team == o.owner and p.state.alive and o.has(p.state.pos))
			for p: ServerPlayer in takers:
				_award(p, Protocol.AWARD_TAKEN, taken_points(o.hill, takers.size()), null)
		var paid := o.pay(DT)
		if paid > 0:
			scores[o.owner] += paid
	if not objectives.is_empty():
		for p: ServerPlayer in players.values():
			_step_holding(p)


## What each of `many` players gets for taking a point or the hill together.
static func taken_points(hill: bool, many: int) -> int:
	return maxi((HILL_TAKEN_POINTS if hill else TAKEN_POINTS) / maxi(many, 1), TAKEN_LEAST)


## Seconds from one payment for holding a place to the next, for somebody who
## has held it for `held` seconds.
static func hold_every(held: float) -> float:
	return lerpf(HOLD_SLOW, HOLD_FAST, clampf(held / HOLD_RAMP, 0.0, 1.0))


## Pay `p` for being in a place their team has. While an enemy is in it too the
## time stands still, as it does for the team.
func _step_holding(p: ServerPlayer) -> void:
	if not p.state.alive or p.holding != null and p.holding.owner != p.team:
		p.holding = null
	if not p.state.alive:
		return
	var at: Objective = null
	for o in objectives:
		if o.owner == p.team and o.has(p.state.pos):
			at = o
	if at == null:
		p.hold_away += DT
		if p.hold_away > HOLD_GRACE:
			p.holding = null
		return
	if at != p.holding:
		p.holding = at
		p.held = 0.0
		p.hold_due = hold_every(0.0)
	p.hold_away = 0.0
	if at.contested():
		return
	p.held += DT
	if p.held >= p.hold_due - 0.0001:
		p.hold_due += hold_every(p.held)
		_award(p, Protocol.AWARD_HOLD, HOLD_POINTS, null)


## Whether a kill is in defence of something the killer's team has.
func defends(killer: ServerPlayer, victim: ServerPlayer) -> bool:
	for o in objectives:
		if o.owner != killer.team:
			continue
		if o.has(victim.state.pos):
			return true
		if killer.state.alive and o.has(killer.state.pos) and o.pos.distance_to(victim.state.pos) <= DEFEND_RANGE:
			return true
	return false


## The people playing. Bots are only there to fill up.
func _human_count() -> int:
	var n := 0
	for p: ServerPlayer in players.values():
		if not p.is_bot:
			n += 1
	return n


## Votes for each map of MapDB.ballot(). Only people have one.
func map_votes() -> PackedInt32Array:
	var votes := PackedInt32Array()
	votes.resize(MapDB.ballot().size())
	for p: ServerPlayer in players.values():
		if not p.is_bot and p.map_vote >= 0:
			votes[p.map_vote] += 1
	return votes


## Votes for each GameMode.
func mode_votes() -> PackedInt32Array:
	var votes := PackedInt32Array()
	votes.resize(GameMode.NAMES.size())
	for p: ServerPlayer in players.values():
		if not p.is_bot and p.mode_vote >= 0:
			votes[p.mode_vote] += 1
	return votes


## Which has the most votes. Between several with as many it is drawn at random,
## and with no votes at all that is every one of them.
static func draw_winner(votes: PackedInt32Array, with: RandomNumberGenerator) -> int:
	var most := 0
	for n in votes:
		most = maxi(most, n)
	var tied: Array[int] = []
	for i in votes.size():
		if votes[i] == most:
			tied.append(i)
	return tied[with.randi() % tied.size()] if not tied.is_empty() else -1


## The scoreboard has been up long enough: count the votes and go to the map
## and the mode that won. With nobody on the server there was no vote, and
## everything stays as it is. Which team gets which end is drawn again every time.
func _choose_map() -> void:
	var votes := map_votes()
	var won := draw_winner(votes, rng) if _human_count() > 0 else -1
	next_mode = draw_winner(mode_votes(), rng) if _human_count() > 0 else mode
	for p: ServerPlayer in players.values():
		p.map_vote = -1
		p.mode_vote = -1
	_votes_changed = true
	var next := MapDB.ballot()[won] if won >= 0 else map_name
	if won >= 0:
		print("Next: %s on %s (%d of %d votes for the map)" % [GameMode.title(next_mode), next, votes[won], Array(votes).reduce(func(a: int, b: int) -> int: return a + b, 0)])
	var ends := _draw_ends(map)
	if next == map_name and ends == map.swapped:
		_start_round()
		return
	_change_map(next, ends)
	map_chosen = true
	phase_end_tick = tick + MAP_LOAD_SECONDS * TICK_RATE


## Which team gets which end of the map: heads or tails.
func _draw_ends(on: MapBase) -> bool:
	return rng.randi() % 2 == 1 and not on.fixed_ends


## Put another map in place of this one, or this one with the teams at the other
## ends. Only between rounds, when nothing is in the air and nobody moves; everyone
## spawns on it when the round starts.
func _change_map(to: String, ends: bool) -> void:
	if to != map_name:
		map_name = to
		remove_child(map)
		map.free()
		map = MapDB.instantiate(map_name)
		map.swapped = ends
		add_child(map)
		probe.ladders = map.ladders
	# Only a client has to paint it again.
	map.swapped = ends
	var w := Protocol.writer(Protocol.S_MAP)
	w.put_utf8_string(map_name)
	w.put_u8(1 if map.swapped else 0)
	w.put_u8(MAP_LOAD_SECONDS)
	w.put_u8(next_mode if GameMode.fits(next_mode, map) else GameMode.DEATHMATCH)
	_broadcast(w.data_array, true)


func _on_vote(p: ServerPlayer, choice: int, what := Protocol.VOTE_MAP) -> void:
	var options := GameMode.NAMES.size() if what == Protocol.VOTE_MODE else MapDB.ballot().size()
	if what > Protocol.VOTE_MODE or choice != Protocol.NO_VOTE and choice >= options:
		return
	var wish := choice if choice != Protocol.NO_VOTE else -1
	if what == Protocol.VOTE_MODE:
		p.mode_vote = wish
	else:
		p.map_vote = wish
	_votes_changed = true


func _send_votes() -> void:
	_votes_changed = false
	var maps := map_votes()
	var modes := mode_votes()
	for p: ServerPlayer in players.values():
		if p.is_bot:
			continue
		var w := Protocol.writer(Protocol.S_VOTES)
		for vote: Array in [[p.map_vote, maps], [p.mode_vote, modes]]:
			w.put_u8(vote[0] if vote[0] >= 0 else Protocol.NO_VOTE)
			w.put_u8(vote[1].size())
			for n: int in vote[1]:
				w.put_u8(n)
		transport.send(p.peer, w.data_array, true)


func _send_round(winner: int) -> void:
	var w := Protocol.writer(Protocol.S_ROUND)
	w.put_u8(phase)
	w.put_u8(winner)
	w.put_u16(maxi(0, (phase_end_tick - tick) / TICK_RATE))
	clock.write(w)
	_put_rules(w)
	_broadcast(w.data_array, true)


## What the round is about, as at the end of S_ROUND.
func _put_rules(w: StreamPeerBuffer) -> void:
	w.put_u8(mode)
	w.put_u16(limits[mode])
	w.put_u8(picks.size())
	for i in picks:
		w.put_u8(i)


# ------------------------------------------------------------------ joining and leaving

func _team_size(team: int, humans_only := false) -> int:
	var n := 0
	for p: ServerPlayer in players.values():
		if p.team == team and not (humans_only and p.is_bot):
			n += 1
	return n


## Why `p` may not move to `team`, or "" when they may. A side is open to a
## human as long as a bot there can trade places with them, or when it is the
## smaller one, so teams stay as even as they were.
func _refuse_team(p: ServerPlayer, team: int) -> String:
	if team < 0 or team > 1:
		return "There is no such team."
	if team == p.team:
		return "You are already on %s." % NetConfig.TEAM_NAMES[team]
	if bot_team >= 0:
		return "Teams are fixed on this server."
	if tick < p.next_switch_tick:
		return "You can change teams again in %d s." % ceili(float(p.next_switch_tick - tick) / TICK_RATE)
	if _bot_to_trade(team) == null and _team_size(team) >= _team_size(p.team):
		return "%s is full: no bot there to trade places with." % NetConfig.TEAM_NAMES[team]
	return ""


## The bot on `team` that is missed least when it changes sides: one that is
## out of the fight anyway, and of those the one with the lowest score.
func _bot_to_trade(team: int) -> ServerPlayer:
	var best: ServerPlayer = null
	for q: ServerPlayer in players.values():
		if not q.is_bot or q.team != team:
			continue
		if best == null or (best.state.alive and not q.state.alive) or (best.state.alive == q.state.alive and q.score < best.score):
			best = q
	return best


## Move a human to the other side, trading places with a bot if there is one
## there and leaving would make the teams uneven. Check _refuse_team first.
func _switch_team(p: ServerPlayer, team: int) -> void:
	var bot := _bot_to_trade(team) if _team_size(team) >= _team_size(p.team) else null
	if bot != null:
		_put_on_team(bot, p.team)
	_put_on_team(p, team)
	p.next_switch_tick = tick + SWITCH_TICKS
	spotting.changed = true # other enemies now
	total_switches += 1


## Take a player out of the field and have them start again on `team`. It
## costs them the wait of a death, but nobody is credited with one, and
## whatever they had in the air goes with them so it cannot hit old friends.
func _put_on_team(p: ServerPlayer, team: int) -> void:
	if p.state.alive:
		p.state.alive = false
		p.respawn_tick = tick + RESPAWN_TICKS
	p.team = team
	sight.renew(p)
	p.hurt_by.clear()
	for q: ServerPlayer in players.values():
		q.hurt_by.erase(p.pid)
	for b in projectiles:
		if b.owner == p.pid:
			b.dead = true
	for g in grenades:
		if g.owner == p.pid:
			g.dud = true
	for z in probe.zones:
		if z.owner == p.pid:
			z.dud = true
	_send_roster(p)


func _send_roster(p: ServerPlayer, except_peer := 0) -> void:
	var w := Protocol.writer(Protocol.S_JOIN)
	Protocol.roster_entry(w, p.pid, p.team, p.is_bot, p.name, p.score, p.kills, p.deaths, p.state)
	_broadcast(w.data_array, true, except_peer)


func _on_team(p: ServerPlayer, team: int) -> void:
	var why := _refuse_team(p, team)
	if why == "":
		_switch_team(p, team)
		print("%s changed to team %s" % [p.name, NetConfig.TEAM_NAMES[team]])
	var w := Protocol.writer(Protocol.S_TEAM)
	w.put_u8(p.team)
	w.put_utf8_string(why)
	transport.send(p.peer, w.data_array, true)


func _free_pid() -> int:
	for i in NetConfig.MAX_PLAYERS:
		if not players.has(i):
			return i
	return -1


## `wish` is the side they would like. They get it unless it is the bigger one.
func _add_player(pname: String, is_bot: bool, peer: int, wish := Protocol.ANY_TEAM) -> ServerPlayer:
	var pid := _free_pid()
	if pid < 0:
		return null
	var p := ServerPlayer.new()
	p.pid = pid
	p.peer = peer
	p.name = pname
	p.is_bot = is_bot
	p.team = 0 if _team_size(0) <= _team_size(1) else 1
	if wish <= 1 and _team_size(wish) <= _team_size(1 - wish):
		p.team = wish
	if bot_team >= 0:
		p.team = bot_team if is_bot else 1 - bot_team
	p.respawn_tick = tick + 20
	players[pid] = p
	if is_bot:
		p.brain = BotBrain.new()
		p.brain.me = p
		p.brain.server = self
		p.brain.skill = clampf(bot_skill + rng.randf_range(-0.15, 0.15), 0.0, 1.0)
		p.brain.mode = bot_mode
		p.brain.rng.seed = rng.randi()
	_send_roster(p, peer)
	return p


func _remove_player(p: ServerPlayer, how := Protocol.LEFT) -> void:
	players.erase(p.pid)
	if p.peer != 0:
		_peer_pid.erase(p.peer)
	if p.map_vote >= 0:
		_votes_changed = true
	# Their number may be handed to the next player to join.
	for q: ServerPlayer in players.values():
		q.hurt_by.erase(p.pid)
		if q.killer == p.pid:
			q.killer = -1
		if q.watching == p.pid:
			q.watching = -1
	sight.forget(p.pid)
	var w := Protocol.writer(Protocol.S_LEAVE)
	w.put_u8(p.pid)
	w.put_u8(how)
	_broadcast(w.data_array, true)


## Keep the server at `fill` players by adding or removing bots, and keep teams even.
func _balance_bots() -> void:
	var humans := 0
	var bots: Array[ServerPlayer] = []
	for p: ServerPlayer in players.values():
		if p.is_bot:
			bots.append(p)
		else:
			humans += 1
	var want := clampi(fill - humans, 0, NetConfig.MAX_PLAYERS - humans)
	while bots.size() > want:
		# Drop a bot from the bigger team.
		var big := 0 if _team_size(0) >= _team_size(1) else 1
		var victim: ServerPlayer = null
		for b in bots:
			if b.team == big:
				victim = b
		if victim == null:
			victim = bots[bots.size() - 1]
		bots.erase(victim)
		_remove_player(victim)
	while bots.size() < want:
		var b := _add_player(_bot_name(), true, 0)
		if b == null:
			break
		bots.append(b)


func _bot_name() -> String:
	var used := {}
	for p: ServerPlayer in players.values():
		used[p.name] = true
	var start := rng.randi() % BotBrain.NAMES.size()
	for i in BotBrain.NAMES.size():
		var n := BotBrain.NAMES[(start + i) % BotBrain.NAMES.size()]
		if not used.has(n):
			return n
	return "Bot %d" % players.size()


func _on_peer_connected(peer: int) -> void:
	_waiting[peer] = Time.get_ticks_msec() + HELLO_SECONDS * 1000
	_wake()
	var from := Door.place(transport.address(peer))
	if from == "":
		return
	var many := 0
	for other in transport.peers():
		if Door.place(transport.address(other)) == from:
			many += 1
	if many > per_address:
		total_refused += 1
		_reject(peer, "Too many players from your internet address.")


## Whoever has not said who they are by now, or not left when told to, is gone.
func _clear_the_door() -> void:
	for peer: int in _waiting.keys():
		if Time.get_ticks_msec() > _waiting[peer]:
			transport.drop(peer)
			_forget(peer)


func _forget(peer: int) -> void:
	_waiting.erase(peer)
	_refused.erase(peer)
	_asked.erase(peer)


## They said goodbye.
func _on_leave(peer: int) -> void:
	transport.drop(peer)
	_on_gone(peer, " left", Console.YELLOW)


## Whoever leaves on purpose says goodbye first, so this one dropped out.
func _on_peer_disconnected(peer: int) -> void:
	var p: ServerPlayer = players.get(_peer_pid.get(peer, -1))
	_on_gone(peer, lost_text(transport.silence(peer), p.ping_ms if p else 0), Console.RED)


func _on_gone(peer: int, line: String, color: int) -> void:
	_forget(peer)
	var p: ServerPlayer = players.get(_peer_pid.get(peer, -1))
	if p:
		Console.say(p.name + line, color)
		_remove_player(p)
		_balance_bots()


## What the console says behind the name of a player who dropped out, `silent`
## seconds after the last sign of them.
static func lost_text(silent: float, ping: int) -> String:
	var why := "nothing heard from them for %.1f s" % silent
	if silent < 1.0:
		why = "they could still be heard, but no longer answered"
	return " lost connection (%s; last ping %d ms)" % [why, ping]


func _on_hello(peer: int, r: StreamPeerBuffer) -> void:
	if _peer_pid.has(peer):
		return
	var version := r.get_u16()
	# The build id and the name come next whatever the protocol. The rest of the
	# message may not be laid out the way we expect.
	var build := BuildInfo.tidy(r.get_utf8_string())
	var pname := Console.tidy(r.get_utf8_string()).strip_edges().left(20)
	if version != NetConfig.PROTOCOL_VERSION or build != BuildInfo.id():
		_refuse_build(peer, build, pname)
		return
	if pname.is_empty():
		pname = "Player"
	var kit := PackedInt32Array()
	if r.get_available_bytes() >= Protocol.LOADOUT_SIZE:
		kit = Protocol.get_loadout(r)
	var wish := r.get_u8() if r.get_available_bytes() >= 1 else Protocol.ANY_TEAM
	var copy := Door.tidy_id(r.get_utf8_string()) if r.get_available_bytes() >= 4 else ""
	var from := transport.address(peer)
	if door.is_banned(from, copy):
		total_refused += 1
		Console.say("%s is banned and was turned away" % pname, Console.YELLOW)
		_reject(peer, "You are banned from this server.")
		return
	if not _knows_password(peer, pname, r.get_data(32)[1] if r.get_available_bytes() >= 32 else PackedByteArray()):
		return
	if _human_count() >= max_players:
		_reject(peer, "Server is full.")
		return
	# Make room: a joining human displaces a bot, from the side they want if
	# there is one there.
	if players.size() >= maxi(fill, 1) or players.size() >= NetConfig.MAX_PLAYERS:
		var out: ServerPlayer = _bot_to_trade(wish) if wish <= 1 else null
		for p: ServerPlayer in players.values():
			if out == null and p.is_bot:
				out = p
		if out != null:
			_remove_player(out)
	var me := _add_player(_unique_name(pname), false, peer, wish)
	if me == null:
		_reject(peer, "Server is full.")
		return
	if not kit.is_empty():
		_set_loadout(me, kit)
	if me.team != wish and _refuse_team(me, wish) == "":
		_switch_team(me, wish)
		me.next_switch_tick = 0
	_peer_pid[peer] = me.pid
	_waiting.erase(peer)
	me.address = from
	me.id = copy
	me.asked = Crypto.new().generate_random_bytes(16)
	_balance_bots()

	var w := Protocol.writer(Protocol.S_WELCOME)
	w.put_u16(NetConfig.PROTOCOL_VERSION)
	w.put_u8(me.pid)
	w.put_u32(tick)
	w.put_utf8_string(map_name)
	w.put_u8(1 if map.swapped else 0)
	clock.write(w)
	_put_rules(w)
	for t in Surface.toughness:
		w.put_float(t)
	w.put_data(me.asked)
	w.put_u8(players.size())
	for p: ServerPlayer in players.values():
		Protocol.roster_entry(w, p.pid, p.team, p.is_bot, p.name, p.score, p.kills, p.deaths, p.state)
	w.put_u8(drops.size())
	for d in drops:
		d.write(w, tick)
	w.put_u8(probe.zones.size())
	for z in probe.zones:
		z.write(w)
	var gone := map.broken_panes()
	w.put_u16(gone.size())
	for i in gone:
		w.put_u16(i)
	transport.send(peer, w.data_array, true)
	_votes_changed = true
	spotting.changed = true
	Console.say("%s joined team %s" % [me.name, NetConfig.TEAM_NAMES[me.team]], Console.GREEN)


## Ask whoever says hello for the password, if there is one, until they have it.
func _knows_password(peer: int, who: String, given: PackedByteArray) -> bool:
	if door.password == "":
		return true
	var from := transport.address(peer)
	var so_far: Array = _asked.get(peer, [PackedByteArray(), 0])
	var wrong := false
	if so_far[1] > 0 and not given.is_empty() and not door.must_wait(from):
		if door.opens(so_far[0], given):
			_asked.erase(peer)
			return true
		wrong = true
		door.guessed(from)
		Console.say("%s gave a wrong password" % who, Console.YELLOW)
	if door.must_wait(from) or so_far[1] >= Door.TRIES:
		total_refused += 1
		_reject(peer, "Too many wrong passwords. Try again in a minute.")
		return false
	_asked[peer] = [Crypto.new().generate_random_bytes(16), so_far[1] + 1]
	var w := Protocol.writer(Protocol.S_PASSWORD)
	w.put_data(_asked[peer][0])
	w.put_u8(1 if wrong else 0)
	transport.send(peer, w.data_array, true)
	return false


func _unique_name(base: String) -> String:
	var n := base
	var i := 2
	var clash := true
	while clash:
		clash = false
		for p: ServerPlayer in players.values():
			if p.name == n:
				clash = true
				n = "%s (%d)" % [base, i]
				i += 1
				break
	return n


## What a kill pays on top of KILL_POINTS: [reason, points] for each bonus.
## Distances count in whole metres, the way the player reads them on screen.
static func kill_bonuses(weapon: int, headshot: bool, flown: float, collateral := false) -> Array:
	# A knife swung at eye height finds the head anyway, so it has one bonus, not two.
	if WeaponDB.get_def(weapon).is_melee():
		return [[Protocol.AWARD_MELEE, MELEE_POINTS]]
	var out: Array = []
	var metres := Protocol.whole_metres(flown)
	if metres >= SNIPE_FROM:
		out.append([Protocol.AWARD_SNIPE, SNIPE_POINTS])
	elif metres >= LONGSHOT_FROM:
		var steps := (mini(metres, LONGSHOT_FULL) - LONGSHOT_FROM) / LONGSHOT_STEP
		out.append([Protocol.AWARD_LONGSHOT, LONGSHOT_POINTS * (steps + 1)])
	if headshot:
		out.append([Protocol.AWARD_HEADSHOT, HEADSHOT_POINTS])
	if collateral:
		out.append([Protocol.AWARD_COLLATERAL, COLLATERAL_POINTS])
	return out


## Give `p` points and tell them why, and from how far. AWARD_TEAM only reports
## what they added to the team's score.
func _award(p: ServerPlayer, reason: int, points: int, about: ServerPlayer, flown := 0.0) -> void:
	if reason != Protocol.AWARD_TEAM:
		p.score += points
	if p.is_bot:
		return
	var w := Protocol.writer(Protocol.S_AWARD)
	w.put_u8(reason)
	w.put_u16(points)
	w.put_u8(about.pid if about else Protocol.NO_PLAYER)
	Protocol.put_distance(w, flown)
	transport.send(p.peer, w.data_array, true)


## Only an identical copy of the game may join: the client predicts with its
## own copy of the rules, and a different copy predicts differently.
func _refuse_build(peer: int, theirs: String, who: String) -> void:
	total_refused += 1
	Console.say(BuildInfo.refusal_note(BuildInfo.id(), theirs, who), Console.YELLOW)
	_reject(peer, BuildInfo.refusal(BuildInfo.id(), theirs), BuildInfo.id())


func _reject(peer: int, reason: String, build := "") -> void:
	_refused[peer] = true
	_waiting[peer] = Time.get_ticks_msec() + GOING_SECONDS * 1000
	var w := Protocol.writer(Protocol.S_REJECT)
	w.put_utf8_string(reason)
	if build != "":
		w.put_utf8_string(build)
	transport.send(peer, w.data_array, true)
	transport.flush()
	get_tree().create_timer(0.5).timeout.connect(func() -> void: transport.kick(peer))


# ------------------------------------------------------------------ packets in

func _on_packet(peer: int, data: PackedByteArray) -> void:
	if data.is_empty() or _refused.has(peer):
		return
	var r := Protocol.reader(data)
	var type := r.get_u8()
	if type == Protocol.C_HELLO:
		_on_hello(peer, r)
		return
	if type == Protocol.C_LEAVE:
		_on_leave(peer)
		return
	if not _peer_pid.has(peer):
		return
	var p: ServerPlayer = players.get(_peer_pid[peer])
	if p == null:
		return
	match type:
		Protocol.C_INPUT:
			_on_input(p, r, data.size())
		Protocol.C_PING:
			if data.size() >= 5:
				var stamp := r.get_u32()
				var w := Protocol.writer(Protocol.S_PONG)
				w.put_u32(stamp)
				transport.send(peer, w.data_array, false)
		Protocol.C_LOADOUT:
			if data.size() >= 1 + Protocol.LOADOUT_SIZE:
				_set_loadout(p, Protocol.get_loadout(r))
		Protocol.C_TEAM:
			if data.size() >= 2:
				_on_team(p, r.get_u8())
		Protocol.C_SPAWN:
			if data.size() >= 2:
				var how := r.get_u8()
				p.auto_spawn = (how & Protocol.SPAWN_AUTO) != 0
				if (how & Protocol.SPAWN_NOW) != 0 and not p.state.alive:
					p.spawn_asked = true
		Protocol.C_VOTE:
			if data.size() >= 3:
				var what := r.get_u8()
				_on_vote(p, r.get_u8(), what)
		Protocol.C_ADMIN:
			if data.size() >= 2:
				_on_admin(p, r)


# ------------------------------------------------------------------ kicking and banning

func _on_admin(p: ServerPlayer, r: StreamPeerBuffer) -> void:
	var what := r.get_u8()
	if what == Protocol.ADMIN_PROVE:
		_on_word(p, r)
		return
	if not p.admin:
		_tell_admin(p, "Only an admin can do that.")
		return
	match what:
		Protocol.ADMIN_KICK, Protocol.ADMIN_BAN:
			if r.get_available_bytes() < 5:
				return
			var q: ServerPlayer = players.get(r.get_u8())
			# Their number may have gone to somebody else in the meantime.
			if q == null or q.is_bot or q == p or q.name != r.get_utf8_string():
				_tell_admin(p, "They are not here any more.")
				return
			throw_out(q, what, p.name)
			_tell_admins("%s was %s." % [q.name, "banned" if what == Protocol.ADMIN_BAN else "kicked"])
		Protocol.ADMIN_LIFT:
			if r.get_available_bytes() >= 4 and door.lift(r.get_utf8_string()):
				Console.say("%s lifted a ban" % p.name, Console.YELLOW)
				_tell_admins("They can come back.")
		Protocol.ADMIN_WATCH:
			if r.get_available_bytes() >= 1:
				_watch(p, r.get_u8())


## Take the admin `p` out of the field to look over somebody's shoulder.
func _watch(p: ServerPlayer, pid: int) -> void:
	p.watching = pid if players.has(pid) and pid != p.pid else -1
	p.spawn_asked = false
	if p.watching >= 0 and p.state.alive:
		p.state.alive = false
		p.respawn_tick = tick + RESPAWN_TICKS
		p.hurt_by.clear()


## Tell the admins how everybody shoots, and point out whoever they should watch.
func _tell_aim() -> void:
	var admins := players.values().filter(func(p: ServerPlayer) -> bool: return p.admin)
	var w := Protocol.writer(Protocol.S_AIM)
	w.put_u8(_human_count())
	for p: ServerPlayer in players.values():
		if p.is_bot:
			continue
		p.aim.sum_up()
		if p.aim.signs & ~p.signs != 0:
			p.signs |= p.aim.signs
			Console.say("%s %s. Worth watching." % [p.name, AimRecord.words(p.signs)], Console.YELLOW)
		w.put_u8(p.pid)
		w.put_u32(p.aim.fired)
		w.put_u8(roundi(p.aim.share_hit * 100.0))
		w.put_u8(roundi(p.aim.share_head * 100.0))
		w.put_u8(p.signs)
	for p: ServerPlayer in admins:
		transport.send(p.peer, w.data_array, false)


func _on_word(p: ServerPlayer, r: StreamPeerBuffer) -> void:
	if p.admin:
		return
	var given: PackedByteArray = r.get_data(mini(r.get_available_bytes(), 32))[1]
	if door.proves(p.asked, given):
		p.admin = true
		Console.say("%s is an admin" % p.name, Console.YELLOW)
		_tell_admin(p, "You can watch, kick and ban.")
		return
	p.tries += 1
	Console.say("%s gave a wrong admin word" % p.name, Console.YELLOW)
	if p.tries >= Door.TRIES:
		throw_out(p, Protocol.KICKED, "the server")
		return
	_tell_admin(p, "That is not this server's admin word.")


## Out of the match, for now or for good.
func throw_out(p: ServerPlayer, how: int, by: String) -> void:
	total_thrown_out += 1
	var banned := how == Protocol.BANNED
	if banned:
		# Not the address of an admin's own household.
		var shared := players.values().any(func(q: ServerPlayer) -> bool: return q.admin and q != p and Door.place(q.address) == Door.place(p.address))
		door.ban(p.name, "" if shared else p.address, p.id)
	Console.say("%s was %s by %s" % [p.name, "banned" if banned else "kicked", by], Console.RED)
	_reject(p.peer, "You were banned from this server." if banned else "You were kicked from this server.")
	_remove_player(p, how)
	_balance_bots()


func _tell_admins(note: String) -> void:
	for p: ServerPlayer in players.values():
		if p.admin:
			_tell_admin(p, note)


func _tell_admin(p: ServerPlayer, note: String) -> void:
	var w := Protocol.writer(Protocol.S_ADMIN)
	w.put_u8(1 if p.admin else 0)
	w.put_utf8_string(note)
	var many := mini(door.bans.size(), Door.LISTED) if p.admin else 0
	w.put_u8(many)
	for i in many:
		var b := door.bans[door.bans.size() - 1 - i]
		w.put_utf8_string(b.key())
		w.put_utf8_string(b.name)
		w.put_utf8_string(b.day)
	transport.send(p.peer, w.data_array, true)


## Take a loadout from a client, keeping only what exists and fits. Anything
## else falls back to the server's choice at the next spawn.
func _set_loadout(p: ServerPlayer, lo: PackedInt32Array) -> void:
	p.want_primary = lo[0] if WeaponDB.primaries.has(lo[0]) else -1
	p.want_primary_mods = WeaponDB.clean_mods(lo[0], lo[1]) if p.want_primary >= 0 else 0
	p.want_sidearm = lo[2] if WeaponDB.sidearms.has(lo[2]) else -1
	p.want_sidearm_mods = WeaponDB.clean_mods(lo[2], lo[3]) if p.want_sidearm >= 0 else 0
	p.want_melee = lo[4] if WeaponDB.melees.has(lo[4]) else -1
	p.want_nade = lo[5] if WeaponDB.grenades.has(lo[5]) else -1


func _on_input(p: ServerPlayer, r: StreamPeerBuffer, size: int) -> void:
	if size < 6:
		return
	var newest := r.get_u32()
	var count := mini(r.get_u8(), 8)
	if size < 6 + count * InputCmd.WIRE_SIZE:
		return
	# Commands arrive newest first; queue the ones we have not seen, oldest first.
	var fresh: Array[InputCmd] = []
	for i in count:
		var cmd := InputCmd.read(r, newest - i)
		if cmd.seq <= p.newest_seq:
			break
		if not is_finite(cmd.yaw) or not is_finite(cmd.pitch):
			return
		cmd.yaw = wrapf(cmd.yaw, -PI, PI)
		cmd.move_x = clampi(cmd.move_x, -127, 127)
		cmd.move_y = clampi(cmd.move_y, -127, 127)
		fresh.append(cmd)
	for i in range(fresh.size() - 1, -1, -1):
		p.inputs.append(fresh[i])
	if not fresh.is_empty():
		p.newest_seq = fresh[0].seq


# ------------------------------------------------------------------ packets out

func _broadcast(data: PackedByteArray, reliable: bool, except_peer := 0) -> void:
	for p: ServerPlayer in players.values():
		if not p.is_bot and p.peer != except_peer:
			transport.send(p.peer, data, reliable)


func _send_snapshots() -> void:
	if _human_count() == 0:
		return
	var blobs := {}
	for p: ServerPlayer in players.values():
		blobs[p.pid] = _blob(p, false)
	for p: ServerPlayer in players.values():
		if not p.is_bot:
			transport.send(p.peer, _snapshot_for(p, blobs), false)


func _blob(p: ServerPlayer, with_health: bool) -> PackedByteArray:
	var w := StreamPeerBuffer.new()
	Protocol.put_entity(w, p.pid, p.state, with_health)
	return w.data_array


## The match as `p` gets to see it. `blobs` has every player the way others see them.
func _snapshot_for(p: ServerPlayer, blobs: Dictionary) -> PackedByteArray:
	var w := Protocol.writer(Protocol.S_SNAPSHOT)
	w.put_u32(tick)
	w.put_32(p.last_seq)
	w.put_u8(phase)
	w.put_u16(scores[0])
	w.put_u16(scores[1])
	w.put_u16(maxi(0, (phase_end_tick - tick) / TICK_RATE))
	w.put_u8(objectives.size())
	for o in objectives:
		o.write(w)
	p.state.write(w)
	var others := PackedByteArray()
	var many := 0
	for q: ServerPlayer in players.values():
		if q == p:
			continue
		if q.team != p.team:
			sight.total += 1
		if not sight.tells(p, q):
			sight.hidden += 1
			continue
		many += 1
		others.append_array(_blob(q, true) if q.pid == p.killer else blobs[q.pid])
	w.put_u8(many)
	var data := w.data_array
	data.append_array(others)
	return data


func _send_scores() -> void:
	var w := Protocol.writer(Protocol.S_SCORES)
	w.put_u8(players.size())
	for p: ServerPlayer in players.values():
		w.put_u8(p.pid)
		w.put_u16(mini(p.score, 65535))
		w.put_u16(p.kills)
		w.put_u16(p.deaths)
		w.put_u16(p.ping_ms)
	_broadcast(w.data_array, false)


func _print_stats() -> void:
	var now := Time.get_ticks_msec()
	var secs := maxf((now - _stats_time) / 1000.0, 0.001)
	var humans := 0
	var alive := 0
	for p: ServerPlayer in players.values():
		if not p.is_bot:
			humans += 1
		if p.state.alive:
			alive += 1
	var kbps := (transport.bytes_out - _stats_bytes) / secs / 1024.0
	print("[t=%ds] players %d (%d human, %d alive)  score %d-%d  kills %d  shots %d  hits %d  deaths by gun %d, knife %d, grenade %d, fall %d  grenades thrown %d  ammo pickups %d  gun swaps %d  windows broken %d  spotted %d  team changes %d  points taken %d  refused %d  enemies kept back %d%% (%d lines a tick)  tick avg %d us, max %d us  out %.1f KB/s" % [
		tick / TICK_RATE, players.size(), humans, alive, scores[0], scores[1], total_kills, total_shots, total_hits,
		total_deaths_by[0], total_deaths_by[1], total_deaths_by[2], total_deaths_by[3], total_thrown, total_looted, total_swapped, total_panes, spotting.total, total_switches, total_taken, total_refused,
		roundi(100.0 * sight.hidden / maxi(sight.total, 1)), sight.lines / maxi(_tick_count, 1),
		_tick_usec_sum / maxi(_tick_count, 1), _tick_usec_max, kbps])
	sight.total = 0
	sight.hidden = 0
	sight.lines = 0
	_tick_usec_sum = 0
	_tick_usec_max = 0
	_tick_count = 0
	_stats_bytes = transport.bytes_out
	_stats_time = now
