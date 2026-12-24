class_name WeaponDef
extends Resource
## One weapon, as data. Every number the simulation, the viewmodel and the
## audio need lives here, so adding or tuning a weapon is editing a .tres file
## in content/weapons/ with no code changes.

@export var display_name := "Weapon"
## A loadout has one of each, but for what hangs under a gun: that comes as an
## attachment (AttachmentDef.gun).
@export_enum("Primary", "Sidearm", "Melee", "Grenade", "Under a gun") var slot_type := 0
@export_enum("Assault rifle", "SMG", "Marksman rifle", "Sniper rifle", "Shotgun", "Machine gun", "Pistol", "Melee", "Grenade") var weapon_class := 0
## What to call it where that says too little: "Revolver" and not "Pistol".
@export var class_label := ""
## One line for the loadout screen.
@export var summary := ""
## Weapons with the same ammo type can take rounds from each other's drops.
@export var ammo_type := "5.56 mm"
## What its ordinary ammunition is called where others can be chosen instead.
@export var standard_ammo := ""

@export_group("Fire")
@export var automatic := true
## How the next round gets into the chamber. Bolt and pump guns are worked by
## hand after every shot; that is animation and sound, the fire rate is still
## set by rpm.
@export_enum("Self-loading", "Bolt", "Pump") var action := 0
@export var rpm := 600.0
## Rounds one pull of the trigger fires. 3 makes a burst-fire weapon (leave
## `automatic` off): the rounds of a burst leave at `rpm`, and after the last
## one `burst_delay` more seconds pass before the next pull is answered.
@export var burst := 1
@export var burst_delay := 0.0
@export var pellets := 1
@export var mag_size := 30
## Keeps a round in the chamber as well as the magazine. Swapping magazines
## with that round still in place leaves the gun holding mag_size + 1.
@export var chambered := true
@export var reserve := 120
## A primary that is also offered as a sidearm, where it comes with this many spare
## rounds. Below 0 it is not.
@export var sidearm_reserve := -1
## From empty to ready to fire again. A gun loaded round by round is quicker
## the fewer it needs (see `loads_singly`).
@export var reload_time := 2.2
@export var equip_time := 0.45

@export_group("Ballistics")
@export var damage_near := 30.0
@export var damage_far := 18.0
@export var range_near := 20.0
@export var range_far := 70.0
@export var head_mult := 1.5
@export var legs_mult := 0.85
## Metres per second as the bullet leaves the barrel. It keeps that speed and
## falls under bullet_gravity, so a slower bullet both arrives later and lands
## lower. Long guns are fast, pistols and the shotgun slow.
@export var muzzle_velocity := 600.0
## How fast the bullet falls, in m/s². The default is BULLET_GRAVITY: steeper
## than the real 9.8, because on maps a hundred metres long real bullets drop
## a hand's width at most and nobody would ever have to hold over.
@export var bullet_gravity := BULLET_GRAVITY
## What the bullet weighs goes by `ammo_type` (Surface.MASS), and what it gets
## through by that and the speed it still has. This multiplies the mass, for
## ammunition that is something else in the same shell.
@export var mass_mult := 1.0
## How much wider than a bullet it is, as so many times the area. What it goes
## through takes that many times as much of its momentum.
@export var area := 1.0
## Melee weapons: how far from the eye it still hits, in metres.
@export var reach := 0.0
## The space a swing goes through (see MeleeSwing): how many degrees from where it
## starts to where it ends, how many it covers the other way, and how steep it is:
## 0 goes straight across, 90 straight down.
@export var swing_arc := 60.0
@export var swing_thick := 20.0
@export var swing_tilt := 0.0
## Seconds for which it can hit somebody once it lands.
@export var swing_time := 0.1
## Damage multiplier for a melee hit from behind.
@export var back_mult := 1.0
## Seconds from starting a swing to its landing. 0 lands it at once. `rpm` is
## how often one can be started.
@export var windup := 0.0
## Seconds a quick swing takes, with a gun in the other hand, until that gun
## can be used again. A little longer than between swings with it drawn.
@export var quick := 0.7

