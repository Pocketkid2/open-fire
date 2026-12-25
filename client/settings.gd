class_name Settings
extends RefCounted
## Player preferences, saved to user://settings.cfg.

const PATH := "user://settings.cfg"

static var player_name := "Player"
## Stands for this copy of the game, so that a ban holds after a change of name.
static var player_id := ""
## The admin words typed in for servers: address and port -> word.
static var admin_words := {}
## The passwords that let us in, likewise.
static var passwords := {}
static var sensitivity := 1.0
static var fov := 80.0
static var volume := 0.8
## How much the view bobs with each step: 0 is none, 1 the normal amount.
static var view_bob := 1.0
static var crouch_toggle := false ## a press of crouch goes down and the next one up, or hold it
static var prone_toggle := true
static var wheel_slots := 2 ## the scroll wheel goes through this many of the four: guns, melee, grenade
static var auto_respawn := false ## come back by yourself after a death, or wait to be told
static var stats_bar := false ## frame rate, timings and network numbers along the top
static var dark_flash := false ## go black when blinded, not white
static var shadows := DayLight.SHADOWS_HIGH ## places in Graphics.SHADOW_LEVELS and so on
static var occlusion := 0
static var smoothing := 1
static var render_scale := 1.0 ## of the window's width and height, for everything but the menus
static var frame_limit := 0 ## frames per second, 0 for none
static var vsync := true
static var last_address := "127.0.0.1"
static var primary := "" ## display name of the preferred primary weapon
static var sidearm := ""
static var melee := ""
static var grenade := ""
## Attachments chosen for each weapon: weapon name -> [sight, barrel, grip] names.
static var attachments := {}
static var team := -1 ## the side to ask for when joining; -1 is whichever needs a player
static var bots := 16
static var bot_skill := 0.5
static var damage := 1.0 ## quick play's GameServer.damage_mult
static var map := "" ## the map quick play starts on, one of MapDB.ballot(), or "" for any
static var mode := "" ## and the mode, one of GameMode.NAMES, or "" for any
static var _loaded := false


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	player_id = Crypto.new().generate_random_bytes(16).hex_encode()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	player_name = cfg.get_value("player", "name", player_name)
	var id := Door.tidy_id(str(cfg.get_value("player", "id", "")))
	if id != "":
		player_id = id
	var words: Variant = cfg.get_value("net", "admin_words", {})
	if words is Dictionary:
		admin_words = words
	words = cfg.get_value("net", "passwords", {})
	if words is Dictionary:
		passwords = words
	primary = cfg.get_value("player", "primary", primary)
	sidearm = cfg.get_value("player", "sidearm", sidearm)
	melee = str(cfg.get_value("player", "melee", melee))
	grenade = str(cfg.get_value("player", "grenade", grenade))
	var saved: Variant = cfg.get_value("player", "attachments", {})
	if saved is Dictionary:
		attachments = saved
	team = clampi(cfg.get_value("player", "team", team), -1, 1)
	sensitivity = clampf(cfg.get_value("input", "sensitivity", sensitivity), 0.05, 10.0)
	crouch_toggle = bool(cfg.get_value("input", "crouch_toggle", crouch_toggle))
	prone_toggle = bool(cfg.get_value("input", "prone_toggle", prone_toggle))
	wheel_slots = clampi(cfg.get_value("input", "wheel", wheel_slots), 2, 4)
	fov = clampf(cfg.get_value("video", "fov", fov), 60.0, 110.0)
	volume = clampf(cfg.get_value("audio", "volume", volume), 0.0, 1.0)
	view_bob = clampf(cfg.get_value("video", "view_bob", view_bob), 0.0, 2.0)
	auto_respawn = bool(cfg.get_value("player", "auto_respawn", auto_respawn))
	stats_bar = bool(cfg.get_value("video", "stats_bar", stats_bar))
	dark_flash = bool(cfg.get_value("video", "dark_flash", dark_flash))
	shadows = clampi(cfg.get_value("video", "shadows", shadows), 0, Graphics.SHADOW_LEVELS.size() - 1)
	occlusion = clampi(cfg.get_value("video", "occlusion", occlusion), 0, Graphics.OCCLUSION_LEVELS.size() - 1)
	smoothing = clampi(cfg.get_value("video", "smoothing", smoothing), 0, Graphics.SMOOTHING_LEVELS.size() - 1)
	render_scale = clampf(cfg.get_value("video", "render_scale", render_scale), Graphics.LEAST_SCALE, 1.0)
	frame_limit = int(cfg.get_value("video", "frame_limit", frame_limit))
	if not Graphics.FRAME_LIMITS.has(frame_limit):
		frame_limit = 0
	vsync = bool(cfg.get_value("video", "vsync", vsync))
	last_address = cfg.get_value("net", "last_address", last_address)
	bots = clampi(cfg.get_value("quickplay", "bots", bots), 0, NetConfig.MAX_PLAYERS)
	bot_skill = clampf(cfg.get_value("quickplay", "bot_skill", bot_skill), 0.0, 1.0)
	damage = clampf(cfg.get_value("quickplay", "damage", damage), GameServer.DAMAGE_LEAST, GameServer.DAMAGE_MOST)
	map = str(cfg.get_value("quickplay", "map", map))
	if not MapDB.ballot().has(map):
		map = ""
	mode = str(cfg.get_value("quickplay", "mode", mode))
	if not GameMode.NAMES.has(mode):
		mode = ""


