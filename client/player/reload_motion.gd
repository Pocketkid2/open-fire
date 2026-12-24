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
##   pistol      canted over so that the magazine shows; it drops out by itself;
##               the slide, locked back when the gun is empty, is let go at the end
##   belt box    feed cover up, box off and on, belt laid across, cover down
##   tube        shells pushed in one at a time, for as many as it takes
##   cylinder    swung out, tipped up so that the empties fall out of it, filled
##               all at once, swung in
##   break       hinged open, both shells thrown clear, two more in, shut, or
##               only the one that was fired with the other left where it is; the
##               same with one fat grenade, whose empty case comes out
##   launcher    under a gun: its barrel slid forward, which leaves the empty
##               case behind for a spring to throw out, a grenade in, slid back
##   shotgun     under a gun: a shell pushed into the tube from below, then the
##               pump, which throws out the empty one

const COVER_OPEN := -1.15
const BARRELS_OPEN := -0.72
const CYLINDER_OPEN := 1.5
const FALL := 9.8
## Turn of the arm, in degrees, when the hand works at the gun: it comes in
## from the left, so it does not hide what it is doing.
const FROM_SIDE := Vector3(48, -60, 0)
## How a pistol is held to change its magazine, in degrees and metres, and which
## way the elbows go meanwhile, as seen by whoever is holding it.
const CANTED := Vector3(20, 24, -64)
const CANTED_AT := Vector3(-0.05, 0.1, 0.02)
const ELBOW_OUT := Vector3(6, 18, 0)
## The arm is as thick as the grip is long, so it lets go of all but the back of it.
const GRIP_FREE := Vector3(0.09, -0.05, 0.05)
const ELBOW := Vector3(-0.5, -0.9, 0.35)
## The free hand from what it holds at the end of the arm.
const PALM := Vector3(-0.03, -0.03, 0.04)
## The same when it comes to the side of a revolver or a shotgun: from further
## out, holding things off the corner of its end.
const ELBOW_LEFT := Vector3(-0.75, -0.65, 0.3)
const PALM_SIDE := Vector3(-0.09, -0.02, 0.03)

## Empties. When in the reload they leave the gun, how long one is worth drawing,
## and how a launcher under a gun is held for it.
const POPS := 0.13
const DUMPED := 0.225
const UNDER_POPS := 0.2
const AIRBORNE := 0.75
const OVER_ON_ITS_SIDE := Vector3(20, 10, -72)
const OVER_AT := Vector3(-0.045, 0.1, -0.02)
## Falling out of a revolver no two go at quite the same moment, or the same way.
const DUMP_LATER: Array[float] = [0.0, 0.026, 0.01, 0.05, 0.018, 0.038] ## seconds
const IN_CHAMBER := 0.033 ## metres before one is out

## How far forward the barrel of a launcher slides.
const LAUNCHER_OPENS := 0.1
## A shotgun under a gun: when the shell is all the way in, when the pump is worked,
## and how steeply the shell comes to the tube.
const SHELL_HOME := 0.53
const UNDER_PUMPED := 0.7
const SHELL_TIPPED := 0.7
## Its tube is just ahead of the magazine, so the muzzle goes up to see past that.
const MUZZLE_UP := Vector3(40, 16, -74)
const MUZZLE_UP_AT := Vector3(-0.06, 0.06, -0.03)
## The hand from a shell held by its end.
const PALM_SHELL := Vector3(-0.1, -0.03, 0.065)
## When the magazine that came out is out of sight, and the next thing in the hand is
## a full one.
const FRESH := 0.42
## A reload that is broken off gets this long to look like it.
const SETTLE := 0.16

