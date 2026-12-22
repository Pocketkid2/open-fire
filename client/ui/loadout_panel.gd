class_name LoadoutPanel
extends VBoxContainer
## Choose a primary, a sidearm and the attachments on each. Used on the title
## screen and in the pause menu. Every choice is saved to Settings straight
## away; `changed` carries the whole loadout whenever one is made.

signal changed(loadout: PackedInt32Array)

const STAT_NAMES: Array[String] = ["Damage", "Fire rate", "Range", "Bullet speed", "Penetration", "Hip accuracy", "Recoil control", "Aim speed", "Mobility"]

var _slot := 0 # 0 primary, 1 sidearm: the one being edited
var _weapon: Array[int] = [0, 0]
var _tabs: Array[Button] = []
var _grid: GridContainer
var _weapon_buttons: Array[Button] = []
var _info: Label
var _summary: Label
var _preview: GunPreview
var _bars: Array[StatBar] = []
var _pickers: Array[OptionButton] = []
var _picker_rows: Array[Control] = []
var _note: Label
var _choices: Array = [[], [], [], []] # per slot, the AttachmentDefs listed (null first)


func _ready() -> void:
	add_theme_constant_override("separation", 5)
	var lo := Settings.loadout()
	_weapon = [lo[0], lo[2]]

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	add_child(tabs)
	for i in 2:
		var b := UiKit.button("", func() -> void: _show_slot(i), 0.0)
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 38
		b.clip_text = true
		_compact(b)
		tabs.add_child(b)
		_tabs.append(b)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 5)
	_grid.add_theme_constant_override("v_separation", 4)
	add_child(_grid)

	_preview = GunPreview.new()
	add_child(_preview)

	_info = UiKit.label("", 13, UiKit.ACCENT)
	add_child(_info)
	_summary = UiKit.label("", 13, UiKit.MUTED)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_summary)

	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 12)
	stats.add_theme_constant_override("v_separation", 0)
	add_child(stats)
	for n in STAT_NAMES:
		var name_label := UiKit.label(n, 12, UiKit.MUTED)
		name_label.custom_minimum_size.x = 116
		stats.add_child(name_label)
		var bar := StatBar.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats.add_child(bar)
		_bars.append(bar)

	for slot in AttachmentDef.SLOT_COUNT:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		add_child(line)
		var slot_label := UiKit.label(AttachmentDef.SLOT_NAMES[slot], 13, UiKit.MUTED)
		slot_label.custom_minimum_size.x = 54
		line.add_child(slot_label)
		var picker := OptionButton.new()
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picker.custom_minimum_size.y = 30
		picker.add_theme_font_size_override("font_size", 14)
		picker.get_popup().add_theme_font_size_override("font_size", 14)
		_compact(picker)
		picker.item_selected.connect(func(item: int) -> void: _pick(slot, item))
		line.add_child(picker)
		_pickers.append(picker)
		_picker_rows.append(line)
	# What the fitted attachments do, in one place under the pickers.
	_note = UiKit.label("", 12, UiKit.MUTED)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.y = 30
	add_child(_note)
	_show_slot(0)


## The menu buttons are roomy; these sit in a dense panel.
func _compact(b: Button) -> void:
	var looks := {
		"normal": UiKit.box(Color(0.17, 0.18, 0.22, 0.95), 5, 6),
		"hover": UiKit.box(Color(0.25, 0.26, 0.31, 0.98), 5, 6),
		"pressed": UiKit.box(UiKit.ACCENT.darkened(0.25), 5, 6),
		"focus": UiKit.box(Color(0, 0, 0, 0), 5, 6, UiKit.ACCENT, 2),
		# A picker is as tall as its roomiest look, used or not.
		"disabled": UiKit.box(Color(0.14, 0.14, 0.16, 0.7), 5, 6),
		"hover_pressed": UiKit.box(UiKit.ACCENT.darkened(0.15), 5, 6),
	}
	for state: String in looks:
		var box: StyleBoxFlat = looks[state]
		box.content_margin_top = 3
		box.content_margin_bottom = 3
		b.add_theme_stylebox_override(state, box)


