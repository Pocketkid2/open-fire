class_name Projectile
extends RefCounted
## A bullet in flight. Bullets have travel time and drop; each tick they sweep
## a short segment through the world. The server's copy deals damage, the
## client's copy only draws a tracer.

const MAX_LIFE := 3.0
const MAX_DISTANCE := 900.0

var pos := Vector3.ZERO
var vel := Vector3.ZERO
var gravity := 9.8
var weapon := 0
var mods := 0
var owner := -1
var team := -1
## How many ticks in the past this bullet's shooter was seeing the world.
var lag := 0.0
var distance := 0.0
var life := 0.0
var dead := false
## Metres after which it stops. Bullets fly until they hit or fade; a melee
## swing is a "bullet" that reaches a couple of metres.
var reach := MAX_DISTANCE
## Seconds it had already been flying when the tick it was fired in ended.
## The first advance() covers that as well, so the path is swept from the
## muzzle on and nothing standing close in front of the gun is skipped.
var head_start := 0.0

## Segment covered by the last advance().
var seg_from := Vector3.ZERO
var seg_to := Vector3.ZERO


static func from_shot(ev: ShotEvent, p_owner: int, p_team: int, p_lag: float) -> Projectile:
	var def := WeaponDB.get_def(ev.weapon, ev.mods)
	var p := Projectile.new()
	p.pos = ev.origin
	p.vel = ev.dir * def.muzzle_velocity
	p.gravity = def.bullet_gravity
	p.weapon = ev.weapon
	p.mods = ev.mods
	p.owner = p_owner
	p.team = p_team
	p.lag = p_lag
	if def.reach > 0.0:
		p.reach = def.reach
	# A shot fired partway through the tick has already flown a little.
	p.head_start = maxf(ev.sub_t, 0.0)
	return p


## Integrate one tick and record the segment travelled. Collision is the caller's job.
func advance(dt: float) -> void:
	seg_from = pos
	var t := dt + head_start
	head_start = 0.0
	vel.y -= gravity * t
	var step := vel * t
	# Stop at the end of its reach. The caller adds this segment to `distance`
	# when it tests it, so the next advance() finds nothing left and ends it.
	var left := reach - distance
	if step.length_squared() > left * left:
		step = step.normalized() * maxf(left, 0.0)
	pos += step
	seg_to = pos
	life += dt
	if life > MAX_LIFE or left <= 0.001:
		dead = true
