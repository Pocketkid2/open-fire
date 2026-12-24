class_name GunBuilder
extends RefCounted
## Builds every gun from the numbers in its WeaponDef, with whatever
## attachments that definition carries. The gun points down -Z with its origin
## at the grip.
##
## The shapes are side views: a receiver, a stock, a grip and a magazine are
## outlines given a width (see GunMesh). Everything that does not move is one
## mesh and each moving part is another, so a gun costs about five draw calls
## however much detail it has. Meshes are built once per weapon and shared.
##
## Every gun comes twice: in full for your own hands, and plain, with about a
## quarter of the triangles, for everybody else's and for the ground. Both are the
## same drawing with the same parts in the same places; see GunMesh.
##
## The contract the viewmodel and the player figure animate against, which a
## hand-made model_scene has to provide too:
##   nodes  "Mag"      the magazine, a revolver's cylinder, or the shells in
##                     the hand of a gun loaded one at a time. Its origin is
##                     where it goes in. "Mag/Rounds" are the cartridges, on
##                     guns where they come and go by themselves, the shell
##                     in the right one of two barrels, and on your own gun what
##                     shows of the rounds in a magazine, so that an empty one is.
##          "Muzzle"   where the shot comes out
##          and any of these that the gun has:
##          "Handle"   the charging handle, on the left; pulled back
##          "Slide"    a pistol's slide; moves back with each shot
##          "Pump"     a fore-end worked by hand
##          "Bolt"     a bolt handle on the right; turned up and pulled back
##          "Cover"    a feed cover hinged at its front edge
##          "Bipod"    its legs, folded back; pose_bipod() puts them down
##          "UnderBarrel", "UnderRound", "UnderPump", "UnderMuzzle"  the same of a
##                     launcher or a shotgun under it: the barrel slides
##                     forward to load, and the round is for the hand
##          "Barrels"  the front half of a gun that breaks open, at its hinge,
##                     with its front sight and any choke on it
##          "Barrels/Ladder"  a launcher's sight, lying flat; pose_ladder()
##                     stands it up
##          "Port"     where the empties of any other gun leave it, on the
##                     right; "UnderPort" on one under a gun
##          "Case0" and up  the empties of a gun that opens up to be loaded, one
##                     by one where they come out, hidden until they do
##   meta   "sight_height"  where the eye lines up when aiming
##          "sight_z"       where along the gun the sight nearest to the eye is
##          "support"       where the other hand holds on
##          "slide_travel"  how far a Slide goes back

const BRASS := Color(0.78, 0.58, 0.26)
const COPPER := Color(0.66, 0.36, 0.2)
## What is left of a round: how thick, how long, and whether it narrows to a neck.
## The little ones are a quarter or so bigger than they really are, to be seen at all.
const CASES := {
	"4.6 mm": [0.0056, 0.04, true], "5.56 mm": [0.0062, 0.05, true], "7.62 mm": [0.0072, 0.056, true], "12.7 mm": [0.0102, 0.099, true],
	"9 mm": [0.0066, 0.026, false], ".50": [0.008, 0.038, false], "12 gauge": [0.0098, 0.056, false],
}
const CASE_SHINE := 0.12 ## brass catches the light, whichever way it turns
const SLAB := 3 ## WeaponDef.receiver_style of the big pistol
const RING := 4 ## AttachmentDef.shape of a sight that replaces the iron ones
const BIPOD := 3 ## and of what goes under the barrel without being held
const LAUNCHER := 4 ## and of a whole second gun down there
const SHOTGUN := 5
const CHAMBER := 0.0059 ## radius of a hole in a revolver's cylinder
const CHAMBERS_AT := 0.62 ## and how far out they are, as a share of its own
const LADDER_HIGH := 0.064 ## metres from a launcher's barrel to the line of sight
const LADDER_AT := 0.3 ## and how far along the barrel the ladder stands
const BIPOD_STANDS := 0.17 ## metres its legs reach down before they slide out
const DOT := Color(1.0, 0.1, 0.06)
const DOT_SIZE := 0.004 ## how large the dot of a sight looks: metres across, for each metre from the eye
const OPTIC_SIZE := 1.1 ## optics are fitted this much larger than life
const OPTIC_Z := -0.085 ## where the middle of one goes on a gun with a stock
const EYEPIECE_Z := 0.07 ## and how far back the end of a scope comes
## How far behind its middle the mount of each optic reaches, by shape. A
## scope's goes by its length.
const OPTIC_FEET := {0: 0.036, 1: 0.0525, 3: 0.015, 5: 0.015, 6: 0.0375}
const HOLE := GunMesh.HOLE
const PIN_AT := Vector3(-0.013, 0.058, 0.0) ## where the pin sits in a grenade
const RAG_AT := Vector3(-0.012, 0.128, 0.0) ## and where a bottle is lit
const SHELL_RED := Color(0.62, 0.12, 0.09)

static var _bodies := {}
static var _fitted := {}
static var _materials := {}
static var _spent := {}
static var _flame: CylinderMesh
static var _plain := false ## what is being built right now


static func build(def: WeaponDef, plain := false) -> Node3D:
	var made: PackedScene = def.model_scene_plain if plain and def.model_scene_plain != null else def.model_scene
	if made != null:
		var custom := made.instantiate() as Node3D
		if custom != null:
			return custom
	if def.is_melee():
		return _blade(def)
	if def.slot_type == WeaponDef.SLOT_GRENADE:
		return grenade(def, true)
	_plain = plain
	var body: Dictionary = _body_of(def)
	var fit: Dictionary = _fittings(def, body)
	_plain = false
	var gun := Node3D.new()
	gun.name = "Gun"
	if body.mesh != null:
		_show(gun, "Body", body.mesh)
	for part: Dictionary in body.parts:
		var node := _show(gun, part.name, part.mesh)
		node.position = part.at
		node.rotation = part.get("turned", Vector3.ZERO)
		node.visible = part.get("shown", true)
		if part.has("rounds"):
			_show(node, "Rounds", part.rounds)
	var empties: Array = [] if plain else body.get("cases", []) + fit.hung.get("cases", [])
	for i in empties.size():
		var node := _show(gun, "Case%d" % i, empties[i].mesh)
		node.position = empties[i].at
		node.visible = false
	if not fit.mesh.get_surface_count() == 0:
		_show(gun, "Fittings", fit.mesh)
	if fit.ahead != null:
		# What sits on the end of barrels that hinge goes down with them.
		var barrels: Node3D = gun.get_node(NodePath(body.muzzle_on))
		_show(barrels, "Ahead", fit.ahead).position = -barrels.position
	if fit.sights != null:
		var holder: Node3D = gun.get_node(NodePath(body.sights_on))
		var sights := _show(holder, "Ladder" if body.has("ladder") else "Sights", fit.sights)
		sights.position = body.get("ladder", Vector3.ZERO) - holder.position
		pose_ladder(gun, 0.0)
	if not fit.bipod.is_empty():
		var legs := Node3D.new()
		legs.name = "Bipod"
		legs.position = fit.bipod.at
		gun.add_child(legs)
		for x: float in [-1.0, 1.0]:
			_show(legs, "Leg", fit.bipod.leg).position.x = x * 0.016
		pose_bipod(gun, 0.0)
	for part: Dictionary in fit.hung.get("parts", []):
		var node := _show(gun, part.name, part.mesh)
		node.position = part.at
		node.visible = part.get("shown", true)
	var ends := {"Muzzle": fit.muzzle}
	if body.has("port"):
		ends["Port"] = body.port
	if fit.hung.has("muzzle"):
		ends["UnderMuzzle"] = fit.hung.muzzle
	if fit.hung.has("port"):
		ends["UnderPort"] = fit.hung.port
	for end: String in ends:
		var muzzle := Marker3D.new()
		muzzle.name = end
		muzzle.position = ends[end]
		gun.add_child(muzzle)
	gun.set_meta("sight_height", fit.sight_height)
	gun.set_meta("sight_z", fit.sight_z)
	gun.set_meta("support", fit.support)
	gun.set_meta("slide_travel", body.get("slide_travel", 0.0))
	return gun


## The parts of `def` that are the same whatever is fitted to it. Built the
## first time they are asked for; ask early to have them ready. (The magazine
## and the shells in the hand are part of this, so each kind has its own.)
static func _body_of(def: WeaponDef) -> Dictionary:
	var key := "%d|%s|%d|%d|%d" % [def.id, def.display_name, def.ammo.index if def.ammo != null else 0, def.magazine.index if def.magazine != null else 0, int(_plain)]
	if not _bodies.has(key):
		match def.mag_kind():
			WeaponDef.MAG_CYLINDER:
				_bodies[key] = _revolver(def)
			WeaponDef.MAG_BREAK:
				_bodies[key] = _break_action(def)
			WeaponDef.MAG_TUBE:
				_bodies[key] = _pump_gun(def)
			_:
				_bodies[key] = _long_gun(def) if def.stock_length > 0.0 else _slab_pistol(def) if def.receiver_style == SLAB else _pistol(def)
		# On a plain gun what is fitted goes into the same mesh.
		_bodies[key].mesh = null if _plain else _bodies[key].shape.commit()
	return _bodies[key]


