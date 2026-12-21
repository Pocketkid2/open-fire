class_name PlayerSim
extends RefCounted
## Advances one player by one tick. This is the only entry point the client
## and server use, which is what keeps prediction and authority in agreement.

static func step(st: PlayerState, cmd: InputCmd, probe: MoveProbe, dt: float, pid: int, shots: Array) -> void:
	if not st.alive:
		st.yaw = cmd.yaw
		st.pitch = clampf(cmd.pitch, -PlayerMotor.PITCH_LIMIT, PlayerMotor.PITCH_LIMIT)
		st.prev_buttons = cmd.buttons
		return
	var def := WeaponDB.get_def(st.weapon_id())
	var speed_mult := def.move_mult * lerpf(1.0, def.ads_move_mult, st.aim_t)
	PlayerMotor.step(st, cmd, probe, dt, speed_mult)
	WeaponSim.step(st, cmd, dt, pid, shots)
	st.prev_buttons = cmd.buttons
	st.snap_floats()


## Reset a state for a fresh life.
static func spawn(st: PlayerState, pos: Vector3, yaw: float, primary: int, sidearm: int) -> void:
	var count := st.spawn_count
	st.copy_from(PlayerState.new())
	st.spawn_count = (count + 1) & 0xFF
	st.pos = pos
	st.yaw = yaw
	st.alive = true
	st.health = PlayerState.MAX_HEALTH
	st.on_floor = true
	st.wpn_a = primary
	st.wpn_b = sidearm
	var a := WeaponDB.get_def(primary)
	var b := WeaponDB.get_def(sidearm)
	st.ammo_a = a.mag_size
	st.reserve_a = a.reserve
	st.ammo_b = b.mag_size
	st.reserve_b = b.reserve
	st.equip_left = a.equip_time
	st.snap_floats()
