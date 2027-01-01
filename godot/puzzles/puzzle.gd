class_name Puzzle
extends Control
## One puzzle on the screen: the landscape, the board on it and the finger.
## Each kind (puzzles/kinds/) takes its task from puzzles/bank.json and only
## knows board units; this class fits the board to the screen.

signal solved

var board := Vector2(680, 460)  ## size of the board in its own units
var backdrop := ""  ## picture behind the board
var go_text := ""  ## a puzzle that is started by a button names it here
var lost_text := Lang.t("That was not enough. Tap “New”.")
var done := false
var stage := 1  ## of the building it researches: 2 and 3 add a rule
var brush := Brush.new()
var time := 0.0

var _sparks: Array[Dictionary] = []
var _done_at := 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Takes one task out of the bank.
func setup(_task: Dictionary) -> void:
	pass


func press(_at: Vector2) -> void:
	pass


func drag(_at: Vector2) -> void:
	pass


func release(_at: Vector2) -> void:
	pass


func is_won() -> bool:
	return false


func is_lost() -> bool:
	return false


## Shows the next right step; false if there is none to show.
func hint() -> bool:
	return false


func status() -> String:
	return ""


func tick(_delta: float) -> void:
	pass


func paint() -> void:
	pass


func go() -> void:
	pass


func cheering() -> bool:
	return done and time - _done_at < 8.0


func burst(at: Vector2, color: Color, count: int, speed: float) -> void:
	for i in count:
		var v := Vector2.from_angle(randf() * TAU) * speed * (0.3 + randf())
		_sparks.append({"at": at, "v": v, "life": 0.5 + randf() * 0.6, "age": 0.0, "color": color})


func to_board() -> Transform2D:
	var k := minf((size.x - 8.0) / board.x, (size.y - 8.0) / board.y)
	return Transform2D(0.0, Vector2(k, k), 0.0, (size - board * k) / 2.0)


func _process(delta: float) -> void:
	time += delta
	tick(minf(delta, 0.05))
	for s in _sparks:
		s["age"] += delta
		s["at"] += s["v"] * delta
		s["v"].y += 160.0 * delta
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s["age"] < s["life"])
	if not done and is_won():
		done = true
		_done_at = time
		Sfx.play("build")
		for i in 6:
			burst(Vector2(randf() * board.x, randf() * board.y * 0.6),
					[Color("ffc964"), Color("8fe38a"), Color("57c4ff"), Color("ff8aa0")][i % 4], 30, 220.0)
		solved.emit()
	queue_redraw()


## What lies behind the board.
func paint_ground() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("141a44"))
	if backdrop != "":
		var tex := Brush.pic(backdrop)
		var k := maxf(size.x / tex.get_width(), size.y / tex.get_height())
		var s := tex.get_size() * k
		draw_texture_rect(tex, Rect2((size - s) / 2.0, s), false)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.04, 0.14, 0.19))


func _draw() -> void:
	brush.canvas = self
	draw_set_transform_matrix(Transform2D.IDENTITY)
	paint_ground()
	brush.begin(self, to_board(), time)
	paint()
	for s in _sparks:
		draw_circle(s["at"], 3.6, Color(s["color"], 1.0 - s["age"] / s["life"]))


func _gui_input(event: InputEvent) -> void:
	if done:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = to_board().affine_inverse() * (event as InputEventMouseButton).position
		if event.pressed:
			press(at)
		else:
			release(at)
		accept_event()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		drag(to_board().affine_inverse() * (event as InputEventMouseMotion).position)
		accept_event()


## The cell of a grid under `at`, or -1.
static func cell_at(at: Vector2, origin: Vector2, side: float, columns: int, rows: int) -> int:
	var c := Vector2i(((at - origin) / side).floor())
	return -1 if c.x < 0 or c.y < 0 or c.x >= columns or c.y >= rows else c.y * columns + c.x


static func cell_mid(i: int, origin: Vector2, side: float, columns: int) -> Vector2:
	return origin + Vector2(i % columns + 0.5, floori(i / float(columns)) + 0.5) * side


static func ints(list: Array) -> Array:
	return list.map(func(v: Variant) -> int: return int(v))