static func _show(parent: Node3D, node_name: String, mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	parent.add_child(mi)
	return mi


static func _furniture(def: WeaponDef) -> Color:
	return def.color_furniture if def.color_furniture.a > 0.0 else def.color_body.darkened(0.3)


static func _finish(def: WeaponDef) -> Vector2:
	return GunMesh.WOOD if def.wooden else GunMesh.POLYMER


# ---------------------------------------------------------------- rifles, SMGs and machine guns

static func _long_gun(def: WeaponDef) -> Dictionary:
	var m := GunMesh.new(_plain)
	var parts: Array = []
	var w := def.body_size.x
	var h := def.body_size.y
	var front := -(def.body_size.z - 0.09)
	var metal := def.color_body
	var dark := metal.darkened(0.45)
	var fur := _furniture(def)
	var finish := _finish(def)
	var bolt_gun := def.action == WeaponDef.ACTION_BOLT
	var belt := def.mag_kind() == WeaponDef.MAG_BELT
	var mag := def.mag_dims
	var mag_z := front * 0.42
	var half_well := mag.z * 0.5 + 0.007
	var sights_on := "."

	# --- receiver
	if bolt_gun:
		# A round action lying in a stock that runs on past it as the fore-end.
		m.paint(metal, GunMesh.STEEL)
		m.rod(Vector3(0.0, h * 0.66, 0.075), Vector3(0.0, h * 0.66, front), h * 0.27, 12)
		m.paint(fur, finish)
		m.side([Vector2(0.085, h * 0.12), Vector2(0.085, h * 0.55), Vector2(front - 0.01, h * 0.58), Vector2(front - 0.01, h * 0.1),
				Vector2(mag_z - half_well - 0.02, h * 0.02), Vector2(mag_z - half_well, -0.012), Vector2(mag_z + half_well, -0.012),
				Vector2(mag_z + half_well + 0.01, h * 0.06)], w * 0.86, 0.007)
	else:
		m.paint(metal, GunMesh.METAL)
		match def.receiver_style:
			1: # stepped: tall over the action, lower in front
				m.side([Vector2(0.088, h * 0.44), Vector2(0.088, h * 0.76), Vector2(0.055, h * 0.92), Vector2(front * 0.6, h * 0.92),
						Vector2(front * 0.68, h * 0.84), Vector2(front, h * 0.84), Vector2(front, h * 0.42)], w * 0.86, 0.005)
				m.box(Vector3(0.0, h * 0.89, front * 0.8), Vector3(0.02, h * 0.1, -front * 0.4))
			2: # boxy: one straight-sided housing
				m.side([Vector2(0.09, h * 0.4), Vector2(0.09, h * 0.86), Vector2(0.078, h * 0.93), Vector2(front + 0.012, h * 0.93),
						Vector2(front, h * 0.82), Vector2(front, h * 0.36)], w * 0.94, 0.006)
			_:
				if belt:
					m.side([Vector2(0.088, h * 0.4), Vector2(0.088, h * 0.8), Vector2(0.07, h * 0.86), Vector2(0.035, h * 0.86), Vector2(0.03, h * 0.7),
							Vector2(front, h * 0.7), Vector2(front, h * 0.3)], w * 0.92, 0.005)
				else:
					m.side([Vector2(0.088, h * 0.44), Vector2(0.088, h * 0.84), Vector2(0.074, h * 0.93), Vector2(front + 0.008, h * 0.93),
							Vector2(front, h * 0.87), Vector2(front, h * 0.42)], w * 0.82, 0.005)
		# The lower half: grip housing, trigger bay and the well the magazine goes into.
		m.paint(metal.darkened(0.12), GunMesh.METAL)
		m.side([Vector2(0.082, h * 0.5), Vector2(0.082, h * 0.24), Vector2(0.055, h * 0.04), Vector2(mag_z + half_well + 0.012, h * 0.04),
				Vector2(mag_z + half_well, -0.02), Vector2(mag_z - half_well, -0.026), Vector2(mag_z - half_well - 0.01, h * 0.16),
				Vector2(front + 0.018, h * 0.28), Vector2(front + 0.018, h * 0.5)], w * 0.74, 0.004)

	# --- the opening spent cases leave by, on the right
	var port_z := front * 0.34
	var right := w * (0.47 if def.receiver_style == 2 or belt else 0.41)
	if bolt_gun:
		m.paint(HOLE, GunMesh.POLYMER)
		m.box(Vector3(h * 0.17, h * 0.8, port_z), Vector3(h * 0.14, h * 0.2, 0.085), 0.0, Vector3(0.0, 0.0, deg_to_rad(-42.0)))
	else:
		m.paint(HOLE, GunMesh.POLYMER)
		m.box(Vector3(right, h * 0.69, port_z), Vector3(0.0022, h * 0.2, 0.072))
		m.paint(Color(0.5, 0.51, 0.53), GunMesh.STEEL)
		m.box(Vector3(right, h * 0.69, port_z + 0.012), Vector3(0.0034, h * 0.13, 0.044))
		m.paint(metal.darkened(0.2), GunMesh.METAL)
		m.box(Vector3(right, h * 0.55, port_z), Vector3(0.006, 0.006, 0.08), 0.002) # its cover, open
		m.side([Vector2(port_z + 0.04, h * 0.6), Vector2(port_z + 0.058, h * 0.62), Vector2(port_z + 0.04, h * 0.8)], 0.012, 0.002, right - 0.002)

	# --- pins, selector and trigger
	m.paint(dark, GunMesh.STEEL)
	for at: Vector2 in [Vector2(0.062, 0.34), Vector2(-0.03, 0.26), Vector2(front + 0.035, 0.38)]:
		m.rod(Vector3(-w * 0.39, h * at.y, at.x), Vector3(w * 0.39, h * at.y, at.x), 0.0036, 8)
	m.paint(def.color_accent, GunMesh.POLYMER)
	m.box(Vector3(-w * 0.38, h * 0.33, 0.022), Vector3(0.006, 0.006, 0.02), 0.001, Vector3(0.5, 0.0, 0.0))
	_trigger(m, def, mag_z + half_well if not bolt_gun else mag_z + half_well + 0.012, dark)
	if def.stock_style != 3 and not (bolt_gun and def.stock_style == 0):
		m.paint(fur, finish)
		m.side(_grip_outline(h), w * 0.62, 0.007)

	# --- barrel, gas block and handguard
	var barrel_y := h * 0.62
	var len := def.barrel_length
	var guard := 0.0
	m.paint(dark, GunMesh.STEEL)
	m.rod(Vector3(0.0, barrel_y, front + 0.01), Vector3(0.0, barrel_y, front - len), def.barrel_radius * (1.15 if bolt_gun else 1.0), 10, def.barrel_radius)
	if len > 0.2:
		guard = len * (0.5 if bolt_gun else 0.62)
	elif len > 0.0:
		guard = len * 0.6
	if bolt_gun:
		m.paint(fur, finish)
		m.side([Vector2(front - 0.008, h * 0.1), Vector2(front - 0.008, h * 0.58), Vector2(front - guard + 0.02, h * 0.52), Vector2(front - guard, h * 0.42),
				Vector2(front - guard + 0.012, h * 0.2)], w * 0.8, 0.008)
	else:
		_guard(m, def, front, guard, barrel_y, dark)
		if len > 0.2:
			m.paint(dark, GunMesh.STEEL)
			m.box(Vector3(0.0, barrel_y + 0.005, front - guard - 0.014), Vector3(def.barrel_radius * 2.5, def.barrel_radius * 3.4, 0.026), 0.003)

	# --- rail along the top
	m.paint(dark, GunMesh.METAL)
	var rail_back := 0.03 if belt else 0.066
	var rail_front := front * 0.7 if belt else (front * 0.92 if bolt_gun or def.receiver_style == 1 else front - (guard if def.guard_style == 0 else 0.0))
	var top := GunMesh.new(_plain) if belt else m
	if belt:
		top.paint(dark, GunMesh.METAL)
	_rail(top, h, rail_back, rail_front)
	if belt:
		# The feed cover carries the rail and everything on it.
		var hinge := Vector3(0.0, h * 0.72, front * 0.74)
		top.paint(metal, GunMesh.METAL)
		top.side([Vector2(0.034, h * 0.71), Vector2(0.03, h * 0.93), Vector2(front * 0.68, h * 0.93), Vector2(front * 0.74, h * 0.72)], w * 0.9, 0.005)
		parts.append({"name": "Cover", "mesh": top.moved(-hinge).commit(), "at": hinge})
		sights_on = "Cover"
		m.paint(HOLE, GunMesh.POLYMER)
		m.box(Vector3(0.0, h * 0.702, mag_z), Vector3(w * 0.7, 0.002, 0.075))

	_stock(m, def, h, w, fur, finish, dark)

	# --- charging handle or bolt
	if bolt_gun:
		var bolt := GunMesh.new(_plain)
		bolt.paint(Color(0.62, 0.63, 0.66), GunMesh.STEEL)
		bolt.rod(Vector3(0.0, 0.0, 0.035), Vector3(0.0, 0.0, -0.06), h * 0.17, 10)
		bolt.rod(Vector3(h * 0.1, 0.0, 0.0), Vector3(h * 0.27 + 0.034, -0.024, 0.008), 0.0055, 8)
		bolt.paint(dark, GunMesh.POLYMER)
		bolt.rod(Vector3(h * 0.27 + 0.026, -0.019, 0.006), Vector3(h * 0.27 + 0.05, -0.036, 0.012), 0.0115, 10, 0.0095)
		parts.append({"name": "Bolt", "mesh": bolt.commit(), "at": Vector3(0.0, h * 0.66, 0.036)})
	else:
		var left := -w * (0.47 if def.receiver_style == 2 or belt else 0.41)
		var hy := h * (0.6 if belt else 0.79)
		m.paint(HOLE, GunMesh.POLYMER)
		m.box(Vector3(left, hy, front * 0.42), Vector3(0.002, 0.006, 0.105))
		var handle := GunMesh.new(_plain)
		handle.paint(dark, GunMesh.STEEL)
		handle.rod(Vector3(0.004, 0.0, 0.0), Vector3(-0.021, 0.0, 0.004), 0.0046, 8)
		handle.rod(Vector3(-0.016, 0.0, 0.003), Vector3(-0.027, 0.0, 0.005), 0.0066, 8)
		parts.append({"name": "Handle", "mesh": handle.commit(), "at": Vector3(left, hy, front * 0.42 - 0.045)})

	# --- magazine
	var held := GunMesh.new(_plain)
	var rounds := GunMesh.new(_plain)
	match def.mag_kind():
		WeaponDef.MAG_DRUM:
			_drum(held, mag, fur.darkened(0.2), def.color_accent)
			_top_round(rounds, mag, 0.026)
		WeaponDef.MAG_BELT:
			_belt_box(held, mag, fur, def.color_accent)
			_belt(held if _plain else rounds, mag, w, h)
		_:
			_box_mag(held, mag, def.mag_curve, dark if bolt_gun or def.wooden else fur.darkened(0.25), def.color_accent)
			if def.weapon_class == WeaponDef.CLASS_SHOTGUN:
				_shell(rounds, Vector3(0.0, 0.021, mag.z * 0.42), Vector3(0.0, 0.021, -mag.z * 0.42), 0.0098, _shell_color(def))
			else:
				_top_round(rounds, mag)
	var tilt := 0.0 if def.mag_kind() != WeaponDef.MAG_BOX or bolt_gun else deg_to_rad(5.0)
	parts.append(_loaded({"name": "Mag", "mesh": held.commit(), "at": Vector3(0.0, -0.004 if def.mag_kind() == WeaponDef.MAG_BOX else -0.016, mag_z), "turned": Vector3(tilt, 0.0, 0.0)}, rounds))

	# Where a fore-grip hangs from.
	var under := 0.0
	if guard > 0.0:
		under = barrel_y - minf(h * 0.24, w * 0.44) + 0.002 if def.guard_style == 2 else h * 0.24
	return {"shape": m, "parts": parts, "sights_on": sights_on, "rail_back": rail_back, "guard": guard, "front": front, "barrel_y": barrel_y, "under": under,
			"port": Vector3(h * 0.24, h * 0.88, port_z) if bolt_gun else Vector3(right + 0.006, h * 0.69, port_z),
			"support": Vector3(-0.012, h * 0.1, front - len * 0.22)}


static func _grip_outline(h: float) -> Array:
	return [Vector2(-0.013, h * 0.1), Vector2(0.056, h * 0.1), Vector2(0.056, 0.0), Vector2(0.067, -0.04), Vector2(0.083, -0.098),
			Vector2(0.079, -0.106), Vector2(0.041, -0.112), Vector2(0.026, -0.072), Vector2(0.018, -0.045), Vector2(0.004, -0.02), Vector2(-0.012, -0.008)]


## Trigger, and the guard round it from the grip to `reach`.
static func _trigger(m: GunMesh, def: WeaponDef, reach: float, dark: Color) -> void:
	var fore := minf(reach, -0.045)
	m.paint(dark, GunMesh.METAL)
	m.strip([Vector2(0.004, -0.026), Vector2(-0.012, -0.036), Vector2(fore + 0.014, -0.036), Vector2(fore, -0.022), Vector2(fore, 0.006)], 0.013, 0.0036)
	m.paint(Color(0.42, 0.43, 0.45), GunMesh.STEEL)
	m.strip([Vector2(-0.026, 0.008), Vector2(-0.024, -0.008), Vector2(-0.028, -0.02), Vector2(-0.034, -0.026)], 0.0065, 0.0046)


static func _rail(m: GunMesh, h: float, back: float, front: float) -> void:
	var tooth := 0.0125
	if _plain:
		m.box(Vector3(0.0, h * 0.965, (back + front) * 0.5), Vector3(0.019, h * 0.07, back - front))
		return
	m.box(Vector3(0.0, h * 0.955, (back + front) * 0.5), Vector3(0.0155, h * 0.06, back - front))
	var n := int((back - front) / tooth)
	for i in n:
		var z := back - (i + 0.5) * tooth
		m.along([Vector2(-0.0085, h - 0.0045), Vector2(-0.0108, h - 0.002), Vector2(-0.0085, h), Vector2(0.0085, h), Vector2(0.0108, h - 0.002), Vector2(0.0085, h - 0.0045)],
				z + 0.0034, z - 0.0034)


static func _guard(m: GunMesh, def: WeaponDef, front: float, length: float, y: float, dark: Color) -> void:
	if length <= 0.0:
		return
	var w := def.body_size.x
	var h := def.body_size.y
	var fur := _furniture(def)
	var end := front - length
	match def.guard_style:
		1: # smooth: a rounded wooden or moulded fore-end, slimmer towards the muzzle
			m.paint(fur, _finish(def))
			m.side([Vector2(front + 0.002, h * 0.2), Vector2(front + 0.002, h * 0.8), Vector2(front - 0.02, h * 0.88), Vector2(end + 0.01, h * 0.84),
					Vector2(end, h * 0.76), Vector2(end, h * 0.4), Vector2(end + 0.02, h * 0.3)], w * 0.86, 0.01)
			m.paint(HOLE, GunMesh.POLYMER)
			for i in 3:
				m.box(Vector3(0.0, h * 0.68, front - length * (0.3 + 0.2 * i)), Vector3(w * 0.868, h * 0.07, length * 0.11))
		2: # vented: a round steel jacket with holes down it
			var r := minf(h * 0.24, w * 0.44)
			m.paint(dark.lightened(0.05), GunMesh.STEEL)
			m.rod(Vector3(0.0, y, front + 0.002), Vector3(0.0, y, end), r, 12)
			m.paint(HOLE, GunMesh.POLYMER)
			var n := maxi(int(length / 0.036), 2)
			for i in n:
				var z := front - length * (i + 0.5) / n
				for a: float in [0.0, 60.0, 120.0]:
					m.box(Vector3(0.0, y, z), Vector3(r * 2.02, r * 0.42, length / n * 0.5), 0.0, Vector3(0.0, 0.0, deg_to_rad(a)))
		_: # slotted: eight-sided with cooling slots, and the rail runs on along it
			m.paint(fur, _finish(def))
			var x := w * 0.45
			var lo := h * 0.24
			var hi := h * 0.92
			m.along([Vector2(-x, lo + 0.016), Vector2(-x + 0.012, lo), Vector2(x - 0.012, lo), Vector2(x, lo + 0.016), Vector2(x, hi - 0.018), Vector2(x - 0.014, hi),
					Vector2(-x + 0.014, hi), Vector2(-x, hi - 0.018)], front + 0.002, end, 0.003)
			m.paint(HOLE, GunMesh.POLYMER)
			var n := maxi(int(length / 0.042), 2)
			for i in n:
				var z := front - length * (i + 0.5) / n
				m.box(Vector3(0.0, h * 0.58, z), Vector3(x * 2.0 + 0.0012, h * 0.13, length / n * 0.66))
				m.box(Vector3(0.0, lo, z), Vector3(w * 0.3, 0.0012, length / n * 0.6))


static func _stock(m: GunMesh, def: WeaponDef, h: float, w: float, fur: Color, finish: Vector2, dark: Color) -> void:
	var s := def.stock_length
	if s <= 0.0:
		return
	var end := 0.09 + s
	var pad := Color(0.07, 0.07, 0.075)
	match def.stock_style:
		1: # adjustable: a sleeve that slides on a tube
			m.paint(dark, GunMesh.METAL)
			m.rod(Vector3(0.0, h * 0.62, 0.08), Vector3(0.0, h * 0.62, 0.09 + s * 0.8), 0.0145, 12)
			m.rod(Vector3(0.0, h * 0.62, 0.086), Vector3(0.0, h * 0.62, 0.098), 0.02, 12)
			m.paint(fur, finish)
			m.side([Vector2(0.09 + s * 0.3, h * 0.42), Vector2(0.09 + s * 0.3, h * 0.8), Vector2(0.09 + s * 0.36, h * 0.88), Vector2(end - 0.012, h * 0.88), Vector2(end - 0.012, -h * 0.34),
					Vector2(end - 0.05, -h * 0.34), Vector2(0.09 + s * 0.62, h * 0.18)], w * 0.64, 0.006)
			m.paint(HOLE, GunMesh.POLYMER)
			m.side([Vector2(end - 0.034, h * 0.28), Vector2(end - 0.034, -h * 0.12), Vector2(end - 0.046, -h * 0.12), Vector2(end - 0.085, h * 0.28)], w * 0.645)
		2: # skeleton: a frame with nothing in the middle
			m.paint(fur, finish)
			m.side([Vector2(0.084, h * 0.5), Vector2(0.084, h * 0.8), Vector2(end - 0.012, h * 0.92), Vector2(end - 0.012, h * 0.66)], w * 0.56, 0.006)
			m.side([Vector2(0.084, h * 0.2), Vector2(0.084, h * 0.5), Vector2(end - 0.012, -h * 0.12), Vector2(end - 0.012, -h * 0.36)], w * 0.4, 0.005)
			m.side([Vector2(end - 0.034, -h * 0.36), Vector2(end - 0.034, h * 0.9), Vector2(end - 0.01, h * 0.9), Vector2(end - 0.01, -h * 0.36)], w * 0.6, 0.005)
			m.side([Vector2(0.09 + s * 0.34, h * 0.86), Vector2(0.09 + s * 0.38, h * 1.08), Vector2(0.09 + s * 0.78, h * 1.12), Vector2(0.09 + s * 0.82, h * 0.9)], w * 0.5, 0.007)
		3: # thumbhole: the grip is part of the stock
			m.paint(fur, finish)
			m.side([Vector2(0.03, h * 0.12), Vector2(0.03, h * 0.6), Vector2(0.12, h * 0.68), Vector2(0.09 + s * 0.4, h * 0.94), Vector2(end - 0.012, h * 0.94), Vector2(end - 0.012, h * 0.3),
					Vector2(0.09 + s * 0.46, h * 0.12)], w * 0.7, 0.009)
			m.side([Vector2(-0.012, h * 0.12), Vector2(0.056, h * 0.14), Vector2(0.066, -0.03), Vector2(0.09, -0.085), Vector2(0.082, -0.102), Vector2(0.046, -0.104), Vector2(0.026, -0.065), Vector2(0.006, -0.022)], w * 0.66, 0.009)
			m.side([Vector2(0.076, -0.082), Vector2(0.082, -0.103), Vector2(0.09 + s * 0.5, -h * 0.55), Vector2(end - 0.012, -h * 0.5), Vector2(end - 0.012, h * 0.34), Vector2(0.09 + s * 0.52, h * 0.2), Vector2(0.09 + s * 0.36, -h * 0.3)], w * 0.62, 0.008)
		4: # wire: two bars and a plate
			m.paint(dark, GunMesh.STEEL)
			for x: float in [-1.0, 1.0]:
				m.rod(Vector3(x * w * 0.3, h * 0.68, 0.075), Vector3(x * w * 0.3, h * 0.72, end - 0.006), 0.0045, 8)
				m.rod(Vector3(x * w * 0.3, h * 0.72, end - 0.008), Vector3(x * w * 0.3, -h * 0.2, end - 0.008), 0.0045, 8)
			m.box(Vector3(0.0, h * 0.62, 0.085), Vector3(w * 0.8, h * 0.4, 0.016), 0.003)
			m.box(Vector3(0.0, h * 0.72, end - 0.03), Vector3(w * 0.6, 0.006, 0.012))
		_ when def.action == WeaponDef.ACTION_BOLT: # one piece of wood from fore-end to butt
			m.paint(fur, finish)
			m.side([Vector2(-0.02, h * 0.06), Vector2(-0.012, -0.004), Vector2(0.008, -0.032), Vector2(0.034, -0.058), Vector2(0.062, -0.064), Vector2(0.095, -0.046), Vector2(0.15, -0.03),
					Vector2(end - 0.012, -h * 0.72), Vector2(end - 0.012, h * 0.72), Vector2(0.09 + s * 0.42, h * 0.8), Vector2(0.09 + s * 0.22, h * 0.6), Vector2(0.1, h * 0.38),
					Vector2(0.06, h * 0.56), Vector2(-0.02, h * 0.5)], w * 0.78, 0.01)
		_: # fixed
			m.paint(fur, finish)
			m.side([Vector2(0.084, h * 0.16), Vector2(0.084, h * 0.78), Vector2(0.09 + s * 0.3, h * 0.84), Vector2(end - 0.012, h * 0.86), Vector2(end - 0.012, -h * 0.42),
					Vector2(end - 0.04, -h * 0.42), Vector2(0.09 + s * 0.34, h * 0.1)], w * 0.68, 0.008)
	m.paint(pad, GunMesh.POLYMER)
	var low := -h * (0.24 if def.stock_style == 4 else (0.52 if def.stock_style == 3 else 0.44))
	var high := h * 0.95
	if def.stock_style == 0 and def.action == WeaponDef.ACTION_BOLT:
		low = -h * 0.74
		high = h * 0.74
	m.side([Vector2(end - 0.013, low), Vector2(end - 0.013, high), Vector2(end + 0.004, high - 0.002), Vector2(end + 0.007, (low + high) * 0.5), Vector2(end + 0.004, low + 0.004)], w * 0.7, 0.004)


## The clamp a bipod hangs from goes into `m`. Returns where that is and one leg,
## lying back along the fore-end.
static func _bipod(m: GunMesh, def: WeaponDef, front: float, guard: float, y: float, dark: Color) -> Dictionary:
	var at := Vector3(0.0, y - def.barrel_radius - 0.008, front - guard - 0.03)
	m.paint(dark, GunMesh.STEEL)
	m.box(at, Vector3(0.036, 0.016, 0.02), 0.003)
	var length := clampf(guard, 0.13, 0.19)
	var leg := GunMesh.new(_plain)
	leg.paint(dark, GunMesh.STEEL)
	leg.rod(Vector3.ZERO, Vector3(0.0, -0.022, length), 0.0048, 8)
	leg.box(Vector3(0.0, -0.023, length), Vector3(0.012, 0.012, 0.022), 0.003)
	return {"leg": leg.commit(), "at": at + Vector3(0.0, -0.004, 0.0)}


## Swings the legs of `gun`'s bipod, if it has one: 0 is folded, 1 is down. They
## slide out as far as it takes to stand on something `height` metres below.
static func pose_bipod(gun: Node3D, down: float, height := 0.3) -> void:
	var legs := gun.get_node_or_null("Bipod") as Node3D
	if legs == null:
		return
	legs.rotation.x = 1.45 * down
	for i in mini(legs.get_child_count(), 2):
		var leg := legs.get_child(i) as Node3D
		leg.rotation.y = lerpf(0.05, 0.34, down) * (1.0 if i == 1 else -1.0)
		leg.scale.z = lerpf(1.0, clampf(height / BIPOD_STANDS, 1.0, 2.4), down)


## The ladder on a launcher: lying along the barrel at 0, up to look through at 1.
static func pose_ladder(gun: Node3D, up: float) -> void:
	var ladder := gun.get_node_or_null("Barrels/Ladder") as Node3D
	if ladder != null:
		ladder.rotation.x = -PI * 0.5 * (1.0 - up)


# ---------------------------------------------------------------- magazines

## `part` with what shows of the rounds in it, which nobody can make out in the hands
## of others.
static func _loaded(part: Dictionary, rounds: GunMesh) -> Dictionary:
	if not _plain:
		part.rounds = rounds.commit()
	return part


## The uppermost cartridge in a magazine of that size, `up` metres over its origin.
static func _top_round(m: GunMesh, size: Vector3, up := 0.021) -> void:
	_cartridge(m, Vector3(0.0, up, 0.0), size.z * 0.84, minf(size.x * 0.17, 0.0062))


## A box magazine hanging from its origin, bent forward by `curve` degrees, open at
## the top.
static func _box_mag(m: GunMesh, size: Vector3, curve: float, color: Color, accent: Color) -> void:
	var segs := 6 if curve != 0.0 else 1
	var at := Vector2(0.0, 0.018)
	var fore: Array = []
	var aft: Array = []
	var rib_a: Array = []
	var rib_b: Array = []
	var angle := 0.0
	var step := (size.y + 0.018) / segs
	for i in segs + 1:
		var across := Vector2(-cos(angle), sin(angle))
		fore.append(at + across * size.z * 0.5)
		aft.push_front(at - across * size.z * 0.5)
		rib_a.append(at + across * size.z * 0.12)
		rib_b.push_front(at - across * size.z * 0.2)
		if i < segs:
			angle += deg_to_rad(curve) / segs
			at += Vector2(-sin(angle), -cos(angle)) * step
	m.paint(color, GunMesh.POLYMER)
	m.side(fore + aft, size.x, 0.003)
	if not _plain:
		m.paint(color.lightened(0.06), GunMesh.POLYMER)
		m.side(rib_a + rib_b, size.x + 0.0022, 0.001)
	m.paint(color.darkened(0.25), GunMesh.POLYMER)
	m.box(Vector3(0.0, at.y, at.x), Vector3(size.x + 0.005, 0.013, size.z + 0.007), 0.002, Vector3(angle, 0.0, 0.0))
	m.paint(accent, GunMesh.POLYMER)
	var band := at + Vector2(sin(angle), cos(angle)) * 0.014
	m.box(Vector3(0.0, band.y, band.x), Vector3(size.x + 0.0026, 0.006, size.z + 0.0012), 0.0, Vector3(angle, 0.0, 0.0))
	if not _plain:
		m.paint(HOLE, GunMesh.POLYMER)
		m.box(Vector3(0.0, 0.018, 0.0), Vector3(size.x * 0.56, 0.0012, size.z * 0.86))


## One round lying along the gun, its case centred a little behind `at`.
static func _cartridge(m: GunMesh, at: Vector3, length: float, r: float) -> void:
	var back := at + Vector3(0.0, 0.0, length * 0.5)
	var neck := back - Vector3(0.0, 0.0, length * 0.66)
	m.paint(BRASS, GunMesh.BRASS)
	m.rod(back, neck, r, 8)
	m.paint(COPPER, GunMesh.BRASS)
	m.rod(neck, at - Vector3(0.0, 0.0, length * 0.5), r * 0.8, 8, r * 0.15)


static func _shell_color(def: WeaponDef) -> Color:
	return def.ammo.color if def.ammo != null else SHELL_RED


static func _shell(m: GunMesh, a: Vector3, b: Vector3, r: float, color: Color) -> void:
	var split := a.lerp(b, 0.28)
	m.paint(BRASS, GunMesh.BRASS)
	m.rod(a, split, r * 1.04, 10)
	m.rod(a, a.lerp(b, 0.03), r * 1.16, 10)
	m.paint(color, GunMesh.POLYMER)
	m.rod(split, b, r, 10)


## What `def` throws out for every round it fires, or null.
static func spent_case(def: WeaponDef) -> Mesh:
	if not def.throws_cases() or not CASES.has(def.ammo_type):
		return null
	var color := _shell_color(def) if def.weapon_class == WeaponDef.CLASS_SHOTGUN else BRASS
	var key := "%s|%s" % [def.ammo_type, color.to_html()]
	if not _spent.has(key):
		var c: Array = CASES[def.ammo_type]
		_spent[key] = _empty(c[0], c[1], color, c[2])
	return _spent[key]


## An empty case with its middle at the origin, open at the front: a shotgun
## shell, or in brass from end to end what a grenade or a pistol round leaves, or
## a rifle's, which narrows to a neck.
static func _empty(r: float, length: float, color := BRASS, necked := false) -> Mesh:
	var m := GunMesh.new(_plain)
	var back := Vector3(0.0, 0.0, length * 0.5)
	if color == BRASS:
		m.paint(BRASS, GunMesh.BRASS, CASE_SHINE)
		m.rod(back, back * -0.4 if necked else -back, r, 10)
		m.rod(back, back * 0.88, r * 1.1, 10)
		if necked:
			m.rod(back * -0.4, back * -0.62, r, 10, r * 0.64)
			m.rod(back * -0.62, -back, r * 0.64, 10)
	else:
		_shell(m, back, -back, r, color)
	m.paint(HOLE, GunMesh.POLYMER)
	m.rod(-back * 0.98, -back * 1.01, r * (0.5 if necked else 0.84), 10)
	return m.commit()


## A drum as tall as `size` says. The rounds go round in it lying along the gun,
## so it faces forwards and back, and is about as thick as one of them is long.
static func _drum(m: GunMesh, size: Vector3, color: Color, accent: Color) -> void:
	var r := size.y * 0.5
	var c := Vector3(0.0, -r - 0.012, 0.0)
	var thick := maxf(size.z * 0.46, 0.027)
	m.paint(color, GunMesh.METAL)
	m.box(Vector3(0.0, -0.004, 0.0), Vector3(size.x, 0.054, size.z), 0.003)
	m.rod(c - Vector3(0.0, 0.0, thick), c + Vector3(0.0, 0.0, thick), r, 18)
	for s: float in [-1.0, 1.0]:
		var face := c + Vector3(0.0, 0.0, s * thick)
		m.paint(color.lightened(0.07), GunMesh.METAL)
		m.rod(face, face + Vector3(0.0, 0.0, s * 0.004), r * 0.84, 18)
		m.paint(accent, GunMesh.POLYMER)
		m.rod(face, face + Vector3(0.0, 0.0, s * 0.007), r * 0.2, 10)
	if not _plain:
		m.paint(HOLE, GunMesh.POLYMER)
		m.box(Vector3(0.0, 0.023, 0.0), Vector3(size.x * 0.56, 0.0012, size.z * 0.86))


## The box that belted rounds come in, slung under the gun.
static func _belt_box(m: GunMesh, size: Vector3, color: Color, accent: Color) -> void:
	m.paint(color, GunMesh.POLYMER)
	m.side([Vector2(-size.z * 0.5, 0.0), Vector2(size.z * 0.5, 0.0), Vector2(size.z * 0.5, -size.y), Vector2(-size.z * 0.44, -size.y), Vector2(-size.z * 0.5, -size.y * 0.8)], size.x, 0.006, -size.x * 0.12)
	m.paint(color.darkened(0.25), GunMesh.POLYMER)
	m.box(Vector3(-size.x * 0.12, -0.012, 0.0), Vector3(size.x + 0.006, 0.02, size.z + 0.006), 0.004)
	for i in 2:
		m.box(Vector3(-size.x * 0.12, -size.y * (0.45 + 0.25 * i), 0.0), Vector3(size.x + 0.003, 0.008, size.z * 0.8), 0.001)
	m.paint(accent, GunMesh.POLYMER)
	m.box(Vector3(-size.x * 0.62, -size.y * 0.55, 0.0), Vector3(0.0024, 0.022, 0.034))


## The rounds, side by side, up out of the box and over into the feed.
static func _belt(m: GunMesh, size: Vector3, w: float, h: float) -> void:
	var path := [Vector2(-size.x * 0.52, 0.002), Vector2(-w * 0.66, h * 0.2), Vector2(-w * 0.66, h * 0.42), Vector2(-w * 0.62, h * 0.64), Vector2(-w * 0.45, h * 0.8), Vector2(-w * 0.24, h * 0.85), Vector2(-w * 0.02, h * 0.855)]
	if _plain:
		m.paint(BRASS, GunMesh.BRASS)
		for i in range(0, path.size() - 1, 2):
			var side: Vector2 = (path[i + 2] - path[i]).normalized().orthogonal() * 0.0048
			m.along([path[i] - side, path[i] + side, path[i + 2] + side, path[i + 2] - side], 0.026, -0.026)
		return
	for i in path.size() - 1:
		for k in 2:
			var p: Vector2 = path[i].lerp(path[i + 1], k * 0.5)
			_cartridge(m, Vector3(p.x, p.y, 0.0), 0.052, 0.0048)


# ---------------------------------------------------------------- shotguns

static func _pump_gun(def: WeaponDef) -> Dictionary:
	var m := GunMesh.new(_plain)
	var w := def.body_size.x
	var h := def.body_size.y
	var front := -(def.body_size.z - 0.09)
	var metal := def.color_body
	var dark := metal.darkened(0.45)
	var fur := _furniture(def)
	var barrel_y := h * 0.66
	var r := def.barrel_radius
	m.paint(metal, GunMesh.STEEL)
	m.side([Vector2(0.09, h * 0.2), Vector2(0.09, h * 0.7), Vector2(0.05, h * 0.93), Vector2(front + 0.02, h * 0.95), Vector2(front, h * 0.88), Vector2(front, h * 0.02),
			Vector2(front + 0.05, -0.004), Vector2(-0.05, -0.004), Vector2(0.04, h * 0.05)], w * 0.78, 0.008)
	# A flat along the top for the sights to stand on.
	m.paint(dark, GunMesh.METAL)
	m.box(Vector3(0.0, h * 0.965, (0.032 + front * 0.8) * 0.5), Vector3(0.018, h * 0.07, 0.032 - front * 0.8), 0.001)
	# Where shells go in underneath and come out on the right.
	m.paint(HOLE, GunMesh.POLYMER)
	m.box(Vector3(0.0, -0.0036, front * 0.62), Vector3(w * 0.42, 0.003, 0.085))
	m.box(Vector3(w * 0.39, h * 0.64, front * 0.5), Vector3(0.002, h * 0.24, 0.082))
	m.paint(Color(0.55, 0.56, 0.58), GunMesh.STEEL)
	m.box(Vector3(w * 0.39, h * 0.64, front * 0.5 + 0.01), Vector3(0.003, h * 0.17, 0.056))
	m.paint(dark, GunMesh.STEEL)
	for at: Vector2 in [Vector2(-0.02, 0.2), Vector2(front * 0.55, 0.2)]:
		m.rod(Vector3(-w * 0.4, h * at.y, at.x), Vector3(w * 0.4, h * at.y, at.x), 0.004, 8)
	_trigger(m, def, -0.075, dark)
	m.paint(fur, _finish(def))
	m.side(_grip_outline(h), w * 0.6, 0.008)
	_stock(m, def, h, w, fur, _finish(def), dark)
	# Barrel over the tube the shells sit in, tied together near the end.
	var len := def.barrel_length
	var tube_r := 0.0155
	var tube_y := barrel_y - r - tube_r - 0.002
	m.paint(dark, GunMesh.STEEL)
	m.rod(Vector3(0.0, barrel_y, front + 0.01), Vector3(0.0, barrel_y, front - len), r, 12)
	m.rod(Vector3(0.0, tube_y, front + 0.01), Vector3(0.0, tube_y, front - len * 0.8), tube_r, 12)
	m.rod(Vector3(0.0, tube_y, front - len * 0.8), Vector3(0.0, tube_y, front - len * 0.84), tube_r * 1.12, 12)
	m.box(Vector3(0.0, (barrel_y + tube_y) * 0.5, front - len * 0.76), Vector3(0.02, barrel_y - tube_y + r, 0.018), 0.003)
	m.box(Vector3(0.0, barrel_y + r + 0.002, front - len * 0.5), Vector3(0.008, 0.004, len * 0.96))
	# Spares on the left.
	m.paint(dark, GunMesh.POLYMER)
	m.box(Vector3(-w * 0.4, h * 0.42, front * 0.42), Vector3(0.006, 0.03, 0.125), 0.002)
	for i in 4:
		var z := front * 0.42 - 0.045 + 0.03 * i
		_shell(m, Vector3(-w * 0.4 - 0.011, h * 0.42 - 0.03, z), Vector3(-w * 0.4 - 0.011, h * 0.42 + 0.03, z), 0.0098, _shell_color(def))
	m.paint(def.color_accent, GunMesh.POLYMER)
	m.box(Vector3(0.0, h * 0.42, front * 0.42), Vector3(w * 0.79, 0.004, 0.11))

	var pump := GunMesh.new(_plain)
	var pump_len := len * 0.36
	pump.paint(fur, _finish(def))
	pump.along([Vector2(-0.021, -0.024), Vector2(0.021, -0.024), Vector2(0.029, -0.008), Vector2(0.027, 0.02), Vector2(-0.027, 0.02), Vector2(-0.029, -0.008)], pump_len * 0.5, -pump_len * 0.5, 0.004)
	pump.paint(fur.darkened(0.45), GunMesh.POLYMER)
	for i in (0 if _plain else 7):
		pump.box(Vector3(0.0, -0.008, pump_len * (0.36 - 0.12 * i)), Vector3(0.0592, 0.018, 0.0055))
	pump.paint(dark, GunMesh.STEEL)
	for x: float in [-1.0, 1.0]:
		pump.box(Vector3(x * 0.0165, 0.004, pump_len * 0.5 + 0.045), Vector3(0.003, 0.007, 0.1))
	var pump_at := Vector3(0.0, tube_y, front - len * 0.36)
	var shell := GunMesh.new(_plain)
	_shell(shell, Vector3(0.0, 0.0, 0.029), Vector3(0.0, 0.0, -0.029), 0.0098, _shell_color(def))
	return {"shape": m, "sights_on": ".", "rail_back": 0.032, "guard": 0.0, "front": front, "barrel_y": barrel_y, "under": 0.0,
			"support": pump_at + Vector3(-0.01, -0.028, 0.0),
			"port": Vector3(w * 0.39 + 0.008, h * 0.64, front * 0.5),
			"parts": [{"name": "Pump", "mesh": pump.commit(), "at": pump_at},
				{"name": "Mag", "mesh": shell.commit(), "at": Vector3(0.0, 0.012, front * 0.62), "shown": false}]}


## Two barrels side by side on a hinge: a pocket gun with hammers and a pistol
## grip, or with a stock the full-length one. For a single round it is one fat
## barrel, which is a grenade launcher.
static func _break_action(def: WeaponDef) -> Dictionary:
	var m := GunMesh.new(_plain)
	var w := def.body_size.x
	var h := def.body_size.y
	var front := -(def.body_size.z - 0.09)
	var metal := def.color_body
	var dark := metal.darkened(0.4)
	var fur := _furniture(def)
	var r := def.barrel_radius
	var single := def.mag_size == 1
	var barrel_y := h - r * 1.12 - 0.002 if single else h * 0.66
	var breech := front + 0.03
	var long := def.stock_length > 0.0
	m.paint(metal, GunMesh.STEEL)
	if long:
		m.side([Vector2(0.03, h * 0.04), Vector2(0.056, h * 0.3), Vector2(0.056, h * 0.62), Vector2(0.03, h * 0.9), Vector2(-0.01, h), Vector2(breech, h), Vector2(breech, h * 0.3),
				Vector2(front - 0.012, h * 0.24), Vector2(front - 0.012, 0.0), Vector2(front + 0.03, -0.006), Vector2(0.01, -0.005)], w * 0.86, 0.007)
		# Engraved plates let into the sides, or plain steel for a tool.
		m.paint(metal.lightened(0.06) if single else def.color_accent, GunMesh.STEEL)
		m.side([Vector2(0.036, h * 0.3), Vector2(0.026, h * 0.62), Vector2(breech + 0.014, h * 0.72), Vector2(breech + 0.008, h * 0.3), Vector2(front + 0.004, h * 0.12), Vector2(0.014, h * 0.12)], w * 0.875, 0.001)
		m.paint(dark, GunMesh.STEEL)
		m.side([Vector2(-0.006, h), Vector2(0.002, h + 0.004), Vector2(0.034, h * 0.98), Vector2(0.038, h * 0.86), Vector2(0.03, h * 0.84)], 0.011, 0.002) # the lever that opens it
		if not single:
			m.strip([Vector2(-0.008, 0.008), Vector2(-0.006, -0.008), Vector2(-0.01, -0.02), Vector2(-0.016, -0.026)], 0.0065, 0.0046) # a trigger for each barrel
	else:
		m.side([Vector2(0.058, h * 0.12), Vector2(0.066, h * 0.5), Vector2(0.04, h * 0.9), Vector2(breech + 0.004, h * 1.0), Vector2(breech, h * 0.96), Vector2(breech, h * 0.3),
				Vector2(front - 0.012, h * 0.24), Vector2(front - 0.012, 0.0), Vector2(front + 0.03, -0.006), Vector2(0.03, -0.004)], w * 0.86, 0.006)
		m.paint(def.color_accent, GunMesh.STEEL)
		m.side([Vector2(0.036, h * 0.3), Vector2(0.03, h * 0.62), Vector2(breech + 0.012, h * 0.7), Vector2(front + 0.002, h * 0.12), Vector2(0.02, h * 0.12)], w * 0.875, 0.001)
		m.paint(dark, GunMesh.STEEL)
		for x: float in [-1.0, 1.0]:
			# Two hammers, one for each barrel.
			m.side([Vector2(0.045, h * 0.7), Vector2(0.06, h * 1.0), Vector2(0.072, h * 1.16), Vector2(0.056, h * 1.12), Vector2(0.044, h * 1.0), Vector2(0.03, h * 0.84)], 0.0075, 0.001, x * w * 0.24)
		m.box(Vector3(0.0, h * 0.99, 0.034), Vector3(0.009, 0.005, 0.034), 0.001) # the lever that opens it
	m.rod(Vector3(-w * 0.45, h * 0.14, front - 0.002), Vector3(w * 0.45, h * 0.14, front - 0.002), 0.0058, 10)
	_trigger(m, def, -0.055, dark)
	m.paint(fur, _finish(def))
	if long:
		# One piece of wood: a slim wrist to hold, and the butt.
		var s := def.stock_length
		var end := 0.09 + s
		m.side([Vector2(0.024, h * 0.06), Vector2(0.032, -0.026), Vector2(0.05, -0.05), Vector2(0.074, -0.056), Vector2(0.1, -0.044), Vector2(0.15, -0.034), Vector2(end - 0.012, -h * 1.05),
				Vector2(end - 0.012, h * 0.62), Vector2(0.09 + s * 0.4, h * 0.7), Vector2(0.09 + s * 0.16, h * 0.62), Vector2(0.088, h * 0.5), Vector2(0.05, h * 0.74), Vector2(0.03, h * 0.76)], w * 0.72, 0.011)
		m.paint(Color(0.07, 0.07, 0.075), GunMesh.POLYMER)
		m.side([Vector2(end - 0.013, -h * 1.07), Vector2(end - 0.013, h * 0.64), Vector2(end + 0.003, h * 0.63), Vector2(end - 0.002, -h * 0.2), Vector2(end + 0.004, -h * 1.05)], w * 0.68, 0.004)
	else:
		m.side([Vector2(-0.004, h * 0.12), Vector2(0.056, h * 0.42), Vector2(0.072, h * 0.2), Vector2(0.078, -0.035), Vector2(0.092, -0.08), Vector2(0.084, -0.1), Vector2(0.05, -0.1),
				Vector2(0.034, -0.06), Vector2(0.014, -0.02)], w * 0.66, 0.009)

	var hinge := Vector3(0.0, h * 0.14, front - 0.002)
	var bores: Array[float] = [-r - 0.0006, r + 0.0006]
	if single:
		bores = [0.0]
	var b := GunMesh.new(_plain)
	var len := def.barrel_length
	var muzzle_z := front - len
	b.paint(dark, GunMesh.STEEL)
	for at in bores:
		b.bored(Vector3(at, barrel_y, breech - 0.001) - hinge, Vector3(at, barrel_y, muzzle_z) - hinge, r * 1.12, r * (1.0 if single else 0.9), 16, 0.0, r * 1.12 if single else r)
	if single:
		_launcher_fittings(b, def, hinge, front, barrel_y)
	else:
		# What joins them, without closing them up.
		b.box(Vector3(0.0, barrel_y + r * 0.86, (breech + muzzle_z) * 0.5) - hinge, Vector3(0.0066, r * 0.58, breech - muzzle_z))
		b.box(Vector3(0.0, barrel_y - r * 0.82, front - len * 0.4) - hinge, Vector3(r * 0.5, r * 0.52, len * 0.7))
	if long and not single:
		# A sighting rib on little posts, level with the top of the action.
		b.box(Vector3(0.0, h - 0.0015, (breech + muzzle_z) * 0.5) - hinge, Vector3(0.0085, 0.003, breech - muzzle_z))
		var posts := int(len / (0.18 if _plain else 0.055))
		for i in posts + 1:
			var z := lerpf(breech - 0.008, muzzle_z + 0.008, float(i) / posts)
			b.box(Vector3(0.0, (barrel_y + r + h) * 0.5 - 0.002, z) - hinge, Vector3(0.006, h - barrel_y - r + 0.004, 0.012))
	b.paint(fur, _finish(def))
	if single:
		# A fore-end as thick as the barrel is, up both sides of it.
		var under := barrel_y - r * 1.06 - hinge.y
		b.side([Vector2(-0.012, -0.022), Vector2(-0.012, under), Vector2(-len * 0.6, under), Vector2(-len * 0.56, -0.012), Vector2(-len * 0.3, -0.024)], w * 0.98, 0.009)
		for x: float in [-1.0, 1.0]:
			b.side([Vector2(-0.012, under - 0.002), Vector2(-0.012, h * 0.34), Vector2(-len * 0.56, h * 0.32), Vector2(-len * 0.62, h * 0.2), Vector2(-len * 0.6, under - 0.002)], w * 0.5 - 0.021, 0.002, x * (w * 0.245 + 0.0105))
	elif long:
		b.side([Vector2(-0.012, -0.004), Vector2(-0.012, h * 0.4), Vector2(-len * 0.4, h * 0.36), Vector2(-len * 0.44, h * 0.22), Vector2(-len * 0.4, h * 0.04), Vector2(-len * 0.2, -0.008)], w * 0.86, 0.009)
	else:
		b.side([Vector2(-0.012, -0.004), Vector2(-0.012, h * 0.36), Vector2(-len * 0.56, h * 0.34), Vector2(-len * 0.62, h * 0.2), Vector2(-len * 0.5, -0.006)], w * 0.8, 0.008)
		b.paint(BRASS, GunMesh.BRASS)
		b.rod(Vector3(0.0, barrel_y + r * 1.15, muzzle_z + 0.012) - hinge, Vector3(0.0, barrel_y + r * 1.15 + 0.005, muzzle_z + 0.012) - hinge, 0.0028, 8)

	var shells := GunMesh.new(_plain)
	var mag := {"name": "Mag", "at": Vector3(0.0, barrel_y, breech - 0.003)}
	var cases: Array = []
	if single:
		cases = [{"mesh": _empty(r * 0.94, 0.046), "at": mag.at + Vector3(0.0, 0.0, -0.019)}]
		var inside := GunMesh.new(_plain)
		_launched(shells, inside, def, r)
		mag.rounds = inside.moved(Vector3(0.0, 0.0, -0.046)).commit()
		shells.moved(Vector3(0.0, 0.0, -0.046))
	else:
		# One for each barrel, so that they can come and go one at a time.
		var right := GunMesh.new(_plain)
		for at in bores:
			_shell(shells if at < 0.0 else right, Vector3(at, 0.0, 0.0026), Vector3(at, 0.0, -0.056), r * 0.84, _shell_color(def))
			cases.append({"mesh": _empty(r * 0.84, 0.0586, _shell_color(def)), "at": mag.at + Vector3(at, 0.0, -0.0267)})
		mag.rounds = right.commit()
	mag.mesh = shells.commit()
	var made := {"shape": m, "sights_on": ".", "rail_back": -0.008 if long else 0.032, "guard": 0.0, "front": front, "barrel_y": barrel_y, "under": 0.0, "bores": bores, "muzzle_on": "Barrels",
			"support": Vector3(-0.008, -0.004, front - len * (0.24 if long else 0.34)), "cases": cases,
			"parts": [{"name": "Barrels", "mesh": b.commit(), "at": hinge}, mag]}
	if single:
		made.ladder = Vector3(0.0, barrel_y + r * 1.12, front - len * LADDER_AT)
		# From across a room it is not there.
		made.sights_on = "." if _plain else "Barrels"
	return made


## What is on the barrel of a launcher that breaks open: bands round both ends,
## and what the ladder is hinged to.
static func _launcher_fittings(b: GunMesh, def: WeaponDef, hinge: Vector3, front: float, barrel_y: float) -> void:
	var r := def.barrel_radius
	var len := def.barrel_length
	var top := barrel_y + r * 1.12
	var dark := def.color_body.darkened(0.55)
	b.paint(def.color_body.darkened(0.2), GunMesh.STEEL)
	for band: Vector2 in [Vector2(0.0, 0.02), Vector2(len - 0.022, 0.02)]:
		b.rod(Vector3(0.0, barrel_y, front - band.x) - hinge, Vector3(0.0, barrel_y, front - band.x - band.y) - hinge, r * 1.2, 16, -1.0, r * 1.06)
	b.paint(dark, GunMesh.METAL)
	b.box(Vector3(0.0, top, front - len * LADDER_AT) - hinge, Vector3(0.044, 0.006, 0.016), 0.001)


## The ladder, standing on its hinge: over its top bar for somebody close, and
## under that a rung for each of the marks on the player's screen, which the gun
## itself would otherwise be in front of. Returns how high the line of sight is.
static func _ladder(m: GunMesh, def: WeaponDef, at: Vector3) -> float:
	var away := Viewmodel.eye_distance(def) - at.z
	m.paint(def.color_body.darkened(0.55), GunMesh.STEEL)
	for x: float in [-1.0, 1.0]:
		m.box(Vector3(x * 0.0205, LADDER_HIGH * 0.5, 0.0), Vector3(0.0026, LADDER_HIGH, 0.003))
	m.box(Vector3(0.0, LADDER_HIGH - 0.0042, 0.0), Vector3(0.041, 0.0018, 0.003))
	for metres in Hud.Overlay.LOB_MARKS:
		m.box(Vector3(0.0, LADDER_HIGH - Grenade.lob(def, metres) * away, 0.0), Vector3(0.041, 0.0012, 0.002))
	m.paint(def.color_accent.lightened(0.2), GunMesh.POLYMER, 1.0)
	m.box(Vector3(0.0, LADDER_HIGH - 0.0018, 0.0), Vector3(0.002, 0.0036, 0.002))
	return at.y + LADDER_HIGH


# ---------------------------------------------------------------- pistols

static func _pistol(def: WeaponDef) -> Dictionary:
	var m := GunMesh.new(_plain)
	var w := def.body_size.x
	var h := def.body_size.y
	var front := -(def.body_size.z - 0.09)
	var metal := def.color_body
	var dark := metal.darkened(0.45)
	var fur := _furniture(def)
	var barrel_y := h * 0.72
	# The frame, with the grip raked back and the dust cover running forward.
	m.paint(fur, _finish(def))
	m.side([Vector2(0.076, h * 0.5), Vector2(0.094, h * 0.34), Vector2(0.069, h * 0.1), Vector2(0.071, -0.03), Vector2(0.086, -0.1), Vector2(0.082, -0.108), Vector2(0.028, -0.108),
			Vector2(0.016, -0.06), Vector2(0.004, -0.016), Vector2(-0.008, h * 0.06), Vector2(-0.058, h * 0.1), Vector2(front + 0.03, h * 0.16), Vector2(front + 0.014, h * 0.26), Vector2(front + 0.014, h * 0.5)], w * 0.86, 0.004)
	m.paint(fur.darkened(0.3), GunMesh.POLYMER)
	for i in (0 if _plain else 6):
		var y := -0.018 - 0.014 * i
		m.box(Vector3(0.0, y, 0.042 + (-y) * 0.17), Vector3(w * 0.875, 0.005, 0.036), 0.0, Vector3(0.0, 0.0, 0.0))
	for i in 3:
		m.box(Vector3(0.0, h * 0.17, front + 0.03 + 0.011 * i), Vector3(w * 0.7, 0.006, 0.005))
	_trigger(m, def, -0.056, dark)
	m.paint(dark, GunMesh.STEEL)
	m.box(Vector3(-w * 0.44, h * 0.42, -0.012), Vector3(0.004, 0.006, 0.026), 0.001) # slide catch
	m.rod(Vector3(-w * 0.45, 0.0, 0.004), Vector3(-w * 0.38, 0.0, 0.004), 0.0045, 8) # magazine catch
	m.side([Vector2(0.07, h * 0.55), Vector2(0.094, h * 0.86), Vector2(0.1, h * 0.78), Vector2(0.09, h * 0.5)], 0.008, 0.001) # hammer
	m.paint(Color(0.5, 0.51, 0.53), GunMesh.STEEL)
	m.rod(Vector3(0.0, barrel_y, 0.01), Vector3(0.0, barrel_y, front - def.barrel_length), def.barrel_radius * 0.78, 10)
	m.paint(HOLE, GunMesh.POLYMER)
	m.rod(Vector3(0.0, barrel_y, front - def.barrel_length + 0.002), Vector3(0.0, barrel_y, front - def.barrel_length - 0.0004), def.barrel_radius * 0.55, 10)

	var s := GunMesh.new(_plain)
	s.paint(metal, GunMesh.STEEL)
	s.along([Vector2(-w * 0.5, h * 0.48), Vector2(w * 0.5, h * 0.48), Vector2(w * 0.5, h * 0.84), Vector2(w * 0.34, h), Vector2(-w * 0.34, h), Vector2(-w * 0.5, h * 0.84)], 0.088, front, 0.0025)
	s.paint(HOLE, GunMesh.POLYMER)
	for i in 6:
		s.box(Vector3(0.0, h * 0.68, 0.078 - 0.0062 * i), Vector3(w + 0.0008, h * 0.3, 0.0022))
	s.box(Vector3(w * 0.3, h * 0.9, front * 0.18), Vector3(w * 0.42, h * 0.22, 0.036))
	s.paint(Color(0.55, 0.56, 0.58), GunMesh.STEEL)
	s.box(Vector3(w * 0.27, h * 0.89, front * 0.18), Vector3(w * 0.4, h * 0.215, 0.032))
	if def.automatic:
		# A machine pistol lightens its slide and vents the gas upwards.
		s.paint(HOLE, GunMesh.POLYMER)
		for i in 3:
			s.box(Vector3(0.0, h * 0.93, front + 0.016 + 0.014 * i), Vector3(w * 0.72, h * 0.16, 0.006))
	s.paint(def.color_accent, GunMesh.POLYMER)
	s.box(Vector3(0.0, h * 0.56, front * 0.5), Vector3(w + 0.001, h * 0.05, 0.05))

	var mag := GunMesh.new(_plain)
	var rounds := GunMesh.new(_plain)
	# Slim enough to go up inside the grip.
	var slim := Vector3(minf(def.mag_dims.x, w * 0.62), def.mag_dims.y, def.mag_dims.z * 0.86)
	_box_mag(mag, slim, 0.0, dark, def.color_accent)
	_top_round(rounds, slim)
	return {"shape": m, "sights_on": "Slide", "rail_back": 0.07, "guard": 0.0, "front": front, "barrel_y": barrel_y, "slide_travel": 0.03, "port": Vector3(w * 0.42, h, front * 0.18),
			"support": Vector3(-0.03, -0.07, 0.03),
			"parts": [{"name": "Slide", "mesh": s.commit(), "at": Vector3.ZERO},
				_loaded({"name": "Mag", "mesh": mag.commit(), "at": Vector3(0.0, 0.004, 0.036), "turned": Vector3(deg_to_rad(-11.0), 0.0, 0.0)}, rounds)]}


## A pistol for very big rounds. The barrel is a slab that fills the front half and
## stays where it is, with a rail along its top; the slide is the block behind it,
## with an arm that reaches forward along either side.
static func _slab_pistol(def: WeaponDef) -> Dictionary:
	var m := GunMesh.new(_plain)
	var w := def.body_size.x
	var h := def.body_size.y
	var front := -(def.body_size.z - 0.09)
	var muzzle_z := front - def.barrel_length
	var metal := def.color_body
	var dark := metal.darkened(0.55)
	var fur := _furniture(def)
	var breech := -0.036
	var barrel_y := h * 0.68
	# The frame: a long tang over the hand, a straight wide grip, a deep dust cover.
	m.paint(metal.darkened(0.16), GunMesh.STEEL)
	m.side([Vector2(0.082, h * 0.46), Vector2(0.112, h * 0.4), Vector2(0.104, h * 0.27), Vector2(0.076, h * 0.12), Vector2(0.074, -0.03), Vector2(0.088, -0.106), Vector2(0.084, -0.116), Vector2(0.024, -0.116),
			Vector2(0.012, -0.066), Vector2(-0.002, -0.014), Vector2(-0.012, h * 0.04), Vector2(-0.072, h * 0.06), Vector2(front + 0.05, h * 0.12), Vector2(front + 0.03, h * 0.24), Vector2(front + 0.03, h * 0.46)], w * 0.8, 0.004)
	# Rubber round the grip, with a badge set into each side.
	m.paint(fur, GunMesh.POLYMER)
	m.side([Vector2(0.081, h * 0.06), Vector2(0.079, -0.03), Vector2(0.093, -0.104), Vector2(0.088, -0.112), Vector2(0.021, -0.112), Vector2(0.007, -0.066), Vector2(-0.007, -0.012), Vector2(0.004, h * 0.06)], w * 0.98, 0.007)
	if not _plain:
		m.paint(fur.darkened(0.35), GunMesh.POLYMER)
		for i in 7:
			var y := -0.02 - 0.0125 * i
			m.box(Vector3(0.0, y, 0.04 + (-y) * 0.14), Vector3(w * 0.995, 0.004, 0.044))
		m.paint(def.color_accent, GunMesh.BRASS)
		for x: float in [-1.0, 1.0]:
			m.rod(Vector3(x * w * 0.47, -0.045, 0.047), Vector3(x * w * 0.51, -0.045, 0.047), 0.0085, 16)
	# The guard, squared off in front with a hook for the other hand's finger.
	m.paint(metal.darkened(0.16), GunMesh.STEEL)
	m.strip([Vector2(0.002, -0.03), Vector2(-0.014, -0.039), Vector2(-0.068, -0.039), Vector2(-0.079, -0.044), Vector2(-0.076, -0.02), Vector2(-0.07, 0.006)], 0.016, 0.0048)
	m.paint(dark, GunMesh.STEEL)
	m.strip([Vector2(-0.03, 0.008), Vector2(-0.027, -0.008), Vector2(-0.031, -0.021), Vector2(-0.038, -0.028)], 0.009, 0.0052)
	m.side([Vector2(0.076, h * 0.5), Vector2(0.096, h * 0.94), Vector2(0.112, h * 1.0), Vector2(0.115, h * 0.9), Vector2(0.104, h * 0.74), Vector2(0.094, h * 0.44)], 0.011, 0.0015) # hammer
	m.rod(Vector3(-w * 0.5, h * 0.14, 0.0), Vector3(-w * 0.38, h * 0.14, 0.0), 0.0055, 10) # magazine catch
	for at: Vector2 in [Vector2(0.03, 0.27), Vector2(-0.058, 0.25), Vector2(front + 0.058, 0.3)]:
		m.rod(Vector3(-w * 0.415, h * at.y, at.x), Vector3(w * 0.415, h * at.y, at.x), 0.0032, 8)
	m.box(Vector3(-w * 0.42, h * 0.36, -0.03), Vector3(0.005, 0.007, 0.034), 0.0015) # slide catch

	# The barrel: a flat under its bore, sides that lean in to a narrow top.
	m.paint(metal, GunMesh.STEEL)
	m.along([Vector2(-w * 0.3, h * 0.36), Vector2(w * 0.3, h * 0.36), Vector2(w * 0.44, h * 0.5), Vector2(w * 0.44, h * 0.74), Vector2(w * 0.27, h * 0.97), Vector2(-w * 0.27, h * 0.97), Vector2(-w * 0.44, h * 0.74), Vector2(-w * 0.44, h * 0.5)],
			breech, muzzle_z, 0.003)
	m.paint(metal.darkened(0.3), GunMesh.STEEL)
	for x: float in [-1.0, 1.0]:
		# A long flute down each leaning side.
		m.box(Vector3(x * w * 0.358, h * 0.86, (breech + muzzle_z) * 0.5 - 0.012), Vector3(0.0022, h * 0.1, breech - muzzle_z - 0.062), 0.0, Vector3(0.0, 0.0, x * 0.62))
	m.paint(dark, GunMesh.STEEL)
	if _plain:
		m.box(Vector3(0.0, h * 0.985, (breech + muzzle_z) * 0.5), Vector3(w * 0.42, h * 0.03, breech - muzzle_z - 0.02))
	else:
		var z := breech - 0.012
		while z > muzzle_z + 0.024:
			m.box(Vector3(0.0, h * 0.985, z), Vector3(w * 0.42, h * 0.035, 0.0062), 0.0008)
			z -= 0.0105
	m.rod(Vector3(0.0, barrel_y, muzzle_z + 0.001), Vector3(0.0, barrel_y, muzzle_z - 0.0016), def.barrel_radius * 1.16, 20)
	m.paint(HOLE, GunMesh.POLYMER)
	m.rod(Vector3(0.0, barrel_y, muzzle_z), Vector3(0.0, barrel_y, muzzle_z - 0.0021), def.barrel_radius * 0.86, 20)

	var s := GunMesh.new(_plain)
	s.paint(metal, GunMesh.STEEL)
	s.along([Vector2(-w * 0.47, h * 0.47), Vector2(w * 0.47, h * 0.47), Vector2(w * 0.5, h * 0.56), Vector2(w * 0.5, h * 0.76), Vector2(w * 0.32, h), Vector2(-w * 0.32, h), Vector2(-w * 0.5, h * 0.76), Vector2(-w * 0.5, h * 0.56)],
			0.09, breech, 0.003)
	for x: float in [-1.0, 1.0]:
		s.side([Vector2(breech + 0.004, h * 0.47), Vector2(breech + 0.004, h * 0.7), Vector2(front + 0.066, h * 0.66), Vector2(front + 0.044, h * 0.56), Vector2(front + 0.044, h * 0.47)], w * 0.09, 0.0015, x * w * 0.465)
	s.paint(HOLE, GunMesh.POLYMER)
	for i in 6:
		# Cuts to grip it by, leaning like the grip does.
		for x: float in [-1.0, 1.0]:
			s.side([Vector2(0.08 - 0.0085 * i, h * 0.53), Vector2(0.084 - 0.0085 * i, h * 0.75), Vector2(0.0805 - 0.0085 * i, h * 0.75), Vector2(0.0765 - 0.0085 * i, h * 0.53)], 0.0016, 0.0, x * w * 0.4995)
	s.box(Vector3(w * 0.36, h * 0.82, -0.012), Vector3(w * 0.36, h * 0.3, 0.046), 0.0, Vector3(0.0, 0.0, 0.0)) # where the cases leave
	s.paint(Color(0.72, 0.73, 0.75), GunMesh.STEEL)
	s.rod(Vector3(w * 0.12, h * 0.8, 0.012), Vector3(w * 0.12, h * 0.8, -0.034), h * 0.15, 12) # the bolt
	s.paint(dark, GunMesh.STEEL)
	for x: float in [-1.0, 1.0]:
		s.side([Vector2(0.076, h * 0.86), Vector2(0.07, h * 0.74), Vector2(0.05, h * 0.7), Vector2(0.046, h * 0.76), Vector2(0.064, h * 0.84)], 0.006, 0.001, x * w * 0.5) # safety

	var mag := GunMesh.new(_plain)
	var rounds := GunMesh.new(_plain)
	var slim := Vector3(minf(def.mag_dims.x, w * 0.66), def.mag_dims.y, def.mag_dims.z * 0.9)
	_box_mag(mag, slim, 0.0, dark, def.color_accent)
	_top_round(rounds, slim)
	return {"shape": m, "sights_on": "Slide", "front_on": ".", "optic_rail": breech - 0.012, "rail_back": 0.078, "guard": 0.0, "front": front, "barrel_y": barrel_y, "slide_travel": 0.034, "port": Vector3(w * 0.5, h * 0.9, -0.012),
			"support": Vector3(-0.03, -0.07, 0.03),
			"parts": [{"name": "Slide", "mesh": s.commit(), "at": Vector3.ZERO},
				_loaded({"name": "Mag", "mesh": mag.commit(), "at": Vector3(0.0, 0.0, 0.043), "turned": Vector3(deg_to_rad(-8.0), 0.0, 0.0)}, rounds)]}


static func _revolver(def: WeaponDef) -> Dictionary:
	var m := GunMesh.new(_plain)
	var w := def.body_size.x
	var h := def.body_size.y
	var front := -(def.body_size.z - 0.09)
	var metal := def.color_body
	var dark := metal.darkened(0.5)
	var barrel_y := h * 0.66
	var drum := def.mag_dims
	var at := Vector3(0.0, h * 0.5, front * 0.42)
	var back := at.z + drum.z * 0.5 + 0.002
	var fore := at.z - drum.z * 0.5 - 0.002
	var muzzle_z := front - def.barrel_length
	m.paint(metal, GunMesh.STEEL)
	# Frame: behind the cylinder, over it, under it and in front of it.
	m.side([Vector2(back, -0.004), Vector2(back, h * 0.98), Vector2(0.03, h * 0.98), Vector2(0.052, h * 0.8), Vector2(0.066, h * 0.5), Vector2(0.06, h * 0.1), Vector2(0.03, -0.012)], w * 0.6, 0.004)
	m.side([Vector2(back + 0.004, h * 0.9), Vector2(back + 0.004, h), Vector2(fore - 0.004, h), Vector2(fore - 0.004, h * 0.9)], w * 0.44, 0.002)
	m.side([Vector2(back + 0.004, -0.005), Vector2(back + 0.004, h * 0.08), Vector2(fore - 0.004, h * 0.08), Vector2(fore - 0.004, -0.004)], w * 0.5, 0.002)
	m.side([Vector2(fore, -0.004), Vector2(fore, h), Vector2(front, h), Vector2(front, h * 0.2), Vector2(front + 0.014, -0.002)], w * 0.6, 0.004)
	m.rod(Vector3(0.0, barrel_y, front + 0.004), Vector3(0.0, barrel_y, muzzle_z), def.barrel_radius, 12)
	m.side([Vector2(front, h * 0.8), Vector2(front, h), Vector2(muzzle_z + 0.004, h), Vector2(muzzle_z, h * 0.86), Vector2(muzzle_z, h * 0.8)], 0.0095, 0.001) # rib
	m.side([Vector2(front, h * 0.2), Vector2(front, h * 0.62), Vector2(muzzle_z + 0.002, h * 0.6), Vector2(muzzle_z + 0.01, h * 0.3), Vector2(muzzle_z + 0.03, h * 0.22)], 0.014, 0.003) # lug
	m.paint(HOLE, GunMesh.POLYMER)
	m.rod(Vector3(0.0, barrel_y, muzzle_z + 0.002), Vector3(0.0, barrel_y, muzzle_z - 0.0005), def.barrel_radius * 0.58, 10)
	for i in 3:
		m.box(Vector3(0.0, h * 0.91, front - 0.014 - 0.02 * i), Vector3(0.0104, 0.003, 0.01))
	m.paint(dark, GunMesh.STEEL)
	m.side([Vector2(0.036, h * 0.78), Vector2(0.05, h * 1.04), Vector2(0.07, h * 1.1), Vector2(0.066, h * 1.0), Vector2(0.06, h * 0.84), Vector2(0.05, h * 0.68)], 0.009, 0.001) # hammer
	m.box(Vector3(-w * 0.31, h * 0.6, 0.024), Vector3(0.004, 0.01, 0.014), 0.001) # cylinder catch
	_trigger(m, def, -0.06, dark)
	m.paint(def.color_accent, GunMesh.WOOD)
	m.side([Vector2(-0.002, h * 0.02), Vector2(0.058, h * 0.12), Vector2(0.066, h * 0.36), Vector2(0.076, 0.0), Vector2(0.074, -0.04), Vector2(0.094, -0.09), Vector2(0.088, -0.108), Vector2(0.048, -0.112),
			Vector2(0.036, -0.075), Vector2(0.02, -0.045), Vector2(0.004, -0.026)], w * 0.78, 0.008)

	var cyl := GunMesh.new(_plain)
	var r := drum.x * 0.5
	var half := drum.z * 0.5
	cyl.paint(metal.darkened(0.12), GunMesh.STEEL)
	cyl.bored(Vector3(0.0, 0.0, half), Vector3(0.0, 0.0, -half), r, CHAMBER, 24, r * CHAMBERS_AT)
	cyl.rod(Vector3(0.0, 0.0, -half), Vector3(0.0, 0.0, -half - 0.03), 0.0035, 8) # ejector rod
	cyl.paint(dark, GunMesh.STEEL)
	for i in (0 if _plain else 6):
		var a := TAU * (i + 0.5) / 6.0
		cyl.box(Vector3(cos(a) * r * 0.985, sin(a) * r * 0.985, -half * 0.3), Vector3(0.0016 + r * 0.06, 0.0075, half * 1.42), 0.0, Vector3(0.0, 0.0, a))
	var rounds := GunMesh.new(_plain)
	var cases: Array = []
	var spent := _empty(0.0056, 0.0316)
	for i in 6:
		var a := TAU * i / 6.0
		var c := Vector3(cos(a), sin(a), 0.0) * r * CHAMBERS_AT
		cases.append({"mesh": spent, "at": at + c + Vector3(0.0, 0.0, half - 0.0142)})
		rounds.paint(BRASS, GunMesh.BRASS)
		rounds.rod(c + Vector3(0.0, 0.0, half + 0.0016), c + Vector3(0.0, 0.0, half - 0.03), 0.0056, 8)
		rounds.paint(COPPER, GunMesh.BRASS)
		rounds.rod(c + Vector3(0.0, 0.0, -half + 0.012), c + Vector3(0.0, 0.0, -half - 0.0006), 0.0045, 8, 0.003)
	return {"shape": m, "sights_on": ".", "rail_back": 0.032, "guard": 0.0, "front": front, "barrel_y": barrel_y,
			"support": Vector3(-0.03, -0.07, 0.03), "cases": cases,
			"parts": [{"name": "Mag", "mesh": cyl.commit(), "at": at, "rounds": rounds.commit()}]}


# ---------------------------------------------------------------- attachments

## Sights, muzzle device and fore-grip: everything that depends on `mods`.
static func _fittings(def: WeaponDef, body: Dictionary) -> Dictionary:
	var key := "%d|%s|%d|%d" % [def.id, def.display_name, def.mods, int(_plain)]
	if _fitted.has(key):
		return _fitted[key]
	var h := def.body_size.y
	var front: float = body.front
	var guard: float = body.guard
	var dark := def.color_body.darkened(0.45)
	var long_gun := def.stock_length > 0.0
	var m := GunMesh.new(_plain)
	if _plain:
		m.add(body.shape)
	var rail_back: float = body.rail_back
	var on_part: bool = body.sights_on != "."
	if def.sight != null and def.sight.shape != RING and body.has("optic_rail"):
		# There is a rail on the barrel, which does not move with the slide.
		on_part = false
		rail_back = body.optic_rail
	var top := GunMesh.new(_plain) if on_part else m
	# Barrels that hinge take their front sight and muzzle device along.
	var hinged := body.has("muzzle_on")
	var ahead := GunMesh.new(_plain) if hinged else m

	var sight_y := h + 0.018
	var sight_z := 0.0
	var ring := def.sight != null and def.sight.shape == RING
	if body.has("ladder"):
		sight_y = _ladder(GunMesh.new(true) if _plain else top, def, body.ladder)
		sight_z = body.ladder.z
	elif def.sight != null and not ring:
		var optic := GunMesh.new(_plain)
		sight_y = h + _optic(optic, def, dark) * OPTIC_SIZE
		sight_z = _optic_z(def, rail_back)
		top.add(optic.scaled(OPTIC_SIZE).moved(Vector3(0.0, h, sight_z)))
	else:
		# On a machine gun the back sight lifts with the cover, the front one is on the barrel.
		sight_z = _irons(top, ahead if hinged or def.mag_kind() == WeaponDef.MAG_BELT or body.has("front_on") else top, def, front, guard, sight_y, dark, ring)

	var at := Vector3(0.0, body.barrel_y, front - def.barrel_length)
	if def.barrel != null:
		var muzzle_z := at.z
		for x: float in body.get("bores", [0.0]):
			at.z = _muzzle_device(ahead, def, Vector3(x, at.y, muzzle_z), dark)
			if hinged:
				ahead.paint(HOLE, GunMesh.POLYMER)
				ahead.rod(Vector3(x, at.y, at.z + 0.002), Vector3(x, at.y, at.z - 0.0005), def.barrel_radius * 0.7, 10)
	elif long_gun and not hinged:
		# A plain crown, or the brake a really big rifle comes with.
		var r := def.barrel_radius
		m.paint(dark, GunMesh.STEEL)
		if r > 0.0185 and def.weapon_class == WeaponDef.CLASS_SNIPER:
			m.along([Vector2(-r * 2.2, -r * 0.7), Vector2(-r * 1.2, -r * 1.35), Vector2(r * 1.2, -r * 1.35), Vector2(r * 2.2, -r * 0.7), Vector2(r * 2.2, r * 0.7), Vector2(r * 1.2, r * 1.35), Vector2(-r * 1.2, r * 1.35), Vector2(-r * 2.2, r * 0.7)],
					at.z + 0.085, at.z, 0.003, at.y)
			m.paint(HOLE, GunMesh.POLYMER)
			for i in 3:
				m.box(at + Vector3(0.0, 0.0, 0.016 + 0.024 * i), Vector3(r * 4.46, r * 1.15, 0.012))
		else:
			m.rod(at + Vector3(0.0, 0.0, 0.016), at, r * 1.22, 10)
	m.paint(HOLE, GunMesh.POLYMER)
	if not hinged:
		m.rod(at + Vector3(0.0, 0.0, 0.002), at + Vector3(0.0, 0.0, -0.0005), def.barrel_radius * 0.6, 10)

	var support: Vector3 = body.support
	var bipod := {}
	var hung := {}
	if def.grip != null and def.grip.shape == BIPOD:
		bipod = _bipod(m, def, front, guard, body.barrel_y, dark)
	elif def.under != null and long_gun:
		hung = _hung(m, def, front, guard, body.under, dark)
		support = hung.support
	elif def.grip != null and long_gun:
		var under: float = body.under
		var gz := front - guard * 0.45 if guard > 0.0 else front + 0.035
		support = Vector3(-0.004, under - 0.045, gz)
		m.paint(dark, GunMesh.POLYMER)
		m.box(Vector3(0.0, under - 0.004, gz), Vector3(0.024, 0.01, 0.062), 0.002)
		match def.grip.shape:
			1: # angled: a wedge sloping back towards the trigger
				m.side([Vector2(gz + 0.055, under - 0.006), Vector2(gz - 0.05, under - 0.006), Vector2(gz - 0.05, under - 0.044), Vector2(gz - 0.036, under - 0.05), Vector2(gz + 0.05, under - 0.018)], 0.028, 0.004)
				support = Vector3(-0.004, under - 0.03, gz)
			2: # stubby
				m.rod(Vector3(0.0, under - 0.004, gz), Vector3(0.0, under - 0.052, gz + 0.004), 0.0165, 10, 0.0185)
				support = Vector3(-0.004, under - 0.03, gz)
			_: # vertical
				m.rod(Vector3(0.0, under - 0.004, gz), Vector3(0.0, under - 0.094, gz + 0.006), 0.0145, 10, 0.016)
	_fitted[key] = {"mesh": m.commit(), "ahead": ahead.commit() if hinged else null, "sights": top.commit() if on_part else null, "sight_height": sight_y, "sight_z": sight_z,
			"muzzle": at + Vector3(0.0, 0.0, -0.01), "support": support, "bipod": bipod, "hung": hung}
	return _fitted[key]


## The launcher or the shotgun under `def`: what does not move goes into `m`. It
## hangs from the handguard, whose underside is at `y`, with its own trigger just
## ahead of the magazine.
static func _hung(m: GunMesh, def: WeaponDef, front: float, guard: float, y: float, dark: Color) -> Dictionary:
	var gun := def.under
	var metal := gun.color_body
	var r := gun.barrel_radius
	var launcher := gun.launches()
	var wall := r + (0.0045 if launcher else 0.0035)
	var cy := y - wall - 0.007
	var len := minf(gun.barrel_length, guard + 0.055)
	var back := front + 0.012 # where the barrel meets the breech
	var end := back - len
	# The breech, and the trigger behind it.
	m.paint(metal, GunMesh.METAL)
	m.side([Vector2(back + 0.075, y + 0.004), Vector2(back - 0.004, y + 0.004), Vector2(back - 0.004, cy - wall * 0.95), Vector2(back + 0.03, cy - wall * 0.95), Vector2(back + 0.075, cy + wall * 0.1)], wall * 1.9, 0.004)
	m.paint(dark, GunMesh.METAL)
	m.strip([Vector2(back + 0.02, cy - wall * 0.9), Vector2(back + 0.034, cy - wall - 0.022), Vector2(back + 0.068, cy - wall - 0.02), Vector2(back + 0.076, cy + wall * 0.2)], 0.012, 0.0036)
	m.paint(Color(0.42, 0.43, 0.45), GunMesh.STEEL)
	m.strip([Vector2(back + 0.05, cy - wall * 0.5), Vector2(back + 0.048, cy - wall - 0.004), Vector2(back + 0.042, cy - wall - 0.013)], 0.006, 0.0044)
	# What holds the other end up.
	m.paint(dark, GunMesh.METAL)
	m.box(Vector3(0.0, (y + cy) * 0.5 + 0.004, front - guard * 0.8), Vector3(0.02, y - cy + 0.004, 0.022), 0.002)
	var parts: Array = []
	var cases: Array = []
	var holds := Vector3(-0.006, cy - wall + 0.012, back - len * 0.5)
	if launcher:
		var barrel := GunMesh.new(_plain)
		var sleeve := (r + wall) * 0.5 # nothing round it may close it up
		barrel.paint(metal.darkened(0.25), GunMesh.STEEL)
		barrel.bored(Vector3.ZERO, Vector3(0.0, 0.0, -len), wall, r, 16)
		barrel.paint(metal.darkened(0.45), GunMesh.POLYMER)
		barrel.rod(Vector3(0.0, 0.0, -len * 0.16), Vector3(0.0, 0.0, -len * 0.8), wall + 0.003, 14, -1.0, sleeve)
		if not _plain:
			for i in 6:
				barrel.rod(Vector3(0.0, 0.0, -len * (0.2 + 0.1 * i)), Vector3(0.0, 0.0, -len * (0.24 + 0.1 * i)), wall + 0.0052, 14, -1.0, sleeve)
		barrel.paint(gun.color_accent, GunMesh.POLYMER)
		barrel.rod(Vector3(0.0, 0.0, -len * 0.9), Vector3(0.0, 0.0, -len * 0.93), wall + 0.001, 14, -1.0, sleeve)
		var round_ := GunMesh.new(_plain)
		_launched(round_, round_, gun, r)
		if _plain:
			m.add(barrel.moved(Vector3(0.0, cy, back)))
		else:
			parts = [{"name": "UnderBarrel", "mesh": barrel.commit(), "at": Vector3(0.0, cy, back)},
					{"name": "UnderRound", "mesh": round_.commit(), "at": Vector3(0.0, cy, back - 0.03), "shown": false}]
			cases = [{"mesh": _empty(r * 0.94, 0.046), "at": Vector3(0.0, cy, back - 0.027)}]
	else:
		var tube := len * 0.86
		m.paint(metal, GunMesh.STEEL)
		m.rod(Vector3(0.0, cy + 0.003, back), Vector3(0.0, cy + 0.003, end), wall, 12)
		m.rod(Vector3(0.0, cy - wall * 1.5, back), Vector3(0.0, cy - wall * 1.5, back - tube), wall * 0.92, 12)
		m.box(Vector3(0.0, cy - wall * 0.6, back - tube + 0.012), Vector3(0.014, wall * 2.2, 0.014), 0.002)
		m.paint(HOLE, GunMesh.POLYMER)
		m.rod(Vector3(0.0, cy + 0.003, end + 0.002), Vector3(0.0, cy + 0.003, end - 0.0005), r * 0.8, 10)
		# Shells go in at the back of the tube, from below.
		var mouth := Vector3(0.0, cy - wall * 1.5, back)
		m.rod(mouth + Vector3(0.0, 0.0, 0.0005), mouth + Vector3(0.0, 0.0, -0.002), wall * 0.78, 12)
		var pump := GunMesh.new(_plain)
		var half := len * 0.23
		pump.paint(dark, GunMesh.POLYMER)
		pump.along([Vector2(-0.018, -0.026), Vector2(0.018, -0.026), Vector2(0.025, -0.01), Vector2(0.022, 0.012), Vector2(-0.022, 0.012), Vector2(-0.025, -0.01)], half, -half, 0.004)
		pump.paint(dark.darkened(0.4), GunMesh.POLYMER)
		for i in (0 if _plain else 5):
			pump.box(Vector3(0.0, -0.01, half * (0.7 - 0.35 * i)), Vector3(0.0512, 0.018, 0.005))
		var at := Vector3(0.0, cy - wall * 0.8, back - len * 0.52)
		holds = at + Vector3(-0.008, -0.03, 0.0)
		if _plain:
			m.add(pump.moved(at))
		else:
			var shell := GunMesh.new()
			_shell(shell, Vector3(0.0, 0.0, 0.029), Vector3(0.0, 0.0, -0.029), 0.0098, _shell_color(gun))
			parts = [{"name": "UnderPump", "mesh": pump.commit(), "at": at},
					{"name": "UnderRound", "mesh": shell.commit(), "at": mouth + Vector3(0.0, 0.0, -0.031), "shown": false}]
	var made := {"parts": parts, "cases": cases, "support": holds, "muzzle": Vector3(0.0, cy, end - 0.01)}
	if not launcher:
		made.port = Vector3(wall + 0.012, cy + 0.003, back + 0.03)
	return made


## A grenade for a launcher with a bore of radius `r`, nose forwards. The case,
## which stays behind, goes into `case`, and what flies into `m`.
static func _launched(case: GunMesh, m: GunMesh, gun: WeaponDef, r: float) -> void:
	case.paint(BRASS, GunMesh.BRASS)
	case.rod(Vector3(0.0, 0.0, 0.05), Vector3(0.0, 0.0, 0.004), r * 0.94, 12)
	m.paint(gun.color_accent, GunMesh.POLYMER)
	m.rod(Vector3(0.0, 0.0, 0.004), Vector3(0.0, 0.0, -0.022), r * 0.96, 12)
	m.rod(Vector3(0.0, 0.0, -0.022), Vector3(0.0, 0.0, -0.05), r * 0.96, 12, r * 0.42)


## Iron sights: two posts at the back, or a ring to look through, and one with a
## coloured tip at the front. Returns where along the gun the back one is.
static func _irons(m: GunMesh, ahead: GunMesh, def: WeaponDef, front: float, guard: float, y: float, dark: Color, ring := false) -> float:
	var h := def.body_size.y
	var accent := def.color_accent.lightened(0.2)
	if def.mag_kind() == WeaponDef.MAG_BREAK:
		m.paint(dark, GunMesh.STEEL)
		if ring:
			_ring(m, y, front + 0.037)
		else:
			for x: float in [-1.0, 1.0]:
				m.box(Vector3(x * 0.0085, y - 0.008, front + 0.037), Vector3(0.006, 0.02, 0.01), 0.001)
		var tip := front - def.barrel_length + 0.012
		var foot := h * 0.66 + def.barrel_radius * 0.8
		ahead.paint(accent, GunMesh.POLYMER, 1.0)
		ahead.box(Vector3(0.0, y - 0.0015, tip), Vector3(0.0024, 0.003, 0.006))
		ahead.paint(dark, GunMesh.STEEL)
		ahead.box(Vector3(0.0, (y - 0.003 + foot) * 0.5, tip), Vector3(0.004, y - 0.003 - foot, 0.01))
		return front + 0.037
	var back := 0.02 if def.stock_length > 0.0 or def.mag_kind() == WeaponDef.MAG_CYLINDER else 0.07
	m.paint(dark, GunMesh.STEEL)
	m.box(Vector3(0.0, h + 0.002, back), Vector3(0.03 if def.stock_length > 0.0 else 0.022, 0.006, 0.014), 0.001)
	if ring:
		_ring(m, y, back)
	else:
		# Slim behind a stock, where the eye is close to them.
		var thick := 0.005 if def.stock_length > 0.0 else 0.008
		var over := 0.003 if def.stock_length > 0.0 else 0.006
		for x: float in [-1.0, 1.0]:
			m.box(Vector3(x * (0.007 + thick * 0.5), y + (over - 0.015) * 0.5, back), Vector3(thick, over + 0.015, 0.01), 0.001)
	m = ahead
	m.paint(dark, GunMesh.STEEL)
	var fz := front + 0.02
	if def.mag_kind() == WeaponDef.MAG_CYLINDER:
		fz = front - def.barrel_length + 0.012
	elif def.barrel_length > 0.2:
		fz = front - (guard + 0.014 if guard > 0.0 else def.barrel_length * 0.9)
	var base := h if fz > front - (guard if def.guard_style == 0 else 0.0) or def.stock_length <= 0.0 else h * 0.62
	m.side([Vector2(fz + 0.014, base - 0.002), Vector2(fz + 0.004, y - 0.0035), Vector2(fz - 0.004, y - 0.0035), Vector2(fz - 0.01, base - 0.002)], 0.005)
	if def.stock_length > 0.0:
		for x: float in [-1.0, 1.0]:
			m.box(Vector3(x * 0.0125, y - 0.006, fz), Vector3(0.0028, 0.022, 0.012), 0.0, Vector3(0.0, 0.0, -x * 0.2)) # ears
		m.box(Vector3(0.0, y - 0.0165, fz), Vector3(0.024, 0.004, 0.012))
	m.paint(accent, GunMesh.POLYMER, 1.0)
	m.box(Vector3(0.0, y - 0.0018, fz), Vector3(0.0028, 0.0036, 0.006))
	return back


## The rear ring of a ring sight, on a foot.
static func _ring(m: GunMesh, y: float, z: float) -> void:
	m.rod(Vector3(0.0, y, z + 0.0044), Vector3(0.0, y, z - 0.0044), 0.0167, 32, 0.0167, 0.01375)
	m.box(Vector3(0.0, y - 0.0182, z), Vector3(0.0132, 0.006, 0.011), 0.001)


## Suppressor, compensator, brake or choke on the end of the barrel. Returns
## the z of the new muzzle.
static func _muzzle_device(m: GunMesh, def: WeaponDef, at: Vector3, dark: Color) -> float:
	var att := def.barrel
	var r := def.barrel_radius
	var length := att.length
	m.paint(dark, GunMesh.STEEL)
	match att.shape:
		0: # suppressor
			length = att.length if def.stock_length > 0.0 else att.length * 0.75
			var fat := maxf(r * 1.8, 0.0195)
			m.paint(Color(0.09, 0.09, 0.095), GunMesh.METAL)
			m.rod(at + Vector3(0.0, 0.0, 0.012), at - Vector3(0.0, 0.0, 0.008), r * 1.3, 12, fat)
			m.rod(at - Vector3(0.0, 0.0, 0.008), at - Vector3(0.0, 0.0, length - 0.006), fat, 14)
			m.rod(at - Vector3(0.0, 0.0, length - 0.006), at - Vector3(0.0, 0.0, length), fat, 14, fat * 0.8)
			for i in 3:
				m.rod(at - Vector3(0.0, 0.0, length * (0.2 + 0.28 * i)), at - Vector3(0.0, 0.0, length * (0.2 + 0.28 * i) + 0.004), fat * 1.03, 14)
			return at.z - length
		1: # compensator: a short collar with ports cut in the top
			m.rod(at + Vector3(0.0, 0.0, 0.01), at - Vector3(0.0, 0.0, length), r * 1.5, 10)
			m.paint(HOLE, GunMesh.POLYMER)
			for i in 3:
				m.box(at + Vector3(0.0, r * 0.9, -length * (0.2 + 0.27 * i)), Vector3(r * 2.2, r * 1.3, length * 0.13))
			return at.z - length
		2: # brake: a block wider than the barrel, slotted right through
			m.along([Vector2(at.x - r * 1.8, -r), Vector2(at.x - r * 1.4, -r * 1.3), Vector2(at.x + r * 1.4, -r * 1.3), Vector2(at.x + r * 1.8, -r),
					Vector2(at.x + r * 1.8, r), Vector2(at.x + r * 1.4, r * 1.3), Vector2(at.x - r * 1.4, r * 1.3), Vector2(at.x - r * 1.8, r)],
					at.z + 0.01, at.z - length, 0.002, at.y)
			m.paint(HOLE, GunMesh.POLYMER)
			for i in 2:
				m.box(at + Vector3(0.0, 0.0, -length * (0.25 + 0.45 * i)), Vector3(r * 3.66, r * 1.2, length * 0.24))
			return at.z - length
		3: # long barrel: simply more of it
			m.rod(at + Vector3(0.0, 0.0, 0.004), at - Vector3(0.0, 0.0, length), r, 10)
			m.rod(at - Vector3(0.0, 0.0, length - 0.016), at - Vector3(0.0, 0.0, length), r * 1.22, 10)
			return at.z - length
		4: # choke tube: a collar that steps the muzzle down, longer the tighter it is
			m.rod(at + Vector3(0.0, 0.0, 0.004), at - Vector3(0.0, 0.0, 0.018), r * 1.4, 12)
			m.rod(at - Vector3(0.0, 0.0, 0.018), at - Vector3(0.0, 0.0, length), r * 1.18, 12)
			for i in (0 if _plain else 4):
				m.box(at + Vector3(0.0, 0.0, -0.028), Vector3(r * 2.5, 0.003, 0.012), 0.0, Vector3(0.0, 0.0, PI * 0.25 * i))
			return at.z - length
		5: # duckbill: a straight-sided mouth slotted across, the slot opening out towards the muzzle
			m.rod(at + Vector3(0.0, 0.0, 0.004), at - Vector3(0.0, 0.0, 0.018), r * 1.4, 12)
			for s: float in [-1.0, 1.0]:
				m.side([Vector2(at.z, at.y + s * r * 1.2), Vector2(at.z - length, at.y + s * r * 1.2), Vector2(at.z - length, at.y + s * r * 0.95), Vector2(at.z, at.y + s * r * 0.5)], r * 2.4, 0.0, at.x)
			return at.z - length
	return at.z


## Where along the gun the middle of an optic goes. Over the trigger, so that it
## is close to the eye, and on a pistol as far back as it fits. A scope is moved
## forward until its eyepiece is clear of the face. The mount stays on the rail.
static func _optic_z(def: WeaponDef, rail_back: float) -> float:
	var att := def.sight
	var foot: float = OPTIC_FEET.get(att.shape, att.length * 0.3 + 0.012)
	var z := rail_back - foot * OPTIC_SIZE
	if def.stock_length > 0.0:
		z = minf(z, OPTIC_Z)
	if not OPTIC_FEET.has(att.shape):
		z = minf(z, EYEPIECE_Z - (att.length * 0.5 + 0.034) * OPTIC_SIZE)
	return z


## An optic at life size, the middle of its mount standing on the origin.
## Returns the height of its sight line.
static func _optic(m: GunMesh, def: WeaponDef, dark: Color) -> float:
	var att := def.sight
	var long_gun := def.stock_length > 0.0
	var body := Color(0.1, 0.1, 0.105)
	match att.shape:
		0: # reflex: one small hoop on a low base
			var w := 0.03 if long_gun else 0.024
			var tall := 0.026 if long_gun else 0.02
			var t := 0.0042
			var oy := 0.012 + tall * 0.5
			m.paint(body, GunMesh.METAL)
			m.side([Vector2(0.036, 0.0), Vector2(0.034, 0.008), Vector2(0.006, 0.011), Vector2(-0.014, 0.011), Vector2(-0.016, 0.0)], w * 0.86, 0.002)
			_window(m, Vector3(0.0, oy, -0.008), w, tall, t, 0.009)
			for x: float in [-1.0, 1.0]:
				m.side([Vector2(-0.004, oy - tall * 0.5), Vector2(-0.004, oy + tall * 0.3), Vector2(0.016, oy - tall * 0.5)], t, 0.0, x * w * 0.5)
			_dot(m, Vector3(0.0, oy, -0.008), def)
			return oy
		1: # holo: a boxed window behind a hood
			var oy := 0.045
			m.paint(body, GunMesh.METAL)
			m.box(Vector3(0.0, 0.009, 0.0), Vector3(0.04, 0.02, 0.105), 0.004)
			_window(m, Vector3(0.0, oy, -0.03), 0.05, 0.05, 0.006, 0.05)
			for x: float in [-1.0, 1.0]:
				m.side([Vector2(-0.006, oy - 0.026), Vector2(-0.006, oy + 0.014), Vector2(0.045, oy - 0.02), Vector2(0.045, oy - 0.026)], 0.006, 0.0, x * 0.025)
			m.paint(dark.lightened(0.2), GunMesh.STEEL)
			m.rod(Vector3(0.018, 0.01, 0.03), Vector3(0.026, 0.01, 0.03), 0.006, 10)
			_dot(m, Vector3(0.0, oy, -0.054), def)
			return oy
		3: # micro dot: a low window with six sides, wider than it is tall
			var w := 0.04 if long_gun else 0.033
			var tall := w * 0.72
			var oy := 0.006 + tall * 0.5
			m.paint(body, GunMesh.METAL)
			m.box(Vector3(0.0, 0.004, 0.0), Vector3(w * 0.62, 0.01, 0.03), 0.002)
			_hexagon(m, Vector3(0.0, oy, 0.0), w, tall, 0.0028, 0.022)
			m.paint(dark.lightened(0.2), GunMesh.STEEL)
			m.rod(Vector3(w * 0.3, 0.0045, 0.0), Vector3(w * 0.31 + 0.003, 0.0045, 0.0), 0.0035, 10)
			_dot(m, Vector3(0.0, oy, -0.011), def)
			return oy
		5: # tube: a wide short tube in a clamp, a cap on top and one at the side
			var r := 0.0225
			var oy := 0.012 + r
			var z := 0.0
			m.paint(body, GunMesh.METAL)
			m.rod(Vector3(0.0, oy, z + 0.036), Vector3(0.0, oy, z - 0.036), r, 32, r, r * 0.88)
			for s: float in [-1.0, 1.0]:
				m.rod(Vector3(0.0, oy, z + s * 0.036), Vector3(0.0, oy, z + s * 0.028), r * 1.08, 32, r * 1.08, r * 0.88)
			m.paint(dark, GunMesh.STEEL)
			m.rod(Vector3(0.0, oy, z + 0.008), Vector3(0.0, oy, z - 0.008), r * 1.12, 20, r * 1.12, r * 0.98)
			m.box(Vector3(0.0, 0.006, z), Vector3(0.03, 0.018, 0.03), 0.003)
			m.paint(body.lightened(0.05), GunMesh.METAL)
			m.rod(Vector3(0.0, oy + r * 0.95, z - 0.018), Vector3(0.0, oy + r + 0.007, z - 0.018), 0.0085, 12)
			m.rod(Vector3(r * 0.95, oy, z - 0.018), Vector3(r + 0.007, oy, z - 0.018), 0.0085, 12)
			_dot(m, Vector3(0.0, oy, z - 0.034), def)
			return oy
		6: # prism: a block with a round eyepiece, and lines as fine as the dot
			var r := 0.0215
			var oy := 0.015 + r
			var z := 0.01
			m.paint(body, GunMesh.METAL)
			m.box(Vector3(0.0, 0.007, z - 0.01), Vector3(0.036, 0.016, 0.075), 0.003)
			_window(m, Vector3(0.0, oy, z - 0.02), 0.043, 0.043, 0.005, 0.05)
			m.rod(Vector3(0.0, oy, z + 0.03), Vector3(0.0, oy, z + 0.002), r * 1.14, 32, r * 1.2, r * 0.94)
			m.paint(dark.lightened(0.2), GunMesh.STEEL)
			m.rod(Vector3(0.0, oy + 0.022, z - 0.024), Vector3(0.0, oy + 0.031, z - 0.024), 0.009, 12)
			m.rod(Vector3(0.022, oy, z - 0.024), Vector3(0.031, oy, z - 0.024), 0.009, 12)
			var at := Vector3(0.0, oy, z - 0.04)
			_dot(m, at, def)
			for arm: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)]:
				m.box(at + Vector3(arm.x, arm.y, 0.0) * 0.0085, Vector3(0.009 if arm.x != 0.0 else 0.00022, 0.009 if arm.y != 0.0 else 0.00022, 0.0004))
			return oy
		_: # scope: a hollow tube with a wider bell at each end
			var length := att.length
			var r := 0.0165
			var oy := 0.014 + r + 0.012
			var c := Vector3(0.0, oy, 0.0)
			var fore := c - Vector3(0.0, 0.0, length * 0.5)
			var aft := c + Vector3(0.0, 0.0, length * 0.5)
			m.paint(body, GunMesh.METAL)
			m.rod(aft, fore, r, 16, r, r * 0.8)
			m.rod(fore + Vector3(0.0, 0.0, 0.012), fore - Vector3(0.0, 0.0, 0.016), r, 16, r * 1.5, r * 0.8)
			m.rod(fore - Vector3(0.0, 0.0, 0.016), fore - Vector3(0.0, 0.0, 0.062), r * 1.5, 16, r * 1.5, r * 1.32)
			m.rod(aft - Vector3(0.0, 0.0, 0.02), aft + Vector3(0.0, 0.0, 0.004), r, 16, r * 1.28, r * 0.8)
			m.rod(aft + Vector3(0.0, 0.0, 0.004), aft + Vector3(0.0, 0.0, 0.034), r * 1.28, 16, r * 1.28, r * 1.1)
			m.rod(aft + Vector3(0.0, 0.0, 0.006), aft + Vector3(0.0, 0.0, 0.016), r * 1.36, 16, r * 1.36, r * 1.1) # zoom ring
			m.paint(dark, GunMesh.STEEL)
			for s: float in [-1.0, 1.0]:
				var ring := c + Vector3(0.0, 0.0, s * length * 0.3)
				m.rod(ring + Vector3(0.0, 0.0, 0.009), ring - Vector3(0.0, 0.0, 0.009), r * 1.18, 14, r * 1.18, r * 0.98)
				m.box(ring + Vector3(0.0, -r - 0.012, 0.0), Vector3(0.024, 0.024, 0.02), 0.003)
				m.box(ring + Vector3(0.0, -r - 0.02, 0.0), Vector3(0.036, 0.009, 0.024), 0.002)
			# Turrets: up, right and left.
			m.paint(body.lightened(0.05), GunMesh.METAL)
			m.rod(c + Vector3(0.0, r * 0.9, 0.0), c + Vector3(0.0, r + 0.017, 0.0), 0.0105, 12)
			m.rod(c + Vector3(r * 0.9, 0.0, 0.0), c + Vector3(r + 0.015, 0.0, 0.0), 0.0095, 12)
			m.rod(c - Vector3(r * 0.9, 0.0, 0.0), c - Vector3(r + 0.012, 0.0, 0.0), 0.0105, 12)
			m.paint(def.color_accent, GunMesh.POLYMER)
			m.rod(c + Vector3(0.0, r + 0.012, 0.0), c + Vector3(0.0, r + 0.0145, 0.0), 0.0108, 12)
			return oy


