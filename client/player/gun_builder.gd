class_name GunBuilder
extends RefCounted
## Builds a placeholder gun out of boxes and cylinders from the numbers in a
## WeaponDef, with whatever attachments that definition carries. The gun points
## down -Z with its origin at the grip.
##
## The contract the viewmodel and the player figure animate against, which a
## hand-made model_scene has to provide too:
##   nodes  "Mag", "Muzzle", and optionally "Pump" or "Bolt" for guns worked by hand
##   meta   "sight_height"  where the eye lines up when aiming
##          "support"       where the other hand holds on (only with a grip fitted)

static var _materials := {}
static var _tubes := {}


static func build(def: WeaponDef) -> Node3D:
	if def.model_scene != null:
		var custom := def.model_scene.instantiate() as Node3D
		if custom != null:
			return custom
	if def.is_melee():
		return _knife(def)
	if def.slot_type == WeaponDef.SLOT_GRENADE:
		return grenade(def)
	var gun := Node3D.new()
	gun.name = "Gun"
	var body_mat := _mat(def.color_body, 0.55)
	var accent_mat := _mat(def.color_accent, 0.45)
	var dark_mat := _mat(def.color_body.darkened(0.45), 0.7)

	var b := def.body_size
	var front := -(b.z - 0.09) # z of the body's front face
	var long_gun := def.stock_length > 0.0
	_box(gun, "Body", Vector3(0.0, b.y * 0.5, front * 0.5 + 0.045), b, body_mat)
	var grip := _box(gun, "Grip", Vector3(0.0, -0.045, 0.03), Vector3(b.x * 0.85, 0.1, 0.045), dark_mat)
	grip.rotation.x = deg_to_rad(-14.0)
	# Accent panel along the receiver.
	_box(gun, "Accent", Vector3(0.0, b.y * 0.55, front * 0.5 + 0.02), Vector3(b.x + 0.004, b.y * 0.28, b.z * 0.42), accent_mat)

	# Barrel, with a handguard on anything long enough to need one.
	var barrel_y := b.y * 0.62
	var barrel_len := def.barrel_length
	if def.barrel != null and def.barrel.shape == 3:
		barrel_len += def.barrel.length
	var handguard := 0.0
	if barrel_len > 0.0:
		_cylinder(gun, "Barrel", Vector3(0.0, barrel_y, front - barrel_len * 0.5), def.barrel_radius, barrel_len, dark_mat)
		if def.barrel_length > 0.2:
			handguard = def.barrel_length * 0.62
			var hg_size := Vector3(b.x * 0.9, b.y * 0.62, handguard)
			var hg_pos := Vector3(0.0, b.y * 0.56, front - handguard * 0.5)
			if def.action == WeaponDef.ACTION_PUMP:
				# The fore-end slides, so it is its own node, a little shorter and fatter.
				var pump := Node3D.new()
				pump.name = "Pump"
				pump.position = hg_pos + Vector3(0.0, -b.y * 0.2, -handguard * 0.12)
				gun.add_child(pump)
				_box(pump, "PumpMesh", Vector3.ZERO, Vector3(b.x * 1.05, b.y * 0.6, handguard * 0.55), dark_mat)
			else:
				_box(gun, "Handguard", hg_pos, hg_size, body_mat)
	var muzzle_z := front - barrel_len
	if def.barrel != null:
		muzzle_z = _muzzle_device(gun, def, Vector3(0.0, barrel_y, muzzle_z), dark_mat)

	if long_gun:
		_box(gun, "Stock", Vector3(0.0, b.y * 0.42, 0.09 + def.stock_length * 0.5), Vector3(b.x * 0.75, b.y * 0.7, def.stock_length), body_mat)
		_box(gun, "Butt", Vector3(0.0, b.y * 0.36, 0.09 + def.stock_length), Vector3(b.x * 0.95, b.y * 1.05, 0.025), dark_mat)

	_magazine(gun, def, front, accent_mat, dark_mat)

	if def.action == WeaponDef.ACTION_BOLT:
		var bolt := Node3D.new()
		bolt.name = "Bolt"
		bolt.position = Vector3(b.x * 0.5, b.y * 0.78, front * 0.2)
		gun.add_child(bolt)
		_box(bolt, "BoltArm", Vector3(0.02, -0.004, 0.0), Vector3(0.04, 0.009, 0.011), accent_mat)
		_box(bolt, "BoltKnob", Vector3(0.043, -0.012, 0.0), Vector3(0.018, 0.018, 0.018), accent_mat)

	# Sights. sight_height is where the eye lines up when aiming.
	var sight_y := b.y + 0.018
	if def.sight != null:
		sight_y = _optic(gun, def, front, dark_mat)
	else:
		_box(gun, "RearSightL", Vector3(-0.011, sight_y - 0.004, 0.02), Vector3(0.008, 0.02, 0.012), dark_mat)
		_box(gun, "RearSightR", Vector3(0.011, sight_y - 0.004, 0.02), Vector3(0.008, 0.02, 0.012), dark_mat)
		var fz := front - (def.barrel_length * 0.55 if def.barrel_length > 0.2 else -0.02)
		_box(gun, "FrontSight", Vector3(0.0, sight_y - 0.006, fz), Vector3(0.005, 0.024, 0.008), _emissive(def.color_accent.lightened(0.2)))
	gun.set_meta("sight_height", sight_y)

	if def.grip != null and long_gun:
		var under := b.y * 0.25 if handguard > 0.0 else 0.0
		var gz := front - handguard * 0.45 if handguard > 0.0 else front + 0.035
		var hold := Vector3(-0.004, under - 0.045, gz)
		match def.grip.shape:
			1: # angled: a wedge sloping back towards the trigger
				var wedge := _box(gun, "ForeGrip", Vector3(0.0, under - 0.024, gz), Vector3(0.028, 0.034, 0.1), dark_mat)
				wedge.rotation.x = deg_to_rad(24.0)
				hold = Vector3(-0.004, under - 0.03, gz)
			2: # stubby
				_box(gun, "ForeGrip", Vector3(0.0, under - 0.026, gz), Vector3(0.032, 0.052, 0.036), dark_mat)
				hold = Vector3(-0.004, under - 0.03, gz)
			_: # vertical
				_box(gun, "ForeGrip", Vector3(0.0, under - 0.045, gz), Vector3(0.027, 0.09, 0.03), dark_mat)
		_box(gun, "ForeGripRail", Vector3(0.0, under - 0.004, gz), Vector3(0.022, 0.008, 0.06), dark_mat)
		gun.set_meta("support", hold)

	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0.0, barrel_y, muzzle_z - 0.01)
	gun.add_child(muzzle)
	return gun


