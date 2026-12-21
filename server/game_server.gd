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

const RESPAWN_TICKS := 3 * TICK_RATE
const SPAWN_PROTECT_TICKS := TICK_RATE
const REGEN_DELAY_TICKS := 5 * TICK_RATE
const REGEN_PER_SECOND := 20.0
const INTERMISSION_SECONDS := 8
const MAX_QUEUED_INPUTS := 20
const HEAR_RANGE := 38.0

# --- configuration, set before the node enters the tree
var port := NetConfig.DEFAULT_PORT
var max_players := 16
## Bots top the server up to this many players and leave as humans join.
var fill := 0
var bot_skill := 0.5
var map_name := MapDB.DEFAULT
var score_limit := 50
var round_seconds := 600
var print_stats := false
## Shut down once every human has left. Used by servers a client starts for itself.
var quit_when_empty := false
var net_lag_ms := 0.0
var net_jitter_ms := 0.0
var net_loss := 0.0
## Test switches. bot_mode "" is normal play; "still" and "strafe" turn bots
## into target dummies. bot_team forces every bot onto one team and every
## human onto the other. lag_compensation off shows what it is worth.
var bot_mode := ""
var bot_team := -1
var lag_compensation := true

# --- state
var transport: NetTransport
var map: MapBase
var probe: MoveProbe
var tick := 0
var players: Dictionary = {} # pid -> ServerPlayer
var projectiles: Array[Projectile] = []
var scores: Array[int] = [0, 0]
var phase := Protocol.PHASE_PLAYING
var phase_end_tick := 0
var rng := RandomNumberGenerator.new()

var _peer_pid: Dictionary = {} # ENet peer -> pid
var _shots: Array = []
var _regen_acc := 0.0
var _empty_seconds := 0
var _started := false

# stats
var total_kills := 0
var total_shots := 0
var total_hits := 0
var _tick_usec_sum := 0
var _tick_usec_max := 0
var _tick_count := 0
var _stats_bytes := 0
var _stats_time := 0


func _ready() -> void:
	rng.randomize()
	WeaponDB.load_all()
	map = MapDB.instantiate(map_name)
	add_child(map)
	probe = MoveProbe.new()
	add_child(probe)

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
	transport.peer_disconnected.connect(_on_peer_disconnected)
	transport.packet.connect(_on_packet)

	phase_end_tick = round_seconds * TICK_RATE
	_stats_time = Time.get_ticks_msec()
	_started = true
	print("Open Fire server: map %s, UDP port %d, %d Hz, bots fill to %d, navmesh %d polygons" % [
		map.display_name, port, TICK_RATE, fill, map.nav_polygon_count()])
	_balance_bots()


func _physics_process(_delta: float) -> void:
	if not _started:
		return
	var t0 := Time.get_ticks_usec()
	transport.poll()
	tick += 1

	if phase == Protocol.PHASE_PLAYING:
		for p: ServerPlayer in players.values():
			if p.is_bot:
				_sim(p, p.brain.think(tick))
			else:
				_run_inputs(p)
		for p: ServerPlayer in players.values():
			p.record(tick)
		_step_projectiles()
		_upkeep()
		if tick >= phase_end_tick or scores[0] >= score_limit or scores[1] >= score_limit:
			_end_round()
	else:
		# Intermission: nobody moves, but keep acknowledging inputs.
		for p: ServerPlayer in players.values():
			if not p.inputs.is_empty():
				p.last_seq = p.inputs[p.inputs.size() - 1].seq
				p.inputs.clear()
			p.record(tick)
		if tick >= phase_end_tick:
			_start_round()

	if tick % NetConfig.SNAPSHOT_INTERVAL == 0:
		_send_snapshots()
	if tick % TICK_RATE == 0:
		_send_scores()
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


# ------------------------------------------------------------------ players

func _run_inputs(p: ServerPlayer) -> void:
	var q := p.inputs
	if q.is_empty():
		p.starved_ticks += 1
		return
	# After a long stall, skip ahead rather than fast-forwarding the player.
	while q.size() > MAX_QUEUED_INPUTS:
		p.last_seq = q[0].seq
		q.remove_at(0)
	# Normally one command per tick. If a small backlog builds (the client's
	# clock runs a touch fast, or packets bunched up), work it off two at a time.
	var budget := 2 if q.size() > 2 else 1
	while budget > 0 and not q.is_empty():
		var cmd: InputCmd = q[0]
		q.remove_at(0)
		_sim(p, cmd)
		p.last_seq = cmd.seq
		budget -= 1


