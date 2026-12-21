extends SceneTree
## Renders a contact sheet of character poses and first-person weapon poses so
## visuals can be checked without playing. Needs a window (not --headless):
##   godot --path . --resolution 1920x1080 --script tests/visual_gallery.gd -- --out=/tmp/gallery.png

const CELL := Vector2i(640, 360)

var _map: MapBase
var _cam: Camera3D
var _sheet: Image
var _cell := 0


func _initialize() -> void:
	WeaponDB.load_all()
	Settings.load_settings()
	root.size = CELL
	_map = MapDB.instantiate(MapDB.DEFAULT)
	root.add_child(_map)
	_cam = Camera3D.new()
	_cam.near = 0.03
	_cam.fov = 80.0
	root.add_child(_cam)
	_cam.make_current()
	_sheet = Image.create(CELL.x * 3, CELL.y * 3, false, Image.FORMAT_RGB8)
	_run.call_deferred()


func _run() -> void:
	for i in 4:
		await process_frame
	await _characters()
	await _weapon_pose("hip", 0, {})
	await _weapon_pose("aim", 0, {"aim": 1.0})
	await _weapon_pose("sprint", 0, {"sprint": 1.0})
	await _weapon_pose("reload", 0, {"reload": 0.3})
	for id in [1, 2, 3, 4]:
		await _weapon_pose(WeaponDB.get_def(id).display_name, id, {})
	var out := CmdArgs.get_string("out", "user://gallery.png")
	_sheet.save_png(out)
	print("GALLERY ", out)
	quit()


func _grab() -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if img.get_size() != CELL:
		img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	_sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i((_cell % 3) * CELL.x, (_cell / 3) * CELL.y))
	_cell += 1


func _characters() -> void:
	var base := Vector3(-30.0, 0.0, -3.0)
	var A := PlayerState.F_ALIVE | PlayerState.F_ON_FLOOR
	# [team, weapon, flags, crouch, pitch, speed, dead]
	var poses := [
		[0, 0, A, 0.0, 0.0, 0.0, false],
		[1, 1, A, 0.0, 0.0, 5.0, false],
		[0, 2, A | PlayerState.F_SPRINTING, 0.0, 0.0, 7.4, false],
		[1, 3, A | PlayerState.F_CROUCHED, 1.0, 0.0, 0.0, false],
		[0, 0, A | PlayerState.F_SLIDING | PlayerState.F_CROUCHED, 1.0, 0.0, 9.0, false],
		[1, 4, A, 0.0, 0.6, 0.0, false],
		[0, 0, PlayerState.F_ALIVE, 0.0, 0.0, 3.0, false],
		[1, 0, A, 0.0, 0.0, 0.0, true],
	]
	var models: Array[CharacterModel] = []
	for i in poses.size():
		var p: Array = poses[i]
		var m := CharacterModel.new(p[0])
		root.add_child(m)
		m.set_weapon(p[1])
		m.set_tag("Teammate", i == 0)
		var pos := base + Vector3(0.0, 0.0, i * 1.35)
		var yaw := deg_to_rad(-90.0 - 25.0)
		var dir := Basis(Vector3.UP, yaw) * Vector3.FORWARD
		# Walk the figure into place so stride phase and lean settle.
		for step in 40:
			var q := pos - dir * float(p[5]) * (39 - step) / 60.0
			m.apply(1.0 / 60.0, q, dir * float(p[5]), yaw, p[4], p[2], p[3], true)
		if p[6]:
			for step in 30:
				m.apply(1.0 / 60.0, pos, Vector3.ZERO, yaw, 0.0, 0, 0.0, false)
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


func _weapon_pose(_label: String, weapon: int, opts: Dictionary) -> void:
	_cam.global_position = Vector3(-30.0, 1.62, -4.0)
	_cam.rotation = Vector3(0.0, deg_to_rad(-90.0), 0.0)
	var vm := Viewmodel.new()
	_cam.add_child(vm)
	var st := PlayerState.new()
	PlayerSim.spawn(st, Vector3.ZERO, 0.0, weapon if WeaponDB.primaries.has(weapon) else 0, WeaponDB.sidearms[0])
	if not WeaponDB.primaries.has(weapon):
		st.slot = 1
	st.equip_left = 0.0
	st.aim_t = opts.get("aim", 0.0)
	st.sprint_t = opts.get("sprint", 0.0)
	var def := WeaponDB.get_def(st.weapon_id())
	if opts.has("reload"):
		st.reload_left = def.reload_time * (1.0 - float(opts["reload"]))
	var base := Settings.fov
	_cam.fov = lerpf(base, def.ads_fov * base / 80.0, st.aim_t)
	var vel := Vector3(0.0, 0.0, -7.4) if st.sprint_t > 0.0 else Vector3.ZERO
	for i in 30:
		vm.update(1.0 / 60.0, st, Vector2.ZERO, vel)
	await _grab()
	vm.queue_free()
	_cam.fov = 80.0
