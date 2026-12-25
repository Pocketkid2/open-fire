class_name ServerPlayer
extends RefCounted
## A player as the server sees it: human or bot.

const H := NetConfig.HISTORY_SIZE
## So many ticks are owed to anybody: a connection that gets quicker brings some
## commands early, and no two clocks run the same. CATCH_UP of a tick comes back
## with every tick.
const OWED_FREE := 3.0
const CATCH_UP := 0.02
## What is owed above that is for commands that were held up and come now. It runs
## out by this much a tick, so that nobody can save it for a sprint.
const LAPSE := 0.05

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
## Ticks they may still make up for, by moving two commands in one: those in
## which nothing had come from them.
var owed := OWED_FREE
var skipped := 0 ## commands thrown away because more came than there were ticks for
## How far back they may say they were looking, in ticks. See GameServer._measure().
var rewind := NetConfig.MAX_REWIND_TICKS

var score := 0 ## points this round: everything _award() has given them
var kills := 0
var deaths := 0
## Who has hurt this player since they were last at full health: pid -> health
## taken and not yet healed back. It decides who gets an assist.
var hurt_by := {}
var ping_ms := 0 ## measured by the server
var address := ""
var id := "" ## of their copy of the game
var admin := false
var tries := 0 ## at the admin's word that were wrong
var watching := -1 ## pid of whom an admin watches instead of playing
var aim := AimRecord.new()
var signs := 0 ## the AimRecord signs the admins know of
var asked := PackedByteArray() ## what they have to answer with the word: see Door
## Loadout for the next spawn. -1 lets the server choose.
var want_primary := -1
var want_primary_mods := 0
var want_sidearm := -1
var want_sidearm_mods := 0
var want_melee := -1
var want_nade := -1
var respawn_tick := 0
## People go in when they ask to, the first time as after any death, or by
## themselves if they want that. Bots always do.
var auto_spawn := false
var spawn_asked := false
var killer := -1 ## pid of whoever killed them last, for as long as they are dead
var entered := false ## has been in the field since joining
var next_switch_tick := 0 ## when they may change sides again
var map_vote := -1 ## the map they want next, as a place in MapDB.ballot()
var mode_vote := -1 ## and the GameMode
var protect_until := 0
## Blinded by a flash until then, and by whom.
var dazzled_until := 0
var dazzled_by := -1
var last_damage_tick := -100000
var lag := 0.0 ## how many ticks in the past they see everyone else
var swing: MeleeSwing = null ## of a melee weapon, while it can still hit somebody
var starved_ticks := 0
## See Sight: enemy's pid -> until which tick this player is told of them, and ->
## the line on which they were seen. When it was last looked for this player.
var told := {}
var lines := {}
var looked := 0
var shot_tick := -1000 ## when they last fired
## The point or hill of their team they are being paid for being in, for how
## many seconds so far, at how many the next payment is due, and for how long
## they have been out of it.
var holding: Objective = null
var held := 0.0
var hold_due := 0.0
var hold_away := 0.0

# Lag compensation history, indexed by tick % H.
var _h_pos := PackedVector3Array()
var _h_crouch := PackedFloat32Array()
var _h_yaw := PackedFloat32Array()
var _h_tilt := PackedFloat32Array()
var _h_alive := PackedByteArray()
var _h_spawn := PackedByteArray()
var _h_tick := PackedInt32Array()

## Result of history_at().
var hist_pos := Vector3.ZERO
var hist_crouch := 0.0
var hist_yaw := 0.0
var hist_tilt := 0.0
var hist_alive := false


func _init() -> void:
	_h_pos.resize(H)
	_h_crouch.resize(H)
	_h_yaw.resize(H)
	_h_tilt.resize(H)
	_h_alive.resize(H)
	_h_spawn.resize(H)
	_h_tick.resize(H)
	_h_tick.fill(-1)


## Note `amount` health taken by player `pid`.
func took_from(pid: int, amount: int) -> void:
	if amount > 0:
		hurt_by[pid] = hurt_by.get(pid, 0.0) + amount


## Health coming back wipes out the same share of everyone's contribution, so
## a wound that has healed earns nobody anything. Call before adding `amount`
## to a health of `health`.
func healed(amount: int, health: int) -> void:
	var missing := PlayerState.MAX_HEALTH - health
	if amount >= missing:
		hurt_by.clear()
		return
	var keep := float(missing - amount) / missing
	for pid: int in hurt_by:
		hurt_by[pid] *= keep


func record(tick: int) -> void:
	var i := tick % H
	_h_pos[i] = state.pos
	_h_crouch[i] = state.crouch_t
	_h_yaw[i] = state.yaw
	_h_tilt[i] = state.lie_tilt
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
		hist_yaw = state.yaw
		hist_tilt = state.lie_tilt
		hist_alive = state.alive
		return
	if _h_tick[i1] != t0 + 1 or _h_spawn[i0] != _h_spawn[i1] or _h_alive[i0] != _h_alive[i1]:
		# Never blend across a death or respawn.
		hist_pos = _h_pos[i0]
		hist_crouch = _h_crouch[i0]
		hist_yaw = _h_yaw[i0]
		hist_tilt = _h_tilt[i0]
		hist_alive = _h_alive[i0] == 1
		return
	var f := tick_f - t0
	hist_pos = _h_pos[i0].lerp(_h_pos[i1], f)
	hist_crouch = lerpf(_h_crouch[i0], _h_crouch[i1], f)
	hist_yaw = lerp_angle(_h_yaw[i0], _h_yaw[i1], f)
	hist_tilt = lerpf(_h_tilt[i0], _h_tilt[i1], f)
	hist_alive = _h_alive[i0] == 1
