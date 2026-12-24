class_name AttachmentDef
extends Resource
## One weapon attachment, as data: which slot it goes in, which classes of
## weapon take it, what it changes and what it looks like. Add one by dropping
## a .tres file in content/attachments/. Special ammunition is one too: it is
## chosen, stored and sent like any other, and only changes different numbers.
##
## Every stat is a multiplier on the weapon's own number, so 1.0 means "no
## change" and an attachment reads as a short list of trade-offs.

const SLOT_SIGHT := 0
const SLOT_BARREL := 1
const SLOT_GRIP := 2
const SLOT_AMMO := 3
const SLOT_MAGAZINE := 4
const SLOT_COUNT := 5
const SLOT_NAMES: Array[String] = ["Sight", "Barrel", "Underbarrel", "Ammo", "Magazine"]
## What the empty choice in each slot is called. For ammo a weapon can have its
## own name for it (WeaponDef.standard_ammo).
const STANDARD_NAMES: Array[String] = ["Iron sights", "Standard barrel", "Nothing", "Standard rounds", "Standard magazine"]

@export var display_name := "Attachment"
@export_enum("Sight", "Barrel", "Underbarrel", "Ammo", "Magazine") var slot := 0
## One line for the loadout screen.
@export var summary := ""
## Weapon classes this fits; the bits follow WeaponDef.weapon_class.
@export_flags("Assault rifle", "SMG", "Marksman rifle", "Sniper rifle", "Shotgun", "Machine gun", "Pistol") var classes := 127
## Only for guns with a stock, whatever their class.
@export var needs_stock := false

@export_group("Stats")
@export var recoil_pitch := 1.0
@export var recoil_yaw := 1.0
@export var spread_hip := 1.0
@export var spread_ads := 1.0
@export var spread_move := 1.0
## Shape of the pattern: how much wider and how much taller the cone is.
## A duckbill choke flattens it (wide 1.5, tall 0.5).
@export var spread_wide := 1.0
@export var spread_tall := 1.0
@export var ads_time := 1.0
@export var equip_time := 1.0
@export var move := 1.0
@export var velocity := 1.0
## Scales both ends of the damage falloff range.
@export var reach := 1.0
## Field of view when aiming, in degrees at the default 80 degree view.
## 0 keeps the weapon's own.
@export var ads_fov := 0.0
## How much more than the weapon itself it magnifies. With both, it is
## whichever comes out stronger.
@export var ads_zoom := 1.0
## Quieter shot, no muzzle flash, and bots hear it from much closer.
@export var suppressed := false
## Rounds in the magazine, and the time it takes to change it. Magazines only go
## on guns that are loaded with one (WeaponDef.MAG_BOX).
@export var magazine := 1.0
@export var reload := 1.0
## Kick and spread while lying down, for what only helps there: a bipod.
@export var lying_recoil := 1.0
@export var lying_spread := 1.0
## A second gun that hangs under the first and is fired in place of it (one with
## slot_type "Under a gun"). It costs the first one spare rounds:
## see WeaponDB.UNDER_COSTS.
@export var gun: WeaponDef

@export_group("Ammunition")
## How many pellets the shell holds, as a multiple of the weapon's own. 0 is
## one solid projectile in place of all of them.
@export var pellets := 1.0
## Damage of the whole shell up close and at the far end of its range, as
## multiples of the weapon's own. The pellets share it between them.
@export var shell_near := 1.0
@export var shell_far := 1.0
## Multiplier on the weapon's own headshot multiplier.
@export var head := 1.0
## Multiplier on what the shot in the shell weighs, and with that on what it gets
## through (see Surface).
@export var mass := 1.0
## Multiplier on how wide it is (WeaponDef.area). The wider, the sooner it is stopped.
@export var area := 1.0

@export_group("Model")
## How GunBuilder draws it. Sights: 0 reflex, 1 holo, 2 scope, 3 micro
## dot, 4 ring and post, 5 tube, 6 prism. Barrels: 0 suppressor, 1 compensator, 2 brake, 3 long barrel, 4 choke tube,
## 5 duckbill. Underbarrel: 0 vertical grip, 1 angled, 2 stubby, 3 bipod, 4 grenade launcher,
## 5 shotgun.
## Magazines: 0 shorter, 1 longer, 2 drum.
@export var shape := 0
## Sights: tube length for scopes. Barrels: length added to the gun.
@export var length := 0.1
## Scopes black out everything outside the lens while aiming.
@export var scope_overlay := false
## Lines under the centre of a scope showing where a bullet is after each
## drop_step metres. They are drawn for a bullet of this speed (m/s) whatever
## rifle the scope is on. 0 leaves them out.
@export var drop_speed := 0.0
@export var drop_step := 100.0
@export var drop_lines := 4
## Length of the nearest line and of the furthest, as shares of the radius of
## the lens. The ones between are evenly spaced from one to the other.
@export var drop_first := 0.5
@export var drop_last := 0.1
## Ammunition: the colour of the shells.
@export var color := Color(0.62, 0.12, 0.09)

## Position within its slot, assigned by WeaponDB at load. 0 is "none".
var index := 0


## The drop lines, nearest first: x is how far below the centre one is, as the
## tangent of the angle, and y is its length as a share of the lens's radius.
func drop_marks() -> PackedVector2Array:
	var marks := PackedVector2Array()
	if drop_speed <= 0.0:
		return marks
	for i in drop_lines:
		var distance := drop_step * (i + 1)
		var along := float(i) / maxf(drop_lines - 1, 1.0)
		marks.append(Vector2(WeaponDef.fall(distance, drop_speed) / distance, lerpf(drop_first, drop_last, along)))
	return marks
