class_name Autopilot
extends RefCounted
## Drives a client with no human attached, for automated tests. It wanders,
## jumps, slides, lies down, shoots at any enemy it can see, throws the odd grenade, gets
## the knife out now and then, spots people and walks over to pick up ammunition, which
## exercises prediction, reconciliation and lag-compensated hit registration
## through the real client code path.

var client: GameClient
var rng := RandomNumberGenerator.new()
## When true the autopilot stands still, aims down sights and fires: a
## repeatable marksman for hit-registration tests.
var stationary := false
## Set shortly before a timed test ends so shots still in flight get their
## verdict from the server before the totals are printed.
var cease_fire := false

var _heading := 0.0
var _until := 0
var _buttons := 0
var _move := Vector2(0, 1)
var _tick := 0
var _fire_toggle := false
var _cook := 0


func drive(input: ClientInput, cmd: InputCmd) -> void:
	_tick += 1
	var st := client.state
	if _tick >= _until:
		_until = _tick + rng.randi_range(30, 150)
		_heading = rng.randf_range(-PI, PI)
		_buttons = 0
		if rng.randf() < 0.5:
			_buttons |= InputCmd.SPRINT
		if rng.randf() < 0.2:
			_buttons |= InputCmd.CROUCH
		if rng.randf() < 0.1:
			_buttons |= InputCmd.PRONE
		_move = Vector2([0.0, 0.0, 1.0, -1.0][rng.randi() % 4], [1.0, 1.0, 1.0, 0.0, -1.0][rng.randi() % 5])
	var buttons := _buttons
	if rng.randf() < 0.02:
		buttons |= InputCmd.JUMP
	elif client.ledge_ahead and rng.randf() < 0.2:
		buttons |= InputCmd.JUMP # over it, or onto it
	if rng.randf() < 0.004:
		buttons |= InputCmd.RELOAD
	if rng.randf() < 0.002:
		buttons |= InputCmd.SLOT_B if st.slot == 0 else InputCmd.SLOT_A
	elif rng.randf() < 0.0007:
		buttons |= InputCmd.SLOT_C
	if st.slot >= PlayerState.SLOT_MELEE and rng.randf() < 0.01:
		buttons |= InputCmd.SLOT_A # not for long: this is a shooting test
	# Grenades: a tap or held for a while, with the key or in hand.
	if not stationary and rng.randf() < 0.004:
		_cook = 1 if rng.randf() < 0.5 else rng.randi_range(20, 140)
	if _cook > 0:
		_cook -= 1
		buttons |= InputCmd.GRENADE
	if not stationary and rng.randf() < 0.0015:
		buttons |= InputCmd.SLOT_D
	# Ammunition lying about: go and get it.
	var drop := _find_drop(st) if not stationary else null
	if drop != null:
		var to_drop := drop.pos - st.pos
		_heading = atan2(-to_drop.x, -to_drop.z)
		_move = Vector2(0, 1)
		buttons &= ~(InputCmd.CROUCH | InputCmd.PRONE)
	# Now and then, try the gun lying there instead of the one in hand.
	if client.loot_drop != null and not stationary and rng.randf() < 0.004:
		buttons |= InputCmd.USE

	if not stationary and rng.randf() < 0.002:
		buttons |= InputCmd.MELEE

	var want_yaw := _heading
	var want_pitch := 0.0
	var target := _find_target(st)
	if target != null and not stationary and rng.randf() < 0.03:
		buttons |= InputCmd.SPOT
	if target != null:
		var def := st.def()
		var eye := st.eye_pos()
		var aim := target.chest()
		var dist := eye.distance_to(aim)
		aim += target.vel * def.flight_time(dist)
		aim.y += def.drop_at(dist)
		var to := aim - eye
		want_yaw = atan2(-to.x, -to.z)
		want_pitch = atan2(to.y, Vector2(to.x, to.z).length())
		buttons &= ~InputCmd.SPRINT
		if stationary:
			buttons |= InputCmd.AIM
		var off := 0.0 if stationary else absf(angle_difference(input.yaw, want_yaw)) + absf(want_pitch - input.pitch)
		if off < (0.012 if stationary else 0.03) and (not stationary or st.aim_t > 0.95):
			if def.automatic:
				buttons |= InputCmd.FIRE
			else:
				_fire_toggle = not _fire_toggle
				if _fire_toggle and _tick % 6 < 3:
					buttons |= InputCmd.FIRE
	if stationary and target != null:
		# A perfect marksman, cancelling recoil exactly: any miss is then the
		# netcode's fault, not the aim's.
		var kick := st.recoil_in(1.0)[0]
		input.yaw = want_yaw - kick.y
		input.pitch = want_pitch - kick.x
	else:
		var step := deg_to_rad(540.0) * NetConfig.TICK_DT
		input.yaw = wrapf(input.yaw + clampf(angle_difference(input.yaw, want_yaw) * 0.35, -step, step), -PI, PI)
		input.pitch = clampf(input.pitch + clampf((want_pitch - input.pitch) * 0.35, -step, step), -1.4, 1.4)
	if stationary:
		cmd.move_x = 0
		cmd.move_y = 0
		buttons &= ~(InputCmd.JUMP | InputCmd.CROUCH | InputCmd.PRONE | InputCmd.SPRINT | InputCmd.SLOT_A | InputCmd.SLOT_B)
	else:
		cmd.move_x = roundi(_move.x * 127.0)
		cmd.move_y = roundi(_move.y * 127.0)
	if cease_fire:
		buttons &= ~InputCmd.FIRE
	cmd.buttons = buttons


## The nearest drop holding something this player could use, if it is close.
func _find_drop(st: PlayerState) -> AmmoDrop:
	if not st.alive:
		return null
	var best: AmmoDrop = null
	var best_d := 30.0 * 30.0
	for d: AmmoDrop in client.drops.values():
		var dist := d.pos.distance_squared_to(st.pos)
		if dist < best_d and absf(d.pos.y - st.pos.y) < 1.0:
			var offer := d.offer(st)
			if offer[0] + offer[1] > 0:
				best = d
				best_d = dist
	return best


func _find_target(st: PlayerState) -> ClientPlayer:
	if not st.alive:
		return null
	var eye := st.eye_pos()
	var best: ClientPlayer = null
	var best_d := 70.0
	for p: ClientPlayer in client.players.values():
		if p.pid == client.my_pid or p.team == client.my_team or not p.alive or not p.has_data:
			continue
		var d := eye.distance_to(p.chest())
		if d < best_d and client.probe.line_clear(eye, p.chest()):
			best = p
			best_d = d
	return best
