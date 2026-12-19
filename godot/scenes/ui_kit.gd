class_name UiKit
extends RefCounted
## Small helpers for the code-built interface: rounded panels, big touch
## buttons (at least 56 px high, decision 001 asks for 44 pt) and labels
## with an outline so they read on the planet and on the stars.

const PANEL := Color(0.1, 0.13, 0.28, 0.88)
const PANEL_EDGE := Color(1.0, 0.86, 0.45, 0.9)
const BUTTON := Color(0.98, 0.84, 0.42)
const BUTTON_HOVER := Color(1.0, 0.9, 0.58)
const BUTTON_OFF := Color(0.5, 0.52, 0.62)
const INK := Color(0.12, 0.1, 0.22)
const TEXT := Color(1, 1, 1)
const SOFT := Color(0.82, 0.86, 1.0)


## Scale of the 2D interface for a window, so text stays readable on phones.
## The project stretches a 1280×720 canvas to the window; on a phone in
## landscape (about 390 points high) that alone would shrink 20 px text to
## about 11 points. `points_high` is the window height in points (CSS pixels
## on the web): the result keeps the interface at least 0.9 points per pixel
## of design, never smaller than the plain stretch and at most 1.9×.
static func scale_for(points_high: float) -> float:
	if points_high <= 0.0:
		return 1.0
	return clampf(0.9 * 720.0 / points_high, 1.0, 1.9)


## Applies scale_for() to the root window.
static func fit(window: Window) -> void:
	var dpr := maxf(DisplayServer.screen_get_scale(), 1.0)
	window.content_scale_factor = scale_for(window.size.y / dpr)


static func panel(edge := false) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(14)
	if edge:
		sb.set_border_width_all(3)
		sb.border_color = PANEL_EDGE
	p.add_theme_stylebox_override("panel", sb)
	return p


static func label(text: String, size := 20, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.15))
	l.add_theme_constant_override("outline_size", 5)
	return l


## A button that glows: the one the tutorial wants pressed.
static func highlight(b: Button) -> void:
	for state in ["normal", "hover", "focus"]:
		var sb: StyleBoxFlat = (b.get_theme_stylebox(state) as StyleBoxFlat).duplicate()
		sb.set_border_width_all(4)
		sb.border_color = Color(1, 1, 1)
		sb.shadow_color = Color(1.0, 0.9, 0.4, 0.8)
		sb.shadow_size = 10
		b.add_theme_stylebox_override(state, sb)


static func button(text: String, size := 20, min_width := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 56)
	b.add_theme_font_size_override("font_size", size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, INK)
	b.add_theme_color_override("font_disabled_color", Color(0.25, 0.25, 0.32))
	b.add_theme_stylebox_override("normal", _box(BUTTON))
	b.add_theme_stylebox_override("hover", _box(BUTTON_HOVER))
	b.add_theme_stylebox_override("pressed", _box(BUTTON.darkened(0.12)))
	b.add_theme_stylebox_override("focus", _box(BUTTON_HOVER))
	b.add_theme_stylebox_override("disabled", _box(BUTTON_OFF))
	return b


static func _box(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


## A full-screen Control that lets clicks through to the planet.
static func layer_root() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c
