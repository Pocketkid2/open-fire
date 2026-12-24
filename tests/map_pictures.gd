extends SceneTree
## Makes the picture of each map that players see when they vote on the next
## one, from the place in VIEWS. Run it again when a map or its light changes,
## then import. Needs a window (not --headless):
##   godot --path . --resolution 1280x720 --script tests/map_pictures.gd
## Add --map=<name> for one map only. A new map needs a line in VIEWS.

## Where the camera stands, where it looks (yaw, pitch) and how wide it sees.
## Close enough to know the place by its landmark, with some of what is round it.
const VIEWS := {
	"coldstore": [Vector3(-72, 11, -66), Vector2(-128, -9), 60.0],
	"crossdock": [Vector3(-46, 12, -30), Vector2(-30, -14), 62.0],
	"deepwell": [Vector3(-66, 9, 14), Vector2(-68, -7), 58.0],
	"drydock": [Vector3(-92, 13, 37), Vector2(-76, -13), 62.0],
	"flyover": [Vector3(-27, 17, 44), Vector2(-42, -17), 62.0],
	"highsteel": [Vector3(-50, 12, 42), Vector2(-72, -6), 62.0],
	"hothouse": [Vector3(-108, 9, -9), Vector2(-80, -9), 58.0],
	"ridgeline": [Vector3(-72, 9, 40), Vector2(-62, -2), 56.0],
	"terminus": [Vector3(-53, 7.6, 9), Vector2(-75, -8), 68.0],
	"vespers": [Vector3(-138, 34, -34), Vector2(-104, -15), 62.0],
}
const SIZE := Vector2i(640, 360)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new()
	cam.near = 0.03
	cam.far = 600.0
	root.add_child(cam)
	cam.make_current()
	for map_name: String in VIEWS:
		if CmdArgs.get_string("map", map_name) != map_name:
			continue
		var map := MapDB.instantiate(map_name)
		root.add_child(map)
		var view: Array = VIEWS[map_name]
		cam.position = view[0]
		cam.rotation_degrees = Vector3(view[1].y, view[1].x, 0.0)
		cam.fov = view[2]
		# The sky is lit over a few frames.
		for i in 16:
			await process_frame
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		shot.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
		var path := MapDB.PICTURE % map_name
		shot.save_webp(path, true, 0.9)
		print("%s, %d KB" % [path, FileAccess.get_file_as_bytes(path).size() / 1024])
		root.remove_child(map)
		map.free()
	quit()
