class_name ReloadMotion
extends RefCounted
## How each kind of gun is reloaded: where the gun, the free hand and the
## moving parts are at every moment of it. The same motion plays in first
## person and in the hands of the figures other players see.
##
## Everything is a function of `p`, how far the simulated reload has got (0 to
## 1), so the animation cannot fall out of step with when the rounds arrive.
## Positions are in the gun's own space. A motion is a list of moments with a
## value at each, eased from one to the next.
##
##   box, drum   magazine out and away, a new one up, rocked in and seated;
##               from empty the charging handle or the bolt is worked
##   pistol      the magazine drops out by itself; the slide, locked back when
##               the gun is empty, is let go at the end
##   belt box    feed cover up, box off and on, belt laid across, cover down
##   tube        shells pushed in one at a time
##   cylinder    swung out, emptied, filled all at once, swung in
##   break       hinged open, both shells thrown clear, two more in, shut

const COVER_OPEN := -1.15
const BARRELS_OPEN := -0.72
const CYLINDER_OPEN := 1.5
const FALL := 9.8
## Turn of the arm, in degrees, when the hand works at the gun: it comes in
## from the left, so it does not hide what it is doing.
const FROM_SIDE := Vector3(48, -60, 0)
## The hand from the middle of an open cylinder, when it has just filled it.
const LOADER := Vector3(-0.055, -0.01, 0.05)

## Set by pose(): how the gun is held away from its usual place (metres,
## radians) and where the free hand is.
var gun_pos := Vector3.ZERO
var gun_rot := Vector3.ZERO
var hand := Vector3.ZERO
var hand_rot := Vector3.ZERO

var _def: WeaponDef
var _kind := 0
var _rest := Vector3.ZERO
var _rest_rot := Vector3.ZERO
var _part := {} # name -> node
var _home := {} # name -> its transform at rest
var _mag := Vector3.ZERO
var _grab := Vector3.ZERO # where the hand takes hold of the magazine


## `rest` and `rest_rot` are where the free hand is when nothing is going on.
func _init(def: WeaponDef, gun: Node3D, rest: Vector3, rest_rot: Vector3) -> void:
	_def = def
	_kind = def.mag_kind()
	_rest = rest
	_rest_rot = rest_rot
	for n: String in ["Mag", "Mag/Rounds", "Handle", "Slide", "Cover", "Barrels"]:
		var node := gun.get_node_or_null(n) as Node3D
		if node != null:
			_part[n] = node
			_home[n] = node.transform
	if _part.has("Mag"):
		_mag = _home["Mag"].origin
	var down := def.mag_dims.y
	match _kind:
		WeaponDef.MAG_DRUM:
			_grab = _mag + Vector3(-0.02, -down - 0.03, 0.02)
		WeaponDef.MAG_BELT:
			_grab = _mag + Vector3(-0.02, -down - 0.035, 0.02)
		WeaponDef.MAG_CYLINDER, WeaponDef.MAG_BREAK, WeaponDef.MAG_TUBE:
			_grab = _mag
		_:
			_grab = _mag + Vector3(-0.012, -down * 0.72 - 0.03, 0.0) + Vector3(0.0, 0.0, down * -0.1 if def.stock_length > 0.0 else down * 0.16)


## The moments of a reload that make a noise and knock the gun, in order:
## [when, sound, volume in dB, knock]. `shells` is how many rounds go in, for
## guns that take them one by one.
static func cues(def: WeaponDef, chambers: bool, shells: int) -> Array:
	match def.mag_kind():
		WeaponDef.MAG_TUBE:
			var out: Array = []
			for i in shells:
				out.append([_shell_at(i, shells, chambers, 0.62), "shell", -5.0, 0.35])
			if chambers:
				out.append([0.86, "action", -3.0, 0.5])
			return out
		WeaponDef.MAG_CYLINDER:
			return [[0.1, "cylinder", -6.0, 0.2], [0.24, "ammo", -7.0, 0.5], [0.6, "shell", -5.0, 0.6], [0.82, "cylinder", -3.0, 0.8]]
		WeaponDef.MAG_BREAK:
			return [[0.09, "mag_out", -4.0, 0.4], [0.17, "ammo", -10.0, 0.3], [0.5, "shell", -4.0, 0.3], [0.57, "shell", -5.0, 0.3], [0.78, "cylinder", -1.0, 1.4]]
		WeaponDef.MAG_BELT:
			var out: Array = [[0.09, "mag_out", -8.0, 0.4], [0.24, "mag_out", -4.0, 0.6], [0.53, "mag_in", -3.0, 0.9], [0.64, "ammo", -9.0, 0.1], [0.77, "cylinder", -2.0, 0.9]]
			if chambers:
				out.append([0.88, "action", -3.0, 0.8])
			return out
	var out: Array = [[0.15, "mag_out", -5.0, 0.35], [0.62, "mag_in", -4.0, 1.0]]
	if def.sound_set == "heavy":
		# Rounds as long as a hand shift in a magazine.
		out.insert(1, [0.42, "ammo", -9.0, 0.0])
	if chambers:
		out.append([worked_at(def) - 0.01, "action", -3.0, 0.8])
	return out


