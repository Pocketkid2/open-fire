class_name Sfx
extends Node
## Every sound in the game.
##
## Each sound has a name ("mag_in", "shot_rifle", "step"). A name can hold
## several takes; one is picked at random each time so repeats do not sound
## stamped out.
##
## Recordings win: any audio file in assets/audio/sfx/ named after a sound
## ("mag_in.wav", or "mag_in_1.wav", "mag_in_2.wav" for several takes) is used
## for it. Whatever has no file is synthesized at startup from noise and
## decaying tones, so the game is never silent and needs no assets to run.
## --sounds=<folder> puts your own files, named the same way, in front of both.
## The gunshots and most of the weapon handling are recordings of real
## firearms, and blasts and breaking windows are made from recordings of those
## (CREDITS.md says whose; tools/make_sfx.py is how they were cut).
##
## Gunshots: a weapon names a sound_set ("carbine", "pistol"). If recordings
## exist for "shot_<set>" they are used; otherwise the shot is synthesized
## from the three sound_ numbers in its definition. "_sup" on the end is the
## suppressed version of either.

const RATE := 32000
const VOICES_2D := 18
const VOICES_3D := 28
## Blasts and breaking windows go on for seconds. The voices above are handed
## out in turn, and a few rifles go round all of them in half a second, which
## would cut a blast off just after the bang. Long sounds have their own.
const VOICES_LONG := 10
const AUDIO_DIR := "res://assets/audio/sfx"
const AUDIO_TYPES: Array[String] = ["ogg", "wav", "mp3"]
## A recorded gunshot is a spike a few milliseconds long and not much else, so
## it sounds quieter than a synthesized one that peaks just as high. Recorded
## shots are played this much louder; the limiter below catches the spike.
const RECORDED_SHOT_DB := 5.0
## A grenade up close is all crack and roar; from across the map only
## the boom arrives. Between these two distances one gives way to the other.
const BLAST_NEAR := 25.0
const BLAST_FAR := 65.0
## Breaking glass and blasts carry further than anything else.
const LONG_MAX_DISTANCE := 260.0
const HUSH_SECONDS := 0.16
## Kills one after another climb a chord: how many semitones up the first, the
## second and so on are played. Two with one bullet ring together in tune.
const KILL_STEPS: Array[int] = [0, 4, 7, 12]

var _streams := {} # name -> Array of AudioStream
var _recorded := {} # names that came from files
var _own := {} # and those that came from the player's own
var _pool2d: Array[AudioStreamPlayer] = []
var _pool3d: Array[AudioStreamPlayer3D] = []
var _pool_long: Array[AudioStreamPlayer3D] = []
var _loops: Array[AudioStreamPlayer3D] = []
var _last_take := {} # name -> which take was played last
var _i2 := 0
var _i3 := 0
var _i_long := 0
var _enabled := true
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_enabled = MapBase.is_visual() or CmdArgs.has("sound-dump")
	if not _enabled:
		return
	_rng.seed = 20261221
	# Ten rifles firing at once add up to more than full scale. Hold the sum
	# just under it instead of letting the sound card clip.
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, limiter)
	for i in VOICES_2D:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool2d.append(p)
	for i in VOICES_3D:
		_pool3d.append(_voice3d(140.0))
	for i in VOICES_LONG:
		var p := _voice3d(LONG_MAX_DISTANCE)
		# Louder than this and the limiter flattens the bang into the roll.
		p.max_db = 4.0
		_pool_long.append(p)
	for folder in CmdArgs.get_string("sounds").split(",", false):
		if load_folder(folder) == 0:
			push_warning("--sounds: no sounds in %s" % folder)
	_load_files()
	_build()


