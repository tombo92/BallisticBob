class_name UiKit
extends RefCounted
## The building blocks of the interface (rules: docs/art-style.md): one card
## for every panel, one kind of button with a lower lip it sinks onto, quiet
## tinted pills for numbers. Touch first: controls are at least 56 design
## pixels high, which is 50 points on a phone (decision 001 asks for 44).

const FONT := preload("res://assets/fonts/Fredoka.ttf")
const TOUCH := 56.0
const TOUCH_SMALL := 50.0  ## on a phone, which shows 0.9 points per pixel: 45 points
const SMALL_BELOW := 500.0  ## points on the short side; the smallest tablet has over 600
const STAGGER := 0.06  ## seconds between things that arrive one after another

static var small := false  ## a phone: PhoneUI, PhonePanel and lower controls. Tablets never
static var touch: float:  ## how high a control is at least
	get: return TOUCH_SMALL if small else TOUCH

static var _fonts := {}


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
	small = is_small(Vector2(window.size) / dpr)


## Whether a window of this size in points is a phone's, held either way.
static func is_small(points: Vector2) -> bool:
	return minf(points.x, points.y) < SMALL_BELOW


## Fredoka at a weight between 300 and 700.
static func font(weight: int) -> Font:
	if not _fonts.has(weight):
		var fv := FontVariation.new()
		fv.base_font = FONT
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = fv
	return _fonts[weight]


static func _surface(color: Color, radius: int, margin: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 10
	sb.set_content_margin_all(margin)
	return sb


## The one panel: a surface with a hairline of light and a deep soft shadow.
static func card(margin := 14.0) -> PanelContainer:
	var sb := _surface(Color(Palette.CARD, 0.95), 22, margin)
	sb.set_border_width_all(1)
	sb.border_color = Palette.EDGE_LIGHT
	sb.shadow_color = Color(0.0, 0.0, 0.04, 0.4)
	sb.shadow_size = 20
	sb.shadow_offset = Vector2(0, 8)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb)
	return p


## A quiet tinted pill with an icon and a text, for numbers. Returns
## {root, icon, label}.
static func pill(icon: String, text: String, tint := Palette.TEXT, size := 20) -> Dictionary:
	var sb := _surface(Color(tint, 0.12), 12, 5)
	sb.content_margin_left = 8
	sb.content_margin_right = 10
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", sb)
	var r := row(6)
	var pic := Icon.new(icon, size + 6.0)
	r.add_child(pic)
	var l := label(text, size, tint, 500)
	r.add_child(l)
	p.add_child(r)
	return {"root": p, "icon": pic, "label": l}


static func row(gap := 8) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_constant_override("separation", gap)
	return r


static func column(gap := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", gap)
	return v


static func label(text: String, size := 20, color := Palette.TEXT, weight := 450) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## A label that breaks into lines at `width`.
static func paragraph(text: String, width: float, size := 18, color := Palette.TEXT_DIM) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l


## A button; `primary` is the amber one, at most one per card.
static func button(text: String, primary := false, min_width := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, touch)
	b.add_theme_font_override("font", font(550))
	b.add_theme_font_size_override("font_size", 20)
	style(b, primary)
	b.pressed.connect(func() -> void: Sfx.play("tap"))
	return b


## A square button with only a sign on it.
static func icon_button(icon: String, side := touch) -> Button:
	var b := button("")
	b.custom_minimum_size = Vector2(side, side)
	put_icon(b, icon, 26.0)
	return b


## A full-width button with an icon in front of its text.
static func action(text: String, icon: String, on_press: Callable, primary := false) -> Button:
	var b := button(text, primary)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pic := Icon.new(icon, 26.0, Palette.INK if primary else Palette.TEXT)
	pic.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	b.add_child(pic)
	b.pressed.connect(on_press)
	return b


## The first row of a panel in `box`: icon, title and a close button. Returns
## the title.
static func heading(box: Container, icon: String, title: String, on_close: Callable) -> Label:
	var head := row(10)
	head.add_child(Icon.new(icon, 36.0))
	var l := label(title, 24, Palette.TEXT, 600)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l)
	var x := icon_button("close", 50.0)
	x.pressed.connect(on_close)
	head.add_child(x)
	box.add_child(head)
	return l


## Centres an icon on a button that has no text.
static func put_icon(b: Button, icon: String, side: float, tint := Palette.TEXT) -> Icon:
	var pic := Icon.new(icon, side, tint)
	pic.name = "Icon"
	pic.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	b.add_child(pic)
	return pic


## Colours a button: amber, or the quiet blue of everything else.
static func style(b: Button, primary: bool) -> void:
	var face := Palette.ACCENT if primary else Palette.KEY
	var lip := Palette.ACCENT_LIP if primary else Palette.KEY_LIP
	var ink := Palette.INK if primary else Palette.TEXT
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, ink)
	b.add_theme_color_override("font_disabled_color", Color(Palette.TEXT_DIM, 0.6))
	b.add_theme_stylebox_override("normal", _key(face, lip))
	b.add_theme_stylebox_override("hover", _key(face.lightened(0.08), lip))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", _key(Color(Palette.KEY, 0.45), Color(Palette.KEY_LIP, 0.45)))
	var down := _key(face.darkened(0.06), lip)
	down.border_width_bottom = 1
	down.expand_margin_top = -4.0
	down.content_margin_top += 4.0
	down.content_margin_bottom -= 4.0
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("hover_pressed", down)


## A face with a lower lip; pressed, the face sinks onto it.
static func _key(face: Color, lip: Color) -> StyleBoxFlat:
	var sb := _surface(face, 16, 6)
	sb.border_color = lip
	sb.border_width_bottom = 5
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_bottom = 9
	return sb


## Lets `c` arrive: it fades in and settles to its size, `order` steps after
## the first one.
static func arrive(c: Control, order := 0, from := 0.92) -> void:
	c.modulate.a = 0.0
	c.scale = Vector2.ONE * from
	var tw := c.create_tween()
	tw.tween_interval(order * STAGGER)
	tw.tween_callback(func() -> void: c.pivot_offset = c.size / 2.0)
	tw.tween_property(c, "modulate:a", 1.0, 0.16)
	tw.parallel().tween_property(c, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Something changed here: `c` swells (or dips) for a moment.
static func bump(c: Control, to: float) -> void:
	c.pivot_offset = c.size / 2.0
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2.ONE * to, 0.07)
	tw.tween_property(c, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A full-screen Control that lets clicks through to the planet.
static func layer_root() -> Control:
	return SafeRoot.new()
