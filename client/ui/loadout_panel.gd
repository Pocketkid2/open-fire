class_name LoadoutPanel
extends VBoxContainer
## Choose a primary, a sidearm, the attachments on each, a melee weapon and a
## kind of grenade: all there are on the left, and what there is to know about
## the chosen one on the right. Used on the title screen and in the pause menu.
## Every choice is saved to Settings straight away; `changed` carries the whole
## loadout whenever one is made.

signal changed(loadout: PackedInt32Array)

## The four tabs, which are also the places in `_weapon`.
const SLOTS: Array[String] = ["Primary", "Sidearm", "Melee", "Grenade"]
const MELEE := 2
const GRENADE := 3
const STAT_NAMES: Array[String] = ["Damage", "Fire rate", "Range", "Penetration", "Hip accuracy", "Recoil control", "Aim speed", "Mobility"]
const FACT_NAMES: Array[String] = ["Fire", "Rounds a minute", "Magazine", "Spare rounds", "Ammunition", "Damage", "Reload", "Bullet speed"]
const MELEE_STATS: Array[String] = ["Damage", "From behind", "Swing speed", "Reach", "Quick swing", "Mobility"]
const MELEE_FACTS: Array[String] = ["Hits to kill", "Damage", "From behind", "Reach", "Covers", "Swings a minute", "Lands after", "Quick swing"]
const LAUNCHER_FACTS: Array[String] = ["Fire", "Fired at", "Magazine", "Spare rounds", "Ammunition", "Strength", "Reload", "Reaches"]
const GRENADE_FACTS: Array[String] = ["You carry", "Fuse", "When it lands", "Thrown at", "Effect", "Strength", "Reaches", "Lasts"]
## How a gun fires is written beside its name in one of these colours.
const FIRE_COLORS := {
	"AUTO": Color(1.0, 0.64, 0.3), "BURST": Color(0.98, 0.86, 0.42), "SEMI": Color(0.55, 0.8, 1.0),
	"BOLT": Color(0.8, 0.81, 0.84), "PUMP": Color(0.8, 0.81, 0.84),
}
const PLAIN_TAG := Color(0.8, 0.81, 0.84)
const BETTER := Color(0.45, 0.9, 0.52)
const WORSE := Color(1.0, 0.47, 0.42)
const LIST_WIDTH := 212.0
const HEIGHT := 540.0

var _slot := 0 # in SLOTS: the one being edited
var _weapon: Array[int] = [0, 0, 0, 0]
var _tabs: Array[Button] = []
var _list: VBoxContainer
var _list_scroll: ScrollContainer
var _weapon_buttons: Array[Button] = []
var _name: Label
var _chip: Label
var _class: Label
var _summary: Label
var _preview: GunPreview
var _sights: SightPreview
var _spread: SpreadPreview
var _fact_names: Array[Label] = []
var _facts: Array[Label] = []
var _bar_names: Array[Label] = []
var _bars: Array[StatBar] = []
var _pickers: Array[OptionButton] = []
var _picker_rows: Array[Control] = []
var _note: Label
var _choices: Array = [[], [], [], [], []] # per slot, the AttachmentDefs listed (null first)


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var lo := Settings.loadout()
	_weapon = [lo[0], lo[2], lo[4], lo[5]]

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	add_child(tabs)
	for i in SLOTS.size():
		var b := UiKit.button("", func() -> void: _show_slot(i), 0.0)
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 34
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 15)
		UiKit.compact(b)
		tabs.add_child(b)
		_tabs.append(b)

	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 16)
	add_child(halves)
	_list_scroll = ScrollContainer.new()
	_list_scroll.custom_minimum_size = Vector2(LIST_WIDTH, HEIGHT)
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	halves.add_child(_list_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 1)
	_list_scroll.add_child(_list)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 5)
	halves.add_child(side)
	_build_gun(side)
	_show_slot(0)