## A knife: handle where a pistol's grip would be, blade pointing forward.
static func _knife(def: WeaponDef) -> Node3D:
	var knife := Node3D.new()
	knife.name = "Gun"
	var handle_mat := _mat(def.color_body, 0.8)
	var steel := _mat(def.color_accent, 0.3)
	var h := def.body_size
	var y := -0.03
	_box(knife, "Handle", Vector3(0.0, y, 0.02), h, handle_mat)
	_box(knife, "Pommel", Vector3(0.0, y, 0.02 + h.z * 0.5 + 0.006), Vector3(h.x * 1.15, h.y * 1.1, 0.012), steel)
	var front := 0.02 - h.z * 0.5
	_box(knife, "Guard", Vector3(0.0, y, front - 0.005), Vector3(h.x * 1.2, h.y * 1.9, 0.01), steel)
	var blade := def.barrel_length
	# A straight blade that runs along the handle's own line and narrows evenly
	# from both edges to a point on that line.
	var flat := blade * 0.76
	_box(knife, "Blade", Vector3(0.0, y, front - 0.01 - flat * 0.5), Vector3(0.0045, 0.03, flat), steel)
	var point := PrismMesh.new()
	point.size = Vector3(0.03, blade - flat, 0.0045)
	var tip := MeshInstance3D.new()
	tip.name = "Tip"
	tip.mesh = point
	tip.material_override = steel
	# The prism's point is up its own Y; turn that to face forwards.
	tip.transform = Transform3D(Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT), Vector3(0.0, y, front - 0.01 - flat - (blade - flat) * 0.5))
	knife.add_child(tip)
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0.0, y, front - 0.01 - blade)
	knife.add_child(muzzle)
	knife.set_meta("sight_height", 0.0)
	return knife