## Four bars around a see-through window.
static func _window(m: GunMesh, c: Vector3, w: float, h: float, t: float, depth: float) -> void:
	m.box(c + Vector3(0.0, h * 0.5, 0.0), Vector3(w + t, t, depth), 0.001)
	m.box(c - Vector3(0.0, h * 0.5, 0.0), Vector3(w + t, t, depth), 0.001)
	m.box(c - Vector3(w * 0.5, 0.0, 0.0), Vector3(t, h, depth), 0.001)
	m.box(c + Vector3(w * 0.5, 0.0, 0.0), Vector3(t, h, depth), 0.001)


## A flattened hexagon to look through: level along the top and bottom, and
## coming to a point at either side.
static func _hexagon(m: GunMesh, c: Vector3, w: float, h: float, t: float, depth: float) -> void:
	var corners := func(half: Vector2) -> Array:
		var flat := half.x * 0.56
		return [Vector2(half.x, 0.0), Vector2(flat, half.y), Vector2(-flat, half.y), Vector2(-half.x, 0.0), Vector2(-flat, -half.y), Vector2(flat, -half.y)]
	var outer: Array = corners.call(Vector2(w, h) * 0.5)
	var inner: Array = corners.call(Vector2(w * 0.5 - t * 1.25, h * 0.5 - t))
	for i in 6:
		var k := (i + 1) % 6
		m.along([outer[i], outer[k], inner[k], inner[i]], c.z + depth * 0.5, c.z - depth * 0.5, 0.0005, c.y)