## Set by pose(): how the gun is held away from its usual place (metres,
## radians) and where the free hand is.
var gun_pos := Vector3.ZERO
var gun_rot := Vector3.ZERO
var hand := Vector3.ZERO
var hand_rot := Vector3.ZERO
## How far the hand on the grip has moved and turned against the gun.
var fist := Transform3D.IDENTITY
## How far a hand that had the gun by the magazine has gone back to the grip.
var regrip := 0.0
## Whether there are rounds in the magazine in the gun, which is the one that comes
## out of it. Set it before pose() and rest().
var loaded := true

var _def: WeaponDef
var _kind := 0
var _rest := Vector3.ZERO
var _rest_rot := Vector3.ZERO
var _part := {} # name -> node
var _home := {} # name -> its transform at rest
var _mag := Vector3.ZERO
var _grab := Vector3.ZERO # where the hand takes hold of the magazine
var _settle := 0.0
var _was := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _was_fist := Transform3D.IDENTITY


## `rest` and `rest_rot` are where the free hand is when nothing is going on.
func _init(def: WeaponDef, gun: Node3D, rest: Vector3, rest_rot: Vector3) -> void:
	_def = def
	_kind = def.mag_kind()
	_rest = rest
	_rest_rot = rest_rot
	var names: Array[String] = ["Mag", "Mag/Rounds", "Handle", "Slide", "Cover", "Barrels", "UnderBarrel", "UnderRound"]
	for i in 6:
		names.append("Case%d" % i)
	for n in names:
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
			_grab = _mag + Vector3(-0.012, -down * 0.72 - 0.03, down * -0.1)


## The moments of a reload that make a noise and knock the gun, in order:
## [when, sound, volume in dB, knock]. `shells` is how many rounds go in, for
## guns that take them one by one.
static func cues(def: WeaponDef, chambers: bool, shells: int) -> Array:
	if def.launches() and def.slot_type == WeaponDef.SLOT_UNDER:
		return [[0.14, "mag_out", -5.0, 0.5], [0.24, "ammo", -10.0, 0.2], [0.61, "shell", -3.0, 0.4], [0.82, "cylinder", -1.0, 1.2]]
	if def.slot_type == WeaponDef.SLOT_UNDER:
		return [[SHELL_HOME - 0.03, "shell", -4.0, 0.4], [worked_at(def) - 0.01, "action", -3.0, 0.5]]
	match def.mag_kind():
		WeaponDef.MAG_TUBE:
			var out: Array = []
			for i in shells:
				out.append([_shell_at(def, i, shells, chambers, 0.62), "shell", -5.0, 0.35])
			if chambers:
				out.append([_from_end(def, 0.14, shells, chambers), "action", -3.0, 0.5])
			return out
		WeaponDef.MAG_CYLINDER:
			return [[0.1, "cylinder", -6.0, 0.2], [0.24, "ammo", -7.0, 0.5], [0.6, "shell", -5.0, 0.6], [0.82, "cylinder", -3.0, 0.8]]
		WeaponDef.MAG_BREAK:
			var out: Array = [[0.09, "mag_out", -4.0, 0.4], [0.17, "ammo", -10.0, 0.3], [0.5, "shell", -4.0, 0.3], [0.57, "shell", -5.0, 0.3], [0.78, "cylinder", -1.0, 1.4]]
			if def.mag_size == 1 or shells == 1:
				out.remove_at(2)
			return out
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
static func worked_at(def: WeaponDef, shells := 1) -> float:
	if def.slot_type == WeaponDef.SLOT_UNDER:
		return UNDER_PUMPED
	if def.loads_singly():
		return _from_end(def, 0.16, shells, true)
	if def.action != WeaponDef.ACTION_BOLT:
		return 0.84
	return clampf(0.99 - Viewmodel.cycle_seconds(def) / def.reload_time, 0.72, 0.84)


## When part `f` (0 to 1) of loading shell `i` of `n` happens.
static func _shell_at(def: WeaponDef, i: int, n: int, chambers: bool, f: float) -> float:
	return (def.reload_time * WeaponDef.LOAD_REACH + (i + f) * def.load_each()) / def.reload_span(n, chambers)


