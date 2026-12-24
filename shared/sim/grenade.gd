class_name Grenade
extends RefCounted
## A grenade, thrown or fired: a small ball that falls, bounces and rolls until its fuse
## runs out. Some go off on the first thing they meet, or stick to it.
##
## The server owns each one and decides when and where it goes off and who is
## hurt. Clients are told when one is thrown and run this same code against
## the same map to draw it in flight, then show the blast where the server
## says it happened.

const RADIUS := 0.07
const GRAVITY := 16.0
const ROLL_DRAG := 2.6 ## per second, once it is rolling instead of bouncing
const LIFT := 2.4 ## extra upward speed on every throw, metres per second

var id := 0
var owner := -1
var team := -1
var weapon := 0
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var fuse := 0 ## ticks left
var resting := false
var dud := false ## goes off without hurting anyone (its thrower has changed sides)
## Speed into a surface on the last step(), for the clink. 0 when it hit nothing.
var bounced := 0.0
## The player it is stuck to, or -1, and where on them, as seen from their feet
## facing the way they do.
var host := -1
var hold := Vector3.ZERO
var _def: WeaponDef


## The grenade `ev` lets go of. `carrier_vel` is how its thrower was moving. One
## out of a launcher starts on the line of sight and goes straight along it.
static func thrown(ev: ShotEvent, carrier_vel: Vector3, probe: MoveProbe, p_id: int, p_owner: int, p_team: int) -> Grenade:
	var def := WeaponDB.get_def(ev.weapon)
	var g := Grenade.new()
	g.id = p_id
	g.owner = p_owner
	g.team = p_team
	g.weapon = ev.weapon
	g._def = def
	# From the hand, a little ahead of the eye, unless a wall is in the way.
	g.pos = ev.origin + ev.dir * 0.35 + Vector3(0.0, 0.0 if def.launches() else -0.1, 0.0)
	if not probe.ray(ev.origin, g.pos + ev.dir * (RADIUS * 2.0)).is_empty():
		g.pos = ev.origin
	g.vel = ev.dir * def.throw_speed + carrier_vel * 0.5
	if not ev.dir.is_zero_approx() and not def.launches():
		g.vel.y += LIFT
	g.fuse = ev.fuse if ev.fuse >= 0 else def.fuse_ticks()
	return g


## The tangent of the angle one fired by `def` has to go up at to come down again
## `distance` metres away, at the height it left.
static func lob(def: WeaponDef, distance: float) -> float:
	var up := 0.0
	for i in 3:
		var t := distance / (def.throw_speed * cos(atan(up)))
		up = 0.5 * GRAVITY * t * (t + NetConfig.TICK_DT) / distance
	return up


## Advance one tick.
func step(probe: MoveProbe, dt: float) -> void:
	bounced = 0.0
	fuse -= 1
	if resting:
		return
	vel.y -= GRAVITY * dt
	var move := vel * dt
	var dist := move.length()
	if dist < 0.00001:
		return
	var dir := move / dist
	var hit := probe.ray(pos, pos + dir * (dist + RADIUS))
	if hit.is_empty():
		pos += move
		return
	var n: Vector3 = hit.normal
	var hit_pos: Vector3 = hit.position
	pos = hit_pos + n * RADIUS
	var into := -vel.dot(n)
	if into <= 0.0:
		return
	if _def.contact != WeaponDef.CONTACT_BOUNCES:
		bounced = into
		meet(pos)
		return
	var along := vel + n * into
	if into > 1.0:
		# A real bounce.
		bounced = into
		vel = along * _def.glide + n * into * _def.bounce
	else:
		# Rolling along the surface.
		vel = along * maxf(1.0 - ROLL_DRAG * dt, 0.0)
		if n.y > 0.6 and vel.length_squared() < 0.25:
			vel = Vector3.ZERO
			resting = true


## It meets something at `at`, and is not one to bounce off it.
func meet(at: Vector3) -> void:
	pos = at
	vel = Vector3.ZERO
	resting = true
	if _def.contact == WeaponDef.CONTACT_GOES_OFF:
		fuse = 0


## How far on its way from `from` to where it is now it runs into a player in
## state `st`, or below 0 if it does not.
func reaches(from: Vector3, st: PlayerState) -> float:
	return Hitbox.test(st.pos, st.crouch_t, from, pos, st.yaw, st.lie_tilt) if from != pos else -1.0


## Stuck to somebody, whose feet are at `feet`: it goes where they go.
func ride(feet: Vector3, yaw: float) -> void:
	pos = feet + Basis(Vector3.UP, yaw) * hold


## Stick to a player it has just met.
func stick_to(pid: int, feet: Vector3, yaw: float) -> void:
	host = pid
	hold = (pos - feet) * Basis(Vector3.UP, yaw)
	resting = true


## Whoever it was stuck to is gone.
func fall_from(at: Vector3) -> void:
	host = -1
	pos = at
	vel = Vector3.ZERO
	resting = false


## Seconds somebody looking along `yaw` and `pitch` from `eye` sees nothing after
## a flash at `at`. Turning away helps, and so does distance.
static func dazzle(def: WeaponDef, at: Vector3, eye: Vector3, yaw: float, pitch: float) -> float:
	var to := at - eye
	var d := to.length()
	var ahead := DetRng.cone(yaw, pitch, 0.0, 0).dot(to / d) if d > 0.05 else 1.0
	var seconds := def.lasts * (1.0 - smoothstep(def.range_near, def.range_far, d)) * lerpf(0.2, 1.0, smoothstep(-0.2, 0.65, ahead))
	return seconds if seconds >= 0.25 else 0.0


## Damage to someone whose nearest point is `distance` metres from the blast.
static func blast_damage(def: WeaponDef, distance: float) -> float:
	return def.damage_at(distance) if distance < def.range_far else 0.0


func write(w: StreamPeerBuffer) -> void:
	w.put_u16(id)
	w.put_u8(owner)
	w.put_u8(team)
	w.put_u8(weapon)
	PlayerState._put_v3(w, pos)
	PlayerState._put_v3(w, vel)
	w.put_u16(maxi(fuse, 0))


static func read(r: StreamPeerBuffer) -> Grenade:
	var g := Grenade.new()
	g.id = r.get_u16()
	g.owner = r.get_u8()
	g.team = r.get_u8()
	g.weapon = r.get_u8()
	g._def = WeaponDB.get_def(g.weapon)
	g.pos = PlayerState._get_v3(r)
	g.vel = PlayerState._get_v3(r)
	g.fuse = r.get_u16()
	return g
