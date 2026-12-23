class_name Zone
extends RefCounted
## What some grenades leave behind for a while: smoke that nobody can see
## through, or a fire that nobody can stand in.
##
## Either is a handful of round patches that fit the place: smoke stops at walls
## and ceilings, and flames lie on whatever floor is under them. The server works
## out where they are to decide who is hidden and who is burning, and every
## client works out the same ones, from the same map, to draw them. So what you
## see is what counts.

const GROW := 0.6 ## seconds until it is all there
const FADE := 1.8 ## and that it takes to go, at the end of its time
const PUFF := 1.55 ## metres: the radius of one patch of smoke
const FLAME := 0.28 ## and of one patch of fire, as a share of the whole fire's
const SOLID := 0.88 ## of a patch's radius is what cannot be seen through
const FLAT := 0.62 ## the height of a cloud, as a share of its width
const FLAME_REACH := 1.1 ## metres above the floor that somebody's feet still burn
const DROP := 7.0 ## how far down either falls to find a floor
const BURN_EVERY := 15 ## ticks
const MAX := 24 ## at once, on the whole map; one more and the oldest goes

var weapon := 0
var owner := -1
var team := -1
var pos := Vector3.ZERO
## Where it settles: `pos`, or the floor below that for smoke that starts in the air.
var base := Vector3.ZERO
var dud := false ## hurts nobody (whoever threw it has changed sides)
var age := 0 ## ticks
var spots := PackedVector3Array()
var sizes := PackedFloat32Array()
var smoke := false

var _lasts := 0
var _reach := 0.0 ## from `base` to the far side of the furthest patch


## What a grenade of the kind `p_weapon` leaves where it goes off, or null.
static func left_by(p_weapon: int, at: Vector3, probe: MoveProbe, p_owner: int, p_team: int) -> Zone:
	var def := WeaponDB.get_def(p_weapon)
	if def.effect != WeaponDef.EFFECT_SMOKE and def.effect != WeaponDef.EFFECT_FIRE:
		return null
	var z := Zone.new()
	z.weapon = p_weapon
	z.owner = p_owner
	z.team = p_team
	z.pos = at
	z.fill(probe)
	return z


## Work out where its patches are.
func fill(probe: MoveProbe) -> void:
	var def := WeaponDB.get_def(weapon)
	smoke = def.effect == WeaponDef.EFFECT_SMOKE
	_lasts = roundi(def.lasts * NetConfig.TICK_RATE)
	base = pos
	if smoke:
		var below := probe.ray(pos, pos + Vector3(0.0, -DROP, 0.0))
		if not below.is_empty():
			base = below.position + Vector3(0.0, Grenade.RADIUS, 0.0)
		_reach = pos.distance_to(base) + PUFF * 1.25
		_fill_smoke(def.range_far, probe)
	else:
		_fill_fire(def.range_far, probe)
	for i in spots.size():
		_reach = maxf(_reach, spots[i].distance_to(base) + sizes[i])


func _fill_smoke(radius: float, probe: MoveProbe) -> void:
	# It rises a little before it spreads, as far as the ceiling lets it.
	var from := base + Vector3(0.0, 0.1, 0.0)
	var heart := _towards(from, Vector3(0.0, 1.1, 0.0), PUFF * 0.4, probe)
	_add(heart, PUFF * 1.25)
	for ring: Array in [[8, 0.45], [22, 1.0]]:
		var n: int = ring[0]
		for i in n:
			# Evenly over a ball, which is then squashed.
			var y := 1.0 - 2.0 * (i + 0.5) / n
			var round_it := sqrt(1.0 - y * y)
			var turn := i * 2.399963
			var out := Vector3(cos(turn) * round_it, y * FLAT, sin(turn) * round_it) * (radius - PUFF) * float(ring[1])
			_add(_towards(heart, out, PUFF * 0.55, probe), PUFF)


func _fill_fire(radius: float, probe: MoveProbe) -> void:
	var from := pos + Vector3(0.0, 0.25, 0.0)
	var patch := radius * FLAME
	# Laid out so that nothing is left bare between them.
	for ring: Array in [[1, 0.0], [6, 0.52], [12, 1.0]]:
		var n: int = ring[0]
		for i in n:
			var turn := TAU * i / n
			var at := _towards(from, Vector3(cos(turn), 0.0, sin(turn)) * (radius - patch * 0.6) * float(ring[1]), patch * 0.4, probe)
			var below := probe.ray(at, at + Vector3(0.0, -DROP, 0.0))
			if not below.is_empty():
				_add(below.position, patch)


## From `from` along `out`, stopping `gap` short of the first thing in the way.
func _towards(from: Vector3, out: Vector3, gap: float, probe: MoveProbe) -> Vector3:
	var far := out.length()
	if far < 0.001:
		return from
	var dir := out / far
	var met := probe.ray(from, from + dir * (far + gap))
	return from + dir * (far if met.is_empty() else maxf(from.distance_to(met.position) - gap, 0.0))


