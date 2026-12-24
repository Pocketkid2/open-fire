extends SceneTree
## Renders a contact sheet of character poses and first-person weapon poses so
## visuals can be checked without playing. Needs a window (not --headless):
##   godot --path . --resolution 1920x1080 --script tests/visual_gallery.gd -- --out=/tmp/gallery.png
## Add --characters for a sheet of the player figure alone, from all sides and
## in every pose, and --hitboxes to draw the server's hitboxes over each figure.
## --guns shows every weapon bare and fitted out, --held shows them in hand,
## --reloads shows each kind of reload in twelve steps. For --guns and --reloads,
## --gun=<name> picks one gun, and --reloads takes --attach="<name>, <name>" too,
## --moments=0.2,0.5 to pick them, --loaded for a gun that was not empty and
## --under for what is fitted under it.
## --glass shows a window on every map that has them, whole and breaking,
## --ragdoll is a time-lapse of figures falling and their guns landing.

const CELL := Vector2i(640, 360)

var _map: MapBase
var _cam: Camera3D
var _shots: Array[Image] = []
var _cell := 0
var _cells_dir := ""


func _initialize() -> void:
	WeaponDB.load_all()
	Settings.load_settings()
	# With --cells=<folder> every view is also saved on its own at full size.
	_cells_dir = CmdArgs.get_string("cells", "")
	if _cells_dir != "":
		DirAccess.make_dir_recursive_absolute(_cells_dir)
	root.size = Vector2i(1280, 720) if _cells_dir != "" else CELL
	_map = MapDB.instantiate("crossdock")
	root.add_child(_map)
	_cam = Camera3D.new()
	_cam.near = 0.03
	_cam.fov = 80.0
	root.add_child(_cam)
	_cam.make_current()
	_run.call_deferred()


func _run() -> void:
	for i in 4:
		await process_frame
	if CmdArgs.has("characters"):
		await _character_sheet()
	elif CmdArgs.has("guns"):
		await _gun_sheet()
	elif CmdArgs.has("reloads"):
		await _reload_sheet()
	elif CmdArgs.has("held"):
		await _held_sheet()
	elif CmdArgs.has("glass"):
		await _glass_sheet()
	elif CmdArgs.has("ragdoll"):
		await _ragdoll_sheet()
	else:
		await _characters()
		await _weapon_pose(0, 0, {})
		await _weapon_pose(0, 0, {"aim": 1.0})
		await _weapon_pose(0, 0, {"sprint": 1.0})
		await _weapon_pose(0, 0, {"reload": 0.3})
		await _weapon_pose(0, 0, {"reload": 0.75})
		for id in range(1, WeaponDB.defs.size()):
			if WeaponDB.get_def(id).slot_type != WeaponDef.SLOT_GRENADE:
				await _weapon_pose(id, WeaponDB.default_mods(id), {})
		await _weapon_pose(WeaponDB.melee_id, 0, {"swing": 0.1})
		await _weapon_pose(0, 0, {"stab": 0.08})
		await _weapon_pose(0, 0, {"stab": 0.25})
		for moment: float in [0.12, 0.28, 0.38, 0.55]:
			await _weapon_pose(0, 0, {"point": moment})
		await _weapon_pose(0, 0, {"point": 0.55, "aim": 1.0})
		await _weapon_pose(WeaponDB.melee_id, 0, {"point": 0.55})
		await _weapon_pose(0, 0, {"throw": 0.42})
		await _weapon_pose(0, 0, {"throw": 0.2})
		await _weapon_pose(WeaponDB.find("Bramble Shotgun"), 0, {"cycle": 0.5})
		await _weapon_pose(WeaponDB.find("Goshawk Bolt Rifle"), 0, {"cycle": 0.5})
		for n: String in ["Badger LMG", "Harrier Sniper Rifle"]:
			await _weapon_pose(WeaponDB.find(n), WeaponDB.default_mods(WeaponDB.find(n)), {"prone": true})
		await _weapon_pose(0, 0, {"vault": 0.15})
		await _weapon_pose(0, 0, {"vault": 0.4})
		await _weapon_pose(0, 0, {"vault": 0.75})
		await _weapon_pose(0, _mods(0, ["Reflex Sight", "Suppressor", "Vertical Grip"]), {})
		await _weapon_pose(0, _mods(0, ["Reflex Sight", "Suppressor", "Vertical Grip"]), {"aim": 1.0})
		await _weapon_pose(1, _mods(1, ["Holo Sight", "Compensator", "Angled Grip"]), {"aim": 1.0})
		await _weapon_pose(2, _mods(2, ["Ranger Scope", "Muzzle Brake", "Stubby Grip"]), {})
	_finish()


