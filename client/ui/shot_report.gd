class_name ShotReport
extends CanvasLayer
## What became of the last shot: how much momentum the bullet left the barrel with,
## everything it met after that, what each of those took of it, and what damage it
## would still do behind them. For trying out what goes through what (see Surface):
## it is always there on the Range, and on every map with --shot-report.

## Everything it met beyond so many is left out.
const MOST := 9

var client: GameClient

var _shot: Projectile = null
var _def: WeaponDef = null
var _pellets := 0
var _fired := -1 # the frame the shot was fired in
var _shown := -1
var _panel: PanelContainer
var _title: Label
var _grid: GridContainer
var _end: Label


static func wanted(map_name: String) -> bool:
	return map_name == "range" or CmdArgs.has("shot-report")


func _ready() -> void:
	layer = 5
	_panel = PanelContainer.new()
	_panel.theme = UiKit.theme()
	_panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL_SOFT, 6, 12))
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_panel.position.x = 20.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var col := VBoxContainer.new()
	_title = UiKit.label("", 15)
	col.add_child(_title)
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 1)
	col.add_child(_grid)
	_end = UiKit.label("", 15, UiKit.ACCENT)
	col.add_child(_end)
	_panel.add_child(col)
	_panel.hide()
	add_child(_panel)


## `b` has just left the player's own gun. Of a shell full of pellets the first one
## is followed.
func follow(b: Projectile) -> void:
	var now := Engine.get_process_frames()
	if now == _fired and _shot != null and _shot.weapon == b.weapon:
		_pellets += 1
		return
	_fired = now
	_shot = b
	_pellets = 1
	_shown = -1
	_def = WeaponDB.get_def(b.weapon, b.mods)
	b.report = []


func update() -> void:
	if _shot == null:
		return
	var stage: int = _shot.report.size() * 2 + int(_shot.dead)
	# The number of pellets is only known once the whole shell is out.
	if stage == _shown and Engine.get_process_frames() > _fired + 1:
		return
	_shown = stage
	_write()


func _write() -> void:
	_panel.show()
	var full := _def.momentum()
	_title.text = "%s%s: %.1f g at %.0f m/s = %.2f N s" % [_def.display_name, ", 1 of %d pellets" % _pellets if _pellets > 1 else "",
			_def.bullet_mass() * 1000.0, _def.muzzle_velocity, full]
	for old in _grid.get_children():
		old.queue_free()
	var met: Array = _shot.report
	if not met.is_empty():
		for head: String in ["at", "through", "took", "had left", ""]:
			_cell(head, UiKit.MUTED)
	for i in mini(met.size(), MOST):
		var m: Array = met[i]
		var stuck: bool = m[3] >= m[2]
		_cell("%.0f m" % m[4], UiKit.MUTED)
		_cell(words(m, _def.area), UiKit.TEXT)
		_cell("all of it" if stuck else "%.2f N s" % m[3], UiKit.TEXT)
		_cell("" if stuck else "%.2f N s" % (m[2] - m[3]), UiKit.TEXT)
		_cell("" if stuck else "%.0f %%" % ((m[2] - m[3]) / full * 100.0), UiKit.TEXT)
	if met.size() > MOST:
		_cell("and %d more" % (met.size() - MOST), UiKit.MUTED)
	var last: Array = met[-1] if not met.is_empty() else []
	if not last.is_empty() and last[3] >= last[2]:
		_end.text = "Stuck in the %s: it had %.2f N s, enough for %s of that" % [Surface.NAMES[last[0]], last[2], length(Surface.depth(last[0], last[2] / _def.area))]
	elif met.is_empty():
		_end.text = "Nothing in the way" if _shot.dead else ""
	else:
		_end.text = "Damage behind that: %d, not %d" % [roundi(_def.damage_at(last[4]) * _shot.kept), roundi(_def.damage_at(last[4]))]


## What it went through, as thick as it was to the bullet: of a hollow thing only the
## sides count. `area` is that of the bullet, which paid for it that many times over.
static func words(m: Array, area := 1.0) -> String:
	var name := Surface.NAMES[m[0]] if m[0] != Surface.BODY else "a player"
	return name if m[3] == INF else "%s of %s" % [length(Surface.depth(m[0], m[3] / area)), name]


static func length(metres: float) -> String:
	return "%.0f mm" % (metres * 1000.0) if metres < 0.02 else "%.1f cm" % (metres * 100.0)


func _cell(text: String, color: Color) -> void:
	_grid.add_child(UiKit.label(text, 14, color))