static func save_settings() -> void:
	# Without a screen there is no player, only a test. It must not replace what
	# the person at this computer has chosen.
	if DisplayServer.get_name() == "headless":
		return
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", player_name)
	cfg.set_value("player", "id", player_id)
	cfg.set_value("net", "admin_words", admin_words)
	cfg.set_value("net", "passwords", passwords)
	cfg.set_value("player", "primary", primary)
	cfg.set_value("player", "sidearm", sidearm)
	cfg.set_value("player", "melee", melee)
	cfg.set_value("player", "grenade", grenade)
	cfg.set_value("player", "attachments", attachments)
	cfg.set_value("player", "team", team)
	cfg.set_value("player", "auto_respawn", auto_respawn)
	cfg.set_value("input", "sensitivity", sensitivity)
	cfg.set_value("input", "crouch_toggle", crouch_toggle)
	cfg.set_value("input", "prone_toggle", prone_toggle)
	cfg.set_value("input", "wheel", wheel_slots)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("video", "view_bob", view_bob)
	cfg.set_value("video", "stats_bar", stats_bar)
	cfg.set_value("video", "dark_flash", dark_flash)
	cfg.set_value("video", "shadows", shadows)
	cfg.set_value("video", "occlusion", occlusion)
	cfg.set_value("video", "smoothing", smoothing)
	cfg.set_value("video", "render_scale", render_scale)
	cfg.set_value("video", "frame_limit", frame_limit)
	cfg.set_value("video", "vsync", vsync)
	cfg.set_value("net", "last_address", last_address)
	cfg.set_value("quickplay", "bots", bots)
	cfg.set_value("quickplay", "bot_skill", bot_skill)
	cfg.set_value("quickplay", "damage", damage)
	cfg.set_value("quickplay", "map", map)
	cfg.set_value("quickplay", "mode", mode)
	cfg.save(PATH)


## The attachments saved for a weapon, or the ones it comes with.
static func mods_for(weapon_id: int) -> int:
	var def := WeaponDB.get_def(weapon_id)
	var names: Variant = attachments.get(def.display_name)
	if not (names is Array):
		return WeaponDB.default_mods(weapon_id)
	var mods := 0
	if names.size() < AttachmentDef.SLOT_COUNT:
		# Saved when bipods were part of the gun: it keeps the one it had.
		var under := AttachmentDef.SLOT_GRIP
		mods = WeaponDB.with_mod(0, under, WeaponDB.mod_index(WeaponDB.default_mods(weapon_id), under))
	for n: Variant in names:
		var att := WeaponDB.find_attachment(str(n))
		if att != null:
			mods = WeaponDB.with_mod(mods, att.slot, att.index)
	return WeaponDB.clean_mods(weapon_id, mods)


static func set_mods(weapon_id: int, mods: int) -> void:
	var names: Array = []
	for slot in AttachmentDef.SLOT_COUNT:
		var att := WeaponDB.attachment(slot, WeaponDB.mod_index(mods, slot))
		names.append(att.display_name if att != null else "")
	attachments[WeaponDB.get_def(weapon_id).display_name] = names


## The saved loadout as the server wants it (Protocol.put_loadout).
static func loadout() -> PackedInt32Array:
	var p := _known(primary, WeaponDB.primaries)
	var s := _known(sidearm, WeaponDB.sidearms)
	return PackedInt32Array([p, mods_for(p), s, mods_for(s), _known(melee, WeaponDB.melees), _known(grenade, WeaponDB.grenades)])


## The weapon called that, or the first there is if none of `among` is.
static func _known(weapon_name: String, among: Array[int]) -> int:
	var id := WeaponDB.find(weapon_name, among)
	return id if id >= 0 else among[0]


static func apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)
