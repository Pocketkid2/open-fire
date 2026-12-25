class_name WeaponSim
extends RefCounted
## Weapon handling for one tick: switching, reloading, aiming and firing.
## Deterministic like PlayerMotor, so the client can predict its own shots.

const SPRINT_FIRE_GATE := 0.25
## Pulling the pin of a grenade takes this long. The fuse runs from the moment
## it is out, in the hand or not.
const PIN_TIME := 0.3
## From letting go of the key a throw takes this long, and the grenade leaves the
## hand when this much of it is left.
const THROW_TIME := 0.42
const THROW_RELEASE := 0.3
## Going over from a gun to the one under it, or back.
const UNDER_TIME := 0.25
## How much of a gun's kick is left lying down, and with it held to the eye.
const LYING_KICK := 0.7
const AIMED_KICK := 0.8


static func step(st: PlayerState, cmd: InputCmd, dt: float, pid: int, shots: Array, luck: int) -> void:
	var pressed := cmd.buttons & ~st.prev_buttons
	var def := st.def()

	# --- switch weapon
	var want_slot := -1
	if pressed & InputCmd.SLOT_A:
		want_slot = 0
	elif pressed & InputCmd.SLOT_B:
		want_slot = 1
	elif pressed & InputCmd.SLOT_C:
		want_slot = PlayerState.SLOT_MELEE
	elif pressed & InputCmd.SLOT_D and st.grenades > 0:
		want_slot = PlayerState.SLOT_GRENADE
	if want_slot >= 0 and want_slot != st.slot and not st.hands_full():
		draw(st, want_slot)
		def = st.def()
	var mantling := st.mantle_left > 0.0
	if st.slot == 0 and not st.hands_full() and not mantling and (st.under or st.held_def().under != null):
		var spent := st.ammo_u + st.reserve_u == 0
		if st.under:
			# Back again when asked to, and when there is nothing left in it.
			if pressed & (InputCmd.UNDER | InputCmd.SLOT_A) != 0 or (spent and st.cooldown <= 0.0):
				_go_over(st, false)
		elif pressed & InputCmd.UNDER != 0 and not spent:
			_go_over(st, true)
		def = st.def()
	st.equip_left = maxf(st.equip_left - dt, 0.0)

	_step_grenade(st, cmd, pressed, dt, shots)
	def = st.def()

	# --- a quick swing with a gun in the other hand
	var blade := WeaponDB.get_def(st.melee)
	var before := st.stab_left
	st.stab_left = maxf(st.stab_left - dt, 0.0)
	var just_swung := st.equip_left > 0.0 and st.cooldown > 0.0
	var lands := blade.windup > 0.0 and _passes(before, st.stab_left, blade.quick - blade.windup)
	if (pressed & InputCmd.MELEE) != 0 and not def.is_melee() and not st.hands_full() and not mantling and not just_swung:
		st.stab_left = blade.quick
		st.reload_left = 0.0
		lands = blade.windup <= 0.0
	if lands:
		_fire(st, blade, 0.0, 0.0, pid, shots, luck)

	var ready := st.equip_left <= 0.0 and not mantling and not st.hands_full()

	# --- reload
	if st.reload_left > 0.0:
		_step_reload(st, def, pressed, dt)
	elif ready and st.reserve() > 0 and st.ammo() < capacity(st, def):
		if (pressed & InputCmd.RELOAD) != 0 or (st.ammo() == 0 and st.cooldown <= 0.0):
			begin_reload(st, def)

	# --- aim
	var want_aim := (cmd.buttons & InputCmd.AIM) != 0 and ready and st.reload_left <= 0.0 and not def.is_melee() and not def.is_grenade()
	st.aim_t = move_toward(st.aim_t, 1.0 if want_aim else 0.0, dt / def.ads_time)

	# --- fire
	before = st.cooldown
	st.cooldown -= dt
	if def.windup > 0.0 and ready and _passes(before, st.cooldown, def.shot_interval() - def.windup):
		_fire(st, def, 0.0, 0.0, pid, shots, luck)
	var trigger := (cmd.buttons & InputCmd.FIRE) != 0 if def.automatic else (pressed & InputCmd.FIRE) != 0
	if def.is_melee() and (pressed & InputCmd.MELEE) != 0:
		trigger = true
	var broke_off := st.load_fire and st.reload_left <= 0.0
	if broke_off:
		trigger = true
	var can_fire := ready and st.reload_left <= 0.0 and (st.sprint_t <= SPRINT_FIRE_GATE or def.is_melee()) and st.ammo() > 0
	# A burst under way finishes by itself. Anything that stops the gun firing
	# (empty, a reload, a switch, a sprint) ends it there.
	if st.burst_left > 0:
		if can_fire and def.burst > 1:
			trigger = true
		else:
			st.burst_left = 0
	if trigger and can_fire and st.cooldown <= 0.0 and not def.is_grenade():
		var sub_t := clampf(-st.cooldown, 0.0, dt)
		st.cooldown = -sub_t + def.shot_interval()
		st.set_ammo(st.ammo() - 1)
		if def.burst > 1:
			st.burst_left = (st.burst_left if st.burst_left > 0 else def.burst) - 1
			if st.burst_left == 0:
				st.cooldown += def.burst_delay
		if def.windup <= 0.0:
			_fire(st, def, deg_to_rad(spread_degrees(st, def)), sub_t, pid, shots, luck)
		st.load_fire = false
	elif broke_off and (not ready or (st.cooldown <= 0.0 and cmd.buttons & InputCmd.FIRE == 0)):
		# The hands are busy with something else, or the trigger was let go.
		st.load_fire = false
	if st.cooldown < 0.0:
		st.cooldown = 0.0


