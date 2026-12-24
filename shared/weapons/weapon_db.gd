class_name WeaponDB
extends RefCounted
## Loads every weapon in content/weapons/ and every attachment in
## content/attachments/. Files are sorted by name so client and server agree on
## the numeric id of each weapon and attachment.
##
## A weapon with attachments is the same weapon with some numbers changed.
## get_def(id, mods) returns a copy of the definition with those changes
## already applied, so the simulation, the viewmodel and the audio read one
## WeaponDef and never need to know attachments exist.
##
## `mods` packs the choice for all five slots into 20 bits, 4 per slot:
## sight | barrel << 4 | underbarrel << 8 | ammo << 12 | magazine << 16, where 0
## means nothing fitted.

const WEAPON_DIR := "res://content/weapons"
const ATTACHMENT_DIR := "res://content/attachments"
const MOD_BITS := 4
const MOD_MASK := 15
## Guns are shown in these groups, in this order: heading, then the weapon
## classes in it.
const CATEGORIES: Array = [
	["Assault rifles", [WeaponDef.CLASS_ASSAULT]],
	["SMGs and PDWs", [WeaponDef.CLASS_SMG]],
	["Machine guns", [WeaponDef.CLASS_MACHINE_GUN]],
	["Marksman and sniper rifles", [WeaponDef.CLASS_MARKSMAN, WeaponDef.CLASS_SNIPER]],
	["Pistols", [WeaponDef.CLASS_PISTOL]],
	["Shotguns and launchers", [WeaponDef.CLASS_SHOTGUN, WeaponDef.CLASS_GRENADE]],
]

static var defs: Array[WeaponDef] = []
static var primaries: Array[int] = []
static var sidearms: Array[int] = []
static var melees: Array[int] = []
static var grenades: Array[int] = []
## The melee weapon and the grenade of whoever has not chosen: the first of each.
static var melee_id := -1
static var grenade_id := -1
## Per slot, the attachments for it. Entry 0 is null: nothing fitted.
static var attachments: Array = [[null], [null], [null], [null], [null]]

const MAGAZINE_DRUM := 2 ## AttachmentDef.shape
## A second gun under the first costs spare rounds: as many as go in this many of
## the magazines that are fitted. Two drums would be all there are, so with one of
## those it costs one. What is left is rounded to full magazines, one at the least.
const UNDER_COSTS := 2
const UNDER_COSTS_DRUM := 1

static var _built := {}


static func load_all() -> void:
	if not defs.is_empty():
		return
	for n in _resource_names(ATTACHMENT_DIR):
		var att := load("%s/%s" % [ATTACHMENT_DIR, n]) as AttachmentDef
		if att == null:
			push_error("WeaponDB: %s is not an AttachmentDef" % n)
			continue
		var list: Array = attachments[clampi(att.slot, 0, AttachmentDef.SLOT_COUNT - 1)]
		if list.size() > MOD_MASK:
			push_error("WeaponDB: too many attachments in one slot, skipping %s" % n)
			continue
		att.index = list.size()
		list.append(att)
	for n in _resource_names(WEAPON_DIR):
		var def := load("%s/%s" % [WEAPON_DIR, n]) as WeaponDef
		if def == null:
			push_error("WeaponDB: %s is not a WeaponDef" % n)
			continue
		_add(def)
	# After all the others, so that the files keep their places.
	for def: WeaponDef in defs.duplicate():
		if def.sidearm_reserve >= 0:
			var small := def.duplicate() as WeaponDef
			small.slot_type = 1
			small.reserve = def.sidearm_reserve
			_add(small)
	if primaries.is_empty() or sidearms.is_empty() or melees.is_empty() or grenades.is_empty():
		push_error("WeaponDB: need at least one weapon of every kind")
		return
	melee_id = melees[0]
	grenade_id = grenades[0]


static func _add(def: WeaponDef) -> void:
	def.id = defs.size()
	defs.append(def)
	match def.slot_type:
		0:
			primaries.append(def.id)
		1:
			sidearms.append(def.id)
		WeaponDef.SLOT_MELEE:
			melees.append(def.id)
		WeaponDef.SLOT_GRENADE:
			grenades.append(def.id)


static func _resource_names(path: String) -> Array[String]:
	var names: Array[String] = []
	var dir := DirAccess.open(path)
	if dir == null:
		push_error("WeaponDB: cannot open %s" % path)
		return names
	for f in dir.get_files():
		# Exported builds list resources as "name.tres.remap".
		var n := f.trim_suffix(".remap")
		if n.ends_with(".tres") and not names.has(n):
			names.append(n)
	names.sort()
	return names