## When the bolt or the pump starts to be worked at the end of a reload from empty.
static func worked_at(def: WeaponDef) -> float:
	if def.action != WeaponDef.ACTION_BOLT:
		return 0.84
	return clampf(0.99 - Viewmodel.cycle_seconds(def) / def.reload_time, 0.72, 0.84)


## Rounds a reload of `def` puts in one at a time. 1 for everything else.
static func shells_for(def: WeaponDef, st: PlayerState) -> int:
	if def.mag_kind() != WeaponDef.MAG_TUBE:
		return 1
	return clampi(mini(WeaponSim.capacity(st, def) - st.ammo(), st.reserve()), 1, def.mag_size)


## When part `f` (0 to 1) of loading shell `i` of `n` happens.
static func _shell_at(i: int, n: int, chambers: bool, f: float) -> float:
	return 0.1 + (i + f) / n * ((0.8 if chambers else 0.92) - 0.1)


## Everything back where it belongs.
func rest() -> void:
	gun_pos = Vector3.ZERO
	gun_rot = Vector3.ZERO
	hand = _rest
	hand_rot = _rest_rot
	for n: String in _part:
		_part[n].transform = _home[n]
		_part[n].visible = n != "Mag" or _kind != WeaponDef.MAG_TUBE


func pose(p: float, chambers: bool, shells: int) -> void:
	rest()
	match _kind:
		WeaponDef.MAG_TUBE:
			_tube(p, chambers, shells)
		WeaponDef.MAG_CYLINDER:
			_cylinder(p)
		WeaponDef.MAG_BREAK:
			_break(p)
		WeaponDef.MAG_BELT:
			_belt(p, chambers)
		_:
			if _def.stock_length > 0.0:
				_box(p, chambers)
			else:
				_pistol(p, chambers)


## Seconds since moment `at`.
func _since(p: float, at: float) -> float:
	return maxf(p - at, 0.0) * _def.reload_time


# ---------------------------------------------------------------- each kind

func _box(p: float, chambers: bool) -> void:
	var bolt := _def.action == WeaponDef.ACTION_BOLT
	gun_rot = _deg(track(p, [0.0, Vector3.ZERO, 0.12, Vector3(17, -8, -30), 0.18, Vector3(20, -10, -33), 0.34, Vector3(24, -12, -37), 0.54, Vector3(17, -8, -28),
			0.62, Vector3(20, -9, -31), 0.72, Vector3(14, -6, -25), 0.8, Vector3(8, 4, -17) if chambers else Vector3(7, -2, -12),
			0.88, Vector3(9, 5, -15) if chambers else Vector3(2, 0, -3), 1.0, Vector3.ZERO]))
	gun_pos = track(p, [0.0, Vector3.ZERO, 0.13, Vector3(0.0, -0.025, 0.02), 0.34, Vector3(0.005, -0.012, 0.03), 0.58, Vector3(0.0, -0.022, 0.03), 0.63, Vector3(0.0, -0.01, 0.025),
			0.8, Vector3(-0.015, -0.02, 0.02), 1.0, Vector3.ZERO])
	var away := _mag + Vector3(-0.17, -0.44, 0.2)
	var pulled := Vector3(-0.004, -0.09, 0.012)
	var keys: Array = [0.0, _rest, 0.1, _grab + Vector3(-0.035, -0.012, 0.0), 0.15, _grab, 0.22, _grab + pulled, 0.34, away, 0.42, away,
			0.55, _grab + Vector3(-0.012, -0.1, 0.03), 0.62, _grab, 0.665, _grab + Vector3(0.0, -0.007, 0.0), 0.7, _grab]
	var turns: Array = [0.0, _rest_rot, 0.12, _deg(Vector3(58, -24, 0)), 0.34, _deg(Vector3(48, -34, 10)), 0.55, _deg(Vector3(60, -22, 0)), 0.7, _deg(Vector3(58, -24, 0))]
	if chambers and not bolt:
		var h := _handle_at()
		var pull := Vector3(0.0, 0.0, 0.085)
		keys += [0.785, h, 0.82, h, 0.862, h + pull, 0.885, h + pull + Vector3(-0.03, 0.012, 0.03), 0.98, _rest]
		turns += [0.785, _deg(Vector3(34, -38, 0)), 0.88, _deg(Vector3(34, -38, 0)), 0.98, _rest_rot]
		_move("Handle", Vector3(0.0, 0.0, 0.085 * smoothstep(0.82, 0.862, p) * (1.0 - smoothstep(0.868, 0.878, p))))
	else:
		keys += [0.86, _rest]
		turns += [0.86, _rest_rot]
	hand = track(p, keys)
	hand_rot = track(p, turns)
	if p >= 0.15 and p < 0.62:
		# In the hand. It leaves front edge last and goes in front edge first.
		var rock := -0.32 * smoothstep(0.17, 0.3, p) if p < 0.4 else 0.34 * (1.0 - smoothstep(0.54, 0.62, p))
		_move("Mag", hand - _grab, Vector3(rock, 0.0, 0.0))