## The moment `part` of a full reload before the end of one with `n` shells.
static func _from_end(def: WeaponDef, part: float, n: int, chambers: bool) -> float:
	return 1.0 - part * def.reload_time / def.reload_span(n, chambers)


## Broken off, or cut short: from where everything is now it eases into what
## comes next, instead of being there at once.
func break_off() -> void:
	_was = PackedVector3Array([gun_pos, gun_rot, hand, hand_rot])
	_was_fist = fist
	_settle = SETTLE


## How much of that is still to come, 1 to 0.
func settling() -> float:
	return smoothstep(0.0, 1.0, _settle / SETTLE)


## Goes after pose() or rest(), once a frame.
func ease_in(delta: float) -> void:
	if _settle <= 0.0:
		return
	_settle -= delta
	var k := settling()
	gun_pos = gun_pos.lerp(_was[0], k)
	gun_rot = gun_rot.lerp(_was[1], k)
	hand = hand.lerp(_was[2], k)
	hand_rot = hand_rot.lerp(_was[3], k)
	fist = fist.interpolate_with(_was_fist, k)


## Everything back where it belongs.
func rest() -> void:
	gun_pos = Vector3.ZERO
	gun_rot = Vector3.ZERO
	hand = _rest
	hand_rot = _rest_rot
	fist = Transform3D.IDENTITY
	regrip = 0.0
	for n: String in _part:
		_part[n].transform = _home[n]
		_part[n].visible = n != "UnderRound" and not n.begins_with("Case") and (n != "Mag" or _kind != WeaponDef.MAG_TUBE)
	if not loaded and _kind in [WeaponDef.MAG_BOX, WeaponDef.MAG_DRUM, WeaponDef.MAG_BELT]:
		_show("Mag/Rounds", false)


func pose(p: float, chambers: bool, shells: int) -> void:
	rest()
	match _kind:
		WeaponDef.MAG_TUBE:
			_tube(p, chambers, shells)
		WeaponDef.MAG_CYLINDER:
			_cylinder(p)
		WeaponDef.MAG_BREAK:
			_break(p, chambers, shells)
		WeaponDef.MAG_BELT:
			_belt(p, chambers)
		_:
			if _def.stock_length > 0.0:
				_box(p, chambers)
			else:
				_pistol(p, chambers)
	if p >= FRESH and _kind in [WeaponDef.MAG_BOX, WeaponDef.MAG_DRUM, WeaponDef.MAG_BELT]:
		_show("Mag/Rounds", true)


## Something thrown `t` seconds ago, from `from` with `push` metres a second and
## turning by `spin` radians a second.
static func falling(from: Transform3D, push: Vector3, spin: Vector3, t: float) -> Transform3D:
	var turned := Basis(spin.normalized(), spin.length() * t) * from.basis
	return Transform3D(turned, from.origin + push * t + Vector3.DOWN * 0.5 * FALL * t * t)


## How the gun is held at this moment, as its holder sees it.
func _held() -> Transform3D:
	return Transform3D(Basis.from_euler(gun_rot), gun_pos)


## Empty `i`, `t` seconds after it left the gun at `from`. That and the push are as
## the holder sees them, so it does not go along with whatever the gun does next.
func _toss(i: int, from: Transform3D, push: Vector3, spin: Vector3, t: float) -> void:
	var n := "Case%d" % i
	if t < 0.0 or t > AIRBORNE or not _part.has(n):
		return
	_part[n].visible = true
	_part[n].transform = _held().affine_inverse() * falling(from, push, spin, t)


## Seconds since moment `at`.
func _since(p: float, at: float) -> float:
	return maxf(p - at, 0.0) * _def.reload_time


# ---------------------------------------------------------------- each kind

## The gun under the gun, whatever that is loaded with itself.
func pose_under(p: float) -> void:
	rest()
	if _def.under.launches():
		_under_launcher(p)
	else:
		_under_shotgun(p)