func _sim(p: ServerPlayer, cmd: InputCmd) -> void:
	_shots.clear()
	PlayerSim.step(p.state, cmd, probe, DT, p.pid, _shots)
	p.last_cmd = cmd
	if not _shots.is_empty():
		# How far in the past was this player seeing everyone else?
		var lag := 0.0
		if not p.is_bot and lag_compensation:
			lag = clampf(tick - cmd.render_tick, 0.0, NetConfig.MAX_REWIND_TICKS)
		var w := Protocol.writer(Protocol.S_SHOT)
		w.put_u8(p.pid)
		w.put_u8(_shots[0].weapon)
		Protocol.put_v3(w, _shots[0].origin)
		w.put_u8(_shots.size())
		for ev: ShotEvent in _shots:
			projectiles.append(Projectile.from_shot(ev, p.pid, p.team, lag))
			Protocol.put_dir(w, ev.dir)
		total_shots += 1
		_broadcast(w.data_array, false, p.peer)
		_alert_bots(p)
	if p.state.alive and p.state.pos.y < MapBase.KILL_Y:
		_kill(p, null, 0, false)


func _alert_bots(shooter: ServerPlayer) -> void:
	for q: ServerPlayer in players.values():
		if q.is_bot and q.team != shooter.team and q.state.alive:
			if q.state.pos.distance_squared_to(shooter.state.pos) < HEAR_RANGE * HEAR_RANGE and rng.randf() < 0.25:
				q.brain.on_heard(shooter.state.pos, tick)


func _upkeep() -> void:
	_regen_acc += REGEN_PER_SECOND * DT
	var regen := int(_regen_acc)
	_regen_acc -= regen
	for p: ServerPlayer in players.values():
		var st := p.state
		if st.alive:
			if regen > 0 and st.health < PlayerState.MAX_HEALTH and tick - p.last_damage_tick > REGEN_DELAY_TICKS:
				st.health = mini(st.health + regen, PlayerState.MAX_HEALTH)
		elif tick >= p.respawn_tick:
			_spawn(p)


func _spawn(p: ServerPlayer) -> void:
	var primary := p.want_primary
	if p.is_bot:
		primary = WeaponDB.primaries[rng.randi() % WeaponDB.primaries.size()]
	elif not WeaponDB.primaries.has(primary):
		primary = WeaponDB.primaries[0]
	var sidearm := WeaponDB.sidearms[0]
	var spot := _pick_spawn(p.team)
	PlayerSim.spawn(p.state, spot[0], spot[1], primary, sidearm)
	# Target dummies get no spawn protection, so tests count every hit.
	p.protect_until = tick + (SPAWN_PROTECT_TICKS if bot_mode == "" else 0)
	p.last_damage_tick = -100000
	if p.is_bot:
		p.brain.on_spawn()


## The team spawn point farthest from any living enemy, with a little randomness.
func _pick_spawn(team: int) -> Array:
	var spots: Array = map.spawns[team]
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


func _collide(b: Projectile) -> void:
	var a := b.seg_from
	var c := b.seg_to
	var seg_len := a.distance_to(c)
	var limit := seg_len
	var world := probe.ray(a, c)
	if not world.is_empty():
		limit = a.distance_to(world.position)
		b.dead = true

	# Test against where each enemy was when the shooter saw them.
	var when := tick - b.lag
	var victim: ServerPlayer = null
	var zone := Hitbox.ZONE_TORSO
	for q: ServerPlayer in players.values():
		if q.team == b.team or q.pid == b.owner:
			continue
		q.history_at(when)
		if not q.hist_alive:
			continue
		var t := Hitbox.test(q.hist_pos, q.hist_crouch, a, c)
		if t >= 0.0 and t < limit:
			limit = t
			victim = q
			zone = Hitbox.hit_zone
	if victim != null:
		b.dead = true
		var def := WeaponDB.get_def(b.weapon)
		var dmg := def.damage_at(b.distance + limit)
		if zone == Hitbox.ZONE_HEAD:
			dmg *= def.head_mult
		elif zone == Hitbox.ZONE_LEGS:
			dmg *= def.legs_mult
		_damage(victim, players.get(b.owner), maxi(1, roundi(dmg)), zone, b.weapon)
	b.distance += seg_len