## Attachment names to the packed choice for weapon `id`.
func _mods(id: int, names: Array) -> int:
	var mods := 0
	for n: String in names:
		var att := WeaponDB.find_attachment(n)
		if att == null:
			push_error("no attachment called %s" % n)
			continue
		mods = WeaponDB.with_mod(mods, att.slot, att.index)
	var clean := WeaponDB.clean_mods(id, mods)
	if clean != mods:
		print("NOTE ", WeaponDB.get_def(id).display_name, " cannot take all of ", names)
	return clean


func _finish() -> void:
	var out := CmdArgs.get_string("out", "user://gallery.png")
	var rows := maxi((_shots.size() + 2) / 3, 1)
	var sheet := Image.create(CELL.x * 3, CELL.y * rows, false, Image.FORMAT_RGB8)
	for i in _shots.size():
		sheet.blit_rect(_shots[i], Rect2i(Vector2i.ZERO, CELL), Vector2i((i % 3) * CELL.x, (i / 3) * CELL.y))
	sheet.save_png(out)
	print("GALLERY ", out)
	quit()


func _grab() -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if _cells_dir != "":
		img.save_png("%s/cell_%d.png" % [_cells_dir, _cell])
	if img.get_size() != CELL:
		img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	_shots.append(img)
	_cell += 1


func _characters() -> void:
	var base := Vector3(-30.0, 0.0, -3.0)
	var A := PlayerState.F_ALIVE | PlayerState.F_ON_FLOOR
	# [team, weapon, flags, crouch, pitch, speed]
	var poses := [
		[0, 0, A, 0.0, 0.0, 0.0],
		[1, 2, A, 0.0, 0.0, 5.0],
		[0, 3, A | PlayerState.F_SPRINTING, 0.0, 0.0, PlayerMotor.SPRINT_SPEED],
		[1, 5, A | PlayerState.F_CROUCHED, 1.0, 0.0, 0.0],
		[0, 0, A | PlayerState.F_SLIDING | PlayerState.F_CROUCHED, 1.0, 0.0, 9.0],
		[1, 7, A, 0.0, 0.6, 0.0],
		[0, 6, PlayerState.F_ALIVE, 0.0, 0.0, 3.0],
		[1, 4, A, 0.0, 0.0, 0.0],
	]
	var models: Array[CharacterModel] = []
	for i in poses.size():
		var p: Array = poses[i]
		var m := CharacterModel.new(p[0])
		root.add_child(m)
		m.set_weapon(p[1], WeaponDB.default_mods(p[1]))
		var pos := base + Vector3(0.0, 0.0, i * 1.35)
		var yaw := deg_to_rad(-90.0 - 25.0)
		var dir := Basis(Vector3.UP, yaw) * Vector3.FORWARD
		# Walk the figure into place so stride phase and lean settle.
		for step in 40:
			var q := pos - dir * float(p[5]) * (39 - step) / 60.0
			m.apply(1.0 / 60.0, q, dir * float(p[5]), yaw, p[4], p[2], p[3], true)
		models.append(m)
	_cam.fov = 50.0
	_cam.global_position = base + Vector3(9.5, 2.0, 4.7)
	_cam.look_at(base + Vector3(0.0, 0.95, 4.7), Vector3.UP)
	await _grab()
	# Close-up of two figures.
	_cam.global_position = base + Vector3(3.0, 1.5, 0.2)
	_cam.look_at(base + Vector3(0.0, 1.0, 0.7), Vector3.UP)
	await _grab()
	for m in models:
		m.queue_free()
	_cam.fov = 80.0