## The gun is turned on its side and lifted, so that the open breech is in view.
func _under_launcher(p: float) -> void:
	var over := track(p, [0.0, Vector3.ZERO, 0.14, Vector3.ONE, 0.72, Vector3.ONE, 0.86, Vector3.ONE * 0.3, 1.0, Vector3.ZERO]).x
	gun_rot = _deg(OVER_ON_ITS_SIDE) * over
	gun_pos = OVER_AT * over
	# The hand that fires it goes back to the grip for this, out of the way.
	regrip = over
	# Pushing the grenade home nudges it, and so does the barrel as it locks.
	gun_rot.x += 0.05 * smoothstep(0.56, 0.62, p) * (1.0 - smoothstep(0.62, 0.7, p))
	var open := smoothstep(0.13, 0.21, p) * (1.0 - smoothstep(0.76, 0.83, p))
	var slid := Vector3(0.0, 0.0, -LAUNCHER_OPENS * open)
	_move("UnderBarrel", slid)
	var breech: Vector3 = _home["UnderRound"].origin if _home.has("UnderRound") else _rest + Vector3(0.0, 0.03, 0.06)
	var upright := Basis.from_euler(gun_rot).inverse()
	fist = Transform3D(upright, Vector3.ZERO)
	var arm := upright * Basis.looking_at(-ELBOW_LEFT, Vector3.UP)
	# The barrel is held from the side, and the grenade by its case.
	var on_barrel := _rest + upright * Vector3(-0.05, -0.02, 0.0) * smoothstep(0.02, 0.14, p) * (1.0 - smoothstep(0.83, 0.98, p))
	var grip := breech + arm * PALM_SIDE + Vector3(0.0, 0.0, 0.03)
	var short := Vector3(0.0, 0.0, 0.1)
	var away := grip + upright * Vector3(-0.22, -0.4, 0.12)
	hand = track(p, [0.0, _rest, 0.13, on_barrel, 0.21, on_barrel + slid, 0.33, away, 0.41, away, 0.53, grip + short, 0.62, grip, 0.66, grip, 0.75, on_barrel + slid, 0.83, on_barrel, 0.97, _rest])
	_reach(arm, smoothstep(0.02, 0.14, p) * (1.0 - smoothstep(0.83, 0.97, p)))
	if p > 0.13 and p < UNDER_POPS:
		_show("Case0", true)
	elif p >= UNDER_POPS and _home.has("Case0"):
		var from: Transform3D = Transform3D(Basis.from_euler(_deg(OVER_ON_ITS_SIDE)), OVER_AT) * _home["Case0"]
		_toss(0, from, Vector3(-0.35, 1.25, 0.55), Vector3(-7.0, 3.0, 2.0), (p - UNDER_POPS) * _def.under.reload_time)
	if p > 0.37 and p < 0.83:
		_show("UnderRound", true)
		_move("UnderRound", hand - grip if p < 0.62 else Vector3.ZERO)


