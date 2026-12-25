class_name PlayerState
extends RefCounted
## Everything the simulation needs to advance one player by one tick.
## The server owns the truth; the owning client predicts a copy of it.

const F_ON_FLOOR := 1
const F_CROUCHED := 2
const F_SLIDING := 4
const F_SPRINTING := 8
const F_ALIVE := 16
const F_RELOADING := 32
const F_MANTLING := 64
const F_VAULTING := 128 ## set together with F_MANTLING
const F_PRONE := 256 ## set together with F_CROUCHED; others see it in crouch_t
const F_CLIMBING := 512
const F_UNDER := 1024 ## the gun under the gun is the one that fires

const MAX_HEALTH := 100

## `slot` 2 is the melee weapon, which has no ammunition, and 3 a grenade, for as
## long as there are any.
const SLOT_MELEE := 2
const SLOT_GRENADE := 3

static var _f32 := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])

# --- movement
var pos := Vector3.ZERO ## feet position
var vel := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var on_floor := false
var crouched := false ## or lower
var prone := false
var sliding := false
var sprinting := false
var climbing := false ## has hold of a ladder
var crouch_t := 0.0 ## 0 standing .. 1 fully crouched .. 2 lying flat, smoothed
var lie_tilt := 0.0 ## slope a lying body follows, in radians: positive has the head uphill
var slide_time := 0.0
var sprint_t := 0.0 ## 0 weapon ready .. 1 full sprint pose
var mantle_left := 0.0
var mantle_from := Vector3.ZERO
var mantle_to := Vector3.ZERO
## True while going over or onto something low in one movement, as opposed to
## hauling up a high wall. The path of a vault is these numbers and nothing else (see
## PlayerMotor._step_vault): the height the feet pass at, how far along they
## have to be up there, and the speeds it is entered and left at.
var vaulting := false
var vault_top := 0.0
var vault_near := 0.0
var vault_in := 0.0
var vault_out := 0.0
var prev_buttons := 0

# --- weapons
var wpn_a := 0
var wpn_b := 0
## Attachments on each weapon, packed as WeaponDB describes.
var mods_a := 0
var mods_b := 0
var melee := WeaponDB.melee_id
var nade := WeaponDB.grenade_id ## the kind of grenade; `grenades` is how many
var slot := 0
var ammo_a := 0
var ammo_b := 0
var reserve_a := 0
var reserve_b := 0
## What hangs under the first gun, if anything does (WeaponDef.under): whether
## it is the one that fires, and its rounds.
var under := false
var ammo_u := 0
var reserve_u := 0
var cooldown := 0.0
var reload_left := 0.0
## About the reload in progress: how many rounds it puts in, whether the gun was
## empty when it began, and whether to fire as soon as it is over.
var load_count := 0
var load_dry := false
var load_fire := false
var equip_left := 0.0
var aim_t := 0.0
## How far the last shots have pushed the view off where the player points it, in
## radians, up and to the left, and how fast it is moving. It is added to the aim of
## every command (aim()), so it is not for the client to leave out.
var recoil := Vector2.ZERO
var recoil_vel := Vector2.ZERO
var shots := 0 ## wrapping counter that seeds deterministic spread
## Rounds of a burst still to come. They fire by themselves, trigger or no trigger.
var burst_left := 0
var grenades := 0
## Counts down while the pin of a grenade is pulled.
var pin_left := 0.0
## Ticks left on the fuse of a grenade still in the hand, its pin out. 0 is none.
var cook := 0
## Counts down through a throw. The grenade leaves the hand part-way, and
## nothing else can be done with the hands until it reaches zero.
var throw_left := 0.0
## What was in hand before the grenade was: that comes back after the last one.
var slot_before := 0
## Fire is still down from the weapon before, so it does not pull the pin yet.
var held_over := false
## The same for a swing of the knife while a gun is in the other hand.
var stab_left := 0.0
## Ticks until pressing the key spots again. It is set as the arm goes up to point.
var spot_wait := 0

# --- server-authoritative, never predicted
var health := MAX_HEALTH
var alive := false
var spawn_count := 0


func weapon_id() -> int:
	match slot:
		0:
			return wpn_a
		1:
			return wpn_b
		SLOT_GRENADE:
			return nade
	return melee


func weapon_mods() -> int:
	match slot:
		0:
			return mods_a
		1:
			return mods_b
	return 0


## What the trigger fires: the weapon in hand, or the one under it.
func def() -> WeaponDef:
	var held := held_def()
	return held.under if under and held.under != null else held