@export_group("Thrown")
## Grenades, and launchers of them. Seconds from the pin coming out to going off, and how hard it
## is thrown. A grenade's damage_near is dealt within range_near metres of
## the blast and falls away to damage_far at range_far; `reserve` is how many
## are carried. One with a fuse of 0 has none: it only goes off on contact.
@export var fuse := 2.6
@export var throw_speed := 17.0
## Of its speed into a surface, how much comes back out, and of its speed along
## it, how much is left after a bounce.
@export var bounce := 0.4
@export var glide := 0.72
## What going off does. A flash blinds whoever looks at it, in full within
## range_near and not at all from range_far on. Smoke and fire fill a circle of
## range_far metres (see Zone); in a fire damage_near is dealt every
## Zone.BURN_EVERY ticks.
@export_enum("Blast", "Flash", "Smoke", "Fire") var effect := 0
## What it does when it meets something: a wall, a floor or an enemy.
@export_enum("Bounces off", "Goes off", "Sticks") var contact := 0
## Seconds the smoke or the fire is there, or that somebody looking straight at
## a flash sees nothing.
@export var lasts := 0.0

@export_group("Accuracy")
## Cone half-angles in degrees.
@export var spread_hip := 2.0
@export var spread_ads := 0.12
@export var spread_move := 1.2
@export var spread_air := 3.0
## Shape of the cone: 1 and 1 is round. Wider than tall spreads the shots
## sideways. Attachments set these; the angles above are for the round cone.
@export var spread_wide := 1.0
@export var spread_tall := 1.0

@export_group("Handling")
@export var ads_time := 0.2
@export var ads_fov := 55.0
@export var ads_move_mult := 0.7
@export var move_mult := 1.0

@export_group("Recoil")
## Camera kick per shot, degrees.
@export var recoil_pitch := 0.7
@export var recoil_yaw := 0.3
## How fast the camera settles back, higher is snappier.
@export var recoil_recover := 9.0
## Viewmodel kick, metres back and degrees up.
@export var kick_back := 0.05
@export var kick_up := 2.0

@export_group("Model")
## Parametric placeholder model, in metres. Replace with model_scene later.
@export var model_scene: PackedScene
## The same with far fewer triangles, for guns in other players' hands and on
## the ground. Without one they get model_scene.
@export var model_scene_plain: PackedScene
@export var body_size := Vector3(0.06, 0.1, 0.42)
@export var barrel_length := 0.3
@export var barrel_radius := 0.014
@export var stock_length := 0.22
@export var mag_dims := Vector3(0.035, 0.16, 0.07)
## Auto picks a box, or a tube under the barrel when the magazine is long and
## flat. It also decides how the gun is reloaded: a box, belt box or drum is
## swapped, a tube takes one shell at a time, a cylinder swings out and a
## break-action hinges open.
@export_enum("Auto", "Box", "Tube", "Drum", "Cylinder", "Break-action", "Belt box") var mag_style := 0
## Degrees a box magazine bends forward along its length.
@export var mag_curve := 0.0
@export_enum("Fixed", "Adjustable", "Skeleton", "Thumbhole", "Wire") var stock_style := 0
@export_enum("Slotted", "Smooth", "Vented") var guard_style := 0
@export_enum("Flat top", "Stepped", "Boxy", "Slab pistol") var receiver_style := 0
@export var color_body := Color(0.17, 0.18, 0.2)
@export var color_accent := Color(0.85, 0.5, 0.2)
## Grip, stock and handguard. Left see-through they are a darker shade of the body.
@export var color_furniture := Color(0, 0, 0, 0)
@export var wooden := false
## Melee weapons: what kind it is, which is also how it is swung.
@export_enum("Knife", "Hook", "Spike", "Machete", "Hatchet", "Hammer") var blade := 0
## Grenades: the shape of the body.
@export_enum("Round", "Egg", "Puck", "Can", "Ball", "Bottle", "Shell") var casing := 0

@export_group("Sound")
## Which recorded gunshots to use, if any exist: "rifle" plays the takes of
## "shot_rifle" in assets/audio/sfx/. Without recordings the shot is
## synthesized from the three numbers below.
@export var sound_set := ""
@export var sound_pitch := 1.0
@export var sound_body := 0.5
@export var sound_tail := 0.25

@export_group("Attachments")
## Which slots this weapon has at all.
@export_flags("Sight", "Barrel", "Underbarrel", "Ammo", "Magazine") var attach_slots := 23
## Names of the attachments it comes with before the player chooses, and what
## bots carry.
@export var attach_default: PackedStringArray = []

