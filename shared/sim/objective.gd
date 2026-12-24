class_name Objective
extends RefCounted
## A place for a team to take and to hold: point A, B or C, or the hill.
##
## A team takes it by standing in it, faster with more of them. What the other
## team has of it goes first: half-way there it is nobody's. With both teams in
## it nothing moves, and with nobody in it, it goes back to whoever has it.

const NOBODY := -1
## What a step can lead to.
enum { NOTHING, LOST, TAKEN }

const POINT_RADIUS := 4.5
const HILL_RADIUS := 8.5
## How far under and over the floor in the middle somebody's feet still count.
const BELOW := 1.0
const ABOVE := 2.6
## Seconds for one player to take one that is nobody's.
const POINT_SECONDS := 5.0
const HILL_SECONDS := 6.0
## A second and a third player each add this much of the first one's speed.
const HELP := 0.5
const MOST := 3
## How fast it goes back with nobody there, next to one player's speed.
const SLACK := 0.5
## Seconds a team holds one for each point it scores.
const POINT_PAYS := 2.0
const HILL_PAYS := 1.0

var letter := "A"
var pos := Vector3.ZERO ## on the floor in the middle
var hill := false
var radius := POINT_RADIUS
var owner := NOBODY
## Whose it is getting to be: -1 all Orange's, 1 all Blue's.
var hold := 0.0
## How many of each team are in it.
var inside := PackedInt32Array([0, 0])
var _held := 0.0 ## seconds since it last scored


## The places for a round of `mode`: `picks` are the ones drawn, as places in
## the map's lists.
static func lay_out(mode: int, map: MapBase, picks: PackedInt32Array) -> Array[Objective]:
	var out: Array[Objective] = []
	var spots := map.hill_spots if mode == GameMode.HILL else map.point_spots
	for i in mini(picks.size(), 1 if mode == GameMode.HILL else 3):
		if picks[i] >= spots.size():
			continue
		var o := Objective.new()
		o.pos = spots[picks[i]]
		o.hill = mode == GameMode.HILL
		o.letter = "H" if o.hill else "ABC"[i]
		o.radius = HILL_RADIUS if o.hill else POINT_RADIUS
		out.append(o)
	return out


static func side(team: int) -> float:
	return 0.0 if team == NOBODY else -1.0 if team == 0 else 1.0


func has(feet: Vector3) -> bool:
	return feet.y > pos.y - BELOW and feet.y < pos.y + ABOVE and Vector2(feet.x - pos.x, feet.z - pos.z).length_squared() <= radius * radius


func contested() -> bool:
	return inside[0] > 0 and inside[1] > 0


## The team that is alone in it, or NOBODY.
func alone() -> int:
	return NOBODY if inside[0] == 0 and inside[1] == 0 or contested() else 0 if inside[0] > 0 else 1


## Whether somebody is getting it who does not have it yet.
func being_taken() -> bool:
	var by := alone()
	return by != NOBODY and (by != owner or hold != side(by))


## One tick on, with `inside` up to date.
func step(dt: float) -> int:
	if contested():
		return NOTHING
	var seconds := HILL_SECONDS if hill else POINT_SECONDS
	var by := alone()
	if by == NOBODY:
		hold = move_toward(hold, side(owner), dt * SLACK / seconds)
		return NOTHING
	var many := mini(inside[by], MOST)
	hold = move_toward(hold, side(by), dt * (1.0 + HELP * (many - 1)) / seconds)
	if by == owner:
		return NOTHING
	if hold == side(by):
		owner = by
		_held = 0.0
		return TAKEN
	if owner != NOBODY and hold * side(owner) <= 0.0:
		owner = NOBODY
		return LOST
	return NOTHING


## What its owner scores for this tick: nothing while somebody disputes it.
func pay(dt: float) -> int:
	if owner == NOBODY or contested():
		return 0
	_held += dt
	var every := HILL_PAYS if hill else POINT_PAYS
	if _held < every - 0.0001:
		return 0
	_held -= every
	return 1


# ------------------------------------------------------------------ on the wire

const _INSIDE_MOST := 7


func write(w: StreamPeerBuffer) -> void:
	w.put_u8((owner + 1) | mini(inside[0], _INSIDE_MOST) << 2 | mini(inside[1], _INSIDE_MOST) << 5)
	w.put_8(roundi(hold * 100.0))


## Take over what the server says. Returns whether it has changed hands.
func read(r: StreamPeerBuffer) -> bool:
	var was := owner
	var bits := r.get_u8()
	owner = (bits & 3) - 1
	inside[0] = bits >> 2 & 7
	inside[1] = bits >> 5 & 7
	hold = r.get_8() / 100.0
	return owner != was
