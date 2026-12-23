class_name ShotEvent
extends RefCounted
## One bullet leaving a muzzle, produced by WeaponSim.

var origin := Vector3.ZERO
var dir := Vector3.FORWARD
var weapon := 0
## The shooter's attachments on that weapon.
var mods := 0
## Seconds into the tick the shot actually happened, for fire rates that do
## not divide evenly into the tick rate.
var sub_t := 0.0
## First pellet of a shot. Sounds and recoil trigger once per shot, not per pellet.
var first := true
## A grenade leaving the hand instead of a bullet leaving a muzzle. With no
## `dir` it is not thrown but falls, or goes off right there.
var throw := false
## Ticks left on its fuse. Below 0 it is all still to come.
var fuse := -1