## A hand grenade, about fist sized, centred on its middle.
static func grenade(def: WeaponDef) -> Node3D:
	var g := Node3D.new()
	g.name = "Grenade"
	var body_mat := _mat(def.color_body, 0.75)
	var metal := _mat(def.color_accent, 0.4)
	var body := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.045
	mesh.height = 0.105
	mesh.radial_segments = 10
	mesh.rings = 5
	body.mesh = mesh
	body.material_override = body_mat
	g.add_child(body)
	_box(g, "Band", Vector3.ZERO, Vector3(0.094, 0.012, 0.094), _mat(def.color_body.darkened(0.3), 0.8))
	_box(g, "Fuze", Vector3(0.0, 0.058, 0.0), Vector3(0.026, 0.03, 0.026), metal)
	var lever := _box(g, "Lever", Vector3(0.027, 0.03, 0.0), Vector3(0.008, 0.075, 0.018), metal)
	lever.rotation.z = deg_to_rad(-22.0)
	return g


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


## Suppressor, compensator or brake on the end of the barrel. Returns the z of
## the new muzzle.
static func _muzzle_device(gun: Node3D, def: WeaponDef, at: Vector3, mat: Material) -> float:
	var att := def.barrel
	var r := def.barrel_radius
	match att.shape:
		0: # suppressor
			var length := att.length if def.stock_length > 0.0 else att.length * 0.75
			_cylinder(gun, "Suppressor", at + Vector3(0.0, 0.0, -length * 0.5), maxf(r * 1.9, 0.021), length, mat, 10)
			return at.z - length
		1: # compensator: a short collar with ports cut in the top
			_cylinder(gun, "Compensator", at + Vector3(0.0, 0.0, -att.length * 0.5), r * 1.55, att.length, mat, 8)
			var port_mat := _mat(Color(0.03, 0.03, 0.035), 0.9)
			for i in 2:
				_box(gun, "Port%d" % i, at + Vector3(0.0, r * 1.5, -att.length * (0.3 + 0.4 * i)), Vector3(r * 1.3, 0.004, att.length * 0.2), port_mat)
			return at.z - att.length
		2: # brake: a block wider than the barrel
			_box(gun, "Brake", at + Vector3(0.0, 0.0, -att.length * 0.5), Vector3(r * 3.6, r * 2.5, att.length), mat)
			_box(gun, "BrakePort", at + Vector3(0.0, 0.0, -att.length * 0.5), Vector3(r * 3.7, r * 1.1, att.length * 0.4), _mat(Color(0.03, 0.03, 0.035), 0.9))
			return at.z - att.length
		4: # choke tube: a collar that steps the muzzle down, longer the tighter it is
			_cylinder(gun, "ChokeCollar", at + Vector3(0.0, 0.0, -0.009), r * 1.45, 0.018, mat, 10)
			_cylinder(gun, "Choke", at + Vector3(0.0, 0.0, -att.length * 0.5), r * 1.2, att.length, mat, 10)
			return at.z - att.length
		5: # duckbill: a straight-sided mouth slotted across, the slot opening out towards the muzzle
			_cylinder(gun, "DuckbillCollar", at + Vector3(0.0, 0.0, -0.01), r * 1.4, 0.02, mat, 10)
			for side: float in [-1.0, 1.0]:
				_jaw(gun, "DuckbillJaw", at, side, r * 2.4, r * 1.2, r * 0.5, r * 0.95, att.length, mat)
			return at.z - att.length
	return at.z


## Magazine: its own node so the reload animation can move it.
static func _magazine(gun: Node3D, def: WeaponDef, front: float, accent_mat: Material, dark_mat: Material) -> void:
	var b := def.body_size
	var m := def.mag_dims
	var style := def.mag_style
	if style == 0:
		style = 2 if m.z > m.y * 2.0 else 1
	var mag := Node3D.new()
	mag.name = "Mag"
	match style:
		2: # tube under the barrel
			mag.position = Vector3(0.0, b.y * 0.2, front - m.z * 0.5 + 0.05)
			_box(mag, "MagMesh", Vector3.ZERO, m, accent_mat)
		3: # drum
			mag.position = Vector3(0.0, -m.y * 0.5 + 0.01, front * 0.42)
			var drum := _cylinder(mag, "MagMesh", Vector3.ZERO, m.y * 0.5, m.x, dark_mat, 12)
			drum.rotation = Vector3(0.0, 0.0, PI * 0.5)
		4: # revolver cylinder, set into the frame
			mag.position = Vector3(0.0, b.y * 0.55, front * 0.42)
			_cylinder(mag, "MagMesh", Vector3.ZERO, m.x * 0.5, m.z, accent_mat, 10)
		_:
			if def.stock_length <= 0.0:
				mag.position = Vector3(0.0, -m.y * 0.5 + 0.01, 0.03) # pistol: inside the grip
			else:
				mag.position = Vector3(0.0, -m.y * 0.5 + 0.005, front * 0.42)
				mag.rotation.x = deg_to_rad(8.0)
			_box(mag, "MagMesh", Vector3.ZERO, m, dark_mat)
	gun.add_child(mag)