## The weapon as it handles with `mods` fitted. Always pass mods that came
## from clean_mods() or from the server.
static func get_def(id: int, mods := 0) -> WeaponDef:
	var base := defs[clampi(id, 0, defs.size() - 1)]
	if mods == 0:
		return base
	var key := base.id | (mods << 8)
	var built: WeaponDef = _built.get(key)
	if built == null:
		built = _build(base, mods)
		_built[key] = built
	return built


## `ids` sorted into CATEGORIES: a list of [heading, ids], without empty ones.
static func by_category(ids: Array[int]) -> Array:
	var out: Array = []
	for each: Array in CATEGORIES:
		var inside := ids.filter(func(id: int) -> bool: return each[1].has(defs[id].weapon_class))
		if not inside.is_empty():
			out.append([each[0], inside])
	return out


## The weapon called that, or -1. One that is both a primary and a sidearm is there
## twice: name the list to look in, or it is the primary.
static func find(display_name: String, among: Array[int] = []) -> int:
	for d in defs:
		if d.display_name == display_name and (among.is_empty() or among.has(d.id)):
			return d.id
	return -1


# ---------------------------------------------------------------- attachments

static func pack(sight: int, barrel: int, grip: int, ammo := 0, magazine := 0) -> int:
	return (sight & MOD_MASK) | ((barrel & MOD_MASK) << MOD_BITS) | ((grip & MOD_MASK) << (MOD_BITS * 2)) | ((ammo & MOD_MASK) << (MOD_BITS * 3)) \
			| ((magazine & MOD_MASK) << (MOD_BITS * 4))


## Index of the attachment chosen for `slot`, 0 for none.
static func mod_index(mods: int, slot: int) -> int:
	return (mods >> (slot * MOD_BITS)) & MOD_MASK


static func with_mod(mods: int, slot: int, index: int) -> int:
	var shift := slot * MOD_BITS
	return (mods & ~(MOD_MASK << shift)) | ((index & MOD_MASK) << shift)


## The attachment at `index` of `slot`, or null for none or out of range.
static func attachment(slot: int, index: int) -> AttachmentDef:
	var list: Array = attachments[slot]
	return list[index] if index > 0 and index < list.size() else null


static func find_attachment(display_name: String) -> AttachmentDef:
	for list: Array in attachments:
		for att: AttachmentDef in list:
			if att != null and att.display_name == display_name:
				return att
	return null


static func fits(def: WeaponDef, att: AttachmentDef) -> bool:
	return (def.attach_slots & (1 << att.slot)) != 0 and (att.classes & (1 << def.weapon_class)) != 0 \
			and (def.stock_length > 0.0 or not att.needs_stock) \
			and (att.slot != AttachmentDef.SLOT_MAGAZINE or def.mag_kind() == WeaponDef.MAG_BOX)


## Every choice for one slot of one weapon, starting with null for none.
static func options(def: WeaponDef, slot: int) -> Array:
	var out: Array = [null]
	for att: AttachmentDef in attachments[slot]:
		if att != null and fits(def, att):
			out.append(att)
	return out


## What `def` has in `slot` when nothing is fitted.
static func standard_name(def: WeaponDef, slot: int) -> String:
	if slot == AttachmentDef.SLOT_AMMO and def.standard_ammo != "":
		return def.standard_ammo
	return AttachmentDef.STANDARD_NAMES[slot]


## `mods` with anything this weapon cannot take removed. The server runs every
## loadout a client sends through this.
static func clean_mods(id: int, mods: int) -> int:
	var def := get_def(id)
	var out := 0
	for slot in AttachmentDef.SLOT_COUNT:
		var att := attachment(slot, mod_index(mods, slot))
		if att != null and fits(def, att):
			out = with_mod(out, slot, att.index)
	return out


## What the weapon comes with before anyone customizes it.
static func default_mods(id: int) -> int:
	var def := get_def(id)
	var out := 0
	for n in def.attach_default:
		var att := find_attachment(n)
		if att != null and fits(def, att):
			out = with_mod(out, att.slot, att.index)
		elif att == null:
			push_warning("WeaponDB: %s lists unknown attachment '%s'" % [def.display_name, n])
	return out