func _damage(victim: ServerPlayer, attacker: ServerPlayer, amount: int, zone: int, weapon: int) -> void:
	if not victim.state.alive or tick < victim.protect_until:
		return
	total_hits += 1
	# Target dummies report hits but never die, so tests measure registration alone.
	if not (victim.is_bot and bot_mode != ""):
		victim.state.health -= amount
	victim.last_damage_tick = tick
	var killed := victim.state.health <= 0
	var from := attacker.state.pos if attacker else victim.state.pos
	if attacker and not attacker.is_bot:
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
		_kill(victim, attacker, weapon, zone == Hitbox.ZONE_HEAD)


func _kill(victim: ServerPlayer, killer: ServerPlayer, weapon: int, headshot: bool) -> void:
	victim.state.alive = false
	victim.state.health = 0
	victim.deaths += 1
	victim.respawn_tick = tick + RESPAWN_TICKS
	if killer and killer != victim:
		killer.kills += 1
		scores[killer.team] += 1
		total_kills += 1
	var w := Protocol.writer(Protocol.S_DEATH)
	w.put_u8(victim.pid)
	w.put_u8(killer.pid if killer else Protocol.NO_PLAYER)
	w.put_u8(weapon)
	w.put_u8(1 if headshot else 0)
	_broadcast(w.data_array, true)


# ------------------------------------------------------------------ match

func _end_round() -> void:
	phase = Protocol.PHASE_INTERMISSION
	phase_end_tick = tick + INTERMISSION_SECONDS * TICK_RATE
	projectiles.clear()
	var winner := Protocol.NO_PLAYER
	if scores[0] != scores[1]:
		winner = 0 if scores[0] > scores[1] else 1
	_send_round(winner)
	print("Round over: %s %d - %d %s" % [NetConfig.TEAM_NAMES[0], scores[0], scores[1], NetConfig.TEAM_NAMES[1]])


func _start_round() -> void:
	phase = Protocol.PHASE_PLAYING
	phase_end_tick = tick + round_seconds * TICK_RATE
	scores = [0, 0]
	for p: ServerPlayer in players.values():
		p.kills = 0
		p.deaths = 0
		_spawn(p)
	_send_round(Protocol.NO_PLAYER)
	_send_scores()


func _send_round(winner: int) -> void:
	var w := Protocol.writer(Protocol.S_ROUND)
	w.put_u8(phase)
	w.put_u8(winner)
	w.put_u16(maxi(0, (phase_end_tick - tick) / TICK_RATE))
	_broadcast(w.data_array, true)


# ------------------------------------------------------------------ joining and leaving

func _team_size(team: int, humans_only := false) -> int:
	var n := 0
	for p: ServerPlayer in players.values():
		if p.team == team and not (humans_only and p.is_bot):
			n += 1
	return n


func _free_pid() -> int:
	for i in NetConfig.MAX_PLAYERS:
		if not players.has(i):
			return i
	return -1


func _add_player(pname: String, is_bot: bool, peer: int) -> ServerPlayer:
	var pid := _free_pid()
	if pid < 0:
		return null
	var p := ServerPlayer.new()
	p.pid = pid
	p.peer = peer
	p.name = pname
	p.is_bot = is_bot
	p.team = 0 if _team_size(0) <= _team_size(1) else 1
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
	var w := Protocol.writer(Protocol.S_JOIN)
	Protocol.roster_entry(w, p.pid, p.team, p.is_bot, p.name, 0, 0)
	_broadcast(w.data_array, true, peer)
	return p


func _remove_player(p: ServerPlayer) -> void:
	players.erase(p.pid)
	if p.peer != 0:
		_peer_pid.erase(p.peer)
	var w := Protocol.writer(Protocol.S_LEAVE)
	w.put_u8(p.pid)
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


func _on_peer_disconnected(peer: int) -> void:
	if _peer_pid.has(peer):
		var p: ServerPlayer = players.get(_peer_pid[peer])
		if p:
			print("%s left" % p.name)
			_remove_player(p)
			_balance_bots()