## Everything about the chosen gun.
func _build_gun(side: VBoxContainer) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 9)
	side.add_child(head)
	_name = UiKit.styled("", 19, UiKit.TEXT, true)
	head.add_child(_name)
	_chip = UiKit.chip("", UiKit.TEXT)
	_chip.add_theme_font_size_override("font_size", 12)
	_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chip.mouse_filter = Control.MOUSE_FILTER_STOP # for its tooltip
	head.add_child(_chip)
	_class = UiKit.label("", 13, UiKit.ACCENT)
	_class.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_class.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_class)
	_summary = UiKit.label("", 13, UiKit.MUTED)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_summary)
	# The gun from the side, and what aiming with it looks like.
	var views := HBoxContainer.new()
	views.add_theme_constant_override("separation", 10)
	side.add_child(views)
	_preview = GunPreview.new()
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	views.add_child(_preview)
	_sights = SightPreview.new()
	views.add_child(_sights)

	var facts := GridContainer.new()
	facts.columns = 4
	facts.add_theme_constant_override("h_separation", 6)
	facts.add_theme_constant_override("v_separation", 6)
	side.add_child(facts)
	for n in FACT_NAMES:
		var tile := PanelContainer.new()
		var plate := UiKit.box(Color(1, 1, 1, 0.05), 4, 7)
		plate.content_margin_top = 2
		plate.content_margin_bottom = 3
		tile.add_theme_stylebox_override("panel", plate)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lines := VBoxContainer.new()
		lines.add_theme_constant_override("separation", -2)
		tile.add_child(lines)
		var what := UiKit.label(n, 11, UiKit.MUTED)
		lines.add_child(what)
		_fact_names.append(what)
		var value := UiKit.label("", 15)
		value.clip_text = true
		lines.add_child(value)
		facts.add_child(tile)
		_facts.append(value)

	var stats := GridContainer.new()
	stats.columns = 4
	stats.add_theme_constant_override("h_separation", 10)
	stats.add_theme_constant_override("v_separation", 0)
	side.add_child(stats)
	for n in STAT_NAMES:
		var what := UiKit.label(n, 12, UiKit.MUTED)
		stats.add_child(what)
		_bar_names.append(what)
		var bar := StatBar.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats.add_child(bar)
		_bars.append(bar)

	# The attachments, and beside them what they do to where the shots go.
	var lower := HBoxContainer.new()
	lower.add_theme_constant_override("separation", 12)
	side.add_child(lower)
	var fitted := VBoxContainer.new()
	fitted.add_theme_constant_override("separation", 4)
	fitted.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lower.add_child(fitted)
	_spread = SpreadPreview.new()
	lower.add_child(_spread)
	for slot in AttachmentDef.SLOT_COUNT:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		fitted.add_child(line)
		var slot_label := UiKit.label(AttachmentDef.SLOT_NAMES[slot], 13, UiKit.MUTED)
		slot_label.custom_minimum_size.x = 78
		line.add_child(slot_label)
		var picker := OptionButton.new()
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picker.custom_minimum_size.y = 25
		picker.add_theme_font_size_override("font_size", 14)
		picker.get_popup().add_theme_font_size_override("font_size", 14)
		UiKit.compact(picker)
		picker.item_selected.connect(func(item: int) -> void: _pick(slot, item))
		line.add_child(picker)
		_pickers.append(picker)
		_picker_rows.append(line)
	# What the fitted attachments do, in one place under the pickers.
	_note = UiKit.label("", 12, UiKit.MUTED)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_constant_override("line_spacing", 0)
	side.add_child(_note)


## The loadout as chosen right now.
func loadout() -> PackedInt32Array:
	return PackedInt32Array([_weapon[0], Settings.mods_for(_weapon[0]), _weapon[1], Settings.mods_for(_weapon[1]), _weapon[MELEE], _weapon[GRENADE]])


func _show_slot(slot: int) -> void:
	_slot = slot
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_weapon_buttons.clear()
	var groups: Array = [["Melee weapons", WeaponDB.melees]] if slot == MELEE else [["Grenades", WeaponDB.grenades]]
	if slot < MELEE:
		groups = WeaponDB.by_category(WeaponDB.primaries if slot == 0 else WeaponDB.sidearms)
	for group: Array in groups:
		var heading := UiKit.label(str(group[0]).to_upper(), 11, UiKit.ACCENT)
		heading.custom_minimum_size.y = 19
		heading.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_list.add_child(heading)
		for id: int in group[1]:
			_list.add_child(_row(id))
	_list_scroll.scroll_vertical = 0
	_refresh()


## The word beside a weapon's name: how a gun fires, how many hits something
## takes to kill, how many grenades there are.
static func tag(def: WeaponDef) -> String:
	if def.is_melee():
		var hits := ceili(PlayerState.MAX_HEALTH / def.damage_near)
		return "%d HIT%s" % [hits, "S" if hits > 1 else ""]
	return "× %d" % def.reserve if def.is_grenade() else def.fire_mode()