const ALIVE := PlayerState.F_ALIVE | PlayerState.F_ON_FLOOR

## One figure standing at `pos`, walked into its pose.
func _figure(team: int, look: int, weapon: int, pos: Vector3, yaw: float, flags: int, crouch: float, pitch: float, speed: float) -> CharacterModel:
	var m := CharacterModel.new(team)
	root.add_child(m)
	m.set_weapon(weapon, WeaponDB.default_mods(weapon))
	var dir := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	for step in 40:
		var q := pos - dir * speed * (39 - step) / 60.0
		m.apply(1.0 / 60.0, q, dir * speed, yaw, pitch, flags, crouch, true)
	if CmdArgs.has("hitboxes"):
		_hitboxes(m, crouch, yaw)
	return m


## See-through copies of the shapes the server tests bullets against.
func _hitboxes(m: CharacterModel, crouch: float, yaw: float) -> void:
	var holder := Node3D.new()
	holder.top_level = true
	m.add_child(holder)
	holder.global_position = m.global_position
	var upright := func(from: float, to: float, radius: float, zone: int) -> Array:
		return [Vector3(0.0, from, 0.0), Vector3(0.0, to, 0.0), radius, zone]
	var parts: Array = Hitbox.lying_shapes(Vector3.ZERO, crouch, yaw, 0.0) if crouch > 1.0 else [
		upright.call(Hitbox.head_y(crouch) + Hitbox.HEAD_LO, Hitbox.head_y(crouch) + Hitbox.HEAD_HI, Hitbox.HEAD_R, Hitbox.ZONE_HEAD),
		upright.call(Hitbox.torso_lo_y(crouch), Hitbox.torso_hi_y(crouch), Hitbox.TORSO_R, Hitbox.ZONE_TORSO),
		upright.call(Hitbox.LEGS_R, Hitbox.legs_hi_y(crouch), Hitbox.LEGS_R, Hitbox.ZONE_LEGS),
	]
	for part: Array in parts:
		var mesh := CapsuleMesh.new()
		mesh.radius = part[2]
		mesh.height = part[0].distance_to(part[1]) + 2.0 * part[2]
		mesh.radial_segments = 24
		mesh.rings = 8
		var mat := StandardMaterial3D.new()
		mat.albedo_color = [Color(1.0, 0.2, 0.2, 0.4), Color(1.0, 0.9, 0.2, 0.35), Color(0.3, 1.0, 0.4, 0.35)][part[3]]
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var axis: Vector3 = (part[1] - part[0]).normalized()
		mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, axis if axis.y > -0.99 else Vector3.UP)), (part[0] + part[1]) * 0.5)
		holder.add_child(mi)


