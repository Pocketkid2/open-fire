class_name GunBuilder
extends RefCounted
## Builds a placeholder gun out of boxes and cylinders from the numbers in a
## WeaponDef. The gun points down -Z with its origin at the grip. Named child
## nodes ("Mag", "Muzzle") and the "sight_height" metadata are the contract the
## viewmodel animates against; a hand-made model_scene only has to provide the same.

static var _materials := {}


static func build(def: WeaponDef) -> Node3D:
	if def.model_scene != null:
		var custom := def.model_scene.instantiate() as Node3D
		if custom != null:
			return custom
	var gun := Node3D.new()
	gun.name = "Gun"
	var body_mat := _mat(def.color_body, 0.55)
	var accent_mat := _mat(def.color_accent, 0.45)
	var dark_mat := _mat(def.color_body.darkened(0.45), 0.7)

	var b := def.body_size
	var front := -(b.z - 0.09) # z of the body's front face
	_box(gun, "Body", Vector3(0.0, b.y * 0.5, front * 0.5 + 0.045), b, body_mat)
	# Grip.
	var grip := _box(gun, "Grip", Vector3(0.0, -0.045, 0.03), Vector3(b.x * 0.85, 0.1, 0.045), dark_mat)
	grip.rotation.x = deg_to_rad(-14.0)
	# Accent panel along the receiver.
	_box(gun, "Accent", Vector3(0.0, b.y * 0.55, front * 0.5 + 0.02), Vector3(b.x + 0.004, b.y * 0.28, b.z * 0.42), accent_mat)

	# Barrel, with a handguard on anything long enough to need one.
	if def.barrel_length > 0.0:
		var barrel := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = def.barrel_radius
		cyl.bottom_radius = def.barrel_radius
		cyl.height = def.barrel_length
		cyl.radial_segments = 8
		cyl.rings = 1
		barrel.mesh = cyl
		barrel.material_override = dark_mat
		barrel.rotation.x = PI * 0.5
		barrel.position = Vector3(0.0, b.y * 0.62, front - def.barrel_length * 0.5)
		barrel.name = "Barrel"
		gun.add_child(barrel)
		if def.barrel_length > 0.2:
			var hg_len := def.barrel_length * 0.62
			_box(gun, "Handguard", Vector3(0.0, b.y * 0.56, front - hg_len * 0.5), Vector3(b.x * 0.9, b.y * 0.62, hg_len), body_mat)

	if def.stock_length > 0.0:
		_box(gun, "Stock", Vector3(0.0, b.y * 0.42, 0.09 + def.stock_length * 0.5), Vector3(b.x * 0.75, b.y * 0.7, def.stock_length), body_mat)
		_box(gun, "Butt", Vector3(0.0, b.y * 0.36, 0.09 + def.stock_length), Vector3(b.x * 0.95, b.y * 1.05, 0.025), dark_mat)

	# Magazine: its own node so the reload animation can move it.
	var mag := Node3D.new()
	mag.name = "Mag"
	var m := def.mag_dims
	var is_tube := m.z > m.y * 2.0 # shotgun-style tube under the barrel
	if is_tube:
		mag.position = Vector3(0.0, b.y * 0.2, front - m.z * 0.5 + 0.05)
	elif def.stock_length <= 0.0:
		mag.position = Vector3(0.0, -m.y * 0.5 + 0.01, 0.03) # pistol: inside the grip
	else:
		mag.position = Vector3(0.0, -m.y * 0.5 + 0.005, front * 0.42)
		mag.rotation.x = deg_to_rad(8.0)
	_box(mag, "MagMesh", Vector3.ZERO, m, accent_mat if is_tube else dark_mat)
	gun.add_child(mag)

	# Sights. sight_height is where the eye lines up when aiming.
	var sight_y := b.y + 0.018
	if def.has_optic:
		var oy := b.y + 0.045
		var oz := front * 0.45
		var w := 0.05
		var t := 0.007
		var l := 0.12
		_box(gun, "OpticTop", Vector3(0.0, oy + w * 0.5, oz), Vector3(w + t, t, l), dark_mat)
		_box(gun, "OpticBottom", Vector3(0.0, oy - w * 0.5, oz), Vector3(w + t, t, l), dark_mat)
		_box(gun, "OpticLeft", Vector3(-w * 0.5, oy, oz), Vector3(t, w, l), dark_mat)
		_box(gun, "OpticRight", Vector3(w * 0.5, oy, oz), Vector3(t, w, l), dark_mat)
		_box(gun, "OpticMount", Vector3(0.0, b.y + 0.01, oz), Vector3(0.02, 0.02, l * 0.6), dark_mat)
		var dot := _box(gun, "OpticDot", Vector3(0.0, oy, oz - l * 0.45), Vector3(0.004, 0.004, 0.001), _emissive(def.color_accent))
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sight_y = oy
	else:
		_box(gun, "RearSightL", Vector3(-0.011, sight_y - 0.004, 0.02), Vector3(0.008, 0.02, 0.012), dark_mat)
		_box(gun, "RearSightR", Vector3(0.011, sight_y - 0.004, 0.02), Vector3(0.008, 0.02, 0.012), dark_mat)
		var fz := front - (def.barrel_length * 0.55 if def.barrel_length > 0.2 else -0.02)
		_box(gun, "FrontSight", Vector3(0.0, sight_y - 0.006, fz), Vector3(0.005, 0.024, 0.008), _emissive(def.color_accent.lightened(0.2)))
	gun.set_meta("sight_height", sight_y)

	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0.0, b.y * 0.62, front - def.barrel_length - 0.01)
	gun.add_child(muzzle)
	return gun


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
