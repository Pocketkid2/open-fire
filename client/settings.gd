class_name Settings
extends RefCounted
## Player preferences, saved to user://settings.cfg.

const PATH := "user://settings.cfg"

static var player_name := "Player"
static var sensitivity := 1.0
static var fov := 80.0
static var volume := 0.8
static var last_address := "127.0.0.1"
static var primary := "" ## display name of the preferred primary weapon
static var bots := 10
static var bot_skill := 0.5
static var _loaded := false


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	player_name = cfg.get_value("player", "name", player_name)
	primary = cfg.get_value("player", "primary", primary)
	sensitivity = clampf(cfg.get_value("input", "sensitivity", sensitivity), 0.05, 10.0)
	fov = clampf(cfg.get_value("video", "fov", fov), 60.0, 110.0)
	volume = clampf(cfg.get_value("audio", "volume", volume), 0.0, 1.0)
	last_address = cfg.get_value("net", "last_address", last_address)
	bots = clampi(cfg.get_value("quickplay", "bots", bots), 0, NetConfig.MAX_PLAYERS)
	bot_skill = clampf(cfg.get_value("quickplay", "bot_skill", bot_skill), 0.0, 1.0)


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", player_name)
	cfg.set_value("player", "primary", primary)
	cfg.set_value("input", "sensitivity", sensitivity)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("net", "last_address", last_address)
	cfg.set_value("quickplay", "bots", bots)
	cfg.set_value("quickplay", "bot_skill", bot_skill)
	cfg.save(PATH)


static func apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)