## The weapon in hand, with its attachments applied.
func held_def() -> WeaponDef:
	match slot:
		0:
			return WeaponDB.get_def(wpn_a, mods_a)
		1:
			return WeaponDB.get_def(wpn_b, mods_b)
		SLOT_GRENADE:
			return WeaponDB.get_def(nade)
	return WeaponDB.get_def(melee)


## Rounds in what the trigger fires. A melee weapon is always "loaded".
func ammo() -> int:
	if under:
		return ammo_u
	match slot:
		0:
			return ammo_a
		1:
			return ammo_b
		SLOT_GRENADE:
			return grenades
	return 1


func reserve() -> int:
	if under:
		return reserve_u
	match slot:
		0:
			return reserve_a
		1:
			return reserve_b
	return 0


func set_ammo(v: int) -> void:
	if under:
		ammo_u = v
	elif slot == 0:
		ammo_a = v
	elif slot == 1:
		ammo_b = v


func set_reserve(v: int) -> void:
	if under:
		reserve_u = v
	elif slot == 0:
		reserve_a = v
	elif slot == 1:
		reserve_b = v


func eye_height() -> float:
	return Hitbox.by_stance(crouch_t, PlayerMotor.EYE_STAND, PlayerMotor.EYE_CROUCH, PlayerMotor.EYE_PRONE)


func eye_pos() -> Vector3:
	return pos + Vector3(0.0, eye_height(), 0.0)


## Steps the recoil takes back to the middle in a tick. Fixed ones, and nothing but
## sums in them, come out the same on every machine.
const RECOIL_STEPS := 4


## Recoil and its speed `ticks` from now (0 to 1), if no shot is fired. The view
## moves with this between two ticks.
func recoil_in(ticks: float) -> Array[Vector2]:
	var r := recoil
	var v := recoil_vel
	if r != Vector2.ZERO or v != Vector2.ZERO:
		# A critically damped spring.
		var w := def().recoil_recover
		var left := ticks * RECOIL_STEPS
		while left > 0.0:
			var h := minf(left, 1.0) * NetConfig.TICK_DT / RECOIL_STEPS
			v += (r * (-w * w) - v * (2.0 * w)) * h
			r += v * h
			left -= 1.0
		if r.length_squared() < 1e-12 and v.length_squared() < 1e-10:
			return [Vector2.ZERO, Vector2.ZERO]
	return [r, v]


## Take the view from a command, with the recoil on top.
func aim(cmd: InputCmd) -> void:
	var now := recoil_in(1.0)
	recoil = now[0]
	recoil_vel = now[1]
	yaw = wrapf(cmd.yaw + recoil.y, -PI, PI) if recoil != Vector2.ZERO else cmd.yaw
	pitch = clampf(cmd.pitch + recoil.x, -PlayerMotor.PITCH_LIMIT, PlayerMotor.PITCH_LIMIT)


## Which of the probe's hulls this player moves as.
func hull() -> int:
	if prone:
		return MoveProbe.PRONE
	return MoveProbe.CROUCH if crouched else MoveProbe.STAND


## Busy with a grenade, from reaching for the pin to the end of the throw.
func throwing() -> bool:
	return pin_left > 0.0 or cook > 0 or throw_left > 0.0


## What they carry, as Protocol.put_loadout() sends it.
func loadout() -> PackedInt32Array:
	return PackedInt32Array([wpn_a, mods_a, wpn_b, mods_b, melee, nade])


## In the middle of a throw or a quick swing: the hands can do nothing else.
func hands_full() -> bool:
	return throwing() or stab_left > 0.0


## Down on the ground and settled, not on the way there.
func lying() -> bool:
	return prone and crouch_t >= 2.0


func flags() -> int:
	var f := 0
	if on_floor:
		f |= F_ON_FLOOR
	if crouched:
		f |= F_CROUCHED
	if sliding:
		f |= F_SLIDING
	if sprinting:
		f |= F_SPRINTING
	if alive:
		f |= F_ALIVE
	if reload_left > 0.0:
		f |= F_RELOADING
	if mantle_left > 0.0:
		f |= F_MANTLING
	if vaulting:
		f |= F_VAULTING
	if prone:
		f |= F_PRONE
	if climbing:
		f |= F_CLIMBING
	if under:
		f |= F_UNDER
	return f


