class_name AimRecord
extends RefCounted
## How somebody shoots, told to the admins of a server. A program that aims for a
## player leaves traces a hand hardly ever does, and `signs` says which of them there
## are. They are a reason to watch somebody, never proof, so nothing happens
## to anybody because of them.

## The signs, as bits.
const SURE_SHOT := 1 ## hits with nearly every shot at somebody far off
const ALL_HEADS := 2 ## and nearly always the head
const FLICKS := 4 ## turns onto people in an instant and hits at once
const NO_KICK := 8 ## undoes the kick of the gun exactly, tick by tick
const SAYS := {
	SURE_SHOT: "hits with nearly every shot",
	ALL_HEADS: "hits hardly anything but heads",
	FLICKS: "turns onto people in an instant",
	NO_KICK: "holds the gun as if it had no kick",
}

## Only the last so many shots count.
const LAST := 200
## Of these, the ones fired this close to an enemy at least so far away say
## something about aim. At arm's length anybody hits.
const FAR := 15.0
const CLOSE := deg_to_rad(5.0)
const FAR_LEAST := 40
const FAR_SHARE := 0.75
const HEADS_LEAST := 30
const HEADS_SHARE := 0.7
## A flick is a turn by this much within so many ticks before the shot.
const TURN := deg_to_rad(25.0)
const TURN_TICKS := 6
const FLICKS_LEAST := 10
const FLICKS_SHARE := 0.7
## A tick in which the gun moves the view by more than this counts, and it is
## undone when less than this share of that is left.
const KICK := deg_to_rad(0.1)
const KICK_LEFT := 0.1
const KICKS_LEAST := 200
const KICKS_SHARE := 0.4


class Shot:
	var hit := false
	var head := false
	var far := false
	var flick := false

	## One of its bullets has found somebody.
	func landed(in_head: bool) -> void:
		hit = true
		head = head or in_head


var fired := 0
var shots: Array[Shot] = []
## Results of sum_up().
var share_hit := 0.0
var share_head := 0.0
var signs := 0

var _views: Array[Vector2] = [] ## of the last ticks, the newest last
var _hand := Vector2.ZERO
var _recoil := Vector2.ZERO
var _kicks := 0
var _undone := 0


## One tick of holding the view at `hand` (pitch, yaw), on top of which the gun
## has moved it by `recoil`.
func tick(hand: Vector2, recoil: Vector2) -> void:
	var moved := _turn(_hand, hand)
	var kicked := recoil - _recoil
	if not _views.is_empty() and kicked.length() > KICK:
		_kicks += 1
		if (moved + kicked).length() < kicked.length() * KICK_LEFT:
			_undone += 1
		if _kicks >= KICKS_LEAST * 4:
			_kicks /= 2
			_undone /= 2
	_hand = hand
	_recoil = recoil
	_views.append(hand + recoil)
	if _views.size() > TURN_TICKS + 1:
		_views.remove_at(0)


## They are somewhere else and look elsewhere, by no doing of their own.
func moved() -> void:
	_views.clear()
	_recoil = Vector2.ZERO


## A shot, fired with the view of the last tick(). `far`: at somebody far off.
func shoot(far: bool) -> Shot:
	var s := Shot.new()
	s.far = far
	s.flick = _views.size() > 1 and _turn(_views[0], _views[-1]).length() > TURN
	fired += 1
	shots.append(s)
	if shots.size() > LAST:
		shots.remove_at(0)
	return s


static func _turn(from: Vector2, to: Vector2) -> Vector2:
	return Vector2(to.x - from.x, angle_difference(from.y, to.y) * cos(to.x))


## Go over the last shots: the shares that hit and that hit heads, and the signs.
func sum_up() -> void:
	var hits := 0
	var heads := 0
	var far := 0
	var far_hits := 0
	var far_heads := 0
	var flicks := 0
	var flick_hits := 0
	for s in shots:
		hits += int(s.hit)
		heads += int(s.head)
		if s.far:
			far += 1
			far_hits += int(s.hit)
			far_heads += int(s.head)
		if s.flick:
			flicks += 1
			flick_hits += int(s.hit)
	share_hit = float(hits) / maxi(shots.size(), 1)
	share_head = float(heads) / maxi(hits, 1)
	signs = 0
	if far >= FAR_LEAST and far_hits >= far * FAR_SHARE:
		signs |= SURE_SHOT
	if far_hits >= HEADS_LEAST and far_heads >= far_hits * HEADS_SHARE:
		signs |= ALL_HEADS
	if flicks >= FLICKS_LEAST and flick_hits >= flicks * FLICKS_SHARE:
		signs |= FLICKS
	if _kicks >= KICKS_LEAST and _undone >= _kicks * KICKS_SHARE:
		signs |= NO_KICK


## What `signs` say, in words.
static func words(of: int) -> String:
	var out := PackedStringArray()
	for bit: int in SAYS:
		if of & bit != 0:
			out.append(SAYS[bit])
	return ", ".join(out)
