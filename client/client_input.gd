class_name ClientInput
extends Node
## Turns keyboard and mouse into one InputCmd per tick, and owns the view
## angles. Looking around is applied to the camera the moment the mouse moves,
## never waiting for a tick, so aiming has no added latency.

const DEG_PER_COUNT := 0.022 ## degrees per mouse count at sensitivity 1
## The wheel changes weapons at most once in this many milliseconds: a smooth one
## reports a single flick as many small turns.
const WHEEL_GAP := 90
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
## Crouch and prone while they are toggles (Settings.crouch_toggle and
## prone_toggle): on until the key is pressed again, or another that means
## getting up.
var _crouch_on := false
var _prone_on := false
## What is in hand (PlayerState.slot), for the scroll wheel to go on from, and
## whether there is a grenade for it to stop at. And which way it was turned
## since the last tick: 1 to the next, -1 to the one before.
var slot := 0
var has_grenade := false
var _wheel := 0
var _wheel_msec := 0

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
		"prone": [KEY_Z],
		"reload": [KEY_R],
		"slot_a": [KEY_1],
		"slot_b": [KEY_2],
		"slot_c": [KEY_3],
		"slot_d": [KEY_4],
		"grenade": [KEY_G],
		"use": [KEY_E],
		"spot": [KEY_Q],
		"melee": [KEY_F],
		"under": [KEY_X],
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
	var turn := event as InputEventMouseButton
	if turn != null and turn.pressed and turn.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var now := Time.get_ticks_msec()
		if now - _wheel_msec >= WHEEL_GAP:
			_wheel = 1 if turn.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
			_wheel_msec = now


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
## `steadied` below 1 is for a gun that rests on something.
func kick(def: WeaponDef, aim_t: float, steadied := 1.0) -> void:
	recoil_omega = def.recoil_recover
	var scale := lerpf(1.0, 0.8, aim_t) * recoil_omega * exp(1.0) * steadied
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
	get_up()


## Forget any stance that was toggled on.
func get_up() -> void:
	_crouch_on = false
	_prone_on = false


## The crouch and prone buttons for this tick. `held` and `pressed` are buttons
## as in InputCmd: down now, and gone down since the last tick.
func stance(held: int, pressed: int) -> int:
	const CROUCH := InputCmd.CROUCH
	const PRONE := InputCmd.PRONE
	if pressed & (InputCmd.JUMP | InputCmd.SPRINT) != 0:
		get_up()
	if pressed & PRONE != 0:
		_prone_on = not _prone_on
		_crouch_on = false
	elif pressed & CROUCH != 0:
		# Out of prone this goes to a crouch, whether it was on before or not.
		_crouch_on = _prone_on or not _crouch_on
		_prone_on = false
	_crouch_on = _crouch_on and Settings.crouch_toggle
	_prone_on = _prone_on and Settings.prone_toggle
	var out := 0
	if _crouch_on or (held & CROUCH != 0 and not Settings.crouch_toggle):
		out |= CROUCH
	if _prone_on or (held & PRONE != 0 and not Settings.prone_toggle):
		out |= PRONE
	return out


## The slot the wheel was turned to, among those it goes through. From one that
## is not among them it goes to the nearer end.
func _wheel_to() -> int:
	var stops := Settings.wheel_slots
	if stops > PlayerState.SLOT_GRENADE and not has_grenade:
		stops = PlayerState.SLOT_GRENADE
	if slot >= stops:
		return 0 if _wheel > 0 else stops - 1
	return posmod(slot + _wheel, stops)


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
		if Input.is_action_pressed("slot_d"):
			b |= InputCmd.SLOT_D
		if Input.is_action_pressed("grenade"):
			b |= InputCmd.GRENADE
		if Input.is_action_pressed("use"):
			b |= InputCmd.USE
		if Input.is_action_pressed("spot"):
			b |= InputCmd.SPOT
		if Input.is_action_pressed("melee"):
			b |= InputCmd.MELEE
		if Input.is_action_pressed("under"):
			b |= InputCmd.UNDER
		if _wheel != 0:
			b |= [InputCmd.SLOT_A, InputCmd.SLOT_B, InputCmd.SLOT_C, InputCmd.SLOT_D][_wheel_to()]
		var held := 0
		var pressed := 0
		for key: Array in [["crouch", InputCmd.CROUCH], ["prone", InputCmd.PRONE], ["jump", InputCmd.JUMP], ["sprint", InputCmd.SPRINT]]:
			held |= key[1] if Input.is_action_pressed(key[0]) else 0
			pressed |= key[1] if Input.is_action_just_pressed(key[0]) else 0
		cmd.buttons = b | stance(held, pressed)
	else:
		cmd.buttons = stance(0, 0) # in a menu, stay down
	_wheel = 0
	cmd.yaw = view_yaw()
	cmd.pitch = view_pitch()
	cmd.quantize()
	return cmd