func copy_from(o: PlayerState) -> void:
	pos = o.pos
	vel = o.vel
	yaw = o.yaw
	pitch = o.pitch
	on_floor = o.on_floor
	crouched = o.crouched
	prone = o.prone
	sliding = o.sliding
	sprinting = o.sprinting
	climbing = o.climbing
	crouch_t = o.crouch_t
	lie_tilt = o.lie_tilt
	slide_time = o.slide_time
	sprint_t = o.sprint_t
	mantle_left = o.mantle_left
	mantle_from = o.mantle_from
	mantle_to = o.mantle_to
	vaulting = o.vaulting
	vault_top = o.vault_top
	vault_near = o.vault_near
	vault_in = o.vault_in
	vault_out = o.vault_out
	prev_buttons = o.prev_buttons
	wpn_a = o.wpn_a
	wpn_b = o.wpn_b
	mods_a = o.mods_a
	mods_b = o.mods_b
	melee = o.melee
	nade = o.nade
	slot = o.slot
	ammo_a = o.ammo_a
	ammo_b = o.ammo_b
	reserve_a = o.reserve_a
	reserve_b = o.reserve_b
	under = o.under
	ammo_u = o.ammo_u
	reserve_u = o.reserve_u
	cooldown = o.cooldown
	reload_left = o.reload_left
	load_count = o.load_count
	load_dry = o.load_dry
	load_fire = o.load_fire
	equip_left = o.equip_left
	aim_t = o.aim_t
	recoil = o.recoil
	recoil_vel = o.recoil_vel
	shots = o.shots
	burst_left = o.burst_left
	grenades = o.grenades
	pin_left = o.pin_left
	cook = o.cook
	throw_left = o.throw_left
	slot_before = o.slot_before
	held_over = o.held_over
	stab_left = o.stab_left
	spot_wait = o.spot_wait
	health = o.health
	alive = o.alive
	spawn_count = o.spawn_count


## Round every scalar to 32-bit precision, which is what travels on the wire.
## Called after each simulation step on both client and server, so a state the
## client received and one the server kept are bit-identical and a timer can
## never cross a threshold one tick apart on the two machines.
func snap_floats() -> void:
	_f32[0] = yaw
	_f32[1] = pitch
	_f32[2] = crouch_t
	_f32[3] = slide_time
	_f32[4] = sprint_t
	_f32[5] = mantle_left
	_f32[6] = cooldown
	_f32[7] = reload_left
	_f32[8] = equip_left
	_f32[9] = aim_t
	_f32[10] = throw_left
	_f32[11] = vault_top
	_f32[12] = vault_near
	_f32[13] = vault_in
	_f32[14] = vault_out
	_f32[15] = lie_tilt
	_f32[16] = stab_left
	_f32[17] = pin_left
	yaw = _f32[0]
	pitch = _f32[1]
	crouch_t = _f32[2]
	slide_time = _f32[3]
	sprint_t = _f32[4]
	mantle_left = _f32[5]
	cooldown = _f32[6]
	reload_left = _f32[7]
	equip_left = _f32[8]
	aim_t = _f32[9]
	throw_left = _f32[10]
	vault_top = _f32[11]
	vault_near = _f32[12]
	vault_in = _f32[13]
	vault_out = _f32[14]
	lie_tilt = _f32[15]
	stab_left = _f32[16]
	pin_left = _f32[17]


func clone() -> PlayerState:
	var s := PlayerState.new()
	s.copy_from(self)
	return s


## Full state, sent only to the player who owns it.
func write(w: StreamPeerBuffer) -> void:
	_put_v3(w, pos)
	_put_v3(w, vel)
	w.put_float(yaw)
	w.put_float(pitch)
	w.put_u16(flags())
	w.put_float(crouch_t)
	w.put_float(lie_tilt)
	w.put_float(slide_time)
	w.put_float(sprint_t)
	w.put_float(mantle_left)
	_put_v3(w, mantle_from)
	_put_v3(w, mantle_to)
	w.put_float(vault_top)
	w.put_float(vault_near)
	w.put_float(vault_in)
	w.put_float(vault_out)
	w.put_u16(prev_buttons)
	w.put_u8(wpn_a)
	w.put_u8(wpn_b)
	w.put_u32(mods_a)
	w.put_u32(mods_b)
	w.put_u8(melee)
	w.put_u8(nade)
	w.put_u8(slot)
	w.put_u8(ammo_a)
	w.put_u8(ammo_b)
	w.put_u16(reserve_a)
	w.put_u16(reserve_b)
	w.put_u8(ammo_u | reserve_u << 4)
	w.put_float(cooldown)
	w.put_float(reload_left)
	w.put_u8(mini(load_count, 0x3F) | (0x40 if load_dry else 0) | (0x80 if load_fire else 0))
	w.put_float(equip_left)
	w.put_float(aim_t)
	w.put_float(recoil.x)
	w.put_float(recoil.y)
	w.put_float(recoil_vel.x)
	w.put_float(recoil_vel.y)
	w.put_u16(shots)
	w.put_u8(burst_left)
	w.put_u8(grenades)
	w.put_float(pin_left)
	w.put_u16(cook)
	w.put_float(throw_left)
	w.put_u8(slot_before | (0x80 if held_over else 0))
	w.put_float(stab_left)
	w.put_u8(spot_wait)
	w.put_u8(clampi(health, 0, 255))
	w.put_u8(spawn_count)


