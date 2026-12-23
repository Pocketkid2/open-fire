class_name Projectile
extends RefCounted
## A bullet in flight. Bullets have travel time and drop; each tick they sweep
## a short segment through the world. The server's copy deals damage, the
## client's copy only draws a tracer.

const MAX_LIFE := 3.0
const MAX_DISTANCE := 900.0
## Going through things costs a bullet speed, evenly with the depth. This much
## is left of it when it has gone as deep as it can and only just gets out.
const SPENT_SPEED := 0.25
## A metre of player costs a bullet this much of what a metre of wall does.
const BODY_COST := 0.75
## Even the thinnest sheet costs something.
const LEAST_COST := 0.005
## A pane of glass takes this share of a bullet's speed, and none of its damage.
const GLASS_SLOWS := 0.1

## Off until walls have materials of their own: every wall stops a bullet, and
## only players can be shot through. The thickness of walls is still measured the
## same way when this is on. Server and clients must agree on it.
static var through_walls := false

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
## Metres of wall it can go through altogether, and how many it has used up.
var penetration := 0.0
var used := 0.0
## Players it has gone through already. It hits nobody twice.
var passed := PackedInt32Array()
## Players killed so far by the shot it came from. The pellets of one shell
## share this list. Only the server keeps it.
var felled: Array = []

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
	p.penetration = def.penetration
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


## Share of its speed it still has after what it went through. Its damage goes
## down with it.
func speed_left() -> float:
	return 1.0 if used <= 0.0 else 1.0 - (1.0 - SPENT_SPEED) * used / penetration


## Metres of wall it could still go through.
func depth_left() -> float:
	return penetration - used


## `at` metres along the segment it met something. Going on costs it `cost`
## metres of its penetration and puts it `skip` metres further along, where the
## rest of the segment starts, shorter for the speed it lost. Returns false if
## it cannot: it is stuck there.
func go_through(at: float, skip: float, cost: float) -> bool:
	cost = maxf(cost, LEAST_COST)
	if cost > depth_left():
		dead = true
		return false
	var before := speed_left()
	used += cost
	_carry_on(at + skip, speed_left() / before)
	return true


## It broke a pane of glass `at` metres along the segment.
func through_glass(at: float) -> void:
	_carry_on(at + 0.001, 1.0 - GLASS_SLOWS)


## The rest of the segment starts `at` metres along it and is flown at `slower`
## times the speed.
func _carry_on(at: float, slower: float) -> void:
	vel *= slower
	var whole := seg_from.distance_to(seg_to)
	var dir := (seg_to - seg_from) / whole
	seg_from += dir * at
	seg_to = seg_from + dir * maxf(whole - at, 0.0) * slower
	pos = seg_to
	distance += at