## Gravity on bullets unless a weapon says otherwise: two and a half times real.
const BULLET_GRAVITY := 24.5
const CLASS_NAMES: Array[String] = ["Assault rifle", "SMG", "Marksman rifle", "Sniper rifle", "Shotgun", "Machine gun", "Pistol", "Melee", "Grenade"]
const CLASS_ASSAULT := 0
const CLASS_SMG := 1
const CLASS_MARKSMAN := 2
const CLASS_SNIPER := 3
const CLASS_SHOTGUN := 4
const CLASS_MACHINE_GUN := 5
const CLASS_PISTOL := 6
const CLASS_GRENADE := 8
const SLOT_MELEE := 2
const SLOT_GRENADE := 3
const SLOT_UNDER := 4
const ACTION_BOLT := 1
const ACTION_PUMP := 2
const MAG_BOX := 1
const MAG_TUBE := 2
const MAG_DRUM := 3
const MAG_CYLINDER := 4
const MAG_BREAK := 5
const MAG_BELT := 6
## Loading round by round, as parts of `reload_time`: the hand goes for the first
## round, they go in one after the other, and the gun is taken in hand again,
## with one more part to put a round in the chamber if that was empty.
const LOAD_REACH := 0.1
const LOAD_CLOSE := 0.08
const LOAD_CHAMBER := 0.2
## How far through its own time a round is in the gun, and counts.
const LOAD_IN := 0.66
## What a reload that fills only one of two barrels takes of the full time.
const LOAD_ONE := 0.8
const EFFECT_BLAST := 0
const EFFECT_FLASH := 1
const EFFECT_SMOKE := 2
const EFFECT_FIRE := 3
const CONTACT_BOUNCES := 0
const CONTACT_GOES_OFF := 1
const CONTACT_STICKS := 2
const ARM_REACH := 1.0
const BLADE_KNIFE := 0
const BLADE_HOOK := 1
const BLADE_SPIKE := 2
const BLADE_MACHETE := 3
const BLADE_HATCHET := 4
const BLADE_HAMMER := 5
const CASING_ROUND := 0
const CASING_EGG := 1
const CASING_PUCK := 2
const CASING_CAN := 3
const CASING_BALL := 4
const CASING_BOTTLE := 5
const CASING_SHELL := 6

## Assigned by WeaponDB at load.
var id := 0
## Set on the copies WeaponDB.get_def() hands out for a weapon with attachments:
## the packed attachment choice and the attachments themselves.
var mods := 0
var sight: AttachmentDef
var barrel: AttachmentDef
var grip: AttachmentDef
var ammo: AttachmentDef
var magazine: AttachmentDef
## The gun under this one, or null: aimed and carried as this one is.
var under: WeaponDef
var suppressed := false
## What is left of the kick and of the spread while lying down, on top of what
## lying down does by itself.
var lying_recoil := 1.0
var lying_spread := 1.0


## The kind of magazine, with "auto" worked out.
func mag_kind() -> int:
	if mag_style != 0:
		return mag_style
	return MAG_TUBE if mag_dims.z > mag_dims.y * 2.0 else MAG_BOX


## Loaded by hand, one round at a time. Every round counts from the moment it
## is in, and pulling the trigger ends the reload there and fires (see WeaponSim).
## So does every gun with a tube.
func loads_singly() -> bool:
	return mag_kind() == MAG_TUBE


## The time one round takes to go in, for a gun loaded round by round.
func load_each() -> float:
	return reload_time * (1.0 - LOAD_REACH - LOAD_CHAMBER) / mag_size


## The end of such a reload, after the last round.
func load_close(from_empty: bool) -> float:
	return reload_time * (LOAD_CHAMBER if from_empty else LOAD_CLOSE)


## How long a reload takes that puts in `count` rounds. The count only matters
## to a gun loaded round by round, and to a double barrel.
func reload_span(count: int, from_empty: bool) -> float:
	if not loads_singly():
		return reload_time * (LOAD_ONE if mag_kind() == MAG_BREAK and count > 0 and count < mag_size else 1.0)
	return reload_time * LOAD_REACH + load_each() * count + load_close(from_empty)


## In kilograms. The pellets of a shell share what is in it.
func bullet_mass() -> float:
	return Surface.MASS.get(ammo_type, 0.0) * mass_mult * 0.001 / maxi(pellets, 1)