## The lit dot of a sight: red, so that something this small is found on any wall.
static func _dot(m: GunMesh, at: Vector3, def: WeaponDef) -> void:
	var away := Viewmodel.eye_distance(def) - OPTIC_Z - at.z if def.stock_length > 0.0 else Viewmodel.EYE_HAND
	m.paint(DOT, GunMesh.POLYMER, 1.0)
	m.rod(at, at - Vector3(0.0, 0.0, 0.0005), DOT_SIZE * away / OPTIC_SIZE * 0.5, 8)


# ---------------------------------------------------------------- knife and grenade

## A melee weapon: handle where a pistol's grip would be, pointing forward. With
## a hatchet or a hammer the end that does the work is the one facing down. The
## handle is as long as the figure's hand is wide, and what comes out in front of
## it is as long as the weapon's reach says (WeaponDef.tool_length()).
static func _blade(def: WeaponDef) -> Node3D:
	var tool := Node3D.new()
	tool.name = "Gun"
	var handle_mat := _mat(def.color_body, 0.8)
	var steel := _mat(def.color_accent, 0.3)
	var h := def.body_size
	var length := def.tool_length()
	var hafted := def.blade >= WeaponDef.BLADE_HATCHET
	var middle := Vector3(0.0, HANDLE_Y, HANDLE_Z)
	var front := middle + Vector3(0.0, 0.0, -h.z * 0.5)
	var tip := front + Vector3(0.0, 0.0, -length)
	# The handle of a hatchet goes on to its head.
	var haft := length - 0.03 if hafted else 0.0
	_box(tool, "Handle", middle + Vector3(0.0, 0.0, -haft * 0.5), h + Vector3(0.0, 0.0, haft), handle_mat)
	_box(tool, "Pommel", middle + Vector3(0.0, 0.0, h.z * 0.5 + 0.012), Vector3(h.x * 1.15, h.y * 1.1, 0.024), handle_mat if hafted else steel)
	match def.blade:
		WeaponDef.BLADE_HOOK:
			# A claw: short pieces, each turned further up than the last.
			const PIECES := 6
			var bend := func(i: int) -> Vector3:
				var up := 0.1 + 1.26 * i / (PIECES - 1.0)
				return Vector3(0.0, sin(up), -cos(up))
			var span := Vector3.ZERO
			for i in PIECES:
				span += bend.call(i)
			var piece := length / span.length()
			var at := front
			for i in PIECES:
				var dir: Vector3 = bend.call(i)
				var size := Vector3(0.011, 0.078 - i * 0.007, piece * 1.12)
				if i == PIECES - 1:
					_point(tool, at + dir * piece * 0.5, dir, size, steel)
				else:
					_box(tool, "Blade", at + dir * piece * 0.5, size, steel).rotation.x = asin(dir.y)
				at += dir * piece
			tip = at
			var ring := MeshInstance3D.new()
			var hoop := TorusMesh.new()
			hoop.inner_radius = 0.016
			hoop.outer_radius = 0.028
			hoop.rings = 12
			hoop.ring_segments = 6
			ring.mesh = hoop
			ring.material_override = steel
			ring.position = middle + Vector3(0.0, 0.0, h.z * 0.5 + 0.042)
			ring.rotation.z = PI * 0.5
			tool.add_child(ring)
		WeaponDef.BLADE_SPIKE:
			# Three-sided, with a bar in front of the knuckles.
			var spike := CylinderMesh.new()
			spike.bottom_radius = 0.024
			spike.top_radius = 0.002
			spike.height = length
			spike.radial_segments = 3
			spike.rings = 0
			var node := MeshInstance3D.new()
			node.name = "Spike"
			node.mesh = spike
			node.material_override = steel
			node.transform = Transform3D(FORWARD_UP, front + Vector3(0.0, 0.0, -length * 0.5))
			tool.add_child(node)
			_box(tool, "Guard", front + Vector3(0.0, -0.04, -0.012), Vector3(0.028, 0.17, 0.028), steel)
			_box(tool, "Knuckles", middle + Vector3(0.0, -0.125, 0.0), Vector3(0.028, 0.024, h.z + 0.04), steel)
			_box(tool, "Heel", middle + Vector3(0.0, -0.06, h.z * 0.5), Vector3(0.028, 0.13, 0.028), steel)
		WeaponDef.BLADE_MACHETE:
			# Straight along the back, wider towards the end, cut off at a slant.
			var root := length * 0.55
			_box(tool, "Blade", front + Vector3(0.0, -0.005, -root * 0.5), Vector3(0.01, 0.088, root), steel)
			var wide := length * 0.36
			_box(tool, "Belly", front + Vector3(0.0, -0.017, -root - wide * 0.5 + 0.004), Vector3(0.01, 0.112, wide), steel)
			var end := length - root - wide
			_point(tool, front + Vector3(0.0, -0.017, -root - wide - end * 0.5), Vector3.FORWARD, Vector3(0.01, 0.112, end), steel, 1.0)
			_box(tool, "Edge", front + Vector3(0.0, -0.073, -root - wide * 0.5), Vector3(0.006, 0.009, wide), _mat(def.color_accent.lightened(0.4), 0.2))
		WeaponDef.BLADE_HATCHET:
			var head := tip + Vector3(0.0, 0.0, 0.1)
			_box(tool, "Head", head, Vector3(0.07, 0.115, 0.115), steel)
			_box(tool, "Cheek", head + Vector3(0.0, -0.1, 0.0), Vector3(0.034, 0.115, 0.14), steel)
			_box(tool, "Blade", head + Vector3(0.0, -0.19, 0.0), Vector3(0.014, 0.08, 0.2), _mat(def.color_accent.lightened(0.3), 0.2))
			_box(tool, "Poll", head + Vector3(0.0, 0.078, 0.0), Vector3(0.08, 0.055, 0.092), steel)
			tip = head + Vector3(0.0, -0.23, 0.0)
		WeaponDef.BLADE_HAMMER:
			const HEAD := Vector3(0.135, 0.27, 0.135)
			var head := tip + Vector3(0.0, 0.0, HEAD.z * 0.5)
			_box(tool, "Head", head, HEAD, steel)
			for side: float in [-1.0, 1.0]:
				_box(tool, "Face", head + Vector3(0.0, side * (HEAD.y * 0.5 + 0.009), 0.0), Vector3(0.112, 0.022, 0.112), _mat(def.color_accent.lightened(0.25), 0.25))
			tip = head + Vector3(0.0, -HEAD.y * 0.5, 0.0)
		_:
			# A straight blade that runs along the handle's own line and narrows
			# evenly from both edges to a point on that line.
			_box(tool, "Guard", front + Vector3(0.0, 0.0, -0.012), Vector3(h.x * 1.2, h.y * 1.9, 0.024), steel)
			var flat := length * 0.76
			_box(tool, "Blade", front + Vector3(0.0, 0.0, -flat * 0.5), Vector3(0.011, 0.078, flat), steel)
			_point(tool, front + Vector3(0.0, 0.0, -flat - (length - flat) * 0.5), Vector3.FORWARD, Vector3(0.011, 0.078, length - flat), steel)
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = tip
	tool.add_child(muzzle)
	tool.set_meta("sight_height", 0.0)
	return tool