## Turned the same way, with the back of the tube in view. It is most of the way
## upright again for the pump, which whoever plays this moves (see Viewmodel).
func _under_shotgun(p: float) -> void:
	var over := track(p, [0.0, Vector3.ZERO, 0.16, Vector3.ONE, 0.56, Vector3.ONE, UNDER_PUMPED, Vector3.ONE * 0.3, 0.84, Vector3.ONE * 0.25, 1.0, Vector3.ZERO]).x
	gun_rot = _deg(MUZZLE_UP) * over
	gun_pos = MUZZLE_UP_AT * over
	regrip = over
	gun_rot.x += 0.04 * smoothstep(0.44, SHELL_HOME, p) * (1.0 - smoothstep(SHELL_HOME, 0.62, p))
	var upright := Basis.from_euler(gun_rot).inverse()
	fist = Transform3D(upright, Vector3.ZERO)
	var arm := upright * Basis.looking_at(-ELBOW_LEFT, Vector3.UP)
	# The shell comes from below with its nose up, past the guard of the trigger, and
	# levels out as it goes in. The hand has it by the brass and stays outside.
	var home: Vector3 = _home["UnderRound"].origin if _home.has("UnderRound") else _rest + Vector3(0.0, 0.03, 0.12)
	var mouth := home + Vector3(0.0, 0.0, 0.031)
	var tipped := Vector3(0.0, -sin(SHELL_TIPPED), cos(SHELL_TIPPED))
	var in_ := smoothstep(0.42, SHELL_HOME, p)
	var by := arm * PALM_SHELL
	var at_mouth := mouth + tipped * 0.033
	var away := at_mouth + by + upright * Vector3(-0.2, -0.38, 0.12)
	hand = track(p, [0.0, _rest, 0.05, _rest, 0.2, away, 0.26, away, 0.4, at_mouth + by, 0.42, at_mouth + by, SHELL_HOME, mouth + by, 0.56, mouth + by, UNDER_PUMPED - 0.02, _rest])
	_reach(arm, smoothstep(0.04, 0.18, p) * (1.0 - smoothstep(0.56, UNDER_PUMPED - 0.02, p)))
	if p > 0.22 and p < SHELL_HOME:
		_show("UnderRound", true)
		var at := hand - by if p < 0.42 else at_mouth.lerp(home, in_)
		_move("UnderRound", at - home, Vector3(SHELL_TIPPED * (1.0 - in_), 0.0, 0.0))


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
	# Canted right over, so that the open end of the grip and what goes in and
	# out of it are in plain view on the left.
	var over := track(p, [0.0, Vector3.ZERO, 0.14, Vector3.ONE, 0.67, Vector3.ONE, 0.8, Vector3.ONE * 0.22 if chambers else Vector3.ONE * 0.08, 0.88, Vector3.ONE * 0.16 if chambers else Vector3.ZERO, 1.0, Vector3.ZERO]).x
	gun_rot = _deg(CANTED) * over
	gun_pos = CANTED_AT * over
	# The new magazine goes home with a push.
	var push := smoothstep(0.57, 0.62, p) * (1.0 - smoothstep(0.62, 0.7, p))
	gun_pos += Vector3(0.012, 0.004, 0.0) * push
	gun_rot.z += 0.05 * push
	# All of that is the wrist: the forearm stays where it was.
	var upright := Basis.from_euler(gun_rot).inverse()
	fist = Transform3D(upright * Basis.from_euler(_deg(ELBOW_OUT) * over), upright * GRIP_FREE * over)
	var well: Vector3 = _home["Mag"].basis * Vector3.DOWN
	# The hand has the new one by its foot, with the arm in line behind it.
	var down := _def.mag_dims.y
	var arm := upright * Basis.looking_at(-ELBOW, Vector3.UP)
	var hold := _mag + well * down + arm * PALM
	var away := hold + upright * Vector3(-0.2, -0.34, 0.12)
	hand = track(p, [0.0, _rest, 0.16, away, 0.34, away, 0.48, hold + well * (down + 0.03), 0.57, hold + well * down * 0.45, 0.62, hold, 0.67, hold, 0.82, _rest])
	_reach(arm, smoothstep(0.02, 0.16, p) * (1.0 - smoothstep(0.67, 0.82, p)))
	if chambers:
		# Locked back until the thumb lets it go.
		_move("Slide", Vector3(0.0, 0.0, _slide_travel() * (1.0 - smoothstep(0.83, 0.845, p))))
	if p < 0.15:
		return
	if p < 0.42:
		# Flicked out along the grip, and once it is clear it falls.
		var t := _since(p, 0.15)
		var out := 1.15 * t
		var clear := maxf(t - down / 1.15, 0.0)
		var fallen := 0.5 * FALL * clear * clear
		_show("Mag", fallen < 0.7)
		_move("Mag", well * out + upright * Vector3(0.0, -fallen, 0.0), Vector3(-2.0 * clear, 0.0, 1.2 * clear))
	elif p < 0.62:
		_move("Mag", hand - hold)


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