func _voice3d(reach: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.unit_size = 9.0
	p.max_distance = reach
	p.max_db = 6.0
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.attenuation_filter_cutoff_hz = 9000.0
	add_child(p)
	return p


## Quitting with sounds still ringing leaves their streams held at exit.
func _exit_tree() -> void:
	for p in _pool2d:
		p.stop()
	for p in _pool3d + _pool_long + _loops:
		p.stop()


## Returns the voice it is played on, for hush(), or null.
func play(sound: String, volume_db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	if not _enabled or not _streams.has(sound):
		return null
	var p := _pool2d[_i2]
	_i2 = (_i2 + 1) % VOICES_2D
	p.stream = _take(sound)
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()
	return p


## Lets a sound from play() fade out, if that voice is still busy with it.
func hush(voice: AudioStreamPlayer, sound: String) -> void:
	if voice == null or not voice.playing or not _streams[sound].has(voice.stream):
		return
	var fade := voice.create_tween()
	fade.tween_property(voice, "volume_db", voice.volume_db - 40.0, HUSH_SECONDS)
	fade.tween_callback(voice.stop)


func play_at(sound: String, pos: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	if not _enabled or not _streams.has(sound):
		return
	var p := _pool3d[_i3]
	_i3 = (_i3 + 1) % VOICES_3D
	_start_at(p, sound, pos, volume_db, pitch)


## The same for a sound that lasts seconds, which gunfire must not cut short.
func play_long_at(sound: String, pos: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	if not _enabled or not _streams.has(sound):
		return
	var p := _pool_long[_i_long]
	_i_long = (_i_long + 1) % VOICES_LONG
	_start_at(p, sound, pos, volume_db, pitch)


func _start_at(p: AudioStreamPlayer3D, sound: String, pos: Vector3, volume_db: float, pitch: float) -> void:
	p.stream = _take(sound)
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.global_position = pos
	p.play()


## A sound that goes on for as long as `node` is there, from where it stands.
func loop_on(node: Node3D, sound: String, volume_db: float) -> void:
	if not _enabled or not _streams.has(sound):
		return
	var p := _voice3d(60.0)
	p.reparent(node, false)
	p.position = Vector3.ZERO
	_loops.append(p)
	p.tree_exiting.connect(func() -> void: _loops.erase(p))
	p.stream = _take(sound)
	p.volume_db = volume_db
	p.play(_rng.randf())


## A grenade going off at `pos`, heard from wherever the camera is.
## `near` is the recording for close by; far away they all sound the same.
func play_blast(pos: Vector3, volume_db: float, pitch: float, near := "explosion") -> void:
	if not _enabled:
		return
	var cam := get_viewport().get_camera_3d()
	var far := far_share(cam.global_position.distance_to(pos)) if cam != null and _streams.has("explosion_far") else 0.0
	if far < 1.0:
		play_long_at(near if _streams.has(near) else "explosion", pos, volume_db + linear_to_db(sqrt(1.0 - far)), pitch)
	if far > 0.0:
		play_long_at("explosion_far", pos, volume_db + linear_to_db(sqrt(far)), pitch)


## You got somebody: the `nth` in a row, counting from 0.
func play_kill(headshot: bool, nth: int) -> void:
	play("kill_head" if headshot else "kill", -5.0, kill_pitch(nth))


static func kill_pitch(nth: int) -> float:
	return pow(2.0, KILL_STEPS[clampi(nth, 0, KILL_STEPS.size() - 1)] / 12.0)


## How much of a blast `distance` metres off is the far-away recording, 0 to 1.
static func far_share(distance: float) -> float:
	return smoothstep(BLAST_NEAR, BLAST_FAR, distance)


## `def` firing, heard by the one holding it.
func play_shot(def: WeaponDef, volume_db: float, pitch: float) -> void:
	play(shot_name(def), volume_db + shot_gain(def), pitch)


## `def` firing somewhere in the world.
func play_shot_at(def: WeaponDef, pos: Vector3, volume_db: float, pitch: float) -> void:
	play_at(shot_name(def), pos, volume_db + shot_gain(def), pitch)


## Any take but the one before: the same footstep twice running gives it away.
func _take(sound: String) -> AudioStream:
	var takes: Array = _streams[sound]
	var n := takes.size()
	var last: int = _last_take.get(sound, -1)
	var i := _rng.randi() % n if last < 0 or n < 2 else (last + 1 + _rng.randi() % (n - 1)) % n
	_last_take[sound] = i
	return takes[i]


## The sound of `def` firing, as it is fitted out.
func shot_name(def: WeaponDef) -> String:
	var recorded := "shot_" + def.sound_set
	var base := recorded if def.sound_set != "" and _streams.has(recorded) else "shot_%d" % def.id
	return base + "_sup" if def.suppressed and _streams.has(base + "_sup") else base


## How much louder than a synthesized shot to play `def`'s shot.
func shot_gain(def: WeaponDef) -> float:
	return RECORDED_SHOT_DB if _recorded.has(shot_name(def)) else 0.0


## The sound of working `def`'s action by hand: chambering after an empty
## reload, or cycling a bolt or pump between shots.
func action_name(def: WeaponDef) -> String:
	if def.action == WeaponDef.ACTION_PUMP:
		return "pump"
	if def.action == WeaponDef.ACTION_BOLT:
		# Whichever is done by the time the rifle can fire again.
		return "bolt_light" if def.shot_interval() < 1.0 else handling("bolt_action", def)
	if def.mag_style == 4:
		return "cylinder" # a revolver just snaps shut
	return "bolt" if def.stock_length > 0.0 else "rack"


## The sound of something done to `def` by hand: its sound set can have its own, as
## the heavy rifle does in "mag_out_heavy".
func handling(sound: String, def: WeaponDef) -> String:
	var own := "%s_%s" % [sound, def.sound_set]
	return own if def.sound_set != "" and _streams.has(own) else sound


## Several guns share one recording of a magazine or a slide. A hair lower on the
## heavy ones tells them apart; any more and it stops sounding like metal.
func handling_pitch(def: WeaponDef) -> float:
	return clampf(0.9 + 0.1 * def.sound_pitch, 0.96, 1.04)


func step_name(running: bool) -> String:
	return "run" if running else "step"


## Every sound name and its takes, for tools.
func all_streams() -> Dictionary:
	return _streams


func is_recorded(sound: String) -> bool:
	return _recorded.has(sound)


# ---------------------------------------------------------------- files

## Use the sound files in `folder`, anywhere on disk, instead of whatever else
## there is under their names. Returns how many there were.
func load_folder(folder: String) -> int:
	var took: PackedStringArray = []
	var n := 0
	var files := Array(DirAccess.get_files_at(folder)) if DirAccess.dir_exists_absolute(folder) else []
	files.sort()
	for f: String in files:
		var path := folder.path_join(f)
		var stream: AudioStream = null
		match f.get_extension().to_lower():
			"wav":
				stream = AudioStreamWAV.load_from_file(path)
			"ogg":
				stream = AudioStreamOggVorbis.load_from_file(path)
			"mp3":
				stream = AudioStreamMP3.load_from_file(path)
		if stream == null:
			continue
		var sound := _sound_of(f)
		if not took.has(sound):
			took.append(sound)
			_streams[sound] = []
		_streams[sound].append(stream)
		_recorded[sound] = true
		_own[sound] = true
		n += 1
	return n


## Which sound a file is for: "mag_in_2.wav" is a take of "mag_in".
static func _sound_of(file: String) -> String:
	var sound := file.get_basename()
	var cut := sound.rfind("_")
	return sound.substr(0, cut) if cut > 0 and sound.substr(cut + 1).is_valid_int() else sound


func _load_files() -> void:
	var dir := DirAccess.open(AUDIO_DIR)
	if dir == null:
		return
	var files: Array[String] = []
	for f in dir.get_files():
		# Exported builds list imported files as "name.ogg.import".
		var n := f.trim_suffix(".import").trim_suffix(".remap")
		if AUDIO_TYPES.has(n.get_extension().to_lower()) and not files.has(n):
			files.append(n)
	files.sort()
	var placeholders := 0
	for n in files:
		var sound := _sound_of(n)
		if _own.has(sound):
			continue
		# A copy fetched without Git LFS has a few lines of text where each
		# sound should be. Those are left alone and the sound is synthesized.
		var raw := FileAccess.open("%s/%s" % [AUDIO_DIR, n], FileAccess.READ)
		if raw != null and raw.get_buffer(24).get_string_from_ascii().begins_with("version https://git-lfs"):
			placeholders += 1
			continue
		var stream := load("%s/%s" % [AUDIO_DIR, n]) as AudioStream
		if stream == null:
			continue
		if not _streams.has(sound):
			_streams[sound] = []
		_streams[sound].append(stream)
		_recorded[sound] = true
	if placeholders > 0:
		print("%d sound files are Git LFS placeholders, so those sounds are synthesized. Run \"git lfs install\" and \"git lfs pull\" to fetch the recordings." % placeholders)


## Synthesize `sound` unless a recording already provides it.
## Made once and kept for every match after the first.
static var _made := {}

func _synth(sound: String, make: Callable) -> void:
	if _streams.has(sound):
		return
	if not _made.has(sound):
		_made[sound] = make.call()
	_streams[sound] = [_made[sound]]


# ---------------------------------------------------------------- synthesis

func _build() -> void:
	for def in WeaponDB.defs:
		if def.slot_type >= WeaponDef.SLOT_MELEE:
			continue # nothing to fire
		if def.sound_set == "" or not _streams.has("shot_" + def.sound_set):
			_synth("shot_%d" % def.id, func() -> AudioStream: return _gunshot(def.sound_pitch, def.sound_body, def.sound_tail, false))
			_synth("shot_%d_sup" % def.id, func() -> AudioStream: return _gunshot(def.sound_pitch, def.sound_body, def.sound_tail, true))
		elif not _streams.has("shot_%s_sup" % def.sound_set):
			_synth("shot_%s_sup" % def.sound_set, func() -> AudioStream: return _gunshot(def.sound_pitch, def.sound_body, def.sound_tail, true))
	if not _streams.has("step"):
		_streams["step"] = []
		for i in 4:
			_streams["step"].append(_thud(0.075, 95.0 + i * 12.0, 0.5, 1700.0 + i * 250.0, 0.55))
	if not _streams.has("run"):
		_streams["run"] = _streams["step"]
	_synth("land", func() -> AudioStream: return _thud(0.16, 62.0, 1.0, 900.0, 0.5))
	_synth("hurt", func() -> AudioStream: return _thud(0.17, 105.0, 1.0, 500.0, 0.35))
	_synth("impact", func() -> AudioStream: return _thud(0.045, 300.0, 0.2, 5200.0, 0.9))
	_synth("slide", _slide)
	_synth("hit", func() -> AudioStream: return _blip([2050.0], 0.05, 0.35))
	_synth("headshot", func() -> AudioStream: return _blip([2700.0, 3600.0], 0.05, 0.5))
	_synth("kill", func() -> AudioStream: return _blip([1180.0, 1570.0, 2360.0], 0.075, 0.2))
	_synth("kill_head", func() -> AudioStream: return _blip([1400.0, 1870.0, 2800.0], 0.075, 0.2))
	_synth("ui", func() -> AudioStream: return _blip([900.0], 0.04, 0.15))
	_synth("taken", func() -> AudioStream: return _blip([523.0, 659.0, 784.0], 0.11, 0.05))
	_synth("lost", func() -> AudioStream: return _blip([466.0, 349.0], 0.17, 0.05))
	_synth("round", func() -> AudioStream: return _blip([660.0, 880.0, 1320.0], 0.16, 0.08))

	# Weapon handling. Each is a little sequence of metal parts meeting:
	#   knock  [K, time, loudness, lowest Hz, highest Hz, ring seconds, weight]
	#   scrape [S, time, length, loudness, Hz at start, Hz at end, ratchet Hz]
	const K := 0
	const S := 1
	# Catch released, magazine slides out, clears the well.
	_synth("mag_out", func() -> AudioStream: return _mech(0.32, [
		[K, 0.0, 0.5, 2400.0, 7500.0, 0.005, 0.1], [S, 0.025, 0.1, 0.3, 1900.0, 1000.0, 0.0],
		[K, 0.13, 0.55, 600.0, 3600.0, 0.011, 0.5]]))
	# Magazine slides in, seats with a thump, the catch clicks.
	_synth("mag_in", func() -> AudioStream: return _mech(0.34, [
		[S, 0.0, 0.075, 0.3, 1000.0, 2300.0, 0.0], [K, 0.08, 1.0, 450.0, 4200.0, 0.013, 1.0],
		[K, 0.128, 0.5, 2600.0, 8000.0, 0.005, 0.05]]))
	# Charging handle: ratchets back to the stop, then the bolt slams home.
	_synth("bolt", func() -> AudioStream: return _mech(0.44, [
		[S, 0.0, 0.11, 0.5, 2600.0, 1500.0, 170.0], [K, 0.11, 0.65, 900.0, 5000.0, 0.011, 0.5],
		[S, 0.2, 0.035, 0.4, 1500.0, 3200.0, 0.0], [K, 0.236, 1.0, 650.0, 6500.0, 0.016, 0.85],
		[K, 0.262, 0.35, 3000.0, 8500.0, 0.005, 0.0]]))
	# Pistol slide: racked back and let go.
	_synth("rack", func() -> AudioStream: return _mech(0.32, [
		[S, 0.0, 0.07, 0.45, 3200.0, 2000.0, 210.0], [K, 0.07, 0.55, 1500.0, 6000.0, 0.008, 0.25],
		[S, 0.14, 0.025, 0.35, 2000.0, 3800.0, 0.0], [K, 0.166, 0.9, 1200.0, 7000.0, 0.011, 0.5]]))
	# Shotgun pump: back, forward.
	_synth("pump", func() -> AudioStream: return _mech(0.4, [
		[S, 0.0, 0.09, 0.6, 1400.0, 900.0, 85.0], [K, 0.09, 0.9, 480.0, 3500.0, 0.014, 0.9],
		[S, 0.17, 0.08, 0.55, 900.0, 1500.0, 85.0], [K, 0.25, 1.0, 430.0, 4000.0, 0.016, 1.0]]))
	# Bolt action: handle up, bolt back, forward, handle down.
	_synth("bolt_action", func() -> AudioStream: return _mech(0.62, [
		[K, 0.0, 0.5, 1500.0, 6000.0, 0.008, 0.3], [S, 0.09, 0.1, 0.45, 2400.0, 1400.0, 0.0],
		[K, 0.19, 0.6, 900.0, 4500.0, 0.01, 0.5], [S, 0.31, 0.09, 0.45, 1400.0, 2600.0, 0.0],
		[K, 0.4, 0.8, 800.0, 5000.0, 0.012, 0.65], [K, 0.49, 0.6, 1200.0, 6000.0, 0.009, 0.4]]))
	if not _streams.has("bolt_light"):
		_streams["bolt_light"] = _streams["bolt_action"]
	_synth("cylinder", func() -> AudioStream: return _mech(0.2, [
		[S, 0.0, 0.04, 0.3, 2200.0, 3000.0, 260.0], [K, 0.045, 0.9, 900.0, 6500.0, 0.01, 0.5]]))
	# One shell pushed up into a tube or a chamber.
	_synth("shell", func() -> AudioStream: return _mech(0.18, [
		[S, 0.0, 0.05, 0.35, 1200.0, 2100.0, 0.0], [K, 0.055, 0.7, 700.0, 4200.0, 0.009, 0.6],
		[K, 0.082, 0.35, 2600.0, 7600.0, 0.005, 0.05]]))
	_synth("dry", func() -> AudioStream: return _mech(0.08, [[K, 0.0, 0.55, 2600.0, 8500.0, 0.004, 0.1]]))
	_synth("equip", func() -> AudioStream: return _mech(0.2, [
		[S, 0.0, 0.07, 0.22, 900.0, 1700.0, 0.0], [K, 0.075, 0.5, 900.0, 5000.0, 0.008, 0.35],
		[K, 0.12, 0.25, 2400.0, 7000.0, 0.005, 0.0]]))
	# A boot on the rung of a ladder.
	_synth("rung", func() -> AudioStream: return _mech(0.22, [
		[K, 0.0, 0.5, 420.0, 2600.0, 0.022, 0.8], [K, 0.012, 0.16, 1900.0, 5200.0, 0.012, 0.0]]))
	# A blade through the air, and an arm throwing.
	_synth("swing", func() -> AudioStream: return _mech(0.2, [[S, 0.0, 0.17, 0.75, 1300.0, 5200.0, 0.0]]))
	_synth("throw", func() -> AudioStream: return _mech(0.24, [[S, 0.0, 0.2, 0.5, 500.0, 1700.0, 0.0]]))
	# Pin out, lever away.
	_synth("pin", func() -> AudioStream: return _mech(0.2, [
		[S, 0.0, 0.04, 0.3, 3000.0, 5200.0, 300.0], [K, 0.045, 0.45, 3200.0, 9000.0, 0.007, 0.0],
		[K, 0.13, 0.5, 2200.0, 7500.0, 0.009, 0.15]]))
	# A lighter: the wheel, the lid, and the rag catching.
	_synth("lighter", func() -> AudioStream: return _mech(0.4, [
		[K, 0.0, 0.35, 2600.0, 8000.0, 0.005, 0.1], [S, 0.05, 0.06, 0.4, 3800.0, 6800.0, 420.0],
		[S, 0.12, 0.27, 0.45, 380.0, 1100.0, 0.0]]))
	# A grenade's iron body on the ground.
	_synth("bounce", func() -> AudioStream: return _mech(0.16, [[K, 0.0, 0.9, 1100.0, 6500.0, 0.016, 0.7]]))
	# A sticky one taking hold.
	_synth("stick", func() -> AudioStream: return _mech(0.14, [
		[K, 0.0, 0.7, 500.0, 2600.0, 0.008, 1.0], [S, 0.01, 0.07, 0.25, 1500.0, 700.0, 0.0]]))
	_synth("explosion", _explosion)
	_synth("flashbang", func() -> AudioStream: return _gunshot(1.35, 0.9, 0.7, false))
	_synth("ringing", _ringing)
	_synth("smoke", func() -> AudioStream: return _mech(1.5, [
		[K, 0.0, 0.7, 900.0, 5000.0, 0.01, 0.6], [S, 0.02, 1.4, 0.5, 3600.0, 1700.0, 0.0]]))
	# Something spilt going up in flames all at once.
	_synth("ignite", func() -> AudioStream: return _mech(1.1, [
		[K, 0.0, 0.5, 300.0, 1800.0, 0.012, 1.4], [S, 0.0, 0.35, 1.0, 260.0, 1500.0, 0.0],
		[S, 0.22, 0.85, 0.7, 1100.0, 320.0, 0.0]]))
	_synth("fire", _fire)
	_synth("glass", _glass)
	# Loose rounds going into a pouch.
	_synth("ammo", func() -> AudioStream: return _mech(0.3, [
		[K, 0.0, 0.45, 3200.0, 9000.0, 0.012, 0.1], [K, 0.055, 0.6, 2800.0, 9000.0, 0.014, 0.2],
		[K, 0.1, 0.4, 3600.0, 9500.0, 0.01, 0.0], [K, 0.17, 0.55, 2500.0, 8000.0, 0.013, 0.3]]))


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	return wav


## A gunshot heard from behind the gun, built from the parts a recording has:
##   the blast  a pressure spike and a burst of noise a few milliseconds long
##   the boom   low rumble, heavier and longer for bigger rounds
##   the slap   the blast again, duller, off the ground and whatever is near
##   the tail   the roar dying away, losing its top end as it goes
##   the action the gun's own parts clattering a moment later
## `pitch` moves everything up or down, `body` adds weight, `tail` is how long
## the place rings. A suppressor takes the spike and most of the top end away.
func _gunshot(pitch: float, body: float, tail: float, suppressed: bool) -> AudioStreamWAV:
	var ring := (0.3 + tail * 1.9) * (0.45 if suppressed else 1.0)
	var n := int((0.12 + ring) * RATE)
	var blast_n := int(0.09 * RATE)
	var blast := PackedFloat32Array()
	blast.resize(blast_n)
	var out := PackedFloat32Array()
	out.resize(n)

	# --- the blast and the boom, dry
	var lp_hi := 0.0
	var lp_mid := 0.0
	var lp_lo := 0.0
	var lp_sub := 0.0
	var k_hi := clampf(7000.0 * pitch / RATE * TAU, 0.02, 0.95)
	var k_mid := clampf((1100.0 if suppressed else 2400.0) * pitch / RATE * TAU, 0.02, 0.9)
	var k_lo := clampf(260.0 * pitch / RATE * TAU, 0.005, 0.9)
	var k_sub := clampf(90.0 * pitch / RATE * TAU, 0.002, 0.9)
	var spike_t := 0.0007 / pitch
	var crack_gain := 0.12 if suppressed else 1.0
	for i in blast_n:
		var t := float(i) / RATE
		var white := _rng.randf() * 2.0 - 1.0
		lp_hi += (white - lp_hi) * k_hi
		lp_mid += (white - lp_mid) * k_mid
		lp_lo += (lp_mid - lp_lo) * k_lo
		lp_sub += (lp_lo - lp_sub) * k_sub
		# The pressure wave itself: up at once, then under and back.
		var spike := (1.0 - t / spike_t) * exp(-t / spike_t) * 1.6 * crack_gain
		var crack := (lp_hi - lp_mid) * exp(-t / 0.0022) * 1.5 * crack_gain
		var mid := (lp_mid - lp_lo) * exp(-t / (0.011 + 0.016 * body)) * 1.9
		var boom := (lp_lo - lp_sub * 0.5) * exp(-t / (0.028 + 0.05 * body)) * (3.0 + 5.0 * body)
		blast[i] = spike + crack + mid + boom

	# --- the slap: the blast again from a few surfaces, each later and duller
	var taps := 3 if suppressed else 5
	for i in blast_n:
		out[i] += blast[i]
	for tap in taps:
		var delay := int((0.007 + 0.013 * tap + _rng.randf() * 0.012) * RATE)
		var gain := (0.2 if suppressed else 0.42) * pow(0.66, tap)
		var k := clampf((2600.0 - 380.0 * tap) / RATE * TAU, 0.02, 0.9)
		var lp := 0.0
		for i in mini(blast_n, n - delay):
			lp += (blast[i] - lp) * k
			out[delay + i] += lp * gain

	# --- the tail
	var lp_tail := 0.0
	var lp_tail2 := 0.0
	var tail_gain := (0.1 if suppressed else 0.3) * (0.6 + body * 0.7)
	for i in n:
		var t := float(i) / RATE
		var white := _rng.randf() * 2.0 - 1.0
		var cutoff := (420.0 + 4200.0 * exp(-t / (ring * 0.22))) * pitch
		var k := clampf(cutoff / RATE * TAU, 0.01, 0.9)
		lp_tail += (white - lp_tail) * k
		lp_tail2 += (lp_tail - lp_tail2) * k
		var env := minf(t / 0.012, 1.0) * exp(-t * 6.9 / ring)
		out[i] += lp_tail2 * env * tail_gain * 3.0

	# --- the action, heard because the gun is in your hands
	_knock(out, 0.028 + 0.01 / pitch, 0.1 + (0.12 if suppressed else 0.0), 900.0, 6000.0, 0.008, 0.3)

	var drive := 1.6 if suppressed else 2.6
	var level := 0.5 if suppressed else 0.9
	for i in n:
		out[i] = tanh(out[i] * drive) * level
	return _wav(out)


## A grenade going off: the crack of the charge, a heavy thump of displaced
## air, then debris and the rumble rolling away.
func _explosion() -> AudioStreamWAV:
	var seconds := 2.2
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp_hi := 0.0
	var lp_mid := 0.0
	var lp_lo := 0.0
	var lp_sub := 0.0
	var lp_rumble := 0.0
	var lp_rumble2 := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var white := _rng.randf() * 2.0 - 1.0
		lp_hi += (white - lp_hi) * 0.8
		lp_mid += (white - lp_mid) * 0.3
		lp_lo += (lp_mid - lp_lo) * 0.045
		lp_sub += (lp_lo - lp_sub) * 0.012
		# The charge: a hard edge, gone in a few milliseconds.
		var crack := (lp_hi - lp_mid) * exp(-t / 0.004) * 1.6 + (1.0 - t / 0.001) * exp(-t / 0.001) * 1.5
		# The body of it.
		var blast := (lp_mid - lp_lo) * exp(-t / 0.05) * 2.2 + (lp_lo - lp_sub * 0.5) * exp(-t / 0.16) * 9.0
		# Air pushed out of the way: a low note that drops as it fades.
		phase += TAU * (38.0 + 55.0 * exp(-t / 0.07)) / RATE
		var thump := sin(phase) * exp(-t / 0.22) * 1.5
		# What is left rolling around afterwards, getting duller.
		var k := clampf((180.0 + 2600.0 * exp(-t / 0.35)) / RATE * TAU, 0.005, 0.9)
		lp_rumble += (white - lp_rumble) * k
		lp_rumble2 += (lp_rumble - lp_rumble2) * k
		var rumble := lp_rumble2 * minf(t / 0.03, 1.0) * exp(-t * 3.2) * 4.5
		out[i] = crack + blast + thump + rumble
	# Debris landing.
	for d in 7:
		_knock(out, 0.25 + _rng.randf() * 0.9, 0.05 + _rng.randf() * 0.08, 700.0, 5000.0, 0.006, 0.3)
	for i in n:
		out[i] = tanh(out[i] * 2.4) * 0.92
	return _wav(out)


## Ears after a flash: two high notes close together that take their time to go.
func _ringing() -> AudioStreamWAV:
	var n := int(2.6 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = (sin(TAU * 3150.0 * t) + 0.6 * sin(TAU * 3177.0 * t)) * minf(t * 30.0, 1.0) * exp(-t * 1.5) * minf((n - i) / (0.1 * RATE), 1.0) * 0.3
	return _wav(out)


## Something burning: a low roar that comes and goes, and crackling. It repeats.
func _fire() -> AudioStreamWAV:
	var n := int(2.0 * RATE)
	var over := int(0.2 * RATE) # of the end is laid over the start, so the seam is not heard
	var raw := PackedFloat32Array()
	raw.resize(n + over)
	var lp := 0.0
	var lp2 := 0.0
	for i in n + over:
		var t := float(i) / RATE
		lp += (_rng.randf() * 2.0 - 1.0 - lp) * 0.09
		lp2 += (lp - lp2) * 0.09
		raw[i] = lp2 * (2.6 + 0.8 * sin(TAU * 1.5 * t))
	for c in 34:
		_knock(raw, _rng.randf() * 2.0, _rng.randf_range(0.04, 0.22), 1300.0, 6500.0, 0.003, 0.1)
	var out := raw.slice(0, n)
	for i in over:
		var u := float(i) / over
		out[i] = raw[i] * sqrt(u) + raw[n + i] * sqrt(1.0 - u)
	var wav := _wav(out)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = n
	return wav


## A window coming down: the crack as it goes, then hundreds of pieces ringing
## against each other and the floor, thick at first and thinning out. Glass
## rings high and at no particular note, and small pieces ring higher.
func _glass() -> AudioStreamWAV:
	var n := int(1.5 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in int(0.1 * RATE):
		var t := float(i) / RATE
		var white := _rng.randf() * 2.0 - 1.0
		lp += (white - lp) * 0.3
		out[i] += (white - lp) * exp(-t / 0.012) * 1.1 + lp * exp(-t / 0.02) * 0.7
	for piece in 150:
		# Most of them in the first quarter second, the last a second on.
		var at := 0.004 + 1.15 * pow(_rng.randf(), 2.6)
		var start := int(at * RATE)
		var ring := _rng.randf_range(0.008, 0.05)
		var gain := _rng.randf_range(0.04, 0.2) * (1.0 - 0.6 * at)
		var f := 2400.0 * pow(5.0, _rng.randf())
		var f2 := f * _rng.randf_range(1.35, 1.9)
		for j in mini(int(ring * 5.0 * RATE), n - start):
			var t := float(j) / RATE
			out[start + j] += (sin(TAU * f * t) + 0.6 * sin(TAU * f2 * t)) * exp(-t / ring) * gain
	for i in n:
		out[i] = tanh(out[i] * 1.3) * 0.85 * minf((n - i) / (0.05 * RATE), 1.0)
	return _wav(out)


## A soft low knock with a noisy edge: footsteps, landings, hits taken.
func _thud(seconds: float, freq: float, weight: float, cutoff: float, noise: float) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var k := clampf(cutoff / RATE * TAU, 0.01, 0.9)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += ((_rng.randf() * 2.0 - 1.0) - lp) * k
		phase += TAU * freq * (1.0 + 1.5 * exp(-t * 60.0)) / RATE
		var env := exp(-t * 5.5 / seconds)
		out[i] = tanh((sin(phase) * weight + lp * noise * 2.2) * env * 1.3) * 0.7
	return _wav(out)


## Weapon handling: a sequence of knocks and scrapes. See _build().
func _mech(seconds: float, events: Array) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	for ev: Array in events:
		if ev[0] == 0:
			_knock(out, ev[1], ev[2], ev[3], ev[4], ev[5], ev[6])
		else:
			_scrape(out, ev[1], ev[2], ev[3], ev[4], ev[5], ev[6])
	for i in out.size():
		out[i] = tanh(out[i] * 1.5) * 0.9
	return _wav(out)


## Two hard parts meeting. Struck metal and plastic do not hold a note: they
## ring at a dozen unrelated frequencies at once and every one is gone in a
## few milliseconds, the high ones first. So: a click of raw noise for the
## moment of contact, then that crowd of short-lived tones between `low` and
## `high` Hz, and under them a dull thump for the mass behind the part.
func _knock(out: PackedFloat32Array, at: float, gain: float, low: float, high: float, ring: float, weight: float) -> void:
	var start := int(at * RATE)
	var count := mini(int((ring * 7.0 + 0.03) * RATE), out.size() - start)
	if count <= 0:
		return
	const MODES := 12
	var freq := PackedFloat32Array()
	var decay := PackedFloat32Array()
	var amp := PackedFloat32Array()
	var phase := PackedFloat32Array()
	for m in MODES:
		var f := low * pow(high / low, _rng.randf())
		freq.append(f)
		# Higher parts of the ring die sooner.
		decay.append(ring * _rng.randf_range(0.5, 1.5) * sqrt(low / f) * 2.0)
		amp.append(_rng.randf_range(0.4, 1.0) / sqrt(float(MODES)) * 1.6)
		phase.append(_rng.randf() * TAU)
	var thump_f := _rng.randf_range(150.0, 240.0)
	var lp := 0.0
	for j in count:
		var t := float(j) / RATE
		var white := _rng.randf() * 2.0 - 1.0
		lp += (white - lp) * 0.35
		var s := white * exp(-t / 0.0009) * 0.9 + lp * exp(-t / 0.005) * 0.8
		for m in MODES:
			s += sin(TAU * freq[m] * t + phase[m]) * exp(-t / decay[m]) * amp[m]
		s += (sin(TAU * thump_f * t) + 0.5 * sin(TAU * thump_f * 2.3 * t + 1.0)) * exp(-t / 0.012) * weight * 1.3
		out[start + j] += s * gain


## One part sliding along another: hissing noise in a band that moves from
## `f0` to `f1` Hz. `ratchet` above zero chops it into teeth per second.
func _scrape(out: PackedFloat32Array, at: float, length: float, gain: float, f0: float, f1: float, ratchet: float) -> void:
	var start := int(at * RATE)
	var count := mini(int(length * RATE), out.size() - start)
	if count <= 0:
		return
	var low := 0.0
	var band := 0.0
	for j in count:
		var u := float(j) / count
		var t := float(j) / RATE
		var white := _rng.randf() * 2.0 - 1.0
		# A state-variable filter keeps just the band around f.
		var f := 2.0 * sin(PI * lerpf(f0, f1, u) / RATE)
		low += f * band
		var high := white - low - 0.45 * band
		band += f * high
		var env := pow(sin(PI * u), 0.6)
		if ratchet > 0.0:
			env *= 1.0 if fmod(t * ratchet, 1.0) < 0.45 else 0.25
		out[start + j] += band * env * gain * 1.4


## Short pure tones in sequence: hit markers and interface sounds.
func _blip(freqs: Array, each: float, noise: float) -> AudioStreamWAV:
	var per := int(each * RATE)
	var out := PackedFloat32Array()
	out.resize(per * freqs.size() + int(0.03 * RATE))
	for c in freqs.size():
		var f: float = freqs[c]
		for j in per + int(0.03 * RATE):
			var t := float(j) / RATE
			var env := minf(t * 900.0, 1.0) * exp(-t * 3.2 / each)
			var s := sin(TAU * f * t) + sin(TAU * f * 2.0 * t) * 0.25 + (_rng.randf() * 2.0 - 1.0) * noise * exp(-t * 400.0)
			out[c * per + j] += s * env * 0.42
	return _wav(out)


func _slide() -> AudioStreamWAV:
	var n := int(0.55 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := clampf((2600.0 - 1900.0 * t / 0.55) / RATE * TAU, 0.01, 0.9)
		lp += ((_rng.randf() * 2.0 - 1.0) - lp) * k
		var env := minf(t * 40.0, 1.0) * (1.0 - t / 0.55)
		out[i] = lp * env * 1.6
	return _wav(out)