func _pistol(p: float, chambers: bool) -> void:
	gun_rot = _deg(track(p, [0.0, Vector3.ZERO, 0.12, Vector3(26, 12, -16), 0.3, Vector3(30, 15, -22), 0.52, Vector3(24, 12, -18), 0.6, Vector3(30, 12, -18), 0.7, Vector3(16, 8, -10),
			0.8, Vector3(8, 8, -6) if chambers else Vector3(5, 2, -3), 1.0, Vector3.ZERO]))
	gun_pos = track(p, [0.0, Vector3.ZERO, 0.14, Vector3(-0.03, 0.03, 0.05), 0.5, Vector3(-0.035, 0.035, 0.06), 0.6, Vector3(-0.03, 0.05, 0.055), 0.8, Vector3(-0.02, 0.02, 0.04), 1.0, Vector3.ZERO])
	var away := _mag + Vector3(-0.14, -0.4, 0.16)
	var keys: Array = [0.0, _rest, 0.18, away, 0.34, away, 0.51, _grab + Vector3(-0.01, -0.11, 0.02), 0.6, _grab, 0.66, _grab]
	var turns: Array = [0.0, _rest_rot, 0.18, _deg(Vector3(52, -28, 0)), 0.66, _deg(Vector3(64, -18, 0))]
	if chambers:
		# Reaching across from the side to let the slide go.
		var beside := Vector3(-0.072, _def.body_size.y * 0.8, 0.075)
		keys += [0.77, beside, 0.83, beside + Vector3(0.0, 0.0, 0.012), 0.87, beside + Vector3(-0.03, 0.0, 0.05), 0.97, _rest]
		turns += [0.77, _deg(FROM_SIDE), 0.87, _deg(FROM_SIDE), 0.97, _rest_rot]
		var travel: float = _slide_travel()
		_move("Slide", Vector3(0.0, 0.0, travel * (1.0 - smoothstep(0.83, 0.845, p)) + 0.006 * smoothstep(0.78, 0.82, p) * (1.0 - smoothstep(0.83, 0.84, p))))
	else:
		keys += [0.84, _rest]
		turns += [0.84, _rest_rot]
	hand = track(p, keys)
	hand_rot = track(p, turns)
	if p < 0.15:
		return
	if p < 0.42:
		var t := _since(p, 0.15)
		var fallen := 0.5 * FALL * t * t
		_show("Mag", fallen < 0.9)
		_move("Mag", Vector3(0.0, -fallen, minf(fallen, 0.1) * 0.19), Vector3(-0.8 * maxf(t - 0.12, 0.0), 0.0, 0.0))
	elif p < 0.6:
		_move("Mag", hand - _grab)