## Twelve views of the figure on its own: all sides, every pose, every weapon.
func _character_sheet() -> void:
	var at := Vector3(-30.0, 0.0, 0.0)
	var slide := ALIVE | PlayerState.F_SLIDING | PlayerState.F_CROUCHED
	var crouched := ALIVE | PlayerState.F_CROUCHED
	var down := crouched # lying shows in the crouch number: 2 is flat
	var over := PlayerState.F_ALIVE | PlayerState.F_CROUCHED | PlayerState.F_MANTLING | PlayerState.F_VAULTING
	# Each view: figures as [team, look, weapon, x offset, yaw degrees, flags,
	# crouch, pitch, speed], then camera distance, height and target height.
	var views := [
		[[[0, 0, 0, -0.75, 270, ALIVE, 0.0, 0.0, 0.0], [1, 3, 0, 0.75, 225, ALIVE, 0.0, 0.0, 0.0]], 3.4, 1.2, 0.95],
		[[[0, 1, 0, -1.1, 0, ALIVE, 0.0, 0.0, 0.0], [1, 4, 0, 0.0, 90, ALIVE, 0.0, 0.0, 0.0], [0, 2, 0, 1.1, 180, ALIVE, 0.0, 0.0, 0.0]], 3.6, 1.2, 0.95],
		[[[1, 2, 0, -0.42, 250, ALIVE, 0.0, 0.0, 0.0], [0, 4, 7, 0.42, 300, ALIVE, 0.0, 0.0, 0.0]], 1.5, 1.6, 1.42],
		[[[0, 0, 2, -1.0, 270, crouched, 1.0, 0.0, 0.0], [1, 1, 3, 0.0, 0, crouched, 1.0, 0.0, 0.0], [0, 2, 0, 1.0, 230, crouched, 1.0, 0.0, 2.5]], 3.0, 0.8, 0.55],
		[[[0, 3, 0, -1.0, 0, slide, 1.0, 0.0, 9.0], [1, 0, 0, 0.8, 235, slide, 1.0, 0.0, 9.0]], 3.0, 0.8, 0.5],
		[[[0, 1, 0, -1.2, 0, ALIVE, 0.0, 0.0, 5.0], [1, 2, 0, 0.0, 0, ALIVE | PlayerState.F_SPRINTING, 0.0, 0.0, PlayerMotor.SPRINT_SPEED], [0, 4, 5, 1.2, 240, ALIVE, 0.0, 0.0, 5.0]], 3.8, 1.2, 0.95],
		[[[1, 0, 0, -1.1, 0, ALIVE, 0.0, 0.7, 0.0], [0, 3, 0, 0.0, 0, ALIVE, 0.0, -0.7, 0.0], [1, 1, 0, 1.1, 0, PlayerState.F_ALIVE, 0.0, 0.0, 3.0]], 3.8, 1.2, 0.95],
		[[[1, 0, 0, -1.1, 0, over, 1.0, 0.0, 5.0], [0, 3, 0, 0.0, 270, over, 1.0, 0.0, 5.0], [1, 1, 7, 1.1, 200, over, 1.0, 0.0, 5.0]], 3.4, 1.0, 0.6],
		[[[0, 2, 2, -1.5, 235, ALIVE, 0.0, 0.0, 0.0], [1, 3, 3, -0.5, 235, ALIVE, 0.0, 0.0, 0.0], [0, 0, 5, 0.5, 235, ALIVE, 0.0, 0.0, 0.0], [1, 4, 7, 1.5, 235, ALIVE, 0.0, 0.0, 0.0]], 4.2, 1.3, 0.95],
		[[[0, 1, 0, -1.0, 270, ALIVE, 0.0, 0.0, 0.0], [1, 2, 0, 0.0, 0, ALIVE | PlayerState.F_RELOADING, 0.0, 0.0, 0.0], [0, 3, 7, 1.0, 180, ALIVE, 0.0, 0.0, 0.0]], 18.0, 2.2, 0.95],
		[[[1, 1, WeaponDB.find("Badger LMG"), -0.2, 0, down, 2.0, 0.0, 0.0], [0, 3, WeaponDB.find("Condor Heavy Rifle"), 0.35, 180, down, 2.0, 0.15, PlayerMotor.PRONE_SPEED]], 3.0, 1.0, 0.25],
		[[[0, 0, 0, -1.4, 270, down, 2.0, 0.0, 0.0], [1, 3, 7, -0.45, 235, down, 2.0, 0.0, 0.0], [0, 2, 5, 0.5, 90, down, 2.0, 0.0, 0.0], [1, 1, 0, 1.45, 300, down, 1.5, 0.0, 0.0]], 3.6, 1.1, 0.25],
	]
	_cam.fov = 40.0
	for view in views:
		var models: Array[CharacterModel] = []
		for f in view[0]:
			models.append(_figure(f[0], f[1], f[2], at + Vector3(0.0, 0.0, f[3]), deg_to_rad(float(f[4])), f[5], f[6], f[7], f[8]))
		# The camera looks along -X: yaw 270 faces it, 0 shows the right side.
		_cam.global_position = at + Vector3(view[1], view[2], 0.0)
		_cam.look_at(at + Vector3(0.0, view[3], 0.0), Vector3.UP)
		await _grab()
		for m in models:
			m.free()
	_cam.fov = 80.0


