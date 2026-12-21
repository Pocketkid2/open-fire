class_name WeaponDef
extends Resource
## One weapon, as data. Every number the simulation, the viewmodel and the
## audio need lives here, so adding or tuning a weapon is editing a .tres file
## in content/weapons/ with no code changes.

@export var display_name := "Weapon"
@export_enum("Primary", "Sidearm") var slot_type := 0

@export_group("Fire")
@export var automatic := true
@export var rpm := 600.0
@export var pellets := 1
@export var mag_size := 30
## Keeps a round in the chamber as well as the magazine. Swapping magazines
## with that round still in place leaves the gun holding mag_size + 1.
@export var chambered := true
@export var reserve := 120
@export var reload_time := 2.2
@export var equip_time := 0.45

@export_group("Ballistics")
@export var damage_near := 30.0
@export var damage_far := 18.0
@export var range_near := 20.0
@export var range_far := 70.0
@export var head_mult := 1.5
@export var legs_mult := 0.85
@export var muzzle_velocity := 600.0
@export var bullet_gravity := 9.8

@export_group("Accuracy")
## Cone half-angles in degrees.
@export var spread_hip := 2.0
@export var spread_ads := 0.12
@export var spread_move := 1.2
@export var spread_air := 3.0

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
@export var body_size := Vector3(0.06, 0.1, 0.42)
@export var barrel_length := 0.3
@export var barrel_radius := 0.014
@export var stock_length := 0.22
@export var mag_dims := Vector3(0.035, 0.16, 0.07)
@export var has_optic := false
@export var color_body := Color(0.17, 0.18, 0.2)
@export var color_accent := Color(0.85, 0.5, 0.2)

@export_group("Sound")
@export var sound_pitch := 1.0
@export var sound_body := 0.5
@export var sound_tail := 0.25

## Assigned by WeaponDB at load.
var id := 0


func shot_interval() -> float:
	return 60.0 / rpm


func damage_at(distance: float) -> float:
	if distance <= range_near:
		return damage_near
	if distance >= range_far:
		return damage_far
	return lerpf(damage_near, damage_far, (distance - range_near) / (range_far - range_near))
