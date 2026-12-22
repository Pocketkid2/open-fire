class_name ClientInput
extends Node
## Turns keyboard and mouse into one InputCmd per tick, and owns the view
## angles. Looking around is applied to the camera the moment the mouse moves,
## never waiting for a tick, so aiming has no added latency.

const DEG_PER_COUNT := 0.022 ## degrees per mouse count at sensitivity 1
const PITCH_LIMIT := PlayerMotor.PITCH_LIMIT

var yaw := 0.0
var pitch := 0.0
## Camera kick from firing. Added to the aim that is sent to the server, so
## bullets always go exactly where the crosshair is pointing.
var recoil := Vector2.ZERO ## x = pitch up, y = yaw
var recoil_vel := Vector2.ZERO
var recoil_omega := 9.0

## False while a menu is open: keys are ignored, the view holds still.
var enabled := true
## Scales sensitivity while aiming down sights so turn speed matches the zoom.
var zoom_scale := 1.0
## Mouse motion since the viewmodel last read it, for weapon sway.
var sway_accum := Vector2.ZERO
var autopilot: Autopilot

var _rng := RandomNumberGenerator.new()


static func setup_actions() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"sprint": [KEY_SHIFT],
		"crouch": [KEY_C, KEY_CTRL],
		"reload": [KEY_R],
		"slot_a": [KEY_1],
		"slot_b": [KEY_2],
		"slot_c": [KEY_3],
		"grenade": [KEY_G],
		"use": [KEY_E],
		"scoreboard": [KEY_TAB],
		"stats_bar": [KEY_F3],
	}
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	var buttons := {"fire": MOUSE_BUTTON_LEFT, "aim": MOUSE_BUTTON_RIGHT}
	for action: String in buttons:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var ev := InputEventMouseButton.new()
		ev.button_index = buttons[action]
		InputMap.action_add_event(action, ev)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or autopilot != null:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var d: Vector2 = event.screen_relative
		var k := deg_to_rad(DEG_PER_COUNT) * Settings.sensitivity * zoom_scale
		yaw = wrapf(yaw - d.x * k, -PI, PI)
		pitch = clampf(pitch - d.y * k, -PITCH_LIMIT, PITCH_LIMIT)
		sway_accum += d


func _process(delta: float) -> void:
	# Critically damped return to centre.
	var w := recoil_omega
	var steps := maxi(1, ceili(delta * 240.0))
	var h := delta / steps
	for i in steps:
		recoil_vel += (-w * w * recoil - 2.0 * w * recoil_vel) * h
		recoil += recoil_vel * h


## Kick the camera for one shot. The spring peaks at the weapon's recoil angle
## and then settles; sustained fire stacks up into a climb the player pulls against.
func kick(def: WeaponDef, aim_t: float) -> void:
	recoil_omega = def.recoil_recover
	var scale := lerpf(1.0, 0.8, aim_t) * recoil_omega * exp(1.0)
	recoil_vel.x += deg_to_rad(def.recoil_pitch) * scale
	recoil_vel.y += deg_to_rad(def.recoil_yaw) * _rng.randf_range(-1.0, 1.0) * scale


func view_yaw() -> float:
	return wrapf(yaw + recoil.y, -PI, PI)


func view_pitch() -> float:
	return clampf(pitch + recoil.x, -PITCH_LIMIT, PITCH_LIMIT)


func face(p_yaw: float, p_pitch := 0.0) -> void:
	yaw = p_yaw
	pitch = p_pitch
	recoil = Vector2.ZERO
	recoil_vel = Vector2.ZERO


func sample(seq: int, render_tick: float) -> InputCmd:
	var cmd := InputCmd.new()
	cmd.seq = seq
	cmd.render_tick = render_tick
	if autopilot != null:
		autopilot.drive(self, cmd)
	elif enabled:
		var mv := Input.get_vector("move_left", "move_right", "move_back", "move_forward")
		cmd.move_x = roundi(mv.x * 127.0)
		cmd.move_y = roundi(mv.y * 127.0)
		var b := 0
		if Input.is_action_pressed("jump"):
			b |= InputCmd.JUMP
		if Input.is_action_pressed("sprint"):
			b |= InputCmd.SPRINT
		if Input.is_action_pressed("crouch"):
			b |= InputCmd.CROUCH
		if Input.is_action_pressed("fire"):
			b |= InputCmd.FIRE
		if Input.is_action_pressed("aim"):
			b |= InputCmd.AIM
		if Input.is_action_pressed("reload"):
			b |= InputCmd.RELOAD
		if Input.is_action_pressed("slot_a"):
			b |= InputCmd.SLOT_A
		if Input.is_action_pressed("slot_b"):
			b |= InputCmd.SLOT_B
		if Input.is_action_pressed("slot_c"):
			b |= InputCmd.SLOT_C
		if Input.is_action_pressed("grenade"):
			b |= InputCmd.GRENADE
		if Input.is_action_pressed("use"):
			b |= InputCmd.USE
		cmd.buttons = b
	cmd.yaw = view_yaw()
	cmd.pitch = view_pitch()
	cmd.quantize()
	return cmd
