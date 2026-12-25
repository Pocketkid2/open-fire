class_name PlayerSim
extends RefCounted
## Advances one player by one tick. This is the only entry point the client
## and server use, which is what keeps prediction and authority in agreement.

## Ticks between one spotting and the next, however often the key is pressed.
const SPOT_EVERY := 75

## `luck` decides where in its cone a bullet goes. The server draws one nobody can
## know. A client leaves it out, and draws its own tracers where they might go.
static func step(st: PlayerState, cmd: InputCmd, probe: MoveProbe, dt: float, pid: int, shots: Array, luck := -1) -> void:
	if not st.alive:
		st.yaw = cmd.yaw
		st.pitch = clampf(cmd.pitch, -PlayerMotor.PITCH_LIMIT, PlayerMotor.PITCH_LIMIT)
		st.prev_buttons = cmd.buttons
		return
	var def := st.def()
	var speed_mult := def.move_mult * lerpf(1.0, def.ads_move_mult, st.aim_t)
	PlayerMotor.step(st, cmd, probe, dt, speed_mult)
	WeaponSim.step(st, cmd, dt, pid, shots, luck if luck >= 0 else pid)
	# Whom it marks is the server's business (see Spotting). When it can be done
	# is counted here, so that the pointing arm never waits for an answer.
	st.spot_wait = maxi(st.spot_wait - 1, 0)
	if st.spot_wait == 0 and cmd.buttons & ~st.prev_buttons & InputCmd.SPOT != 0:
		st.spot_wait = SPOT_EVERY
	st.prev_buttons = cmd.buttons
	st.snap_floats()


## Reset a state for a fresh life. Without a melee weapon or a grenade given it
## is the first of either.
static func spawn(st: PlayerState, pos: Vector3, yaw: float, primary: int, sidearm: int, primary_mods := 0, sidearm_mods := 0, melee := -1, nade := -1) -> void:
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
	st.mods_a = primary_mods
	st.mods_b = sidearm_mods
	st.melee = melee if melee >= 0 else WeaponDB.melee_id
	st.nade = nade if nade >= 0 else WeaponDB.grenade_id
	var a := WeaponDB.get_def(primary, primary_mods)
	var b := WeaponDB.get_def(sidearm, sidearm_mods)
	st.ammo_a = a.mag_size
	st.reserve_a = a.reserve
	st.ammo_b = b.mag_size
	st.reserve_b = b.reserve
	if a.under != null:
		st.ammo_u = a.under.mag_size
		st.reserve_u = a.under.reserve
	st.equip_left = a.equip_time
	st.grenades = WeaponDB.get_def(st.nade).reserve
	st.snap_floats()
