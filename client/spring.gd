class_name Spring
extends RefCounted
## A damped spring on a Vector3. Almost all first-person motion in the game
## (sway, bob, recoil, landing dips) is one of these chasing a target, which is
## why it stays smooth at any frame rate and reacts to input instead of
## playing back canned animation.

var pos := Vector3.ZERO
var vel := Vector3.ZERO
var target := Vector3.ZERO
## Oscillation speed in Hz.
var frequency := 8.0
## 1 = settles without overshoot, lower = bouncier.
var damping := 0.8


func _init(p_frequency := 8.0, p_damping := 0.8) -> void:
	frequency = p_frequency
	damping = p_damping


func step(dt: float) -> Vector3:
	var w := TAU * frequency
	var k := w * w
	var c := 2.0 * damping * w
	# Sub-step so a long frame can never make the spring explode.
	var steps := maxi(1, ceili(dt * 240.0))
	var h := dt / steps
	for i in steps:
		vel += (k * (target - pos) - c * vel) * h
		pos += vel * h
	return pos


func impulse(v: Vector3) -> void:
	vel += v


func reset(p := Vector3.ZERO) -> void:
	pos = p
	target = p
	vel = Vector3.ZERO