func _belt(p: float, chambers: bool) -> void:
	gun_rot = _deg(track(p, [0.0, Vector3.ZERO, 0.08, Vector3(-3, 6, -12), 0.18, Vector3(6, 3, -20), 0.3, Vector3(14, -4, -27), 0.5, Vector3(10, -4, -24), 0.6, Vector3(-2, 6, -13), 0.76, Vector3(-3, 7, -12),
			0.88, Vector3(6, 4, -12) if chambers else Vector3(3, 1, -5), 1.0, Vector3.ZERO]))
	gun_pos = track(p, [0.0, Vector3.ZERO, 0.1, Vector3(-0.02, -0.055, 0.03), 0.3, Vector3(0.0, -0.02, 0.03), 0.5, Vector3(0.0, -0.025, 0.03), 0.62, Vector3(-0.02, -0.06, 0.03), 0.78, Vector3(-0.02, -0.055, 0.03), 1.0, Vector3.ZERO])
	var h := _def.body_size.y
	var lid := Vector3(-0.075, h * 0.9, 0.0)
	var raised := Vector3(-0.085, h + 0.17, -0.1)
	var away := _mag + Vector3(-0.2, -0.44, 0.2)
	var feed := Vector3(-_def.body_size.x * 0.8, h * 0.95, _mag.z)
	var keys: Array = [0.0, _rest, 0.06, lid, 0.12, raised, 0.2, _grab + Vector3(-0.02, -0.01, 0.0), 0.24, _grab, 0.35, away, 0.42, away, 0.5, _grab + Vector3(-0.01, -0.06, 0.02), 0.53, _grab, 0.56, _grab,
			0.62, feed + Vector3(-0.09, -0.03, 0.0), 0.67, feed + Vector3(-0.045, 0.01, 0.0), 0.72, raised, 0.77, lid, 0.79, lid]
	var turns: Array = [0.0, _rest_rot, 0.06, _deg(FROM_SIDE), 0.14, _deg(FROM_SIDE), 0.22, _deg(Vector3(58, -24, 0)), 0.56, _deg(Vector3(58, -24, 0)), 0.63, _deg(FROM_SIDE), 0.79, _deg(FROM_SIDE)]
	if chambers:
		var knob := _handle_at()
		var pull := Vector3(0.0, 0.0, 0.085)
		keys += [0.84, knob, 0.86, knob, 0.905, knob + pull, 0.92, knob + pull + Vector3(-0.03, 0.01, 0.03), 0.99, _rest]
		turns += [0.84, _deg(Vector3(34, -38, 0)), 0.92, _deg(Vector3(34, -38, 0)), 0.99, _rest_rot]
		_move("Handle", Vector3(0.0, 0.0, 0.085 * smoothstep(0.86, 0.905, p) * (1.0 - smoothstep(0.91, 0.918, p))))
	else:
		keys += [0.92, _rest]
		turns += [0.92, _rest_rot]
	hand = track(p, keys)
	hand_rot = track(p, turns)
	_move("Cover", Vector3.ZERO, Vector3(COVER_OPEN * smoothstep(0.06, 0.13, p) * (1.0 - smoothstep(0.71, 0.77, p)), 0.0, 0.0))
	if p >= 0.24 and p < 0.53:
		_move("Mag", hand - _grab)


func _tube(p: float, chambers: bool, shells: int) -> void:
	var held := smoothstep(0.0, 0.1, p) * (1.0 - smoothstep(0.82 if chambers else 0.92, 0.9 if chambers else 1.0, p))
	gun_rot = _deg(Vector3(11, -8, -42)) * held
	gun_pos = Vector3(-0.01, -0.005, 0.035) * held
	var last := _shell_at(shells - 1, shells, chambers, 1.0)
	var pouch := _mag + Vector3(-0.13, -0.3, 0.16)
	var low := _mag + Vector3(-0.012, -0.05, 0.035)
	var turn := _deg(Vector3(52, -26, 0))
	if p < 0.1:
		hand = _rest.lerp(pouch, smoothstep(0.0, 1.0, p / 0.1))
		hand_rot = _rest_rot.lerp(turn, smoothstep(0.0, 1.0, p / 0.1))
		return
	if p >= last:
		# Back to the fore-end.
		var home := smoothstep(0.0, 1.0, (p - last) / (0.05 if chambers else 0.08))
		hand = pouch.lerp(_rest, home)
		hand_rot = turn.lerp(_rest_rot, home)
		return
	var span := _shell_at(1, shells, chambers, 0.0) - _shell_at(0, shells, chambers, 0.0)
	var u := fmod(p - 0.1, span) / span
	hand = track(u, [0.0, pouch, 0.12, pouch, 0.44, low, 0.62, low + Vector3(0.0, 0.022, -0.02), 0.74, low + Vector3(0.0, 0.026, -0.05), 0.82, low, 1.0, pouch])
	hand_rot = turn
	_show("Mag", u > 0.06 and u < 0.74)
	_part["Mag"].position = hand + Vector3(0.012, 0.048, -0.035)
	_part["Mag"].rotation.x = 0.35 * (1.0 - smoothstep(0.4, 0.6, u))
	# Each one pushed home nudges the gun.
	gun_rot.x += 0.03 * smoothstep(0.55, 0.66, u) * (1.0 - smoothstep(0.7, 0.9, u))


