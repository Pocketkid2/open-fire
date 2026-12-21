class_name WeaponSim
extends RefCounted
## Weapon handling for one tick: switching, reloading, aiming and firing.
## Deterministic like PlayerMotor, so the client can predict its own shots.

const SPRINT_FIRE_GATE := 0.25


static func step(st: PlayerState, cmd: InputCmd, dt: float, pid: int, shots: Array) -> void:
	var pressed := cmd.buttons & ~st.prev_buttons
	var def := WeaponDB.get_def(st.weapon_id())

	# --- switch weapon
	var want_slot := -1
	if pressed & InputCmd.SLOT_A:
		want_slot = 0
	elif pressed & InputCmd.SLOT_B:
		want_slot = 1
	if want_slot >= 0 and want_slot != st.slot:
		st.slot = want_slot
		def = WeaponDB.get_def(st.weapon_id())
		st.equip_left = def.equip_time
		st.reload_left = 0.0
		st.cooldown = 0.0
		st.aim_t = 0.0
	st.equip_left = maxf(st.equip_left - dt, 0.0)

	var mantling := st.mantle_left > 0.0
	var ready := st.equip_left <= 0.0 and not mantling

	# --- reload
	var room := capacity(st, def)
	if st.reload_left > 0.0:
		st.reload_left -= dt
		if st.reload_left <= 0.0:
			st.reload_left = 0.0
			var n := mini(room - st.ammo(), st.reserve())
			st.set_ammo(st.ammo() + n)
			st.set_reserve(st.reserve() - n)
	elif ready and st.reserve() > 0 and st.ammo() < room:
		if (pressed & InputCmd.RELOAD) != 0 or (st.ammo() == 0 and st.cooldown <= 0.0):
			st.reload_left = def.reload_time

	# --- aim
	var want_aim := (cmd.buttons & InputCmd.AIM) != 0 and ready and st.reload_left <= 0.0
	st.aim_t = move_toward(st.aim_t, 1.0 if want_aim else 0.0, dt / def.ads_time)

	# --- fire
	st.cooldown -= dt
	var trigger := (cmd.buttons & InputCmd.FIRE) != 0 if def.automatic else (pressed & InputCmd.FIRE) != 0
	if trigger and ready and st.reload_left <= 0.0 and st.cooldown <= 0.0 \
			and st.sprint_t <= SPRINT_FIRE_GATE and st.ammo() > 0:
		var sub_t := clampf(-st.cooldown, 0.0, dt)
		st.cooldown = -sub_t + def.shot_interval()
		st.set_ammo(st.ammo() - 1)

		var angle := deg_to_rad(spread_degrees(st, def))
		var eye := st.eye_pos()
		for pellet in def.pellets:
			var ev := ShotEvent.new()
			ev.origin = eye
			ev.dir = DetRng.cone(st.yaw, st.pitch, angle, DetRng.hash3(pid, st.shots, pellet))
			ev.weapon = def.id
			ev.sub_t = sub_t
			ev.first = pellet == 0
			shots.append(ev)
		st.shots = (st.shots + 1) & 0xFFFF
	if st.cooldown < 0.0:
		st.cooldown = 0.0


## How many rounds a reload started now would leave in the gun. A fresh
## magazine goes in under the round that is still in the chamber, so that
## reload ends one over the magazine size. From empty there is no such round:
## the reload ends by chambering the first one out of the new magazine, and a
## second reload straight after tops the magazine back up.
static func capacity(st: PlayerState, def: WeaponDef) -> int:
	return def.mag_size + (1 if def.chambered and st.ammo() > 0 else 0)


## True while the reload in progress will end by chambering a round.
static func reload_chambers(st: PlayerState) -> bool:
	return st.reload_left > 0.0 and st.ammo() == 0


## Current cone half-angle in degrees. The HUD crosshair draws this same number.
static func spread_degrees(st: PlayerState, def: WeaponDef) -> float:
	var spread := lerpf(def.spread_hip, def.spread_ads, st.aim_t)
	var hspeed := Vector2(st.vel.x, st.vel.z).length()
	spread += def.spread_move * clampf(hspeed / PlayerMotor.WALK_SPEED, 0.0, 1.5) * (1.0 - 0.75 * st.aim_t)
	if not st.on_floor:
		spread += def.spread_air
	if st.crouched and not st.sliding:
		spread *= 0.8
	return spread