func _add(at: Vector3, size: float) -> void:
	spots.append(at)
	sizes.append(size)


func over() -> bool:
	return age >= _lasts


## How much of its full size it has, 0 to 1.
func fullness(ahead := 0.0) -> float:
	var t := (age + ahead) / NetConfig.TICK_RATE
	var left := float(_lasts) / NetConfig.TICK_RATE - t
	return smoothstep(0.0, GROW, t) * smoothstep(0.0, FADE, left)


## Where smoke comes from: the can, then the place it has settled in.
func source(ahead := 0.0) -> Vector3:
	return pos.lerp(base, smoothstep(0.0, GROW, (age + ahead) / NetConfig.TICK_RATE))


## How far smoke has spread from there, as a share of `spots`. It settles back
## as it thins out.
func spread(ahead := 0.0) -> float:
	if not smoke:
		return 1.0
	var t := (age + ahead) / NetConfig.TICK_RATE
	var left := float(_lasts) / NetConfig.TICK_RATE - t
	return lerpf(0.3, 1.0, smoothstep(0.0, GROW, t)) * lerpf(0.35, 1.0, smoothstep(0.0, FADE, left))


## It starts to go now, if it had not already.
func put_out() -> void:
	age = maxi(age, _lasts - roundi(FADE * NetConfig.TICK_RATE))


## Whether any of the smoke in `zones` is between two points.
static func hidden(zones: Array[Zone], from: Vector3, to: Vector3) -> bool:
	for z in zones:
		if z.smoke and z._covers(from, to):
			return true
	return false


func _covers(from: Vector3, to: Vector3) -> bool:
	if Geometry3D.get_closest_point_to_segment(base, from, to).distance_to(base) > _reach:
		return false
	var full := fullness() * SOLID
	var wide := spread()
	var out_of := source()
	for i in spots.size():
		var solid := sizes[i] * full
		var at := out_of.lerp(spots[i], wide)
		if Geometry3D.get_closest_point_to_segment(at, from, to).distance_squared_to(at) < solid * solid:
			return true
	return false


## How deep in the smoke `eye` is: 0 outside, 1 where there is nothing else to see.
func around(eye: Vector3, ahead := 0.0) -> float:
	if not smoke or eye.distance_to(base) > _reach:
		return 0.0
	var full := fullness(ahead)
	var wide := spread(ahead)
	var out_of := source(ahead)
	var deep := 0.0
	for i in spots.size():
		var size := sizes[i] * full
		if size > 0.01:
			deep = maxf(deep, 1.0 - eye.distance_to(out_of.lerp(spots[i], wide)) / size)
	return smoothstep(0.0, 1.0 - SOLID, deep)


## Whether somebody with their feet at `feet` stands in the fire.
func burns(feet: Vector3) -> bool:
	if smoke or feet.distance_to(pos) > _reach + FLAME_REACH:
		return false
	var full := fullness()
	for i in spots.size():
		var off := feet - spots[i]
		var size := sizes[i] * full
		if off.y > -0.6 and off.y < FLAME_REACH and off.x * off.x + off.z * off.z < size * size:
			return true
	return false


## One more. Smoke puts out any fire with its middle in it, whichever of them
## came first.
static func add(zones: Array[Zone], zone: Zone) -> void:
	zones.append(zone)
	if zones.size() > MAX:
		zones.remove_at(0)
	for fire in zones:
		if fire.smoke:
			continue
		for z in zones:
			if z.smoke and z.base.distance_to(fire.pos) < WeaponDB.get_def(z.weapon).range_far:
				fire.put_out()


## All of them, one tick on. Whatever is over is gone.
static func step(zones: Array[Zone]) -> void:
	for i in range(zones.size() - 1, -1, -1):
		zones[i].age += 1
		if zones[i].over():
			zones.remove_at(i)


## What went off and where (S_EXPLODE).
static func write_blast(w: StreamPeerBuffer, p_weapon: int, p_owner: int, p_team: int, at: Vector3) -> void:
	w.put_u8(p_weapon)
	w.put_u8(p_owner)
	w.put_u8(p_team)
	Protocol.put_v3(w, at)


## The same with its age, for whoever joins later.
func write(w: StreamPeerBuffer) -> void:
	write_blast(w, weapon, owner, team, pos)
	w.put_u16(age)


## It is not anywhere until fill() is called, with the map to fit it into.
static func read(r: StreamPeerBuffer) -> Zone:
	var z := Zone.new()
	z.weapon = r.get_u8()
	z.owner = r.get_u8()
	z.team = r.get_u8()
	z.pos = Protocol.get_v3(r)
	z.age = r.get_u16()
	return z