func _tube(done: float, chambers: bool, shells: int) -> void:
	# In parts of a full reload from here on, which is what a shell takes the
	# same share of however many there are.
	var full := _def.reload_span(shells, chambers) / _def.reload_time
	var p := done * full
	var last := WeaponDef.LOAD_REACH + shells * _def.load_each() / _def.reload_time
	var held := smoothstep(0.0, 0.1, p) * (1.0 - smoothstep(last + (0.02 if chambers else 0.0), last + (0.1 if chambers else 0.08), p))
	gun_rot = _deg(Vector3(11, -8, -42)) * held
	gun_pos = Vector3(-0.01, -0.005, 0.035) * held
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
	var span := _def.load_each() / _def.reload_time
	var u := fmod(p - WeaponDef.LOAD_REACH, span) / span
	hand = track(u, [0.0, pouch, 0.12, pouch, 0.44, low, 0.62, low + Vector3(0.0, 0.022, -0.02), 0.74, low + Vector3(0.0, 0.026, -0.05), 0.82, low, 1.0, pouch])
	hand_rot = turn
	_show("Mag", u > 0.06 and u < 0.74)
	_part["Mag"].position = hand + Vector3(0.012, 0.048, -0.035)
	_part["Mag"].rotation.x = 0.35 * (1.0 - smoothstep(0.4, 0.6, u))
	# Each one pushed home nudges the gun.
	gun_rot.x += 0.03 * smoothstep(0.55, 0.66, u) * (1.0 - smoothstep(0.7, 0.9, u))


func _hold_cylinder(p: float) -> Transform3D:
	# Muzzle up and leaning away, for the empties to drop out past the arm, with a
	# shake, then down and over, so that the back of the cylinder is seen as the new
	# ones go in.
	gun_rot = _deg(track(p, [0.0, Vector3.ZERO, 0.1, Vector3(20, 4, 14), 0.2, Vector3(60, 0, -14), 0.24, Vector3(68, 0, -20), 0.32, Vector3(60, 0, -18), 0.46, Vector3(-18, 26, -28), 0.62, Vector3(-20, 26, -28), 0.76, Vector3(4, 10, 0), 0.82, Vector3(9, 2, 12), 1.0, Vector3.ZERO]))
	gun_pos = track(p, [0.0, Vector3.ZERO, 0.2, Vector3(-0.06, 0.13, -0.02), 0.235, Vector3(-0.06, 0.105, -0.02), 0.27, Vector3(-0.06, 0.13, -0.02), 0.34, Vector3(-0.06, 0.12, -0.02), 0.46, Vector3(-0.05, 0.08, 0.05), 0.62, Vector3(-0.05, 0.08, 0.05), 0.82, Vector3(-0.02, 0.0, 0.03), 1.0, Vector3.ZERO])
	return _held()