func _weapon_pose(weapon: int, mods: int, opts: Dictionary) -> void:
	_cam.global_position = Vector3(-30.0, 1.62, -4.0)
	_cam.rotation = Vector3(0.0, deg_to_rad(-90.0), 0.0)
	var vm := Viewmodel.new()
	_cam.add_child(vm)
	var st := PlayerState.new()
	var primary := WeaponDB.primaries.has(weapon)
	var sidearm := WeaponDB.sidearms.has(weapon)
	PlayerSim.spawn(st, Vector3.ZERO, 0.0, weapon if primary else 0, weapon if sidearm else WeaponDB.sidearms[0],
			mods if primary else 0, mods if sidearm else 0)
	if not primary:
		st.slot = 1 if sidearm else PlayerState.SLOT_MELEE
	st.under = opts.get("under", false)
	st.throw_left = opts.get("throw", 0.0)
	if opts.has("stab"):
		st.stab_left = WeaponDB.get_def(st.melee).quick * (1.0 - float(opts["stab"]))
	st.equip_left = 0.0
	st.aim_t = opts.get("aim", 0.0)
	st.sprint_t = opts.get("sprint", 0.0)
	if opts.has("prone"):
		st.prone = true
		st.crouch_t = 2.0
	var def := st.def()
	if opts.has("reload"):
		if opts.has("empty"):
			st.set_ammo(0)
		WeaponSim.begin_reload(st, def)
		st.reload_left *= 1.0 - float(opts["reload"])
	if opts.has("empty"):
		st.set_ammo(0)
	if opts.has("vault"):
		st.vaulting = true
		st.mantle_to = Vector3(0.0, 0.8, -1.6)
		st.vault_top = 1.0
		st.vault_in = 6.0
		st.vault_out = 6.0
		st.mantle_left = PlayerMotor.vault_duration(st) * (1.0 - float(opts["vault"]))
	if opts.has("cycle"):
		# Part-way through working the bolt or pump after a shot.
		var after: float = Viewmodel.CYCLE_START + Viewmodel.cycle_seconds(def) * float(opts["cycle"])
		st.cooldown = 60.0 / def.rpm - after
	var base := Settings.fov
	_cam.fov = lerpf(base, def.ads_fov * base / 80.0, st.aim_t)
	var vel := Vector3(0.0, 0.0, -PlayerMotor.SPRINT_SPEED) if st.sprint_t > 0.0 else Vector3.ZERO
	for i in 30:
		vm.update(1.0 / 60.0, st, Vector2.ZERO, vel)
	if opts.has("swing"):
		vm.on_shot(0.0)
		for i in int(float(opts["swing"]) * 60.0):
			vm.update(1.0 / 60.0, st, Vector2.ZERO, vel)
	if opts.has("point"):
		vm.on_spot(st)
		for i in int(float(opts["point"]) * 60.0):
			vm.update(1.0 / 60.0, st, Vector2.ZERO, vel)
	await _grab()
	vm.stow()
	vm.queue_free()
	_cam.fov = 80.0