## An optic on top of the receiver. Returns the height of its sight line.
static func _optic(gun: Node3D, def: WeaponDef, front: float, mat: Material) -> float:
	var b := def.body_size
	var att := def.sight
	var long_gun := def.stock_length > 0.0
	var oz := front * 0.45 if long_gun else front * 0.25
	var dot_mat := _emissive(def.color_accent)
	match att.shape:
		0: # reflex: one small hoop on a low base
			var w := 0.03 if long_gun else 0.024
			var h := 0.026 if long_gun else 0.02
			var t := 0.004
			var oy := b.y + 0.012 + h * 0.5
			_box(gun, "OpticBase", Vector3(0.0, b.y + 0.005, oz + 0.012), Vector3(w * 0.8, 0.01, 0.05), mat)
			_frame(gun, Vector3(0.0, oy, oz - 0.008), w, h, t, 0.007, mat)
			_dot(gun, Vector3(0.0, oy, oz - 0.008), dot_mat)
			return oy
		1: # holo: a boxed window
			var oy := b.y + 0.045
			_frame(gun, Vector3(0.0, oy, oz), 0.05, 0.05, 0.007, 0.12, mat)
			_box(gun, "OpticMount", Vector3(0.0, b.y + 0.01, oz), Vector3(0.02, 0.02, 0.072), mat)
			_dot(gun, Vector3(0.0, oy, oz - 0.054), dot_mat)
			return oy
		_: # scope: a hollow tube with a wider bell at each end
			var length := att.length
			var r := 0.017
			var oy := b.y + 0.014 + r + 0.012
			var centre := Vector3(0.0, oy, oz + 0.02)
			_tube(gun, "ScopeTube", centre, r, length, mat)
			_tube(gun, "ScopeBell", centre + Vector3(0.0, 0.0, -length * 0.5 - 0.02), r * 1.5, 0.05, mat)
			_tube(gun, "ScopeEye", centre + Vector3(0.0, 0.0, length * 0.5 + 0.012), r * 1.25, 0.035, mat)
			for side in [-1.0, 1.0]:
				_box(gun, "ScopeRing", centre + Vector3(0.0, -r - 0.004, side * length * 0.28), Vector3(0.022, 0.026, 0.02), mat)
			_box(gun, "ScopeTurret", centre + Vector3(0.0, r + 0.006, 0.0), Vector3(0.016, 0.014, 0.018), mat)
			return oy


## Four thin bars around a see-through window.
static func _frame(gun: Node3D, centre: Vector3, w: float, h: float, t: float, depth: float, mat: Material) -> void:
	_box(gun, "OpticTop", centre + Vector3(0.0, h * 0.5, 0.0), Vector3(w + t, t, depth), mat)
	_box(gun, "OpticBottom", centre + Vector3(0.0, -h * 0.5, 0.0), Vector3(w + t, t, depth), mat)
	_box(gun, "OpticLeft", centre + Vector3(-w * 0.5, 0.0, 0.0), Vector3(t, h, depth), mat)
	_box(gun, "OpticRight", centre + Vector3(w * 0.5, 0.0, 0.0), Vector3(t, h, depth), mat)


static func _dot(gun: Node3D, at: Vector3, mat: Material) -> void:
	var dot := _box(gun, "OpticDot", at, Vector3(0.0035, 0.0035, 0.001), mat)
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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