## The loadout as chosen right now.
func loadout() -> PackedInt32Array:
	return PackedInt32Array([_weapon[0], Settings.mods_for(_weapon[0]), _weapon[1], Settings.mods_for(_weapon[1])])


func _show_slot(slot: int) -> void:
	_slot = slot
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_weapon_buttons.clear()
	_grid.columns = 3 if slot == 0 else 2
	for id: int in (WeaponDB.primaries if slot == 0 else WeaponDB.sidearms):
		var def := WeaponDB.get_def(id)
		var b := UiKit.button(def.display_name, func() -> void: _choose(id), 0.0)
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 26
		b.add_theme_font_size_override("font_size", 13)
		b.clip_text = true
		_compact(b)
		b.set_meta("weapon", id)
		_grid.add_child(b)
		_weapon_buttons.append(b)
	_refresh()


func _choose(id: int) -> void:
	_weapon[_slot] = id
	var chosen := WeaponDB.get_def(id).display_name
	if _slot == 0:
		Settings.primary = chosen
	else:
		Settings.sidearm = chosen
	_refresh()
	changed.emit(loadout())


func _pick(slot: int, item: int) -> void:
	var id := _weapon[_slot]
	var att: AttachmentDef = _choices[slot][item]
	Settings.set_mods(id, WeaponDB.with_mod(Settings.mods_for(id), slot, att.index if att != null else 0))
	_refresh()
	changed.emit(loadout())


func _refresh() -> void:
	for i in 2:
		_tabs[i].text = "%s\n%s" % ["PRIMARY" if i == 0 else "SIDEARM", WeaponDB.get_def(_weapon[i]).display_name]
		_tabs[i].add_theme_font_size_override("font_size", 13)
		_tabs[i].set_pressed_no_signal(i == _slot)
	var id := _weapon[_slot]
	for b in _weapon_buttons:
		b.set_pressed_no_signal(b.get_meta("weapon") == id)
	var mods := Settings.mods_for(id)
	var base := WeaponDB.get_def(id)
	var def := WeaponDB.get_def(id, mods)
	_info.text = "%s · %s · %d + %d rounds · %d m/s%s%s" % [base.class_name_text().to_upper(), base.ammo_type, base.mag_size, base.reserve,
			roundi(def.muzzle_velocity), "" if base.action == 0 else (" · bolt" if base.action == WeaponDef.ACTION_BOLT else " · pump"), _shell_text(def)]
	_summary.text = base.summary
	_preview.show_def(def)
	var was := stats_of(base)
	var now := stats_of(def)
	for i in _bars.size():
		_bars[i].set_values(was[i], now[i])

	var notes: PackedStringArray = []
	for slot in AttachmentDef.SLOT_COUNT:
		var options := WeaponDB.options(base, slot)
		_choices[slot] = options
		var picker := _pickers[slot]
		picker.clear()
		var current := WeaponDB.mod_index(mods, slot)
		for i in options.size():
			var att: AttachmentDef = options[i]
			picker.add_item(att.display_name if att != null else WeaponDB.standard_name(base, slot))
			if (att.index if att != null else 0) == current:
				picker.select(i)
				if att != null and att.summary != "":
					notes.append("%s: %s" % [att.display_name, att.summary])
		_picker_rows[slot].visible = options.size() > 1
	_note.text = "\n".join(notes)


## What is in a shotgun's shell, which the damage bar is too short to show:
## "10 × 18 dmg", or "117 dmg" for a slug.
static func _shell_text(def: WeaponDef) -> String:
	if def.weapon_class != WeaponDef.CLASS_SHOTGUN:
		return ""
	return " · %s%d dmg" % ["%d × " % def.pellets if def.pellets > 1 else "", roundi(def.damage_near)]