## Each kind of reload from empty, twelve moments of it.
func _reload_sheet() -> void:
	var names := ["Kestrel Carbine", "Goshawk Bolt Rifle", "Bramble Shotgun", "Badger LMG", "Pocket Nine", "Ridgeback Revolver", "Nettle Pocket Shotgun"]
	var only := CmdArgs.get_string("gun", "")
	for n: String in ([only] if only != "" else names):
		var id := WeaponDB.find(n)
		var fitted := CmdArgs.get_string("attach", "")
		var mods := _mods(id, Array(fitted.split(", "))) if fitted != "" else 0
		var moments := PackedFloat64Array([0.06, 0.14, 0.2, 0.28, 0.38, 0.5, 0.58, 0.66, 0.76, 0.81, 0.87, 0.95])
		if CmdArgs.has("moments"):
			moments = CmdArgs.get_string("moments", "").split_floats(",")
		for p in moments:
			await _weapon_pose(id, mods, {"reload": p, "empty": not CmdArgs.has("loaded"), "under": CmdArgs.has("under")})


## Every weapon close up: both sides bare, then two ways of fitting it out.
func _gun_sheet() -> void:
	var at := Vector3(-30.0, 1.2, 0.0)
	var fits := [
		["Reflex Sight", "Suppressor", "Vertical Grip", "Extended Magazine"],
		["Holo Sight", "Compensator", "Angled Grip", "Drum Magazine"],
		["Ranger Scope", "Muzzle Brake", "Stubby Grip", "Light Magazine"],
		["Long Scope", "Long Barrel", "Bipod", "Extended Magazine"],
	]
	var shotgun_fits := [
		["Reflex Sight", "Full Choke", "Slugs"],
		["Holo Sight", "Duckbill Choke", "Birdshot"],
	]
	# A plain lit backdrop, so the map's own light does not decide how they look.
	var wall := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(0.1, 8.0, 14.0)
	wall.mesh = plane
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(0.56, 0.58, 0.61)
	wall.material_override = paint
	wall.position = at - Vector3(1.0, 0.0, 0.0)
	root.add_child(wall)
	var lamp := DirectionalLight3D.new()
	lamp.rotation = Vector3(deg_to_rad(-42.0), deg_to_rad(65.0), 0.0)
	lamp.light_energy = 1.6
	root.add_child(lamp)
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.global_position = at + Vector3(2.0, 0.0, 0.0)
	_cam.look_at(at, Vector3.UP)
	for id in WeaponDB.defs.size():
		var holder := Node3D.new()
		root.add_child(holder)
		var def := WeaponDB.get_def(id)
		if def.slot_type == WeaponDef.SLOT_UNDER or not CmdArgs.get_string("gun", def.display_name) in def.display_name:
			holder.free()
			continue
		var two := [fits[(id + 1) % 4], fits[(id + 3) % 4]] if def.weapon_class != WeaponDef.CLASS_SHOTGUN else shotgun_fits
		if def.weapon_class in [WeaponDef.CLASS_ASSAULT, WeaponDef.CLASS_MARKSMAN]:
			two[1] = ["Micro Dot", "Grenade Launcher" if id % 2 == 0 else "Underbarrel Shotgun"]
		var sets := [0, 0, _mods(id, two[0]), _mods(id, two[1])]
		var size := GunBuilder.bounds(GunBuilder.build(WeaponDB.get_def(id, sets[3]))).size
		var wide := maxf(size.z + 0.05, 0.36)
		_cam.size = maxf(wide * 2.0 * 9.0 / 16.0, 0.62)
		for k in sets.size():
			var gun := GunBuilder.build(WeaponDB.get_def(id, sets[k]))
			holder.add_child(gun)
			var mid := GunBuilder.bounds(gun).get_center()
			gun.rotation.y = PI if k != 0 else 0.0
			gun.position = at + Vector3(0.0, _cam.size * (0.2 if k < 2 else -0.24), wide * (-0.5 + k % 2)) - gun.basis * mid
		var label := Label3D.new()
		label.text = "%d  %s  (%s, %s)" % [id, def.display_name, def.class_name_text(), def.ammo_type]
		label.pixel_size = 0.0008 * _cam.size
		label.font_size = 40
		label.outline_size = 10
		label.position = at + Vector3(0.0, _cam.size * 0.46, 0.0)
		label.rotation.y = deg_to_rad(90.0)
		holder.add_child(label)
		await _grab()
		holder.free()
	_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	wall.free()
	lamp.free()