func _cylinder(p: float) -> void:
	var tipped := _hold_cylinder(DUMPED + 0.04)
	_hold_cylinder(p)
	var upright := Basis.from_euler(gun_rot).inverse()
	fist = Transform3D(upright, upright * GRIP_FREE * smoothstep(0.1, 0.2, p) * (1.0 - smoothstep(0.62, 0.76, p)))
	var open := smoothstep(0.08, 0.15, p) * (1.0 - smoothstep(0.76, 0.82, p))
	# It swings on an arm at the bottom left of the frame.
	var pivot := Vector3(-0.006, _def.body_size.y * 0.04, _mag.z)
	var swing := Basis(Vector3.BACK, CYLINDER_OPEN * open)
	var at := pivot + swing * (_mag - pivot)
	_part["Mag"].transform = Transform3D(swing, at)
	var out := pivot + Basis(Vector3.BACK, CYLINDER_OPEN) * (_mag - pivot)
	var arm := upright * Basis.looking_at(-ELBOW_LEFT, Vector3.UP)
	var beside := arm * PALM_SIDE + upright * Vector3(-0.03, -0.055, 0.0)
	var full := out + beside + Vector3(0.0, 0.0, 0.03)
	var away := out + beside + upright * Vector3(-0.2, -0.4, 0.1)
	hand = track(p, [0.0, _rest, 0.08, _mag + beside, 0.15, out + beside, 0.18, out + beside, 0.27, away, 0.42, away, 0.52, full + Vector3(0.0, 0.0, 0.06), 0.6, full, 0.66, full + upright * Vector3(-0.03, 0.0, 0.0), 0.76, out + beside, 0.82, _mag + beside, 0.94, _rest])
	_reach(arm, smoothstep(0.0, 0.08, p) * (1.0 - smoothstep(0.82, 0.94, p)))
	if not _part.has("Mag/Rounds"):
		return
	var rounds: Node3D = _part["Mag/Rounds"]
	if p >= 0.08 and p < 0.45:
		# What is in there now has been fired: it slides out by its own weight, one
		# a little after the other, and falls past the grip.
		rounds.visible = false
		var chambers: Transform3D = _part["Mag"].transform * _home["Mag"].affine_inverse()
		var sliding := sqrt(2.0 * IN_CHAMBER / FALL)
		for i in 6:
			var n := "Case%d" % i
			if not _part.has(n):
				continue
			var t := _since(p, DUMPED) - DUMP_LATER[i]
			var case: Transform3D = chambers * _home[n]
			if t < sliding:
				_show(n, true)
				_part[n].transform = Transform3D(case.basis, case.origin + case.basis.z * 0.5 * FALL * maxf(t, 0.0) * maxf(t, 0.0))
			else:
				var out_of := tipped * Transform3D(case.basis, case.origin + case.basis.z * IN_CHAMBER)
				var a := TAU * i / 6.0
				_toss(i, out_of, out_of.basis.z * FALL * sliding * 0.8 + Vector3(cos(a) * 0.14 - 0.12, 0.0, sin(a) * 0.12), Vector3(5.0 * sin(a * 2.0 + 1.0), 2.0, 6.0 * cos(a * 3.0 + 0.5)), t - sliding)
	elif p >= 0.45 and p < 0.6:
		rounds.position = swing.inverse() * (hand - full)


func _hold_break(p: float) -> Transform3D:
	gun_rot = _deg(track(p, [0.0, Vector3.ZERO, 0.09, Vector3(8, 6, -8), 0.17, Vector3(34, 8, -12), 0.3, Vector3(26, 8, -12), 0.46, Vector3(20, 10, -14), 0.6, Vector3(22, 10, -14), 0.72, Vector3(16, 6, -8), 0.78, Vector3(3, 2, -2), 0.84, Vector3(9, 1, -2), 1.0, Vector3.ZERO]))
	gun_pos = track(p, [0.0, Vector3.ZERO, 0.12, Vector3(-0.05, 0.03, 0.03), 0.6, Vector3(-0.06, 0.035, 0.04), 0.78, Vector3(-0.03, 0.02, 0.02), 1.0, Vector3.ZERO])
	if _def.stock_length > 0.0:
		# The breech of a long gun is further off: bring it back and up to look into.
		var near := smoothstep(0.08, 0.26, p) * (1.0 - smoothstep(0.6, 0.8, p))
		gun_pos += Vector3(0.02, 0.02, 0.1) * near
		gun_rot += _deg(Vector3(6, 10, -10)) * near
	else:
		# A short one comes down again, and the shells go in from above.
		var tipped := smoothstep(0.26, 0.42, p) * (1.0 - smoothstep(0.58, 0.74, p))
		gun_rot += _deg(Vector3(-24, 14, -8)) * tipped
		gun_pos += Vector3(0.0, -0.02, 0.0) * tipped
		fist.origin = GRIP_FREE * tipped
	return _held()