## Nine numbers from 0 to 1 for the bars, in the order of STAT_NAMES.
static func stats_of(def: WeaponDef) -> Array[float]:
	return [
		clampf(def.damage_near * def.pellets / 100.0, 0.0, 1.0),
		clampf(def.sustained_rpm() / 1000.0, 0.0, 1.0),
		clampf(def.range_far / 200.0, 0.0, 1.0),
		clampf(def.muzzle_velocity / 1000.0, 0.0, 1.0),
		clampf(def.penetration / 1.6, 0.0, 1.0),
		clampf(1.0 - def.spread_hip / 5.5, 0.0, 1.0),
		clampf(1.0 - (def.recoil_pitch + def.recoil_yaw) / 4.4, 0.0, 1.0),
		clampf(1.0 - (def.ads_time - 0.1) / 0.36, 0.0, 1.0),
		clampf((def.move_mult - 0.8) / 0.32, 0.0, 1.0),
	]


## One stat: the weapon's own value, with what the attachments add in green
## or take away in red.
class StatBar:
	extends Control

	var _base := 0.0
	var _now := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(120, 15)

	func set_values(base: float, now: float) -> void:
		_base = base
		_now = now
		queue_redraw()

	func _draw() -> void:
		var h := 7.0
		var y := (size.y - h) * 0.5
		draw_rect(Rect2(0.0, y, size.x, h), Color(1, 1, 1, 0.1))
		draw_rect(Rect2(0.0, y, size.x * minf(_base, _now), h), UiKit.TEXT)
		if _now > _base + 0.002:
			draw_rect(Rect2(size.x * _base, y, size.x * (_now - _base), h), Color(0.35, 0.85, 0.45))
		elif _now < _base - 0.002:
			draw_rect(Rect2(size.x * _now, y, size.x * (_base - _now), h), UiKit.DANGER)


## A small turning 3D view of the weapon as built, attachments and all.
class GunPreview:
	extends SubViewportContainer

	var _viewport: SubViewport
	var _camera: Camera3D
	var _pivot: Node3D
	var _extent := Vector2(0.6, 0.25)
	var _t := 0.0

	func _init() -> void:
		stretch = true
		custom_minimum_size = Vector2(0, 68)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_viewport = SubViewport.new()
		_viewport.own_world_3d = true
		_viewport.transparent_bg = true
		_viewport.msaa_3d = Viewport.MSAA_4X
		_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		add_child(_viewport)
		var env := Environment.new()
		env.background_mode = Environment.BG_CLEAR_COLOR
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.75, 0.78, 0.85)
		env.ambient_light_energy = 0.9
		var world := WorldEnvironment.new()
		world.environment = env
		_viewport.add_child(world)
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(deg_to_rad(-50.0), deg_to_rad(-120.0), 0.0)
		sun.light_energy = 1.3
		_viewport.add_child(sun)
		_camera = Camera3D.new()
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.position = Vector3(-3.0, 0.25, 0.0)
		_viewport.add_child(_camera)
		_camera.look_at_from_position(_camera.position, Vector3.ZERO, Vector3.UP)
		_pivot = Node3D.new()
		_viewport.add_child(_pivot)

	func show_def(def: WeaponDef) -> void:
		for child in _pivot.get_children():
			_pivot.remove_child(child)
			child.queue_free()
		var gun := GunBuilder.build(def)
		_pivot.add_child(gun)
		var bounds := GunBuilder.bounds(gun)
		gun.position = -bounds.get_center()
		_extent = Vector2(bounds.size.z, bounds.size.y)

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t += delta
		_pivot.rotation.y = sin(_t * 0.55) * 0.55
		var aspect := size.x / maxf(size.y, 1.0)
		# Orthographic size is the height shown: fit the gun's length to the width.
		_camera.size = maxf(_extent.x * 1.12 / maxf(aspect, 0.1), _extent.y * 1.35)