## A solid cylinder lying along the gun.
static func _cylinder(parent: Node3D, node_name: String, pos: Vector3, radius: float, length: float, mat: Material, sides := 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = length
	cyl.radial_segments = sides
	cyl.rings = 1
	mi.mesh = cyl
	mi.material_override = mat
	mi.rotation.x = PI * 0.5
	mi.position = pos
	mi.name = node_name
	parent.add_child(mi)
	return mi


## A hollow tube lying along the gun, open at both ends so you can see through it.
static func _tube(parent: Node3D, node_name: String, pos: Vector3, radius: float, length: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _tube_mesh(radius, radius * 0.8, length)
	mi.material_override = mat
	mi.position = pos
	mi.name = node_name
	parent.add_child(mi)
	return mi


static func _tube_mesh(outer: float, inner: float, length: float) -> ArrayMesh:
	var key := "%.4f|%.4f|%.4f" % [outer, inner, length]
	if _tubes.has(key):
		return _tubes[key]
	const SIDES := 12
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var half := length * 0.5
	for i in SIDES:
		var a0 := TAU * i / SIDES
		var a1 := TAU * (i + 1) / SIDES
		var d0 := Vector3(cos(a0), sin(a0), 0.0)
		var d1 := Vector3(cos(a1), sin(a1), 0.0)
		var back := Vector3(0.0, 0.0, half)
		var fore := Vector3(0.0, 0.0, -half)
		# Outside wall, inside wall, and the two rims.
		_quad(verts, normals, d0 * outer + back, d1 * outer + back, d1 * outer + fore, d0 * outer + fore, (d0 + d1).normalized())
		_quad(verts, normals, d1 * inner + back, d0 * inner + back, d0 * inner + fore, d1 * inner + fore, -(d0 + d1).normalized())
		_quad(verts, normals, d0 * inner + back, d1 * inner + back, d1 * outer + back, d0 * outer + back, Vector3.BACK)
		_quad(verts, normals, d1 * inner + fore, d0 * inner + fore, d0 * outer + fore, d1 * outer + fore, Vector3.FORWARD)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_tubes[key] = mesh
	return mesh


## One jaw of a duckbill, above (`side` 1) or below (-1) the bore, running
## forward from `pos`. Its outside is straight along the barrel; its inside
## slopes away from the bore, from `inner_base` at the back to `inner_tip` at
## the lip, so the slot between two jaws widens towards the muzzle.
static func _jaw(parent: Node3D, node_name: String, pos: Vector3, side: float, width: float, outer: float, inner_base: float, inner_tip: float, length: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var key := "jaw|%.0f|%.4f|%.4f|%.4f|%.4f|%.4f" % [side, width, outer, inner_base, inner_tip, length]
	if not _tubes.has(key):
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var corners := []
		for x: float in [-width * 0.5, width * 0.5]:
			corners.append([
				Vector3(x, side * outer, 0.0), Vector3(x, side * outer, -length),
				Vector3(x, side * inner_tip, -length), Vector3(x, side * inner_base, 0.0)])
		var l: Array = corners[0]
		var h: Array = corners[1]
		_quad(verts, normals, l[0], h[0], h[1], l[1], Vector3(0.0, side, 0.0))
		_quad(verts, normals, l[3], h[3], h[2], l[2], Vector3(0.0, -side * length, inner_base - inner_tip).normalized())
		_quad(verts, normals, l[1], h[1], h[2], l[2], Vector3.FORWARD)
		_quad(verts, normals, l[0], h[0], h[3], l[3], Vector3.BACK)
		_quad(verts, normals, l[0], l[1], l[2], l[3], Vector3.LEFT)
		_quad(verts, normals, h[0], h[1], h[2], h[3], Vector3.RIGHT)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_tubes[key] = mesh
	mi.mesh = _tubes[key]
	mi.material_override = mat
	mi.position = pos
	mi.name = node_name
	parent.add_child(mi)
	return mi


## Two triangles for a flat four-sided face, wound to face along `normal`.
static func _quad(verts: PackedVector3Array, normals: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	var tris := [a, b, c, a, c, d]
	# Godot's front faces are clockwise: flip if this one came out the other way.
	if (b - a).cross(c - a).dot(normal) > 0.0:
		tris = [a, c, b, a, d, c]
	for v: Vector3 in tris:
		verts.append(v)
		normals.append(normal)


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


static func _emissive(color: Color) -> StandardMaterial3D:
	var key := "e|%s" % color.to_html()
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 1.6
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_materials[key] = m
	return m