## Of two barrels the right one goes off first. With one shell left it is therefore
## the left one's, and stays in there, unless `dry`: then both are empty, and if
## only one more is to be had it goes into the left.
func _break(p: float, dry: bool, count: int) -> void:
	var opened := _hold_break(POPS)
	_hold_break(p)
	var long := _def.stock_length > 0.0
	var upright := Basis.from_euler(gun_rot).inverse()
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
	var arm := upright * Basis.looking_at(-ELBOW_LEFT, Vector3.UP)
	if not long:
		fist = Transform3D(upright, upright * fist.origin)
		seated = breech * Vector3(0.0, 0.0, 0.03) + arm * PALM_SIDE + upright * Vector3(-0.03, -0.085, 0.0)
		ready = seated + breech.basis.z * 0.09
		away = seated + upright * Vector3(-0.2, -0.45, 0.1)
	else:
		# From underneath, so the shells show over the hand.
		seated = breech.origin + Vector3(-0.07, -0.1, 0.06)
		ready = seated + breech.basis.z * 0.09
	hand = track(p, [0.0, _rest, 0.04, with_barrels, 0.14, with_barrels, 0.26, away, 0.36, away, 0.47, ready, 0.57, seated, 0.62, seated + Vector3(-0.03, 0.02, 0.04), 0.7, with_barrels, 0.9, with_barrels, 1.0, _rest])
	hand_rot = track(p, [0.0, _rest_rot, 0.16, _rest_rot, 0.3, _deg(Vector3(48, -40, 0)), 0.46, _deg(FROM_SIDE), 0.6, _deg(FROM_SIDE), 0.72, _rest_rot])
	if not long:
		_reach(arm, smoothstep(0.16, 0.3, p) * (1.0 - smoothstep(0.6, 0.72, p)))
	var shells: Node3D = _part["Mag"]
	var two := _def.mag_size > 1
	var all := dry or not two
	var gone := p >= POPS and p < 0.4
	var carried := hand - seated if p >= 0.4 and p < 0.57 else Vector3.ZERO
	shells.visible = not (gone and all)
	shells.transform = breech.translated(carried) if all else breech
	if not two:
		# What went off is not in the case any more.
		_show("Mag/Rounds", p >= 0.4)
	elif all:
		_show("Mag/Rounds", p < POPS or count > 1)
	else:
		_show("Mag/Rounds", not gone)
		_move("Mag/Rounds", breech.basis.inverse() * carried)
	if gone:
		# Thrown clear over the shooter's hand, each turning over in its own way.
		for i in range(0 if all else 1, _def.mag_size):
			var n := "Case%d" % i
			if _home.has(n):
				var from: Transform3D = opened * breech * chamber.affine_inverse() * _home[n]
				var side := i * 2.0 - 1.0 if two else 0.0
				_toss(i, from, from.basis.z * 1.1 + Vector3(0.3 + side * 0.16, 0.85 + side * 0.1, 0.0), Vector3(9.0 + side * 2.5, side * 2.0, side * 3.0), (p - POPS) * _def.reload_span(count, dry))


# ---------------------------------------------------------------- helpers

func _handle_at() -> Vector3:
	var h: Transform3D = _home.get("Handle", Transform3D(Basis.IDENTITY, Vector3(-0.03, _def.body_size.y * 0.7, -0.1)))
	return h.origin + Vector3(-0.055, -0.012, -0.012)


## Turn the free arm a part of the way from its rest to `arm`.
func _reach(arm: Basis, amount: float) -> void:
	hand_rot = Basis(Quaternion.from_euler(_rest_rot).slerp(arm.get_rotation_quaternion(), amount)).get_euler()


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
