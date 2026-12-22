class_name Hitbox
extends RefCounted
## Analytic player hitboxes: three upright capsules for the head, the torso
## and the legs, all relative to the feet position. Testing a bullet segment
## against them is plain math, so the server can test against any past
## position for free instead of rewinding physics bodies. The player figure
## is posed to fit these shapes (see CharacterModel).

const ZONE_HEAD := 0
const ZONE_TORSO := 1
const ZONE_LEGS := 2

const HEAD_R := 0.225
const TORSO_R := 0.37
const LEGS_R := 0.3
## The head capsule's ends, and the bottom of the head, relative to head_y().
const HEAD_LO := -0.02
const HEAD_HI := 0.05
const NECK := -0.17

## Zone of the last successful test().
static var hit_zone := ZONE_TORSO


static func head_y(crouch_t: float) -> float:
	return lerpf(1.6, 1.0, crouch_t)


static func chest_y(crouch_t: float) -> float:
	return lerpf(1.2, 0.7, crouch_t)


## Heights of the two ends of the torso and legs capsules. Seen from the front
## the one gives way to the other where the figure's torso ends.
static func torso_lo_y(crouch_t: float) -> float:
	return lerpf(0.93, 0.48, crouch_t)


static func torso_hi_y(crouch_t: float) -> float:
	return lerpf(1.18, 0.62, crouch_t)


static func legs_hi_y(crouch_t: float) -> float:
	return lerpf(0.75, 0.32, crouch_t)


## Test segment a→b against a player standing at `feet`. Returns the distance
## along the segment to the first hit, or -1.0.
static func test(feet: Vector3, crouch_t: float, a: Vector3, b: Vector3) -> float:
	var d := b - a
	var seg_len := d.length()
	if seg_len < 0.00001:
		return -1.0
	var dir := d / seg_len

	# Cheap reject: bounding sphere around the whole player.
	var mid := feet + Vector3(0.0, lerpf(0.9, 0.6, crouch_t), 0.0)
	var to_mid := mid - a
	var along := clampf(to_mid.dot(dir), 0.0, seg_len)
	if (a + dir * along).distance_squared_to(mid) > 1.25 * 1.25:
		return -1.0

	var best := -1.0
	var head := head_y(crouch_t)
	var t := _ray_capsule(a, dir, feet + Vector3(0.0, head + HEAD_LO, 0.0), feet + Vector3(0.0, head + HEAD_HI, 0.0), HEAD_R)
	if t >= 0.0 and t <= seg_len:
		best = t
		hit_zone = ZONE_HEAD

	var torso_lo := feet + Vector3(0.0, torso_lo_y(crouch_t), 0.0)
	var torso_hi := feet + Vector3(0.0, torso_hi_y(crouch_t), 0.0)
	t = _ray_capsule(a, dir, torso_lo, torso_hi, TORSO_R)
	# The torso capsule's rounded top reaches up in front of the face. A
	# bullet that goes through the head is a head hit unless it entered the
	# torso below the neck first.
	if t >= 0.0 and t <= seg_len and (best < 0.0 or (t < best and a.y + dir.y * t < feet.y + head + NECK)):
		best = t
		hit_zone = ZONE_TORSO

	var legs_lo := feet + Vector3(0.0, LEGS_R, 0.0)
	var legs_hi := feet + Vector3(0.0, legs_hi_y(crouch_t), 0.0)
	t = _ray_capsule(a, dir, legs_lo, legs_hi, LEGS_R)
	if t >= 0.0 and t <= seg_len and (best < 0.0 or t < best):
		best = t
		hit_zone = ZONE_LEGS

	return best


## How many metres of player are in the way of a bullet that enters at `at`
## going along `dir`: from there to where it leaves the last of the shapes.
static func depth(feet: Vector3, crouch_t: float, at: Vector3, dir: Vector3) -> float:
	const BEYOND := 4.0 # further than any way through a player
	var back := at + dir * BEYOND
	var head := head_y(crouch_t)
	var least := BEYOND
	for part: Vector3 in [Vector3(head + HEAD_LO, head + HEAD_HI, HEAD_R), Vector3(torso_lo_y(crouch_t), torso_hi_y(crouch_t), TORSO_R), Vector3(LEGS_R, legs_hi_y(crouch_t), LEGS_R)]:
		var t := _ray_capsule(back, -dir, feet + Vector3(0.0, part.x, 0.0), feet + Vector3(0.0, part.y, 0.0), part.z)
		if t >= 0.0:
			least = minf(least, t)
	return BEYOND - least


static func _ray_sphere(ro: Vector3, rd: Vector3, c: Vector3, r: float) -> float:
	var oc := ro - c
	var b := oc.dot(rd)
	var cc := oc.dot(oc) - r * r
	if cc <= 0.0:
		return 0.0 # started inside
	var h := b * b - cc
	if h < 0.0:
		return -1.0
	var t := -b - sqrt(h)
	return t if t >= 0.0 else -1.0


static func _ray_capsule(ro: Vector3, rd: Vector3, pa: Vector3, pb: Vector3, r: float) -> float:
	var ba := pb - pa
	var oa := ro - pa
	var baba := ba.dot(ba)
	var bard := ba.dot(rd)
	var baoa := ba.dot(oa)
	var rdoa := rd.dot(oa)
	var oaoa := oa.dot(oa)

	# Started inside the capsule?
	var h0 := clampf(baoa / baba, 0.0, 1.0)
	if (oa - ba * h0).length_squared() <= r * r:
		return 0.0

	var qa := baba - bard * bard
	var qb := baba * rdoa - baoa * bard
	var qc := baba * oaoa - baoa * baoa - r * r * baba
	var h := qb * qb - qa * qc
	if h < 0.0 or absf(qa) < 0.0000001:
		# Parallel to the axis: only the end caps can be hit.
		var t0 := _ray_sphere(ro, rd, pa, r)
		var t1 := _ray_sphere(ro, rd, pb, r)
		if t0 < 0.0:
			return t1
		if t1 < 0.0:
			return t0
		return minf(t0, t1)
	var t := (-qb - sqrt(h)) / qa
	var y := baoa + t * bard
	if y > 0.0 and y < baba:
		return t if t >= 0.0 else -1.0
	var oc := oa if y <= 0.0 else ro - pb
	var b2 := rd.dot(oc)
	var c2 := oc.dot(oc) - r * r
	var h2 := b2 * b2 - c2
	if h2 > 0.0:
		var t2 := -b2 - sqrt(h2)
		return t2 if t2 >= 0.0 else -1.0
	return -1.0