## A plausible random set, for bots: what the weapon comes with, and in each of
## the other slots sometimes something else.
static func random_mods(id: int, rng: RandomNumberGenerator) -> int:
	var def := get_def(id)
	var out := default_mods(id)
	for slot in AttachmentDef.SLOT_COUNT:
		if mod_index(out, slot) != 0 or rng.randf() > 0.45:
			continue
		var choices := options(def, slot)
		var pick: AttachmentDef = choices[rng.randi() % choices.size()]
		# Bots do not get scopes they would have to be good with, never lie down
		# and do not know about switching to a second gun.
		if pick != null and not pick.scope_overlay and pick.lying_recoil == 1.0 and pick.gun == null:
			out = with_mod(out, slot, pick.index)
	return out


## The fitted attachments by name, for display: "Reflex Sight, Suppressor".
static func mods_text(mods: int) -> String:
	var parts: PackedStringArray = []
	for slot in AttachmentDef.SLOT_COUNT:
		var att := attachment(slot, mod_index(mods, slot))
		if att != null:
			parts.append(att.display_name)
	return ", ".join(parts)


static func _build(base: WeaponDef, mods: int) -> WeaponDef:
	var d: WeaponDef = base.duplicate()
	d.id = base.id
	d.mods = mods
	for slot in AttachmentDef.SLOT_COUNT:
		var att := attachment(slot, mod_index(mods, slot))
		if att == null:
			continue
		d.recoil_pitch *= att.recoil_pitch
		d.recoil_yaw *= att.recoil_yaw
		d.kick_up *= att.recoil_pitch
		d.kick_back *= att.recoil_pitch
		d.spread_hip *= att.spread_hip
		d.spread_ads *= att.spread_ads
		d.spread_move *= att.spread_move
		d.spread_wide *= att.spread_wide
		d.spread_tall *= att.spread_tall
		d.ads_time *= att.ads_time
		d.equip_time *= att.equip_time
		d.move_mult *= att.move
		d.muzzle_velocity *= att.velocity
		d.range_near *= att.reach
		d.range_far *= att.reach
		var shell := maxi(roundi(d.pellets * att.pellets), 1)
		d.damage_near *= att.shell_near * d.pellets / shell
		d.damage_far *= att.shell_far * d.pellets / shell
		d.pellets = shell
		d.head_mult *= att.head
		d.mass_mult *= att.mass
		d.area *= att.area
		d.mag_size = maxi(roundi(d.mag_size * att.magazine), 1)
		d.reload_time *= att.reload
		d.lying_recoil *= att.lying_recoil
		d.lying_spread *= att.lying_spread
		if att.ads_zoom != 1.0:
			d.ads_fov = rad_to_deg(atan(tan(deg_to_rad(d.ads_fov * 0.5)) / att.ads_zoom)) * 2.0
		if att.ads_fov > 0.0:
			d.ads_fov = minf(d.ads_fov, att.ads_fov)
		if att.suppressed:
			d.suppressed = true
		match slot:
			AttachmentDef.SLOT_SIGHT:
				d.sight = att
			AttachmentDef.SLOT_BARREL:
				d.barrel = att
			AttachmentDef.SLOT_GRIP:
				d.grip = att
			AttachmentDef.SLOT_AMMO:
				d.ammo = att
			AttachmentDef.SLOT_MAGAZINE:
				d.magazine = att
				match att.shape:
					MAGAZINE_DRUM:
						d.mag_style = WeaponDef.MAG_DRUM
						d.mag_dims.y = 0.125
					_:
						d.mag_dims.y = minf(d.mag_dims.y * 1.32, maxf(d.mag_dims.y, 0.3)) if att.shape == 1 else d.mag_dims.y * 0.74
	if d.grip != null and d.grip.gun != null:
		var drum := d.magazine != null and d.magazine.shape == MAGAZINE_DRUM
		var left := d.reserve - d.mag_size * (UNDER_COSTS_DRUM if drum else UNDER_COSTS)
		d.reserve = maxi(roundi(float(left) / d.mag_size), 1) * d.mag_size
		d.under = _hung_under(d, d.grip.gun)
	return d


## `gun` as it handles under `over`: what it fires is its own, the sights and
## the weight are those of the gun it is on.
static func _hung_under(over: WeaponDef, gun: WeaponDef) -> WeaponDef:
	var d: WeaponDef = gun.duplicate()
	d.id = gun.id
	d.sight = over.sight
	d.ads_time = over.ads_time
	d.ads_fov = over.ads_fov
	d.ads_move_mult = over.ads_move_mult
	d.move_mult = over.move_mult
	d.lying_recoil = over.lying_recoil
	d.lying_spread = over.lying_spread
	return d
