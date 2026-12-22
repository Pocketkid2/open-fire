class_name MacMouse
extends Node
## On a Mac, the engine reports a left click made with Ctrl held as a right
## click. Ctrl is also a crouch key, so somebody shooting from a crouch would
## aim instead, and the buttons of a menu would not answer at all until Ctrl is
## let go. This turns those clicks back into left ones, for the game and the
## menus alike.
##
## Every click carries the buttons that are really down at the time, whatever
## the engine calls the one that changed. That tells the two apart.

var _left := false ## the left button is down
var _right := false ## the right one is
var _disguised := false ## the left button went down as a right click


func _ready() -> void:
	get_window().window_input.connect(_on_window_input)


func _notification(what: int) -> void:
	# Whatever is let go while another program is in front, we never hear about.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_left = false
		_right = false
		_disguised = false


## Runs before anything in the window hears of the event, menus and their
## drop-down lists included, so it is enough to change what it says.
func _on_window_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null:
		return
	var fixes := sort_out(click)
	if fixes.is_empty():
		return
	click.button_index = MOUSE_BUTTON_LEFT
	# What counts as held was settled before this, from the event as it was. More
	# events put that right. Sent from in here and at once, they do only that: the
	# engine does not hand out an event while it is handing out another.
	var accumulated := Input.use_accumulated_input
	Input.use_accumulated_input = false
	for e in fixes:
		Input.parse_input_event(e)
	Input.use_accumulated_input = accumulated


## For a left click that says it is a right one, the events that put right which
## buttons are held. Nothing for a click that is what it says it is.
func sort_out(click: InputEventMouseButton) -> Array[InputEventMouseButton]:
	var left_down := (click.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	var right_down := (click.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0
	if click.button_index == MOUSE_BUTTON_LEFT:
		_left = click.pressed
		return []
	if click.button_index != MOUSE_BUTTON_RIGHT:
		return []
	var really_left := false
	if click.pressed:
		# A quick click can be over before we hear of it: then neither is down.
		really_left = click.ctrl_pressed and not _left and (left_down or not right_down or _right)
	else:
		really_left = _disguised and not left_down
	if not really_left:
		_right = click.pressed
		return []
	_disguised = click.pressed
	_left = click.pressed
	var out: Array[InputEventMouseButton] = [_copy(click, MOUSE_BUTTON_LEFT, click.pressed)]
	# The engine now has the right button wrong. Put it back as it was.
	if _right != click.pressed:
		out.append(_copy(click, MOUSE_BUTTON_RIGHT, _right))
	return out


func _copy(click: InputEventMouseButton, button: MouseButton, pressed: bool) -> InputEventMouseButton:
	var e: InputEventMouseButton = click.duplicate()
	e.button_index = button
	e.pressed = pressed
	e.button_mask = (MOUSE_BUTTON_MASK_LEFT if _left else 0) | (MOUSE_BUTTON_MASK_RIGHT if _right else 0)
	return e
