class_name Brush
extends RefCounted
## Draws a puzzle board: sprites rendered from the game's own models and a few
## simple shapes, all in board units. `base` maps the board onto the screen.

const ART := "res://assets/puzzles/%s.png"
const CAP := 125.0  ## how wide the cap is in the pictures of tools/puzzles/mascots.gd
const INK := Color("14102a")
const NONE := Color(0, 0, 0, 0)

var canvas: CanvasItem
var base := Transform2D.IDENTITY
var now := 0.0

static var _pics := {}  ## shared, so every picture is read once

var _boxes := {}
var _soft: GradientTexture2D


func begin(on: CanvasItem, board: Transform2D, time: float) -> void:
	canvas = on
	base = board
	now = time
	canvas.draw_set_transform_matrix(base)


## The pictures are kept as plain PNG files (importer "keep", as the surfaces
## in world/grain/): the slim web engine reads no other format.
static func pic(id: String) -> Texture2D:
	if not _pics.has(id):
		var image := Image.new()
		image.load_png_from_buffer(FileAccess.get_file_as_bytes(ART % id))
		image.generate_mipmaps()
		_pics[id] = ImageTexture.create_from_image(image)
	return _pics[id]


## A sprite around `at`, `width` wide. Options: h, rot, alpha, sx, sy, bottom.
func spr(id: String, at: Vector2, width: float, o := {}) -> void:
	var tex := pic(id)
	var height: float = o.get("h", width * tex.get_height() / tex.get_width())
	var local := Transform2D(o.get("rot", 0.0), Vector2(o.get("sx", 1.0), o.get("sy", 1.0)), 0.0, at)
	canvas.draw_set_transform_matrix(base * local)
	var top := -height if o.get("bottom", false) else -height / 2.0
	canvas.draw_texture_rect(tex, Rect2(-width / 2.0, top, width, height), false, Color(1, 1, 1, o.get("alpha", 1.0)))
	canvas.draw_set_transform_matrix(base)


func circle(at: Vector2, radius: float, fill: Color, stroke := NONE, width := 2.0) -> void:
	if fill.a > 0.0:
		canvas.draw_circle(at, radius, fill, true, -1.0, true)
	if stroke.a > 0.0:
		canvas.draw_circle(at, radius, stroke, false, width, true)


func box(r: Rect2, radius: float, fill: Color, stroke := NONE, width := 2.0) -> void:
	var key := [fill, stroke, radius, width]
	if not _boxes.has(key):
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill
		sb.set_corner_radius_all(int(radius))
		if stroke.a > 0.0:
			sb.border_color = stroke
			sb.set_border_width_all(int(ceilf(width)))
		_boxes[key] = sb
	canvas.draw_style_box(_boxes[key], r)


## A line through `points` with round ends.
func line(points: Array, color: Color, width: float) -> void:
	for i in points.size() - 1:
		canvas.draw_line(points[i], points[i + 1], color, width, true)
	for p: Vector2 in points:
		canvas.draw_circle(p, width / 2.0, color)


## Short dashes that run from `a` to `b`.
func flow(a: Vector2, b: Vector2, color: Color, width: float, gap: float, speed: float) -> void:
	var length := a.distance_to(b)
	var along := (b - a).normalized()
	var s := fposmod(now * speed, gap)
	while s < length:
		canvas.draw_line(a + along * s, a + along * minf(s + gap * 0.3, length), color, width, true)
		s += gap


func arrow(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var back := (a - b).normalized() * width * 2.5
	line([a, b], color, width)
	line([b + back.rotated(0.6), b, b + back.rotated(-0.6)], color, width)


func ball(at: Vector2, radius: float, light: Color, dark: Color) -> void:
	circle(at, radius, dark)
	circle(at - Vector2(radius, radius) * 0.14, radius * 0.74, dark.lerp(light, 0.5))
	circle(at - Vector2(radius * 0.3, radius * 0.34), radius * 0.34, light)


## A soft light.
func glow(at: Vector2, radius: float, color: Color) -> void:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
	canvas.draw_texture_rect(_soft, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)


func shade(at: Vector2, rx: float, ry: float) -> void:
	canvas.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(1.0, ry / rx), 0.0, at))
	canvas.draw_circle(Vector2.ZERO, rx, Color(0, 0, 0, 0.3))
	canvas.draw_set_transform_matrix(base)


## Outlined text centred on `at`.
func text(value: String, at: Vector2, size: int, color := Color.WHITE) -> void:
	var font := UiKit.font(700)
	var from := at + Vector2(-400.0, size * 0.35)
	canvas.draw_string_outline(font, from, value, HORIZONTAL_ALIGNMENT_CENTER, 800.0, size,
			int(size / 4.0), Color(INK, 0.85))
	canvas.draw_string(font, from, value, HORIZONTAL_ALIGNMENT_CENTER, 800.0, size, color)


## A wooden board like those in the village.
func plank(r: Rect2) -> void:
	box(Rect2(r.position + Vector2(3, 6), r.size), 14, Color(0, 0, 0, 0.33))
	box(r, 14, Color("7a5236"))
	box(r.grow(-5), 10, Color("9a6b45"))
	var y := r.position.y + 30.0
	while y < r.end.y - 6.0:
		canvas.draw_rect(Rect2(r.position.x + 6, y, r.size.x - 12, 2), Color(0, 0, 0, 0.15))
		canvas.draw_rect(Rect2(r.position.x + 6, y + 2, r.size.x - 12, 2), Color(1, 1, 1, 0.08))
		y += 30.0
	var inner := r.grow(-14)
	var top_right := Vector2(inner.end.x, inner.position.y)
	var bottom_left := Vector2(inner.position.x, inner.end.y)
	for p: Vector2 in [inner.position, top_right, bottom_left, inner.end]:
		circle(p, 4.0, Color("e8d0a0"), Color("5a3a20"), 1.5)


func meadow(r: Rect2) -> void:
	box(Rect2(r.position + Vector2(0, 6), r.size), 18, Color(0, 0, 0, 0.27))
	box(r, 18, Color(0.24, 0.42, 0.2, 0.85), Color(0.6, 0.82, 0.42, 0.55), 3)


## A glimmer that watches and cheers when the puzzle is solved. `width` is
## that of its cap; arms and shields may reach beyond it.
func mascot(job: String, at: Vector2, width: float, cheering: bool) -> void:
	var hop := absf(sin(now * 7.0)) * 16.0 if cheering else sin(now * 2.2) * 1.5
	shade(at, width * 0.38, width * 0.12)
	var up := cheering and sin(now * 7.0) > -0.4
	var id := job + ("_up" if up else "")
	spr(id, at + Vector2(0, 4.0 - hop), width * pic(id).get_width() / CAP, {"bottom": true})
