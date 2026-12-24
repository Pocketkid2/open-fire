class_name MeleeSwing
extends RefCounted
## One swing of a melee weapon, from when it lands until the blade has gone by.
##
## What it cuts is not a line but a space in front of the eye: a flattened cone as
## long as the weapon's reach, `swing_arc` degrees wide the way it is swung and
## `swing_thick` degrees the other way. A blade swung across makes a slice of a pie
## of it, something brought down from above the same slice stood on edge, and a
## thrust an ordinary narrow cone. The server looks through that space along a fan
## of lines, the middle ones first, so that whoever is nearest to the crosshair is
## the one who gets hit.

## How far to every side of each line it still cuts, in metres: the blade, the
## hand and a little goodwill.
const EDGE := 0.14
## Degrees between the lines, at most. At the end of the longest reach that is half
## a metre, and nobody is so thin as to fit between.
const STEP := 10.0

var weapon := 0
## With a gun in the right hand it is swung by the left, the other way round.
var left_handed := false
## How many more ticks it can hit somebody. It hits once.
var ticks_left := 1
var fresh := true ## has not been looked at yet

static var _fans := {}


static func start(def: WeaponDef, p_left_handed: bool) -> MeleeSwing:
	var s := MeleeSwing.new()
	s.weapon = def.id
	s.left_handed = p_left_handed
	s.ticks_left = maxi(roundi(def.swing_time * NetConfig.TICK_RATE), 1)
	return s


## The directions to look in for somebody facing -Z, from the middle outwards.
static func fan(def: WeaponDef, p_left_handed: bool) -> PackedVector3Array:
	var key := def.id * 2 + int(p_left_handed)
	if not _fans.has(key):
		_fans[key] = _make_fan(def, p_left_handed)
	return _fans[key]


static func _make_fan(def: WeaponDef, p_left_handed: bool) -> PackedVector3Array:
	var along := def.swing_arc * 0.5
	var aside := def.swing_thick * 0.5
	var n := maxi(ceili(along / STEP), 1)
	var m := maxi(ceili(aside / STEP), 1)
	# The right hand starts high on the right and ends low on the left.
	var roll := Basis(Vector3.BACK, deg_to_rad(def.swing_tilt))
	var found: Array[Vector3] = []
	for i in range(-n, n + 1):
		for j in range(-m, m + 1):
			var x := float(i) / n
			var y := float(j) / m
			if x * x + y * y > 1.001:
				continue
			var u := deg_to_rad(x * along)
			var v := deg_to_rad(y * aside)
			var dir := roll * Vector3(sin(u) * cos(v), sin(v), -cos(u) * cos(v))
			found.append(Vector3(-dir.x, dir.y, dir.z) if p_left_handed else dir)
	# The same order everywhere: from the middle, and no two are quite level.
	found.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return a.z < b.z - 0.000001 or (absf(a.z - b.z) <= 0.000001 and (a.y < b.y - 0.000001 or (absf(a.y - b.y) <= 0.000001 and a.x < b.x))))
	return PackedVector3Array(found)