## Every weapon in the figure's hands, from the front quarter and the side.
func _held_sheet() -> void:
	var at := Vector3(-30.0, 0.0, 0.0)
	_cam.fov = 40.0
	for id in WeaponDB.defs.size():
		if WeaponDB.get_def(id).slot_type >= WeaponDef.SLOT_GRENADE:
			continue
		var mods := WeaponDB.default_mods(id)
		if id % 2 == 0 and WeaponDB.primaries.has(id):
			mods = _mods(id, ["Reflex Sight", "Suppressor", "Vertical Grip"])
		var models: Array[CharacterModel] = []
		var yaws := [300.0, 0.0, 180.0]
		for k in 3:
			var m := CharacterModel.new(k % 2)
			root.add_child(m)
			m.set_weapon(id, mods)
			var yaw := deg_to_rad(float(yaws[k]))
			for step in 20:
				m.apply(1.0 / 60.0, at + Vector3(0.0, 0.0, -1.15 + 1.15 * k), Vector3.ZERO, yaw, 0.0, ALIVE, 0.0, true)
			# The last weapon's sheet doubles as the throw and swing check.
			if WeaponDB.get_def(id).is_melee() and k == 0:
				m.swing(WeaponDB.get_def(id))
				for step in 5:
					m.apply(1.0 / 60.0, at + Vector3(0.0, 0.0, -1.15 + 1.15 * k), Vector3.ZERO, yaw, 0.0, ALIVE, 0.0, true)
			if WeaponDB.get_def(id).is_melee() and k == 1:
				m.throw()
				for step in 14:
					m.apply(1.0 / 60.0, at + Vector3(0.0, 0.0, -1.15 + 1.15 * k), Vector3.ZERO, yaw, 0.0, ALIVE, 0.0, true)
			models.append(m)
		_cam.global_position = at + Vector3(3.9, 1.3, 0.0)
		_cam.look_at(at + Vector3(0.0, 1.0, 0.0), Vector3.UP)
		await _grab()
		for m in models:
			m.free()
	_cam.fov = 80.0


## Four figures die at once, each a different way; nine frames follow the fall.
## A window on each map from three metres away, then the same one 0.03, 0.15,
## 0.4 and 0.9 seconds after a bullet went through it.
func _glass_sheet() -> void:
	for map_name: String in MapDB.MAPS:
		_map.queue_free()
		_map = MapDB.instantiate(map_name)
		root.add_child(_map)
		if _map.panes.is_empty():
			continue
		for i in 4:
			await process_frame
		var pane := _map.panes[CmdArgs.get_int("pane", _map.panes.size() / 2) % _map.panes.size()]
		var fx := Fx.new()
		root.add_child(fx)
		var side := pane.normal()
		_cam.position = pane.position + side * 3.0 + pane.along() * 1.0 + Vector3(0.0, 0.25, 0.0)
		_cam.look_at(pane.position)
		await _grab()
		fx.shatter(pane, pane.position + Vector3(0.0, 0.1, 0.0) + pane.along() * 0.15, -side)
		_map.break_pane(pane.index)
		var began := Time.get_ticks_msec()
		for t: float in [0.03, 0.15, 0.4, 0.9]:
			while Time.get_ticks_msec() - began < t * 1000.0:
				await process_frame
			await _grab()
		_cam.position += side * 9.0 + Vector3(0.0, 1.5, 0.0)
		_cam.look_at(pane.position)
		await _grab()
		fx.queue_free()


