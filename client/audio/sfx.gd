class_name Sfx
extends Node
## Every sound in the game, synthesized at startup from noise and sine waves.
## There are no audio files yet: this gives each action immediate, distinct
## feedback, and each weapon its own voice from three numbers in its
## definition. Real recordings can replace any entry in `_streams` later.

const RATE := 32000
const VOICES_2D := 10
const VOICES_3D := 20

var _streams := {}
var _pool2d: Array[AudioStreamPlayer] = []
var _pool3d: Array[AudioStreamPlayer3D] = []
var _i2 := 0
var _i3 := 0
var _enabled := true
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_enabled = MapBase.is_visual()
	if not _enabled:
		return
	_rng.seed = 20261221
	for i in VOICES_2D:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool2d.append(p)
	for i in VOICES_3D:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 9.0
		p.max_distance = 140.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.attenuation_filter_cutoff_hz = 9000.0
		add_child(p)
		_pool3d.append(p)
	_build()


func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not _enabled or not _streams.has(sound):
		return
	var p := _pool2d[_i2]
	_i2 = (_i2 + 1) % VOICES_2D
	p.stream = _streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func play_at(sound: String, pos: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	if not _enabled or not _streams.has(sound):
		return
	var p := _pool3d[_i3]
	_i3 = (_i3 + 1) % VOICES_3D
	p.stream = _streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.global_position = pos
	p.play()


func shot_name(weapon_id: int) -> String:
	return "shot_%d" % weapon_id


func step_name() -> String:
	return "step_%d" % (_rng.randi() % 4)


# ---------------------------------------------------------------- synthesis

func _build() -> void:
	for def in WeaponDB.defs:
		_streams[shot_name(def.id)] = _gunshot(def.sound_pitch, def.sound_body, def.sound_tail)
	for i in 4:
		_streams["step_%d" % i] = _thud(0.075, 95.0 + i * 12.0, 0.5, 1700.0 + i * 250.0, 0.55)
	_streams["land"] = _thud(0.16, 62.0, 1.0, 900.0, 0.5)
	_streams["jump"] = _thud(0.07, 120.0, 0.25, 2600.0, 0.5)
	_streams["hurt"] = _thud(0.17, 105.0, 1.0, 500.0, 0.35)
	_streams["impact"] = _thud(0.045, 300.0, 0.2, 5200.0, 0.9)
	_streams["slide"] = _slide()
	_streams["mantle"] = _thud(0.2, 80.0, 0.5, 1300.0, 0.7)
	_streams["hit"] = _blip([2050.0], 0.05, 0.35)
	_streams["headshot"] = _blip([2700.0, 3600.0], 0.05, 0.5)
	_streams["kill"] = _blip([1180.0, 1570.0, 2360.0], 0.075, 0.2)
	_streams["dry"] = _click(0.02, 2600.0, 0.5)
	_streams["equip"] = _clicks([0.0, 0.07], [1500.0, 2300.0], 0.16)
	_streams["mag_out"] = _clacks([0.0, 0.06], [1300.0, 900.0], [0.5, 0.9], 0.24)
	_streams["mag_in"] = _clacks([0.0, 0.04, 0.085], [700.0, 1900.0, 2600.0], [1.0, 0.5, 0.3], 0.26)
	_streams["bolt"] = _clacks([0.0, 0.1], [2300.0, 1700.0], [0.4, 1.0], 0.3)
	_streams["ui"] = _blip([900.0], 0.04, 0.15)
	_streams["round"] = _blip([660.0, 880.0, 1320.0], 0.16, 0.08)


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


## A gunshot: a sharp crack, a filtered-noise body, a pitch-dropping thump and
## a longer tail. `pitch` moves everything up or down, `body` adds weight,
## `tail` is the ring-out in seconds.
func _gunshot(pitch: float, body: float, tail: float) -> AudioStreamWAV:
	var n := int((0.14 + tail * 1.6) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp_body := 0.0
	var lp_tail := 0.0
	var body_k := clampf(2600.0 * pitch / RATE * TAU, 0.02, 0.9)
	var tail_k := clampf(820.0 * pitch / RATE * TAU, 0.01, 0.9)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var white := _rng.randf() * 2.0 - 1.0
		lp_body += (white - lp_body) * body_k
		lp_tail += (white - lp_tail) * tail_k
		var crack := white * exp(-t * 120.0)
		var mid := lp_body * exp(-t * (30.0 - body * 14.0)) * (0.7 + body * 0.6)
		phase += TAU * (55.0 + 210.0 * pitch * exp(-t * 34.0)) / RATE
		var thump := sin(phase) * exp(-t * (20.0 - body * 8.0)) * (0.5 + body * 0.7)
		var ring := lp_tail * exp(-t * 4.0 / maxf(tail, 0.05)) * 0.9
		out[i] = tanh((crack * 0.9 + mid * 1.5 + thump + ring) * 1.5) * 0.85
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


func _click(seconds: float, freq: float, noise: float) -> AudioStreamWAV:
	return _clicks([0.0], [freq], seconds, noise)


## Reload sounds: knocks of metal on metal. Each is a sharp tick, a ringing
## body and a low thump (`weights` sets how heavy), driven hard enough to
## carry over gunfire and footsteps.
func _clacks(times: Array, freqs: Array, weights: Array, seconds: float) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for c in times.size():
		var start := int(float(times[c]) * RATE)
		var f: float = freqs[c]
		var weight: float = weights[c]
		var lp := 0.0
		var phase := 0.0
		for j in mini(int(0.12 * RATE), n - start):
			var t := float(j) / RATE
			var white := _rng.randf() * 2.0 - 1.0
			lp += (white - lp) * 0.3
			var tick := white * exp(-t * 300.0) * 0.8
			var ring := (sin(TAU * f * t) * 0.5 + sin(TAU * f * 2.71 * t) * 0.28 + sin(TAU * f * 0.53 * t) * 0.4) * exp(-t * 70.0)
			phase += TAU * (140.0 + 160.0 * exp(-t * 45.0)) / RATE
			var thump := sin(phase) * exp(-t * 38.0) * weight
			out[start + j] += tick + ring + thump + lp * exp(-t * 90.0) * 1.2
	for i in n:
		out[i] = tanh(out[i] * 1.5) * 0.9
	return _wav(out)


## One or more short metallic ticks: equip and dry-fire sounds.
func _clicks(times: Array, freqs: Array, seconds: float, noise := 0.6) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for c in times.size():
		var start := int(float(times[c]) * RATE)
		var f: float = freqs[c]
		var len_n := mini(int(0.03 * RATE), n - start)
		for j in len_n:
			var t := float(j) / RATE
			var env := exp(-t * 260.0)
			var s := sin(TAU * f * t) * 0.6 + sin(TAU * f * 2.71 * t) * 0.3 + (_rng.randf() * 2.0 - 1.0) * noise
			out[start + j] += s * env * 0.6
	return _wav(out)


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
