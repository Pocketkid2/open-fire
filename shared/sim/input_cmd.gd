class_name InputCmd
extends RefCounted
## One tick of player intent. The client predicts with it and the server
## simulates with it, so both must see bit-identical values: call quantize()
## before using a freshly sampled command.

const JUMP := 1
const SPRINT := 2
const CROUCH := 4
const FIRE := 8
const AIM := 16
const RELOAD := 32
const SLOT_A := 64
const SLOT_B := 128
## Take ammo from a fallen player's weapon. The server acts on it; nothing in
## the predicted simulation does.
const USE := 256
const SLOT_C := 512 ## the melee weapon
const GRENADE := 1024 ## held down: pin out. Let go: throw
const PRONE := 2048
const SPOT := 4096 ## point out the enemies in view
const MELEE := 8192 ## one swing of the knife, whatever is in hand
const SLOT_D := 16384 ## a grenade in hand
const UNDER := 32768 ## over to the gun under the gun, and back

const WIRE_SIZE := 17

var seq := 0
var buttons := 0
var move_x := 0 ## strafe, -127..127, right is positive
var move_y := 0 ## forward, -127..127
var yaw := 0.0
var pitch := 0.0
## Server tick the client was drawing remote players at when it made this
## command. The server uses it for lag compensation.
var render_tick := 0.0


func write(w: StreamPeerBuffer) -> void:
	w.put_u16(buttons)
	w.put_8(move_x)
	w.put_8(move_y)
	w.put_float(yaw)
	w.put_float(pitch)
	var rt := maxf(render_tick, 0.0)
	var whole := int(rt)
	w.put_u32(whole)
	w.put_u8(int((rt - whole) * 256.0) & 0xFF)


static func read(r: StreamPeerBuffer, p_seq: int) -> InputCmd:
	var c := InputCmd.new()
	c.seq = p_seq
	c.buttons = r.get_u16()
	c.move_x = r.get_8()
	c.move_y = r.get_8()
	c.yaw = r.get_float()
	c.pitch = r.get_float()
	var whole := r.get_u32()
	c.render_tick = whole + r.get_u8() / 256.0
	return c


## Round every field to what survives the wire.
func quantize() -> void:
	var f := PackedFloat32Array([yaw, pitch])
	yaw = f[0]
	pitch = f[1]
	move_x = clampi(move_x, -127, 127)
	move_y = clampi(move_y, -127, 127)
	var rt := maxf(render_tick, 0.0)
	render_tick = floorf(rt * 256.0) / 256.0


func duplicate_cmd() -> InputCmd:
	var c := InputCmd.new()
	c.seq = seq
	c.buttons = buttons
	c.move_x = move_x
	c.move_y = move_y
	c.yaw = yaw
	c.pitch = pitch
	c.render_tick = render_tick
	return c
