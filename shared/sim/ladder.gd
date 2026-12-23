class_name Ladder
extends RefCounted
## A ladder up to the edge of a floor. It is climbed from one side only. There is
## nothing solid to it: PlayerMotor holds on to these numbers, and what there is
## to see is drawn by the map.

const WIDTH := 0.56 ## between the uprights
const STAND_OFF := 0.42 ## from the rungs to the middle of whoever is on them
## Anybody whose middle is this far to the side, or in front, is within reach.
const SIDE_REACH := 0.6
const REACH := 0.95

## On the ground, in the plane of the rungs and halfway along them.
var foot := Vector3.ZERO
## The height of the floor it leads to.
var top := 0.0
## Level, one metre long, from the rungs to whoever climbs them.
var out := Vector3.BACK


static func make(at: Vector3, up_to: float, facing: Vector3) -> Ladder:
	var l := Ladder.new()
	l.foot = at
	l.top = up_to
	l.out = facing.normalized()
	return l


func side() -> Vector3:
	return Vector3(out.z, 0.0, -out.x)


## Whether somebody with their feet there could have hold of it.
func holds(feet: Vector3) -> bool:
	var rel := feet - foot
	var off := rel.dot(out)
	return off > -0.1 and off < REACH and absf(rel.dot(side())) < SIDE_REACH and feet.y > foot.y - 0.3 and feet.y < top + 0.3


## Where to step on at the bottom, and where that leads to at the top.
func lower_end() -> Vector3:
	return foot + out * STAND_OFF


func upper_end() -> Vector3:
	return Vector3(foot.x, top, foot.z) - out * 0.6