func _on_hello(peer: int, r: StreamPeerBuffer) -> void:
	if _peer_pid.has(peer):
		return
	var version := r.get_u16()
	var pname := r.get_utf8_string().strip_edges().left(20)
	var primary := r.get_u8()
	if version != NetConfig.PROTOCOL_VERSION:
		_reject(peer, "Version mismatch: server speaks protocol %d, you sent %d." % [NetConfig.PROTOCOL_VERSION, version])
		return
	var humans := 0
	for p: ServerPlayer in players.values():
		if not p.is_bot:
			humans += 1
	if humans >= max_players:
		_reject(peer, "Server is full.")
		return
	if pname.is_empty():
		pname = "Player"
	# Make room: a joining human displaces a bot.
	if players.size() >= maxi(fill, 1) or players.size() >= NetConfig.MAX_PLAYERS:
		for p: ServerPlayer in players.values():
			if p.is_bot:
				_remove_player(p)
				break
	var me := _add_player(_unique_name(pname), false, peer)
	if me == null:
		_reject(peer, "Server is full.")
		return
	me.want_primary = primary if primary != 255 else -1
	_peer_pid[peer] = me.pid
	_balance_bots()

	var w := Protocol.writer(Protocol.S_WELCOME)
	w.put_u16(NetConfig.PROTOCOL_VERSION)
	w.put_u8(me.pid)
	w.put_u32(tick)
	w.put_utf8_string(map_name)
	w.put_u8(players.size())
	for p: ServerPlayer in players.values():
		Protocol.roster_entry(w, p.pid, p.team, p.is_bot, p.name, p.kills, p.deaths)
	transport.send(peer, w.data_array, true)
	print("%s joined team %s" % [me.name, NetConfig.TEAM_NAMES[me.team]])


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


func _reject(peer: int, reason: String) -> void:
	var w := Protocol.writer(Protocol.S_REJECT)
	w.put_utf8_string(reason)
	transport.send(peer, w.data_array, true)
	transport.flush()
	get_tree().create_timer(0.5).timeout.connect(func() -> void: transport.kick(peer))


# ------------------------------------------------------------------ packets in

func _on_packet(peer: int, data: PackedByteArray) -> void:
	if data.is_empty():
		return
	var r := Protocol.reader(data)
	var type := r.get_u8()
	if type == Protocol.C_HELLO:
		_on_hello(peer, r)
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
			if data.size() >= 7:
				var stamp := r.get_u32()
				p.ping_ms = r.get_u16()
				var w := Protocol.writer(Protocol.S_PONG)
				w.put_u32(stamp)
				transport.send(peer, w.data_array, false)
		Protocol.C_LOADOUT:
			if data.size() >= 2:
				p.want_primary = r.get_u8()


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
	var humans := 0
	for p: ServerPlayer in players.values():
		if not p.is_bot:
			humans += 1
	if humans == 0:
		return
	var blobs := {}
	for p: ServerPlayer in players.values():
		var e := StreamPeerBuffer.new()
		Protocol.put_entity(e, p.pid, p.state)
		blobs[p.pid] = e.data_array
	var time_left := maxi(0, (phase_end_tick - tick) / TICK_RATE)
	for p: ServerPlayer in players.values():
		if p.is_bot:
			continue
		var w := Protocol.writer(Protocol.S_SNAPSHOT)
		w.put_u32(tick)
		w.put_32(p.last_seq)
		w.put_u8(phase)
		w.put_u16(scores[0])
		w.put_u16(scores[1])
		w.put_u16(time_left)
		p.state.write(w)
		w.put_u8(players.size() - 1)
		var data := w.data_array
		for q: ServerPlayer in players.values():
			if q != p:
				data.append_array(blobs[q.pid])
		transport.send(p.peer, data, false)


func _send_scores() -> void:
	var w := Protocol.writer(Protocol.S_SCORES)
	w.put_u8(players.size())
	for p: ServerPlayer in players.values():
		w.put_u8(p.pid)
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
	print("[t=%ds] players %d (%d human, %d alive)  score %d-%d  kills %d  shots %d  hits %d  tick avg %d us, max %d us  out %.1f KB/s" % [
		tick / TICK_RATE, players.size(), humans, alive, scores[0], scores[1], total_kills, total_shots, total_hits,
		_tick_usec_sum / maxi(_tick_count, 1), _tick_usec_max, kbps])
	_tick_usec_sum = 0
	_tick_usec_max = 0
	_tick_count = 0
	_stats_bytes = transport.bytes_out
	_stats_time = now
