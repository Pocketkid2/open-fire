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
var owner := -1
var team := -1
## How many ticks in the past this bullet's shooter was seeing the world.
var lag := 0.0
var distance := 0.0
var life := 0.0
var dead := false

## Segment covered by the last advance().
var seg_from := Vector3.ZERO
var seg_to := Vector3.ZERO


static func from_shot(ev: ShotEvent, p_owner: int, p_team: int, p_lag: float) -> Projectile:
	var def := WeaponDB.get_def(ev.weapon)
	var p := Projectile.new()
	p.pos = ev.origin
	p.vel = ev.dir * def.muzzle_velocity
	p.gravity = def.bullet_gravity
	p.weapon = ev.weapon
	p.owner = p_owner
	p.team = p_team
	p.lag = p_lag
	# A shot fired partway through the tick has already flown a little.
	if ev.sub_t > 0.0:
		p.pos += p.vel * ev.sub_t
		p.distance = p.vel.length() * ev.sub_t
	return p


## Integrate one tick and record the segment travelled. Collision is the caller's job.
func advance(dt: float) -> void:
	seg_from = pos
	vel.y -= gravity * dt
	pos += vel * dt
	seg_to = pos
	life += dt
	if life > MAX_LIFE or distance > MAX_DISTANCE:
		dead = true
