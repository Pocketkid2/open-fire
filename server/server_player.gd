class_name ServerPlayer
extends RefCounted
## A player as the server sees it: human or bot.

const H := NetConfig.HISTORY_SIZE

var pid := 0
var peer := 0 ## ENet peer id; 0 for bots
var name := ""
var team := 0
var is_bot := false
var brain: BotBrain

var state := PlayerState.new()
var inputs: Array[InputCmd] = []
var last_seq := -1 ## last command simulated
var newest_seq := -1 ## last command received
var last_cmd: InputCmd

var kills := 0
var deaths := 0
var ping_ms := 0
## Loadout for the next spawn. -1 lets the server choose.
var want_primary := -1
var want_primary_mods := 0
var want_sidearm := -1
var want_sidearm_mods := 0
var respawn_tick := 0
var protect_until := 0
var last_damage_tick := -100000
var starved_ticks := 0

# Lag compensation history, indexed by tick % H.
var _h_pos := PackedVector3Array()
var _h_crouch := PackedFloat32Array()
var _h_alive := PackedByteArray()
var _h_spawn := PackedByteArray()
var _h_tick := PackedInt32Array()

## Result of history_at().
var hist_pos := Vector3.ZERO
var hist_crouch := 0.0
var hist_alive := false


func _init() -> void:
	_h_pos.resize(H)
	_h_crouch.resize(H)
	_h_alive.resize(H)
	_h_spawn.resize(H)
	_h_tick.resize(H)
	_h_tick.fill(-1)


func record(tick: int) -> void:
	var i := tick % H
	_h_pos[i] = state.pos
	_h_crouch[i] = state.crouch_t
	_h_alive[i] = 1 if state.alive else 0
	_h_spawn[i] = state.spawn_count
	_h_tick[i] = tick


## Where this player was at a (fractional) past tick. Fills hist_*.
func history_at(tick_f: float) -> void:
	var t0 := int(floorf(tick_f))
	var i0 := t0 % H
	var i1 := (t0 + 1) % H
	if t0 < 0 or _h_tick[i0] != t0:
		# Older than we remember: fall back to now.
		hist_pos = state.pos
		hist_crouch = state.crouch_t
		hist_alive = state.alive
		return
	if _h_tick[i1] != t0 + 1 or _h_spawn[i0] != _h_spawn[i1] or _h_alive[i0] != _h_alive[i1]:
		# Never blend across a death or respawn.
		hist_pos = _h_pos[i0]
		hist_crouch = _h_crouch[i0]
		hist_alive = _h_alive[i0] == 1
		return
	var f := tick_f - t0
	hist_pos = _h_pos[i0].lerp(_h_pos[i1], f)
	hist_crouch = lerpf(_h_crouch[i0], _h_crouch[i1], f)
	hist_alive = _h_alive[i0] == 1
