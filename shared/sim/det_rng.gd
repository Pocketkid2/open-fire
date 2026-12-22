class_name DetRng
extends RefCounted
## Deterministic integer hashing. Client and server derive the same bullet
## spread from (player, shot number, pellet) without sending it over the wire.

static func hash3(a: int, b: int, c: int) -> int:
	var h := (a * 374761393 + b * 668265263 + c * 2246822519) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = ((h ^ (h >> 16)) * 2654435761) & 0xFFFFFFFF
	return (h ^ (h >> 15)) & 0xFFFFFFFF


## Map a hash to [0, 1).
static func unit(h: int) -> float:
	return float(h & 0xFFFFFF) / 16777216.0


## A direction inside a cone of half-angle `angle` (radians) around the view
## direction. Normally every spot in the circle is as likely as any other, which
## leaves the middle bare when only a handful of pellets fly: it is a small part
## of the circle. With `centred` every distance from the middle is as likely as
## any other instead, so pellets crowd towards it. The edge stays where it is.
static func cone(yaw: float, pitch: float, angle: float, seed_hash: int, wide := 1.0, tall := 1.0, centred := false) -> Vector3:
	var basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	if angle <= 0.0:
		return -basis.z
	var u1 := unit(seed_hash)
	var u2 := unit(hash3(seed_hash, 77, 13))
	var r := tan(angle) * (u1 if centred else sqrt(u1))
	var theta := TAU * u2
	# `wide` and `tall` squash the round cone into an ellipse.
	return (basis * Vector3(r * cos(theta) * wide, r * sin(theta) * tall, -1.0)).normalized()