func read(r: StreamPeerBuffer) -> void:
	pos = _get_v3(r)
	vel = _get_v3(r)
	yaw = r.get_float()
	pitch = r.get_float()
	var f := r.get_u16()
	on_floor = f & F_ON_FLOOR != 0
	crouched = f & F_CROUCHED != 0
	prone = f & F_PRONE != 0
	sliding = f & F_SLIDING != 0
	sprinting = f & F_SPRINTING != 0
	climbing = f & F_CLIMBING != 0
	under = f & F_UNDER != 0
	alive = f & F_ALIVE != 0
	vaulting = f & F_VAULTING != 0
	crouch_t = r.get_float()
	lie_tilt = r.get_float()
	slide_time = r.get_float()
	sprint_t = r.get_float()
	mantle_left = r.get_float()
	mantle_from = _get_v3(r)
	mantle_to = _get_v3(r)
	vault_top = r.get_float()
	vault_near = r.get_float()
	vault_in = r.get_float()
	vault_out = r.get_float()
	prev_buttons = r.get_u16()
	wpn_a = r.get_u8()
	wpn_b = r.get_u8()
	mods_a = r.get_u32()
	mods_b = r.get_u32()
	melee = r.get_u8()
	nade = r.get_u8()
	slot = r.get_u8()
	ammo_a = r.get_u8()
	ammo_b = r.get_u8()
	reserve_a = r.get_u16()
	reserve_b = r.get_u16()
	var hung := r.get_u8()
	ammo_u = hung & 0xF
	reserve_u = hung >> 4
	cooldown = r.get_float()
	reload_left = r.get_float()
	var loading := r.get_u8()
	load_count = loading & 0x3F
	load_dry = loading & 0x40 != 0
	load_fire = loading & 0x80 != 0
	equip_left = r.get_float()
	aim_t = r.get_float()
	recoil.x = r.get_float()
	recoil.y = r.get_float()
	recoil_vel.x = r.get_float()
	recoil_vel.y = r.get_float()
	shots = r.get_u16()
	burst_left = r.get_u8()
	grenades = r.get_u8()
	pin_left = r.get_float()
	cook = r.get_u16()
	throw_left = r.get_float()
	var before := r.get_u8()
	slot_before = before & 0x7F
	held_over = before & 0x80 != 0
	stab_left = r.get_float()
	spot_wait = r.get_u8()
	health = r.get_u8()
	spawn_count = r.get_u8()


## True when a predicted state has drifted far enough from the server's to need a rewind.
func mispredicted(server: PlayerState) -> bool:
	if pos.distance_squared_to(server.pos) > 0.0004: # 2 cm
		return true
	if vel.distance_squared_to(server.vel) > 0.01:
		return true
	if vaulting != server.vaulting or crouched != server.crouched or prone != server.prone or sliding != server.sliding or climbing != server.climbing or on_floor != server.on_floor:
		return true
	if slot != server.slot or ammo_a != server.ammo_a or ammo_b != server.ammo_b:
		return true
	if reserve_a != server.reserve_a or reserve_b != server.reserve_b or shots != server.shots:
		return true
	if under != server.under or ammo_u != server.ammo_u or reserve_u != server.reserve_u:
		return true
	if absf(cooldown - server.cooldown) > 0.004 or absf(reload_left - server.reload_left) > 0.004:
		return true
	if load_count != server.load_count or load_dry != server.load_dry or load_fire != server.load_fire:
		return true
	if absf(equip_left - server.equip_left) > 0.004 or absf(mantle_left - server.mantle_left) > 0.004:
		return true
	if wpn_a != server.wpn_a or wpn_b != server.wpn_b or mods_a != server.mods_a or mods_b != server.mods_b:
		return true
	if melee != server.melee or nade != server.nade:
		return true
	if grenades != server.grenades or absf(throw_left - server.throw_left) > 0.004:
		return true
	if cook != server.cook or absf(pin_left - server.pin_left) > 0.004:
		return true
	if slot_before != server.slot_before or held_over != server.held_over:
		return true
	if absf(stab_left - server.stab_left) > 0.004:
		return true
	if burst_left != server.burst_left or spot_wait != server.spot_wait:
		return true
	return false


static func _put_v3(w: StreamPeerBuffer, v: Vector3) -> void:
	w.put_float(v.x)
	w.put_float(v.y)
	w.put_float(v.z)


static func _get_v3(r: StreamPeerBuffer) -> Vector3:
	var x := r.get_float()
	var y := r.get_float()
	var z := r.get_float()
	return Vector3(x, y, z)
