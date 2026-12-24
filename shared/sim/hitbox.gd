class_name Hitbox
extends RefCounted
## Analytic player hitboxes: three upright capsules for the head, the torso
## and the legs, all relative to the feet position. Somebody lying down has the
## head there and the rest behind it: two capsules side by side for the torso
## and one for each leg, along the slope of the ground. Testing a bullet segment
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

# Lying down: [front end, back end, radius] of each capsule, with x to the
# right, y up from the ground and z back along the body.
const LYING_TORSO := [Vector3(0.14, 0.32, 0.16), Vector3(0.14, 0.2, 0.72), 0.19]
const LYING_LEG := [Vector3(0.16, 0.17, 0.86), Vector3(0.22, 0.16, 1.43), 0.16]

## Zone of the last successful test().
static var hit_zone := ZONE_TORSO


## The value for somebody standing (crouch_t 0), crouching (1), lying (2) or
## anywhere in between.
static func by_stance(crouch_t: float, standing: float, crouching: float, lying: float) -> float:
	if crouch_t <= 1.0:
		return lerpf(standing, crouching, crouch_t)
	return lerpf(crouching, lying, crouch_t - 1.0)


static func head_y(crouch_t: float) -> float:
	return by_stance(crouch_t, 1.6, 1.0, 0.44)


static func chest_y(crouch_t: float) -> float:
	return by_stance(crouch_t, 1.2, 0.7, 0.28)


## The middle of the chest, which is behind the head of somebody lying down.
static func chest(feet: Vector3, crouch_t: float, yaw: float, tilt: float) -> Vector3:
	if crouch_t <= 1.0:
		return feet + Vector3(0.0, chest_y(crouch_t), 0.0)
	return feet + _along(Vector3(0.0, chest_y(crouch_t), 0.35 * (crouch_t - 1.0)), crouch_t, Basis(Vector3.UP, yaw), tilt)


## The point of the player nearest to `at`, give or take their width.
static func nearest(feet: Vector3, crouch_t: float, yaw: float, tilt: float, at: Vector3) -> Vector3:
	if crouch_t <= 1.0:
		return feet + Vector3(0.0, clampf(at.y - feet.y, 0.15, head_y(crouch_t)), 0.0)
	var head := feet + Vector3(0.0, head_y(crouch_t), 0.0)
	return Geometry3D.get_closest_point_to_segment(at, head, foot(feet, crouch_t, yaw, tilt))


## Where the legs end.
static func foot(feet: Vector3, crouch_t: float, yaw: float, tilt: float) -> Vector3:
	if crouch_t <= 1.0:
		return feet + Vector3(0.0, 0.15, 0.0)
	return feet + _along(Vector3(0.0, 0.15, 1.44 * (crouch_t - 1.0)), crouch_t, Basis(Vector3.UP, yaw), tilt)


## A point of a lying body, relative to the feet position. It turns about the
## head to follow the slope.
static func _along(p: Vector3, crouch_t: float, turn: Basis, tilt: float) -> Vector3:
	var head := head_y(crouch_t)
	var angle := tilt * clampf(crouch_t - 1.0, 0.0, 1.0)
	var below := p.y - head
	return turn * Vector3(p.x, head + below * cos(angle) - p.z * sin(angle), p.z * cos(angle) + below * sin(angle))


## The capsules of somebody lying down or on the way there, as [end, end,
## radius, zone]. They start out as the crouching ones.
static func lying_shapes(feet: Vector3, crouch_t: float, yaw: float, tilt: float) -> Array[Array]:
	var k := clampf(crouch_t - 1.0, 0.0, 1.0)
	var turn := Basis(Vector3.UP, yaw)
	var head := feet + Vector3(0.0, head_y(crouch_t), 0.0)
	var out: Array[Array] = [[head + Vector3(0.0, HEAD_LO, 0.0), head + Vector3(0.0, HEAD_HI, 0.0), HEAD_R, ZONE_HEAD]]
	for part: Array in [[LYING_TORSO, torso_hi_y(1.0), torso_lo_y(1.0), TORSO_R, ZONE_TORSO], [LYING_LEG, legs_hi_y(1.0), LEGS_R, LEGS_R, ZONE_LEGS]]:
		var lying: Array = part[0]
		for side: float in [-1.0, 1.0]:
			var mirror := Vector3(side, 1.0, 1.0)
			var a := Vector3(0.0, part[1], 0.0).lerp(lying[0] * mirror, k)
			var b := Vector3(0.0, part[2], 0.0).lerp(lying[1] * mirror, k)
			out.append([feet + _along(a, crouch_t, turn, tilt), feet + _along(b, crouch_t, turn, tilt), lerpf(part[3], lying[2], k), part[4]])
	return out