static func tag_text(def: WeaponDef) -> String:
	if def.is_melee():
		return "What it takes to kill somebody in good health from the front. From behind one is always enough."
	return "How many you carry." if def.is_grenade() else def.fire_mode_text()


## A weapon in the list: its name, and that word.
func _row(id: int) -> Button:
	var def := WeaponDB.get_def(id)
	var b := UiKit.button(def.display_name, func() -> void: _choose(id), 0.0)
	b.toggle_mode = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 20
	b.add_theme_font_size_override("font_size", 13)
	b.clip_text = true
	b.tooltip_text = tag_text(def)
	UiKit.compact(b)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var look: StyleBoxFlat = b.get_theme_stylebox(state)
		look.content_margin_top = 1
		look.content_margin_bottom = 1
	b.set_meta("weapon", id)
	var chip := UiKit.chip(tag(def), FIRE_COLORS.get(tag(def), PLAIN_TAG))
	chip.custom_minimum_size.x = 44
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var seat := HBoxContainer.new()
	seat.alignment = BoxContainer.ALIGNMENT_END
	seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	seat.offset_right = -4
	seat.add_child(chip)
	b.add_child(seat)
	_weapon_buttons.append(b)
	return b


func _choose(id: int) -> void:
	_weapon[_slot] = id
	(Settings as GDScript).set([&"primary", &"sidearm", &"melee", &"grenade"][_slot], WeaponDB.get_def(id).display_name)
	_refresh()
	changed.emit(loadout())


func _pick(slot: int, item: int) -> void:
	var id := _weapon[_slot]
	var att: AttachmentDef = _choices[slot][item]
	Settings.set_mods(id, WeaponDB.with_mod(Settings.mods_for(id), slot, att.index if att != null else 0))
	_refresh()
	changed.emit(loadout())


func _refresh() -> void:
	for i in SLOTS.size():
		_tabs[i].text = "%s\n%s" % [SLOTS[i].to_upper(), WeaponDB.get_def(_weapon[i]).display_name]
		_tabs[i].set_pressed_no_signal(i == _slot)
	var id := _weapon[_slot]
	for b in _weapon_buttons:
		b.set_pressed_no_signal(b.get_meta("weapon") == id)
	var mods := Settings.mods_for(id)
	var base := WeaponDB.get_def(id)
	var def := WeaponDB.get_def(id, mods)
	_name.text = base.display_name
	_chip.text = tag(base)
	_chip.tooltip_text = tag_text(base)
	_chip.add_theme_color_override("font_color", FIRE_COLORS.get(tag(base), PLAIN_TAG))
	_class.text = base.class_name_text()
	_summary.text = base.summary
	_preview.show_def(def)
	_sights.visible = _slot < MELEE
	_spread.visible = _slot < MELEE
	if _slot < MELEE:
		_sights.show_def(def)
		_spread.show_def(def, base)
	var facts := facts_of(def)
	var change := _changes(base, def)
	var fact_names := fact_names_of(def)
	for i in _facts.size():
		_fact_names[i].text = fact_names[i]
		_facts[i].text = facts[i]
		_facts[i].tooltip_text = facts[i]
		_facts[i].add_theme_color_override("font_color", UiKit.TEXT if absf(change[i]) < 0.005 else (BETTER if change[i] > 0.0 else WORSE))
	var was := stats_of(base)
	var now := stats_of(def)
	var stat_names := MELEE_STATS if def.is_melee() else STAT_NAMES
	for i in _bars.size():
		_bars[i].visible = i < now.size()
		_bar_names[i].visible = i < now.size()
		if i < now.size():
			_bar_names[i].text = stat_names[i]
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


static func fact_names_of(def: WeaponDef) -> Array[String]:
	if def.is_melee():
		return MELEE_FACTS
	if def.launches():
		return LAUNCHER_FACTS
	return GRENADE_FACTS if def.is_grenade() else FACT_NAMES


