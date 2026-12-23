class_name UiKit
extends RefCounted
## Shared look for menus and the HUD: colours, panel styles and small builders.

const INK := Color(0.07, 0.08, 0.1)
const PANEL := Color(0.09, 0.1, 0.13, 0.86)
const PANEL_SOFT := Color(0.09, 0.1, 0.13, 0.55)
const TEXT := Color(0.95, 0.94, 0.9)
const MUTED := Color(0.68, 0.69, 0.72)
const ACCENT := Color(0.96, 0.55, 0.2)
const DANGER := Color(0.92, 0.26, 0.2)

static var _theme: Theme
static var _fonts := {}


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font_size = 18
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.55))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)

	t.set_stylebox("panel", "PanelContainer", box(PANEL, 6, 18))
	t.set_stylebox("normal", "Button", box(Color(0.17, 0.18, 0.22, 0.95), 5, 12))
	t.set_stylebox("hover", "Button", box(Color(0.25, 0.26, 0.31, 0.98), 5, 12))
	t.set_stylebox("pressed", "Button", box(ACCENT.darkened(0.25), 5, 12))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), 5, 12, ACCENT, 2))
	t.set_stylebox("disabled", "Button", box(Color(0.14, 0.14, 0.16, 0.7), 5, 12))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_stylebox("normal", "LineEdit", box(Color(0.05, 0.06, 0.08, 0.95), 5, 10, Color(0.3, 0.31, 0.36), 1))
	t.set_stylebox("focus", "LineEdit", box(Color(0.05, 0.06, 0.08, 0.95), 5, 10, ACCENT, 2))
	t.set_color("font_color", "LineEdit", TEXT)
	_theme = t
	return t


static func box(color: Color, radius := 6, margin := 12, border := Color(0, 0, 0, 0), border_width := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	if border_width > 0:
		sb.border_color = border
		sb.set_border_width_all(border_width)
	return sb


static func label(text: String, size := 18, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## The interface font in bold, italic or both. The built-in font comes in one
## weight only, so both are made from it: thickened outlines and a slant.
static func font(bold: bool, italic: bool) -> Font:
	var key := int(bold) + 2 * int(italic)
	if not _fonts.has(key):
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		if bold:
			f.variation_embolden = 0.7
		if italic:
			f.variation_transform = Transform2D(Vector2(1.0, 0.2), Vector2(0.0, 1.0), Vector2.ZERO)
		_fonts[key] = f
	return _fonts[key]


## A label in bold, italic or both.
static func styled(text: String, size: int, color: Color, bold: bool, italic := false) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", font(bold, italic))
	return l


static func button(text: String, on_press: Callable, min_width := 260.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 44)
	b.pressed.connect(on_press)
	return b


## A small button that is lit while a setting is on, whatever switched it.
static func toggle(text: String, read: Callable, write: Callable) -> Button:
	var b := Toggle.new()
	b.text = text
	b.read = read
	b.toggle_mode = true
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 13)
	compact(b)
	b.toggled.connect(write)
	return b


## The switches both menus have.
static func switches() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(toggle("Toggle crouch", func() -> bool: return Settings.crouch_toggle,
			func(on: bool) -> void: Settings.crouch_toggle = on))
	row.add_child(toggle("Toggle prone", func() -> bool: return Settings.prone_toggle,
			func(on: bool) -> void: Settings.prone_toggle = on))
	row.add_child(toggle("Auto-respawn", func() -> bool: return Settings.auto_respawn,
			func(on: bool) -> void: Settings.auto_respawn = on))
	row.add_child(toggle("Stats bar (F3)", func() -> bool: return Settings.stats_bar,
			func(on: bool) -> void: Settings.stats_bar = on))
	return row


## Buttons are roomy as they come. This is for a dense panel.
static func compact(b: Button) -> void:
	var looks := {
		"normal": box(Color(0.17, 0.18, 0.22, 0.95), 5, 6),
		"hover": box(Color(0.25, 0.26, 0.31, 0.98), 5, 6),
		"pressed": box(ACCENT.darkened(0.25), 5, 6),
		"focus": box(Color(0, 0, 0, 0), 5, 6, ACCENT, 2),
		# A picker is as tall as its roomiest look, used or not.
		"disabled": box(Color(0.14, 0.14, 0.16, 0.7), 5, 6),
		"hover_pressed": box(ACCENT.darkened(0.15), 5, 6),
	}
	for state: String in looks:
		var look: StyleBoxFlat = looks[state]
		look.content_margin_top = 3
		look.content_margin_bottom = 3
		b.add_theme_stylebox_override(state, look)


## A labelled slider row. `on_change` receives the new value.
static func slider(text: String, min_v: float, max_v: float, step: float, value: float, on_change: Callable, fmt := "%.2f") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var name_label := label(text, 16, MUTED)
	name_label.custom_minimum_size = Vector2(120, 0)
	row.add_child(name_label)
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(200, 24)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	var value_label := label(fmt % value, 16)
	value_label.custom_minimum_size = Vector2(56, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	s.value_changed.connect(func(v: float) -> void:
		value_label.text = fmt % v
		on_change.call(v))
	return row


class Toggle extends Button:
	var read: Callable

	func _process(_delta: float) -> void:
		set_pressed_no_signal(read.call())
