extends "res://tests/run_tests.gd"
## Writes docs/WALLBANG.md. See tools/wallbang.sh.

const PATH := "res://docs/WALLBANG.md"
## The rounds in the wide table, from the least momentum to the most:
## [head of the column, gun, attachment].
const ROUNDS := [
	["buckshot pellet", "Bramble Shotgun", ""],
	["9 mm", "Pocket Nine", ""],
	["slug", "Bramble Shotgun", "Slugs"],
	["5.56 mm", "Kestrel Carbine", ""],
	["7.62 mm", "Rook Rifle", ""],
	["7.62 mm, long barrel", "Harrier Sniper Rifle", ""],
	["12.7 mm", "Condor Heavy Rifle", ""],
]

var _said: Array[String] = []
var _out: Array[String] = []


## Every check of the tests goes into the document as well.
func check(cond: bool, what: String) -> void:
	super(cond, what)
	_said.append("- %s%s" % ["" if cond else "**FAILED:** ", what])


func _run() -> void:
	for i in 4:
		await physics_frame
	await _test_penetration()
	var odd := CmdArgs.get_string("toughness", "")
	for entry in Surface.use(odd):
		print("'%s' is not <material>:<number>" % entry)
	_how()
	_numbers()
	_guns()
	await _things()
	_out.append("## The tests\n")
	_out.append("`tools/wallbang.sh` and `tools/test.sh` run these. The numbers in them are what the server worked out, not what was typed in.\n")
	_out.append_array(_said)
	var text := "\n".join(_out) + "\n"
	print("\n%d passed, %d failed" % [_passed, _failed])
	if odd != "":
		print("\n", text)
	else:
		var file := FileAccess.open(PATH, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		print("Wrote ", PATH.trim_prefix("res://"))
	quit(_failed)


func _row(cells: Array) -> void:
	_out.append("| %s |" % " | ".join(cells.map(func(c: Variant) -> String: return str(c))))


## Numbers go to the right, except in the columns in `left`.
func _head(cells: Array, left := [0]) -> void:
	_row(cells)
	_row(range(cells.size()).map(func(i: int) -> String: return "---" if left.has(i) else "--:"))


func _how() -> void:
	_out.append("""# Shooting through things

This page is written by `tools/wallbang.sh`. Run it again after changing a number.

## How it works

```
momentum (N s) = mass of the bullet (kg) x its speed (m/s)
cost (N s)     = toughness of the material (N s per cm) x how much of it is in the way (cm) x area of the bullet
```

- A bullet with more momentum than something costs goes through and flies on with the rest. With less, it is stuck.
- Its mass stays the same, so its speed drops by the share of momentum it lost. Its damage drops by the same share.
- The area is 1 for every bullet and pellet, and 5 for a slug. That is so much wider that everything takes five times as much from it, and it slows down that much sooner.
- What counts is the way through: a wall hit at 45 degrees is 1.4 times as thick.
- Things that touch are paid for together. A gap ends one and starts the next, so a bullet can go through several walls while it has momentum left.
- Hollow things cost only their two sides: a crate is two boards, a car two sheets of metal, and its engine a solid block.
- Glass always breaks, even from a pellet that gets stuck in it.
- The ground has no other side, so nothing gets through it.
- Nothing slows a bullet in the air. How far it has flown changes its damage, not what it goes through.
""")


func _numbers() -> void:
	_out.append("""## The numbers to change

All of them are in [`shared/sim/surface.gd`](../shared/sim/surface.gd), except the muzzle velocities, which are in `content/weapons/`, and the area of a slug, which is in `content/attachments/ammo_20_slugs.tres`. A gun can load heavier bullets than others of its ammunition (`mass_mult`), as the Locust does.

**Toughness**: the momentum one centimetre takes.
""")
	_head(["Material", "N s per cm", "What it is in the game"], [0, 2])
	var what := ["walls, floors, thick pillars, road blocks", "stairs, thin pillars, sheds, containers, vehicles, machines", "crates, railings, benches, poles, furniture, tree trunks", "windows", "grass, sand, earth, tiles, sandbags: the same as concrete", "leaves, hedges, hay: the same as wood, but there is little of it", "a player: between wood and concrete", "carpets and carpeted floors: the same as wood"]
	for m in Surface.NAMES.size():
		_row([Surface.NAMES[m], "%.2f" % Surface.toughness[m], what[m]])
	_out.append("\n**Bullet weight**, by ammunition. For a shell it is all the shot in it, which the pellets share.\n")
	_head(["Ammunition", "Grams"])
	for kind: String in Surface.MASS:
		_row([kind, "%.1f" % Surface.MASS[kind]])
	_out.append("""
**Trying other numbers** without changing a file:

```sh
tools/server.sh --toughness=wood:0.2,metal:1        # a server with these; players need nothing
tools/play.sh --map=range --bots=0                  # the Range, alone
tools/wallbang.sh --toughness=wood:0.2,metal:1      # this page with these, printed
```

The Range has a wall of every material in every thickness, and one of everything that stands about on the maps, each with a sign. After each shot there, a panel says what the bullet went through, what each thing took and what damage it had left. `--shot-report` shows that panel on every map.
""")


func _depth(m: int, momentum: float) -> String:
	var cm := Surface.depth(m, momentum) * 100.0
	return "%.1f" % cm if cm < 100.0 else "%.0f" % cm


func _guns() -> void:
	_out.append("## Every gun\n")
	_out.append("How many centimetres of each material stop its bullet, hit straight on. At half of that it has half its damage left. A player is 74 cm through the chest and 45 cm through the head.\n")
	_head(["Gun", "Grams", "m/s", "N s", "Area", "Concrete", "Metal", "Wood", "Glass", "Players"])
	var rows := []
	for id: int in WeaponDB.primaries + WeaponDB.sidearms:
		var gun := WeaponDB.get_def(id)
		if gun.launches():
			continue
		for att: AttachmentDef in WeaponDB.options(gun, AttachmentDef.SLOT_AMMO):
			var d := gun if att == null else WeaponDB.get_def(id, WeaponDB.with_mod(0, att.slot, att.index))
			var name := gun.display_name + ("" if att == null else ", %s" % att.display_name.to_lower())
			rows.append([d.punch(), ["%s%s" % [name, " (each of %d)" % d.pellets if d.pellets > 1 else ""], "%.1f" % (d.bullet_mass() * 1000.0), "%.0f" % d.muzzle_velocity, "%.2f" % d.momentum(), "%.0f" % d.area,
					_depth(Surface.CONCRETE, d.punch()), _depth(Surface.METAL, d.punch()), _depth(Surface.WOOD, d.punch()), _depth(Surface.GLASS, d.punch()), _depth(Surface.BODY, d.punch())]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r: Array in rows:
		_row(r[1])
	_out.append("")


## Fire one bullet nothing can stop at each thing on the Range, and see what it lost.
func _things() -> void:
	_out.append("## Everything on the Range\n")
	_out.append("Measured by firing at each of them. The columns on the right are the damage left behind it, for one bullet; \"-\" is stuck. Over them is what each has to get through things with: its momentum over its area.\n")
	var srv := GameServer.new()
	srv.port = 27941
	srv.map_name = "range"
	srv.fill = 0
	var world := SubViewport.new() # to itself: the tests have been in the other one
	world.own_world_3d = true
	root.add_child(world)
	world.add_child(srv)
	srv.set_physics_process(false)
	for i in 3:
		await physics_frame
	var defs := ROUNDS.map(func(r: Array) -> WeaponDef:
		var id := WeaponDB.find(r[1])
		if r[2] == "":
			return WeaponDB.get_def(id)
		var att := WeaponDB.find_attachment(r[2])
		return WeaponDB.get_def(id, WeaponDB.with_mod(0, att.slot, att.index)))
	_head(["What", "Goes through", "N s"] + range(ROUNDS.size()).map(func(i: int) -> String: return "%s (%.1f)" % [ROUNDS[i][0], defs[i].punch()]), [0, 1])
	for target: Array in srv.map.targets:
		var b := Projectile.new()
		b.pos = target[1]
		b.vel = target[2] * 480.0 # 8 metres in one tick
		b.gravity = 0.0
		b.mass = 1000.0
		b.report = []
		b.advance(1.0 / 60.0)
		while srv._hit_next(b):
			pass
		var parts := {}
		var cost := 0.0
		for m: Array in b.report:
			if m[3] == INF and cost > 0.0:
				break # the ground under it
			cost += m[3]
			parts[m[0]] = parts.get(m[0], 0.0) + m[3]
		var words := parts.keys().map(func(m: int) -> String: return "%s of %s" % [ShotReport.length(parts[m] / (Surface.toughness[m] * 100.0)), Surface.NAMES[m]])
		_row([target[0], " + ".join(words) if cost < INF else "no other side", "%.2f" % cost if cost < INF else "-"] + defs.map(func(d: WeaponDef) -> String:
			return "%.0f %%" % ((1.0 - cost / d.punch()) * 100.0) if cost < d.punch() else "-"))
	srv.map.restore_glass()
	world.queue_free()
	_out.append("")
