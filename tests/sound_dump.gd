extends SceneTree
## Writes every synthesized sound to a folder as .wav so it can be listened to
## or measured outside the game.
##
##   godot --headless --path . --script tests/sound_dump.gd -- --sound-dump=/tmp/sounds
##
## Recorded sounds (assets/audio/sfx/) are listed but not copied; they are
## already files.


func _initialize() -> void:
	var out := CmdArgs.get_string("sound-dump", "")
	if out == "":
		print("usage: -- --sound-dump=<folder>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	WeaponDB.load_all()
	var sfx := Sfx.new()
	root.add_child(sfx)
	await process_frame # the sounds are built when the node enters the tree
	var names: Array = sfx.all_streams().keys()
	names.sort()
	for sound: String in names:
		var takes: Array = sfx.all_streams()[sound]
		for i in takes.size():
			var stream: AudioStream = takes[i]
			var label := sound if takes.size() == 1 else "%s_%d" % [sound, i + 1]
			if stream is AudioStreamWAV and not sfx.is_recorded(sound):
				(stream as AudioStreamWAV).save_to_wav("%s/%s.wav" % [out, label])
				print("synth     %-22s %.2f s" % [label, stream.get_length()])
			else:
				print("recorded  %-22s %.2f s" % [label, stream.get_length()])
	quit(0)