## Whether a timer running down from `before` to `now` goes past `mark`.
static func _passes(before: float, now: float, mark: float) -> bool:
	return before > mark and now <= mark


## Grenades. The key, or fire with one in hand, pulls the pin. From then on the
## fuse runs, if it has one, and the grenade is thrown when the key is let go.
## One held for too long goes off in the hand.
static func _step_grenade(st: PlayerState, cmd: InputCmd, pressed: int, dt: float, shots: Array) -> void:
	var drawn := st.slot == PlayerState.SLOT_GRENADE
	var fire := cmd.buttons & InputCmd.FIRE != 0
	st.held_over = st.held_over and fire
	var burning := 1 if WeaponDB.get_def(st.nade).has_fuse() else 0
	if st.throw_left > 0.0:
		st.throw_left = maxf(st.throw_left - dt, 0.0)
		if st.cook > 0:
			st.cook -= burning
			if st.throw_left <= THROW_RELEASE or st.cook == 0:
				_let_go(st, st.throw_left <= THROW_RELEASE, shots)
		if st.throw_left <= 0.0 and drawn:
			draw(st, PlayerState.SLOT_GRENADE if st.grenades > 0 else st.slot_before)
	elif st.cook > 0:
		st.cook -= burning
		if st.cook == 0:
			_let_go(st, false, shots)
		elif cmd.buttons & InputCmd.GRENADE == 0 and not (drawn and fire):
			st.throw_left = THROW_TIME
	elif st.pin_left > 0.0:
		st.pin_left = maxf(st.pin_left - dt, 0.0)
		if st.pin_left <= 0.0:
			st.cook = WeaponDB.get_def(st.nade).fuse_ticks()
	elif st.grenades > 0 and st.equip_left <= 0.0 and st.stab_left <= 0.0 and st.mantle_left <= 0.0:
		if pressed & InputCmd.GRENADE != 0 or (drawn and fire and not st.held_over):
			st.pin_left = PIN_TIME
			st.reload_left = 0.0


## The live grenade leaves the hand: `thrown` along the view, or not.
static func _let_go(st: PlayerState, thrown: bool, shots: Array) -> void:
	var ev := fumble(st)
	if thrown:
		ev.dir = DetRng.cone(st.yaw, st.pitch, 0.0, 0)
	st.throw_left = minf(st.throw_left, THROW_RELEASE) if thrown else THROW_RELEASE
	shots.append(ev)


## The live grenade in `st`'s hand, falling out of it. With the pin only half
## out, it comes out the rest of the way.
static func fumble(st: PlayerState) -> ShotEvent:
	var ev := ShotEvent.new()
	ev.origin = st.eye_pos()
	ev.dir = Vector3.ZERO
	ev.weapon = st.nade
	ev.throw = true
	ev.fuse = WeaponDB.get_def(st.nade).fuse_ticks() if st.pin_left > 0.0 else st.cook
	st.cook = 0
	st.pin_left = 0.0
	st.grenades -= 1
	return ev


## From the gun in hand to the one under it, or back.
static func _go_over(st: PlayerState, to_under: bool) -> void:
	st.under = to_under
	st.equip_left = UNDER_TIME
	st.reload_left = 0.0
	st.cooldown = 0.0
	st.burst_left = 0


## Bring up what is in `slot`. A gun comes up as itself, not as what is under it.
static func draw(st: PlayerState, slot: int) -> void:
	if slot == PlayerState.SLOT_GRENADE and st.slot != slot:
		st.slot_before = st.slot
		st.held_over = true
	var swung := st.cooldown if st.def().is_melee() else 0.0
	st.under = false
	st.slot = slot
	st.equip_left = st.def().equip_time
	st.reload_left = 0.0
	# What is left of a swing goes on counting until the gun is up, but only
	# against a quick one: changing weapons is no way to stab twice at once.
	st.cooldown = minf(swung, st.equip_left)
	st.aim_t = 0.0
	st.burst_left = 0


## What lying down leaves of the kick of `def`.
static func steadied(st: PlayerState, def: WeaponDef) -> float:
	return LYING_KICK * def.lying_recoil if st.lying() else 1.0