func _ragdoll_sheet() -> void:
	var at := Vector3(-30.0, 0.0, 0.0)
	var slide := ALIVE | PlayerState.F_SLIDING | PlayerState.F_CROUCHED
	# [weapon, z, yaw degrees, flags, crouch, speed, push, headshot]
	var cases := [
		[0, -2.4, 270.0, ALIVE, 0.0, 0.0, Vector3(-2.0, 0.4, 0.0), false],
		[5, -0.8, 0.0, ALIVE | PlayerState.F_SPRINTING, 0.0, PlayerMotor.SPRINT_SPEED, Vector3(0.0, 0.5, 2.5), true],
		[7, 0.8, 240.0, ALIVE | PlayerState.F_CROUCHED, 1.0, 0.0, Vector3(-3.5, 0.7, 1.0), false],
		[4, 2.4, 0.0, slide, 1.0, 6.0, Vector3.ZERO, false],
		[2, 4.0, 300.0, ALIVE | PlayerState.F_CROUCHED, 2.0, 0.0, Vector3(-1.5, 0.3, 0.5), true],
	]
	var rags: Array[Ragdoll] = []
	var guns: Array[DroppedGun] = []
	for c in cases:
		var yaw := deg_to_rad(float(c[2]))
		var dir := Basis(Vector3.UP, yaw) * Vector3.FORWARD
		var m := CharacterModel.new(rags.size() % 2)
		root.add_child(m)
		m.set_weapon(c[0], WeaponDB.default_mods(c[0]))
		var pos := at + Vector3(0.0, 0.0, c[1])
		for step in 40:
			m.apply(1.0 / 60.0, pos - dir * float(c[5]) * (39 - step) / 60.0, dir * float(c[5]), yaw, 0.0, c[3], c[4], true)
		var rag := Ragdoll.new()
		root.add_child(rag)
		rag.build(m, dir * float(c[5]), c[6], c[7])
		rags.append(rag)
		var gun := DroppedGun.new()
		gun.drop_id = 1
		root.add_child(gun)
		gun.build(WeaponDB.get_def(c[0], WeaponDB.default_mods(c[0])), m.gun_transform(), dir * float(c[5]))
		guns.append(gun)
		m.free()
	_cam.fov = 50.0
	_cam.global_position = at + Vector3(7.2, 2.5, 0.6)
	_cam.look_at(at + Vector3(0.0, 0.45, 0.6), Vector3.UP)
	var clock := 0.0
	for t in [0.0, 0.15, 0.35, 0.6, 1.0, 1.6, 2.5, 4.0, 6.0]:
		while clock < t:
			await physics_frame
			clock += 1.0 / 60.0
		await _grab()
		print("t=%.2f pieces moving %d" % [t, Ragdoll.awake_bodies])
	# Then each body where it came to rest, from close by.
	for i in rags.size():
		var where := rags[i]._holders[0].global_position
		_cam.global_position = where + Vector3(2.3, 1.5, 1.2)
		_cam.look_at(where + Vector3(0.0, 0.1, 0.0), Vector3.UP)
		await _grab()
		var moving := 0
		for body in rags[i]._bodies:
			if not body.sleeping:
				moving += 1
				print("  body %d piece lin %.3f ang %.3f" % [i, body.linear_velocity.length(), body.angular_velocity.length()])
		print("BODY %d torso height %.2f, chest up-ness %.2f, pieces moving %d" % [i, where.y, rags[i]._holders[0].global_transform.basis.y.y, moving])
	for i in guns.size():
		var flat := absf(guns[i]._body.transform.basis.x.y) if guns[i]._body else -1.0
		print("GUN %d side-up %.2f asleep %s height %.2f" % [i, flat, guns[i]._body.sleeping if guns[i]._body else true, guns[i].resting_position().y])
	print("RAGDOLL pieces still moving: ", Ragdoll.awake_bodies)
	_cam.fov = 80.0