func _cylinder(p: float) -> void:
	gun_rot = _deg(track(p, [0.0, Vector3.ZERO, 0.1, Vector3(20, 4, 14), 0.2, Vector3(52, 6, 10), 0.3, Vector3(50, 6, 10), 0.44, Vector3(-4, 10, -8), 0.6, Vector3(-9, 10, -10), 0.74, Vector3(4, 6, 4), 0.82, Vector3(9, 2, 12), 1.0, Vector3.ZERO]))
	gun_pos = track(p, [0.0, Vector3.ZERO, 0.2, Vector3(-0.05, 0.03, 0.05), 0.44, Vector3(-0.05, 0.02, 0.05), 0.62, Vector3(-0.05, 0.03, 0.05), 0.82, Vector3(-0.02, 0.0, 0.03), 1.0, Vector3.ZERO])
	var open := smoothstep(0.08, 0.15, p) * (1.0 - smoothstep(0.76, 0.82, p))
	# It swings on an arm at the bottom left of the frame.
	var pivot := Vector3(-0.006, _def.body_size.y * 0.04, _mag.z)
	var swing := Basis(Vector3.BACK, CYLINDER_OPEN * open)
	var at := pivot + swing * (_mag - pivot)
	_part["Mag"].transform = Transform3D(swing, at)
	var out := pivot + Basis(Vector3.BACK, CYLINDER_OPEN) * (_mag - pivot)
	var away := out + Vector3(-0.12, -0.36, 0.2)
	hand = track(p, [0.0, _rest, 0.08, _mag + Vector3(-0.05, -0.01, 0.01), 0.15, out + Vector3(-0.035, -0.01, 0.01), 0.2, out + Vector3(-0.02, 0.0, -0.11), 0.24, out + Vector3(-0.02, 0.0, -0.075), 0.28, out + Vector3(-0.03, -0.01, -0.1),
			0.37, away, 0.42, away, 0.53, out + LOADER + Vector3(0.0, 0.0, 0.05), 0.6, out + LOADER, 0.66, out + LOADER + Vector3(-0.03, -0.01, 0.03), 0.75, out + Vector3(-0.045, 0.0, 0.0), 0.82, _mag + Vector3(-0.05, 0.0, 0.0), 0.94, _rest])
	hand_rot = track(p, [0.0, _rest_rot, 0.2, _deg(Vector3(44, -50, 0)), 0.42, _deg(Vector3(48, -40, 0)), 0.53, _deg(FROM_SIDE), 0.66, _deg(FROM_SIDE), 0.94, _rest_rot])
	if not _part.has("Mag/Rounds"):
		return
	var rounds: Node3D = _part["Mag/Rounds"]
	if p >= 0.21 and p < 0.45:
		# Pushed out of the back, and then they fall.
		var t := _since(p, 0.25)
		rounds.position = Vector3(0.0, 0.0, 0.034 * smoothstep(0.21, 0.25, p) + 0.35 * t) + swing.inverse() * Vector3(0.0, -0.5 * FALL * t * t, 0.0)
		rounds.visible = t < 0.42
	elif p >= 0.45 and p < 0.6:
		rounds.position = swing.inverse() * (hand - (out + LOADER))