## The middle of a melee weapon's handle, from the grip point.
const HANDLE_Y := -0.03
const HANDLE_Z := 0.02
const FORWARD_UP := Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT) ## turns a mesh's own Y forwards


## The end of a blade, narrowing to a point along `dir`. `size` is how thick it
## is, how tall and how long; `lean` puts the point in the middle (0.5) or on its
## upper edge (1).
static func _point(parent: Node3D, at: Vector3, dir: Vector3, size: Vector3, mat: Material, lean := 0.5) -> MeshInstance3D:
	var mesh := PrismMesh.new()
	mesh.size = Vector3(size.y, size.z, size.x)
	mesh.left_to_right = lean
	var mi := MeshInstance3D.new()
	mi.name = "Tip"
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = Transform3D(Basis(Vector3.RIGHT, asin(clampf(dir.y, -1.0, 1.0))) * FORWARD_UP, at)
	parent.add_child(mi)
	return mi


## A hand grenade, about fist sized, centred on its middle. They are all lit the
## same way, so the fuze, the lever and the pin sit in the same place on each. A
## bottle has none of those: it has a rag, which burns unless it is `pinned`.
static func grenade(def: WeaponDef, pinned := false) -> Node3D:
	if def.casing == WeaponDef.CASING_SHELL:
		var shell := GunMesh.new()
		_launched(shell, shell, def, def.barrel_radius)
		var flying := Node3D.new()
		flying.name = "Grenade"
		_show(flying, "Body", shell.commit())
		return flying
	if def.casing == WeaponDef.CASING_BOTTLE:
		return _bottle(def, not pinned)
	var g := Node3D.new()
	g.name = "Grenade"
	var paint := _mat(def.color_body, 0.75)
	var dark := _mat(def.color_body.darkened(0.3), 0.8)
	var metal := _mat(def.color_accent, 0.4)
	match def.casing:
		WeaponDef.CASING_EGG:
			_round(g, 0.041, 0.112, 12, 7, paint)
			_disc(g, 0.0, 0.0425, 0.016, metal)
		WeaponDef.CASING_PUCK:
			_disc(g, -0.012, 0.054, 0.05, paint)
			_disc(g, -0.012, 0.0565, 0.018, dark)
			_box(g, "Neck", Vector3(0.0, 0.025, 0.0), Vector3(0.034, 0.04, 0.034), dark)
			for i in 3:
				var lamp := _box(g, "Lamp", Basis(Vector3.UP, TAU * i / 3.0) * Vector3(0.0, 0.014, 0.037), Vector3(0.012, 0.005, 0.012), _mat(Color(1.0, 0.2, 0.12), 0.3))
				lamp.rotation.y = TAU * i / 3.0
		WeaponDef.CASING_CAN:
			_disc(g, -0.008, 0.034, 0.105, paint)
			_disc(g, -0.056, 0.036, 0.008, dark)
			_disc(g, 0.04, 0.036, 0.008, dark)
			if def.effect == WeaponDef.EFFECT_FLASH:
				# Holes all round, for the light to get out by.
				for i in 6:
					var hole := _box(g, "Hole", Basis(Vector3.UP, TAU * i / 6.0) * Vector3(0.0, -0.008, 0.0325), Vector3(0.012, 0.06, 0.006), _mat(Color(0.07, 0.075, 0.08), 0.9))
					hole.rotation.y = TAU * i / 6.0
			else:
				_disc(g, 0.012, 0.0355, 0.02, metal)
		WeaponDef.CASING_BALL:
			_round(g, 0.033, 0.066, 10, 5, paint)
			_box(g, "Neck", Vector3(0.0, 0.036, 0.0), Vector3(0.02, 0.02, 0.02), dark)
			_disc(g, 0.0, 0.0345, 0.008, metal)
		_:
			_round(g, 0.045, 0.105, 10, 5, paint)
			_box(g, "Band", Vector3.ZERO, Vector3(0.094, 0.012, 0.094), dark)
	_box(g, "Fuze", Vector3(0.0, 0.058, 0.0), Vector3(0.026, 0.03, 0.026), metal)
	var lever := _box(g, "Lever", Vector3(0.027, 0.03, 0.0), Vector3(0.008, 0.075, 0.018), metal)
	lever.rotation.z = deg_to_rad(-22.0)
	if def.casing >= WeaponDef.CASING_PUCK:
		# Down the side of something this shape it stands straight.
		var beside: float = {WeaponDef.CASING_PUCK: 0.026, WeaponDef.CASING_CAN: 0.041, WeaponDef.CASING_BALL: 0.037}[def.casing]
		lever.position = Vector3(beside, 0.034, 0.0)
		lever.rotation.z = 0.0
	if pinned:
		var pin := grenade_pin(def)
		pin.position = PIN_AT
		g.add_child(pin)
	return g