## Of one bullet or pellet as it leaves the barrel, in N s.
func momentum() -> float:
	return bullet_mass() * muzzle_velocity


## What counts for getting through things: its momentum on the area of a bullet.
func punch() -> float:
	return momentum() / area


func shot_interval() -> float:
	return 60.0 / rpm


## How far a melee weapon stands out from the hand, in metres. Its size follows
## its reach: an arm's length of that is the arm, half of the rest is the weapon,
## and the other half is extra, to make it easier to hit with.
func tool_length() -> float:
	return (reach - ARM_REACH) * 0.5


## Half the angle a swing covers from side to side, in radians.
func swing_across() -> float:
	var tilt := deg_to_rad(swing_tilt)
	return deg_to_rad(Vector2(swing_arc * cos(tilt), swing_thick * sin(tilt)).length() * 0.5)


func is_melee() -> bool:
	return slot_type == SLOT_MELEE


func is_grenade() -> bool:
	return slot_type == SLOT_GRENADE


## A gun that fires grenades, whether it is carried as one or hangs under another.
func launches() -> bool:
	return weapon_class == CLASS_GRENADE and slot_type != SLOT_GRENADE


## Empties come out of the side as it is fired or worked. The others keep them in
## until they are loaded again.
func throws_cases() -> bool:
	return not is_melee() and not is_grenade() and not launches() and not mag_kind() in [MAG_BREAK, MAG_CYLINDER]


## Goes off with a bang that can hurt somebody.
func is_explosive() -> bool:
	return (is_grenade() or launches()) and effect == EFFECT_BLAST


## Without a fuse this is how long one can be in the air, so that one that has
## left the map is not looked after for ever.
func fuse_ticks() -> int:
	return roundi((fuse if has_fuse() else 20.0) * NetConfig.TICK_RATE)


func has_fuse() -> bool:
	return fuse > 0.0


## Seconds from one pull of the trigger to when the next is answered.
func cycle_time() -> float:
	return shot_interval() * maxi(burst, 1) + (burst_delay if burst > 1 else 0.0)


## Rounds a minute with the trigger worked as fast as the gun allows.
func sustained_rpm() -> float:
	return 60.0 * maxi(burst, 1) / cycle_time()


## A shotgun shell that holds one solid projectile, not a spread of them.
func is_slug() -> bool:
	return weapon_class == CLASS_SHOTGUN and pellets == 1


## Rounds the gun and its reserve hold between them at most.
func max_rounds() -> int:
	return mag_size + reserve


## How it fires, in a word short enough for a label.
func fire_mode() -> String:
	if action == ACTION_BOLT:
		return "BOLT"
	if action == ACTION_PUMP:
		return "PUMP"
	if burst > 1:
		return "BURST"
	if mag_size == 1:
		return "SINGLE"
	return "AUTO" if automatic else "SEMI"


## The same said in full.
func fire_mode_text() -> String:
	match fire_mode():
		"BOLT":
			return "Bolt action: one shot, then the bolt has to be worked."
		"PUMP":
			return "Pump action: one shot, then the fore-end has to be worked."
		"BURST":
			return "Burst: %d rounds for every pull of the trigger." % burst
		"AUTO":
			return "Automatic: keeps firing for as long as you hold the trigger."
		"SINGLE":
			return "Single shot: it has to be loaded again after every one."
	return "Semi-automatic: one shot for every pull of the trigger."


func class_name_text() -> String:
	if class_label != "":
		return class_label
	return CLASS_NAMES[clampi(weapon_class, 0, CLASS_NAMES.size() - 1)]


## How far below the line of the barrel a bullet is after flying `distance`
## metres. Matches what Projectile.advance() adds up tick by tick.
func drop_at(distance: float) -> float:
	return fall(distance, maxf(muzzle_velocity, 1.0), bullet_gravity)


## The same for any bullet, from its speed.
static func fall(distance: float, speed: float, gravity := BULLET_GRAVITY) -> float:
	var t := distance / speed
	return 0.5 * gravity * t * (t + 1.0 / NetConfig.TICK_RATE)


func flight_time(distance: float) -> float:
	return distance / maxf(muzzle_velocity, 1.0)


func damage_at(distance: float) -> float:
	if distance <= range_near:
		return damage_near
	if distance >= range_far:
		return damage_far
	return lerpf(damage_near, damage_far, (distance - range_near) / (range_far - range_near))
