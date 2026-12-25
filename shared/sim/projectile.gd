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
## Seconds it had already been flying when the tick it was fired in ended.
## The first advance() covers that as well, so the path is swept from the
## muzzle on and nothing standing close in front of the gun is skipped.
var head_start := 0.0
## In kilograms, and the share of the momentum it left the barrel with that it still
## has after what it went through. Its damage goes down with that.
var mass := 0.0
var kept := 1.0
## How many times the area of a bullet it has to push through things (WeaponDef.area).
var area := 1.0
## Everything it met, for somebody who wants to know, or null: [material (see
## Surface), metres to its other side, momentum it had, momentum that cost, metres
## from the gun].
var report: Variant = null
## Players it has gone through already. It hits nobody twice.
var passed := PackedInt32Array()
## Players killed so far by the shot it came from. The pellets of one shell
## share this list. Only the server keeps it.
var felled: Array = []
var record: RefCounted = null ## the server's AimRecord.Shot it belongs to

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
	p.mass = def.bullet_mass()
	p.area = def.area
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
	# Stop at MAX_DISTANCE. The caller adds this segment to `distance`
	# when it tests it, so the next advance() finds nothing left and ends it.
	var left := MAX_DISTANCE - distance
	if step.length_squared() > left * left:
		step = step.normalized() * maxf(left, 0.0)
	pos += step
	seg_to = pos
	life += dt
	if life > MAX_LIFE or left <= 0.001:
		dead = true


## In N s. It has more the heavier it is and the faster it flies.
func momentum() -> float:
	return mass * vel.length()


## What it can still get through, in N s: see WeaponDef.punch().
func punch() -> float:
	return momentum() / area


## `at` metres along the segment it met something that costs a bullet `cost` N s.
## Going on takes that, as many times as this one is wider, off its momentum and puts
## it `skip` metres further along, where the rest of the segment starts, shorter for
## the speed it lost. Returns false if it has no more than that: then it is stuck
## there.
func go_through(at: float, skip: float, cost: float) -> bool:
	var had := punch()
	if cost >= had:
		dead = true
		return false
	kept *= 1.0 - cost / had
	_carry_on(at + skip, 1.0 - cost / had)
	return true


## It broke `pane`, `at` metres along the segment.
func through_glass(at: float, pane: GlassPane) -> bool:
	var dir := (seg_to - seg_from).normalized()
	var metres := pane.thickness() / maxf(absf(dir.dot(pane.normal())), 0.2)
	note(Surface.GLASS, metres, Surface.cost(Surface.GLASS, metres), at)
	return go_through(at, 0.001, Surface.cost(Surface.GLASS, metres))


## Write down that it met something that costs a bullet `cost`, `at` metres along the
## segment, before it goes on or gets stuck.
func note(material: int, metres: float, cost: float, at: float) -> void:
	if report != null:
		report.append([material, metres, momentum(), cost * area, distance + at])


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