## The plain facts about `def`, in the order of fact_names_of().
static func facts_of(def: WeaponDef) -> PackedStringArray:
	if def.is_melee():
		return PackedStringArray([str(ceili(PlayerState.MAX_HEALTH / def.damage_near)), str(roundi(def.damage_near)), str(roundi(def.damage_near * def.back_mult)),
				"%.1f m" % def.reach, "%d° %s" % [roundi(def.swing_arc), "ahead" if def.swing_arc == def.swing_thick else ("down" if def.swing_tilt > 45.0 else "across")], str(roundi(def.rpm)), "%.2f s" % def.windup if def.windup > 0.0 else "At once", "%.2f s" % def.quick])
	if def.is_grenade():
		var strength := "%d damage" % roundi(def.damage_near)
		var lasts := "%.0f s" % def.lasts
		match def.effect:
			WeaponDef.EFFECT_BLAST:
				lasts = "—"
			WeaponDef.EFFECT_FLASH:
				strength = "Blinds"
				lasts = "Up to %.1f s" % def.lasts
			WeaponDef.EFFECT_SMOKE:
				strength = "Harmless"
			WeaponDef.EFFECT_FIRE:
				strength = "%d a second" % roundi(def.damage_near * NetConfig.TICK_RATE / Zone.BURN_EVERY)
		return PackedStringArray([str(def.reserve), "%.1f s" % def.fuse if def.has_fuse() else "None", "Bounces far" if def.bounce > 0.5 else ["Bounces", "Goes off", "Sticks"][def.contact], "%d m/s" % roundi(def.throw_speed),
				["Blast", "Flash", "Smoke", "Fire"][def.effect], strength, "%.1f m" % def.range_far, lasts])
	var fire: String = {"AUTO": "Automatic", "SEMI": "Semi-auto", "BURST": "Burst of %d" % def.burst, "BOLT": "Bolt action", "PUMP": "Pump action", "SINGLE": "Single shot"}[def.fire_mode()]
	if def.launches():
		return PackedStringArray([fire, "%d m/s" % roundi(def.throw_speed), str(def.mag_size), str(def.reserve), def.ammo_type,
				"%d damage" % roundi(def.damage_near), "%.1f s" % def.reload_time, "%.1f m" % def.range_far])
	var damage := "%d to %d" % [roundi(def.damage_near), roundi(def.damage_far)]
	if def.pellets > 1:
		damage = "%d × %d" % [def.pellets, roundi(def.damage_near)]
	return PackedStringArray([fire, "%d" % roundi(def.rpm), str(def.mag_size), str(def.reserve), def.ammo_type, damage,
			"%.1f s" % def.reload_time, "%d m/s" % roundi(def.muzzle_velocity)])


## How much better or worse each of those is than on the bare gun, as a share.
static func _changes(base: WeaponDef, def: WeaponDef) -> Array[float]:
	if base == def:
		return [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var hit := def.damage_near * def.pellets / (base.damage_near * base.pellets) - 1.0
	return [0.0, def.rpm / base.rpm - 1.0, float(def.mag_size) / base.mag_size - 1.0, float(def.reserve) / base.reserve - 1.0, 0.0, hit,
			1.0 - def.reload_time / base.reload_time, def.muzzle_velocity / base.muzzle_velocity - 1.0]


## Numbers from 0 to 1 for the bars, in the order of STAT_NAMES or MELEE_STATS.
## Grenades have no bars.
static func stats_of(def: WeaponDef) -> Array[float]:
	if def.is_grenade():
		return []
	if def.is_melee():
		return [
			clampf(def.damage_near / 100.0, 0.0, 1.0),
			clampf(def.damage_near * def.back_mult / 130.0, 0.0, 1.0),
			clampf(def.rpm / 180.0, 0.0, 1.0),
			clampf((def.reach - 1.6) / 1.5, 0.0, 1.0),
			clampf(1.0 - (def.quick - 0.3) / 1.1, 0.0, 1.0),
			clampf((def.move_mult - 0.8) / 0.4, 0.0, 1.0),
		]
	# One that is loaded after every shot fires no faster than that takes, and a
	# launcher reaches as far as there are marks to aim it by.
	var rate := def.sustained_rpm() if def.mag_size > 1 else 60.0 / def.reload_time
	var reaches := float(Hud.Overlay.LOB_MARKS[-1]) if def.launches() else def.range_far
	return [
		clampf(def.damage_near * def.pellets / 100.0, 0.0, 1.0),
		clampf(rate / 1000.0, 0.0, 1.0),
		clampf(reaches / 200.0, 0.0, 1.0),
		clampf(sqrt(def.momentum() / 45.0), 0.0, 1.0),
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
		custom_minimum_size = Vector2(60, 16)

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
		custom_minimum_size = Vector2(0, 92)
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