## Heights of the two ends of the torso and legs capsules. Seen from the front
## the one gives way to the other where the figure's torso ends.
static func torso_lo_y(crouch_t: float) -> float:
	return lerpf(0.93, 0.48, crouch_t)


static func torso_hi_y(crouch_t: float) -> float:
	return lerpf(1.18, 0.62, crouch_t)


static func legs_hi_y(crouch_t: float) -> float:
	return lerpf(0.75, 0.32, crouch_t)


## Test segment a→b against a player standing at `feet`. Returns the distance
## along the segment to the first hit, or -1.0. Which way they face and the
## slope they are on only matter when they lie down. `grow` metres are added to
## them on every side, for something thicker than a bullet.
static func test(feet: Vector3, crouch_t: float, a: Vector3, b: Vector3, yaw := 0.0, tilt := 0.0, grow := 0.0) -> float:
	var d := b - a
	var seg_len := d.length()
	if seg_len < 0.00001:
		return -1.0
	var dir := d / seg_len

	if crouch_t > 1.0:
		return _test_lying(feet, crouch_t, a, dir, seg_len, yaw, tilt, grow)

	# Cheap reject: bounding sphere around the whole player.
	var mid := feet + Vector3(0.0, lerpf(0.9, 0.6, crouch_t), 0.0)
	var to_mid := mid - a
	var along := clampf(to_mid.dot(dir), 0.0, seg_len)
	if (a + dir * along).distance_squared_to(mid) > (1.25 + grow) * (1.25 + grow):
		return -1.0

	var best := -1.0
	var head := head_y(crouch_t)
	var t := _ray_capsule(a, dir, feet + Vector3(0.0, head + HEAD_LO, 0.0), feet + Vector3(0.0, head + HEAD_HI, 0.0), HEAD_R + grow)
	if t >= 0.0 and t <= seg_len:
		best = t
		hit_zone = ZONE_HEAD

	var torso_lo := feet + Vector3(0.0, torso_lo_y(crouch_t), 0.0)
	var torso_hi := feet + Vector3(0.0, torso_hi_y(crouch_t), 0.0)
	t = _ray_capsule(a, dir, torso_lo, torso_hi, TORSO_R + grow)
	# The torso capsule's rounded top reaches up in front of the face. A
	# bullet that goes through the head is a head hit unless it entered the
	# torso below the neck first.
	if t >= 0.0 and t <= seg_len and (best < 0.0 or (t < best and a.y + dir.y * t < feet.y + head + NECK)):
		best = t
		hit_zone = ZONE_TORSO

	var legs_lo := feet + Vector3(0.0, LEGS_R, 0.0)
	var legs_hi := feet + Vector3(0.0, legs_hi_y(crouch_t), 0.0)
	t = _ray_capsule(a, dir, legs_lo, legs_hi, LEGS_R + grow)
	if t >= 0.0 and t <= seg_len and (best < 0.0 or t < best):
		best = t
		hit_zone = ZONE_LEGS

	return best


static func _test_lying(feet: Vector3, crouch_t: float, a: Vector3, dir: Vector3, seg_len: float, yaw: float, tilt: float, grow: float) -> float:
	var mid := feet + _along(Vector3(0.0, 0.3, 0.7 * (crouch_t - 1.0)), crouch_t, Basis(Vector3.UP, yaw), tilt)
	var along := clampf((mid - a).dot(dir), 0.0, seg_len)
	if (a + dir * along).distance_squared_to(mid) > (1.35 + grow) * (1.35 + grow):
		return -1.0
	var best := -1.0
	for shape: Array in lying_shapes(feet, crouch_t, yaw, tilt):
		var t := _ray_capsule(a, dir, shape[0], shape[1], shape[2] + grow)
		if t >= 0.0 and t <= seg_len and (best < 0.0 or t < best):
			best = t
			hit_zone = shape[3]
	return best


## How many metres of player are in the way of a bullet that enters at `at`
## going along `dir`: from there to where it leaves the last of the shapes.
static func depth(feet: Vector3, crouch_t: float, at: Vector3, dir: Vector3, yaw := 0.0, tilt := 0.0) -> float:
	const BEYOND := 4.0 # further than any way through a player
	var back := at + dir * BEYOND
	if crouch_t > 1.0:
		var first := BEYOND
		for shape: Array in lying_shapes(feet, crouch_t, yaw, tilt):
			var t := _ray_capsule(back, -dir, shape[0], shape[1], shape[2])
			if t >= 0.0:
				first = minf(first, t)
		return BEYOND - first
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
