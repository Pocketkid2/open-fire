class_name WeaponDB
extends RefCounted
## Loads every weapon definition in content/weapons/. Files are sorted by name
## so client and server agree on the numeric id of each weapon.

const WEAPON_DIR := "res://content/weapons"

static var defs: Array[WeaponDef] = []
static var primaries: Array[int] = []
static var sidearms: Array[int] = []


static func load_all() -> void:
	if not defs.is_empty():
		return
	var names: Array[String] = []
	var dir := DirAccess.open(WEAPON_DIR)
	if dir == null:
		push_error("WeaponDB: cannot open %s" % WEAPON_DIR)
		return
	for f in dir.get_files():
		# Exported builds list resources as "name.tres.remap".
		var n := f.trim_suffix(".remap")
		if n.ends_with(".tres") and not names.has(n):
			names.append(n)
	names.sort()
	for n in names:
		var def := load("%s/%s" % [WEAPON_DIR, n]) as WeaponDef
		if def == null:
			push_error("WeaponDB: %s is not a WeaponDef" % n)
			continue
		def.id = defs.size()
		defs.append(def)
		if def.slot_type == 0:
			primaries.append(def.id)
		else:
			sidearms.append(def.id)
	if primaries.is_empty() or sidearms.is_empty():
		push_error("WeaponDB: need at least one primary and one sidearm")


static func get_def(id: int) -> WeaponDef:
	return defs[clampi(id, 0, defs.size() - 1)]


static func find(display_name: String) -> int:
	for d in defs:
		if d.display_name == display_name:
			return d.id
	return -1