static func _round(parent: Node3D, radius: float, height: float, sides: int, rings: int, mat: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = rings
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)


## A flat round piece `height` tall with its middle at `y`, narrower at the top
## if there is a `top`.
static func _disc(parent: Node3D, y: float, radius: float, height: float, mat: Material, top := 0.0) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top if top > 0.0 else radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 0
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position.y = y
	parent.add_child(mi)


static func _bottle(def: WeaponDef, burning: bool) -> Node3D:
	var g := Node3D.new()
	g.name = "Grenade"
	var glass := _mat(def.color_body, 0.12)
	var cloth := _mat(def.color_accent, 0.95)
	_disc(g, -0.016, 0.034, 0.1, glass)
	_disc(g, -0.02, 0.0348, 0.045, _mat(def.color_accent.darkened(0.25), 0.9))
	_disc(g, 0.048, 0.034, 0.028, glass, 0.013)
	_disc(g, 0.082, 0.0125, 0.042, glass)
	_disc(g, 0.102, 0.0155, 0.009, glass)
	# The rag, and the end of it that hangs down.
	_box(g, "Rag", Vector3(0.0, 0.114, 0.0), Vector3(0.019, 0.022, 0.017), cloth)
	var end := _box(g, "Rag", Vector3(0.019, 0.092, 0.002), Vector3(0.005, 0.05, 0.02), cloth)
	end.rotation.z = deg_to_rad(12.0)
	var fire := flame(0.052, 0.12)
	fire.position = Vector3(0.0, 0.112, 0.0)
	fire.visible = burning
	g.add_child(fire)
	return g


