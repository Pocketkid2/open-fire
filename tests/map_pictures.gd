extends SceneTree
## Makes the picture of each map that players see when they vote on the next
## one, from the place in VIEWS. Run it again when a map or its light changes,
## then import. Needs a window (not --headless):
##   godot --path . --resolution 1280x720 --script tests/map_pictures.gd
## Add --map=<name> for one map only. A new map needs a line in VIEWS.

## Where the camera stands, where it looks (yaw, pitch) and how wide it sees.
## Close enough to know the place by its landmark, with some of what is round it.
const VIEWS := {
	"coldstore": [Vector3(-39, 8.5, -27), Vector2(-128, -16), 62.0],
	"crossdock": [Vector3(-24, 6.5, 15), Vector2(-57, -13), 55.0],
	"drydock": [Vector3(-60, 10, 20), Vector2(-68, -5), 55.0],
	"flyover": [Vector3(-36, 11, 24), Vector2(-62, -8), 62.0],
	"highsteel": [Vector3(-36, 12, 20), Vector2(-60, 0), 62.0],
	"hothouse": [Vector3(-42, 12, 23), Vector2(-60, -13), 60.0],
	"ridgeline": [Vector3(-52, 7.5, 50), Vector2(-102, -4), 58.0],
	"terminus": [Vector3(-31, 7, 8.5), Vector2(-74, -9), 70.0],
	"vespers": [Vector3(-44, 6.8, 0), Vector2(-90, -4), 68.0],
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