## Push the view for one shot. The spring peaks at the weapon's recoil angle and
## then settles; sustained fire stacks up into a climb the player pulls against.
static func _kick(st: PlayerState, def: WeaponDef, pid: int) -> void:
	var scale := lerpf(1.0, AIMED_KICK, st.aim_t) * def.recoil_recover * exp(1.0) * steadied(st, def)
	var side := DetRng.unit(DetRng.hash3(pid, st.shots, 1000 + st.spawn_count)) * 2.0 - 1.0
	st.recoil_vel += Vector2(deg_to_rad(def.recoil_pitch), deg_to_rad(def.recoil_yaw) * side) * scale


## One shot of `def`, or one swing, along the view: everything that leaves it.
static func _fire(st: PlayerState, def: WeaponDef, angle: float, sub_t: float, pid: int, shots: Array, luck: int) -> void:
	var eye := st.eye_pos()
	for pellet in def.pellets:
		var ev := ShotEvent.new()
		ev.origin = eye
		ev.dir = DetRng.cone(st.yaw, st.pitch, angle, DetRng.hash3(luck, st.shots, pellet), def.spread_wide, def.spread_tall, def.pellets > 1)
		ev.weapon = def.id
		ev.mods = def.mods
		ev.sub_t = sub_t
		ev.first = pellet == 0
		ev.throw = def.launches()
		shots.append(ev)
	if not def.is_melee():
		_kick(st, def, pid)
	st.shots = (st.shots + 1) & 0xFFFF


## Start reloading `def`, the gun in hand.
static func begin_reload(st: PlayerState, def: WeaponDef) -> void:
	# It travels in six bits, and only a gun loaded round by round needs it.
	st.load_count = mini(mini(capacity(st, def) - st.ammo(), st.reserve()), 63)
	st.load_dry = st.ammo() == 0
	st.load_fire = false
	st.reload_left = def.reload_span(st.load_count, st.load_dry)


## One tick of a reload. A magazine arrives all at once at the end. Loaded by
## hand, every round is there as soon as it is in, and the trigger ends the
## reload: with a round in the chamber that is fired at once. A gun that was
## empty has to be made ready first, which starts there and then.
static func _step_reload(st: PlayerState, def: WeaponDef, pressed: int, dt: float) -> void:
	var before := st.reload_left
	st.reload_left = maxf(before - dt, 0.0)
	if not def.loads_singly():
		if st.reload_left <= 0.0:
			_put_in(st, capacity(st, def) - st.ammo())
		return
	_put_in(st, _rounds_in(st, def, st.reload_left) - _rounds_in(st, def, before))
	if pressed & InputCmd.FIRE == 0 or st.ammo() == 0:
		return
	st.load_fire = true
	if st.load_dry:
		st.load_count = _rounds_in(st, def, st.reload_left)
		st.reload_left = minf(st.reload_left, def.load_close(true))
	else:
		st.reload_left = 0.0


static func _put_in(st: PlayerState, count: int) -> void:
	var n := mini(count, st.reserve())
	st.set_ammo(st.ammo() + n)
	st.set_reserve(st.reserve() - n)


## How many rounds of the reload in progress are in the gun when it has `left`
## seconds to go.
static func _rounds_in(st: PlayerState, def: WeaponDef, left: float) -> int:
	var loading := def.reload_span(st.load_count, st.load_dry) - left - def.reload_time * WeaponDef.LOAD_REACH
	return clampi(floori(loading / def.load_each() + 1.0 - WeaponDef.LOAD_IN), 0, st.load_count)


## How far the reload in progress has got, 0 to 1.
static func reload_progress(st: PlayerState, def: WeaponDef) -> float:
	return clampf(1.0 - st.reload_left / maxf(def.reload_span(st.load_count, st.load_dry), 0.001), 0.0, 1.0)


## How many rounds a reload started now would leave in the gun. A fresh
## magazine goes in under the round that is still in the chamber, so that
## reload ends one over the magazine size. From empty there is no such round:
## the reload ends by chambering the first one out of the new magazine, and a
## second reload straight after tops the magazine back up.
static func capacity(st: PlayerState, def: WeaponDef) -> int:
	return def.mag_size + (1 if def.chambered and st.ammo() > 0 else 0)


## True while the reload in progress will end by chambering a round.
static func reload_chambers(st: PlayerState) -> bool:
	return st.reload_left > 0.0 and st.load_dry


## Current cone half-angle in degrees. The HUD crosshair draws this same number.
static func spread_degrees(st: PlayerState, def: WeaponDef) -> float:
	var spread := lerpf(def.spread_hip, def.spread_ads, st.aim_t)
	var hspeed := Vector2(st.vel.x, st.vel.z).length()
	spread += def.spread_move * clampf(hspeed / PlayerMotor.WALK_SPEED, 0.0, 1.5) * (1.0 - 0.75 * st.aim_t)
	if not st.on_floor and not st.climbing:
		spread += def.spread_air
	if st.lying():
		spread *= 0.6 * def.lying_spread
	elif st.crouched and not st.sliding:
		spread *= 0.8
	return spread