## A small flame that flickers by itself.
static func flame(width: float, height: float) -> MeshInstance3D:
	if _flame == null:
		_flame = CylinderMesh.new()
		_flame.top_radius = 0.0
		_flame.bottom_radius = 0.5
		_flame.height = 1.0
		_flame.radial_segments = 6
		_flame.rings = 2
		var mat := ShaderMaterial.new()
		mat.shader = load("res://client/fx/flames.gdshader")
		mat.set_shader_parameter("full", 1.0)
		_flame.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "Flame"
	mi.mesh = _flame
	mi.scale = Vector3(width, height, width)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Where the other hand has to be to get a grenade going.
static func pin_at(def: WeaponDef) -> Vector3:
	return RAG_AT if def.casing == WeaponDef.CASING_BOTTLE else PIN_AT


## What the other hand holds for that: a pin, or a lighter with its flame where
## the pin would be.
static func grenade_pin(def: WeaponDef) -> Node3D:
	return _lighter() if def.casing == WeaponDef.CASING_BOTTLE else _ring_pin(def)


static func _lighter() -> Node3D:
	var pin := Node3D.new()
	pin.name = "Pin"
	var steel := _mat(Color(0.62, 0.63, 0.66), 0.3)
	_box(pin, "Case", Vector3(-0.012, -0.05, 0.0), Vector3(0.03, 0.045, 0.013), steel)
	_box(pin, "Wick", Vector3(-0.012, -0.024, 0.0), Vector3(0.016, 0.012, 0.01), _mat(Color(0.2, 0.2, 0.22), 0.6))
	var lid := _box(pin, "Lid", Vector3(-0.036, -0.022, 0.0), Vector3(0.02, 0.026, 0.013), steel)
	lid.rotation.z = deg_to_rad(20.0)
	var fire := flame(0.016, 0.034)
	fire.position = Vector3(-0.012, -0.02, 0.0)
	pin.add_child(fire)
	return pin


## The pin of a grenade, with the ring to pull it by. It comes out towards -x.
static func _ring_pin(def: WeaponDef) -> Node3D:
	var pin := Node3D.new()
	pin.name = "Pin"
	var metal := _mat(def.color_accent, 0.4)
	_box(pin, "Rod", Vector3(0.012, 0.0, 0.0), Vector3(0.036, 0.006, 0.006), metal)
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.016
	mesh.outer_radius = 0.022
	mesh.rings = 12
	mesh.ring_segments = 6
	ring.mesh = mesh
	ring.material_override = metal
	ring.position.x = -0.026
	ring.rotation.x = PI * 0.5
	pin.add_child(ring)
	return pin


## Bounding box of everything drawn, in the gun's own space.
static func bounds(gun: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
		var part := _local_to(gun, mi) * mi.mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box


static func _local_to(root: Node3D, node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != root:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


static func _box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.name = node_name
	parent.add_child(mi)
	return mi


static func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var key := "%s|%.2f" % [color.to_html(), roughness]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = 0.15
	_materials[key] = m
	return m