func _break(p: float) -> void:
	gun_rot = _deg(track(p, [0.0, Vector3.ZERO, 0.09, Vector3(8, 6, -8), 0.17, Vector3(34, 8, -12), 0.3, Vector3(26, 8, -12), 0.46, Vector3(20, 10, -14), 0.6, Vector3(22, 10, -14), 0.72, Vector3(16, 6, -8), 0.78, Vector3(3, 2, -2), 0.84, Vector3(9, 1, -2), 1.0, Vector3.ZERO]))
	gun_pos = track(p, [0.0, Vector3.ZERO, 0.12, Vector3(-0.05, 0.03, 0.03), 0.6, Vector3(-0.06, 0.035, 0.04), 0.78, Vector3(-0.03, 0.02, 0.02), 1.0, Vector3.ZERO])
	var long := _def.stock_length > 0.0
	if long:
		# The breech of a long gun is further off: bring it back and up to look into.
		var near := smoothstep(0.08, 0.26, p) * (1.0 - smoothstep(0.6, 0.8, p))
		gun_pos += Vector3(0.02, 0.02, 0.1) * near
		gun_rot += _deg(Vector3(6, 10, -10)) * near
	var open := smoothstep(0.05, 0.12, p) * (1.0 - smoothstep(0.71, 0.78, p))
	var barrels: Node3D = _part["Barrels"]
	var home: Transform3D = _home["Barrels"]
	barrels.transform = home * Transform3D(Basis(Vector3.RIGHT, BARRELS_OPEN * open), Vector3.ZERO)
	# The hand stays on the fore-end while it hinges.
	var with_barrels := barrels.transform * (home.affine_inverse() * _rest)
	var chamber: Transform3D = _home["Mag"]
	var breech := barrels.transform * (home.affine_inverse() * chamber)
	var away := _mag + Vector3(-0.15, -0.4, 0.14)
	var ready := breech * Vector3(-0.07, 0.0, 0.1)
	var seated := breech * Vector3(-0.07, 0.0, 0.025)
	if long:
		# From underneath, so the shells show over the hand.
		seated = breech.origin + Vector3(-0.055, -0.06, 0.065)
		ready = seated + breech.basis.z * 0.09
	hand = track(p, [0.0, _rest, 0.04, with_barrels, 0.14, with_barrels, 0.26, away, 0.36, away, 0.47, ready, 0.57, seated, 0.62, seated + Vector3(-0.03, 0.02, 0.04), 0.7, with_barrels, 0.9, with_barrels, 1.0, _rest])
	hand_rot = track(p, [0.0, _rest_rot, 0.16, _rest_rot, 0.3, _deg(Vector3(48, -40, 0)), 0.46, _deg(FROM_SIDE), 0.6, _deg(FROM_SIDE), 0.72, _rest_rot])
	var shells: Node3D = _part["Mag"]
	shells.transform = breech
	if p >= 0.13 and p < 0.4:
		# Thrown clear over the shooter's hand, turning over.
		var t := _since(p, 0.13)
		shells.transform = Transform3D(breech.basis * Basis(Vector3.RIGHT, minf(t, 0.7) * 9.0), breech.origin + breech.basis.z * 1.1 * t + Vector3(0.0, 1.0 * t - 0.5 * FALL * t * t, 0.0))
		shells.visible = t < 0.45
	elif p >= 0.4 and p < 0.57:
		shells.transform = Transform3D(breech.basis, breech.origin + (hand - seated))


# ---------------------------------------------------------------- helpers

func _handle_at() -> Vector3:
	var h: Transform3D = _home.get("Handle", Transform3D(Basis.IDENTITY, Vector3(-0.03, _def.body_size.y * 0.7, -0.1)))
	return h.origin + Vector3(-0.055, -0.012, -0.012)


func _slide_travel() -> float:
	return 0.03


## Shift and turn a part from where it rests.
func _move(n: String, by: Vector3, turn := Vector3.ZERO) -> void:
	var node: Node3D = _part.get(n)
	if node == null:
		return
	var home: Transform3D = _home[n]
	node.transform = Transform3D(Basis.from_euler(turn) * home.basis, home.origin + by)


func _show(n: String, shown: bool) -> void:
	if _part.has(n):
		_part[n].visible = shown


static func _deg(v: Vector3) -> Vector3:
	return v * (PI / 180.0)


## The value at `p` of a motion given as [when, value, when, value, ...],
## easing out of each moment and into the next.
static func track(p: float, keys: Array) -> Vector3:
	var n := keys.size()
	if p <= keys[0]:
		return keys[1]
	for i in range(2, n, 2):
		if p < keys[i]:
			var f: float = (p - keys[i - 2]) / (keys[i] - keys[i - 2])
			return keys[i - 1].lerp(keys[i + 1], f * f * (3.0 - 2.0 * f))
	return keys[n - 1]
