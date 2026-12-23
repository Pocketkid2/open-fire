class_name WeaponSim
extends RefCounted
## Weapon handling for one tick: switching, reloading, aiming and firing.
## Deterministic like PlayerMotor, so the client can predict its own shots.

const SPRINT_FIRE_GATE := 0.25
## A throw takes this long, and the grenade leaves the hand when this much of
## it is left.
const THROW_TIME := 0.55
const THROW_RELEASE := 0.3


static func step(st: PlayerState, cmd: InputCmd, dt: float, pid: int, shots: Array) -> void:
	var pressed := cmd.buttons & ~st.prev_buttons
	var def := st.def()

	# --- switch weapon
	var want_slot := -1
	if pressed & InputCmd.SLOT_A:
		want_slot = 0
	elif pressed & InputCmd.SLOT_B:
		want_slot = 1
	elif pressed & InputCmd.SLOT_C and WeaponDB.melee_id >= 0:
		want_slot = PlayerState.SLOT_MELEE
	if want_slot >= 0 and want_slot != st.slot and st.throw_left <= 0.0:
		st.slot = want_slot
		def = st.def()
		st.equip_left = def.equip_time
		st.reload_left = 0.0
		st.cooldown = 0.0
		st.aim_t = 0.0
		st.burst_left = 0
	st.equip_left = maxf(st.equip_left - dt, 0.0)

	var mantling := st.mantle_left > 0.0

	# --- throw a grenade
	if st.throw_left > 0.0:
		var before := st.throw_left
		st.throw_left = maxf(st.throw_left - dt, 0.0)
		if before > THROW_RELEASE and st.throw_left <= THROW_RELEASE and st.grenades > 0:
			st.grenades -= 1
			var ev := ShotEvent.new()
			ev.origin = st.eye_pos()
			ev.dir = DetRng.cone(st.yaw, st.pitch, 0.0, 0)
			ev.weapon = WeaponDB.grenade_id
			ev.throw = true
			shots.append(ev)
	elif (pressed & InputCmd.GRENADE) != 0 and st.grenades > 0 and st.equip_left <= 0.0 and not mantling:
		st.throw_left = THROW_TIME
		st.reload_left = 0.0

	var ready := st.equip_left <= 0.0 and not mantling and st.throw_left <= 0.0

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
	var want_aim := (cmd.buttons & InputCmd.AIM) != 0 and ready and st.reload_left <= 0.0 and not def.is_melee()
	st.aim_t = move_toward(st.aim_t, 1.0 if want_aim else 0.0, dt / def.ads_time)

	# --- fire
	st.cooldown -= dt
	var trigger := (cmd.buttons & InputCmd.FIRE) != 0 if def.automatic else (pressed & InputCmd.FIRE) != 0
	var can_fire := ready and st.reload_left <= 0.0 and (st.sprint_t <= SPRINT_FIRE_GATE or def.is_melee()) and st.ammo() > 0
	# A burst under way finishes by itself. Anything that stops the gun firing
	# (empty, a reload, a switch, a sprint) ends it there.
	if st.burst_left > 0:
		if can_fire and def.burst > 1:
			trigger = true
		else:
			st.burst_left = 0
	if trigger and can_fire and st.cooldown <= 0.0:
		var sub_t := clampf(-st.cooldown, 0.0, dt)
		st.cooldown = -sub_t + def.shot_interval()
		st.set_ammo(st.ammo() - 1)
		if def.burst > 1:
			st.burst_left = (st.burst_left if st.burst_left > 0 else def.burst) - 1
			if st.burst_left == 0:
				st.cooldown += def.burst_delay

		var angle := deg_to_rad(spread_degrees(st, def))
		var eye := st.eye_pos()
		for pellet in def.pellets:
			var ev := ShotEvent.new()
			ev.origin = eye
			ev.dir = DetRng.cone(st.yaw, st.pitch, angle, DetRng.hash3(pid, st.shots, pellet), def.spread_wide, def.spread_tall, def.pellets > 1)
			ev.weapon = def.id
			ev.mods = def.mods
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
	if st.lying():
		spread *= 0.6 * def.lying_spread
	elif st.crouched and not st.sliding:
		spread *= 0.8
	return spread
