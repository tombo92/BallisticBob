extends Puzzle
## Light path (optics): place three mirrors so every crystal gets its colour.

const SIDE := 76.0
const ORIGIN := Vector2(54, 8)
const COLUMNS := 8
const ROWS := 6
const LIGHT := {"w": Color("fff0b8"), "r": Color("ff5a6e"), "b": Color("58a8ff")}

var _need := 3
var _entry := 1
var _fixed := {}  ## cell -> [type, colour]
var _crystals := {}  ## cell -> colour
var _solution := {}
var _put := {}  ## cell -> 1 (/) or 2 (\)
var _held := {}
var _was_lit := {}


func setup(task: Dictionary) -> void:
	board = Vector2(680, 540)
	backdrop = "bg_light"
	_need = int(task["need"])
	_entry = int(task["entry"])
	for f: Array in task["fixed"]:
		_fixed[int(f[0])] = [f[1], f[2]]
	for c: Array in task["crystals"]:
		_crystals[int(c[0])] = c[1]
	for m: Array in task["solution"]:
		_solution[int(m[0])] = int(m[1])


## The beams: {segments: [from cell, to cell, colour], lit: cell -> {colour}}.
func trace(mirrors: Dictionary) -> Dictionary:
	var beams := [[Vector2i(-1, _entry), Vector2i(1, 0), "w"]]
	var segments := []
	var lit := {}
	var seen := {}
	while not beams.is_empty():
		var beam: Array = beams.pop_back()
		var at: Vector2i = beam[0]
		var d: Vector2i = beam[1]
		var colour: String = beam[2]
		while true:
			var next := at + d
			segments.append([at, next, colour])
			if next.x < 0 or next.y < 0 or next.x >= COLUMNS or next.y >= ROWS:
				break
			at = next
			var i := at.y * COLUMNS + at.x
			var key := [i, d, colour]
			if seen.has(key):
				break
			seen[key] = true
			if _crystals.has(i):
				lit.get_or_add(i, {})[colour] = true
			if mirrors.has(i):
				d = Vector2i(-d.y, -d.x) if mirrors[i] == 1 else Vector2i(d.y, d.x)
			elif _fixed.has(i):
				var kind: String = _fixed[i][0]
				if kind == "wall":
					break
				if kind == "filter":
					colour = _fixed[i][1]
				if kind == "split":
					beams.append([at, Vector2i(-d.y, -d.x), colour])
	return {"segments": segments, "lit": lit}


func _count(lit: Dictionary) -> int:
	return _crystals.keys().filter(func(i: int) -> bool: return lit.has(i) and lit[i].has(_crystals[i])).size()


func _free() -> int:
	return _need - _put.size() - (0 if _held.is_empty() else 1)


func press(at: Vector2) -> void:
	var i := cell_at(at, ORIGIN, SIDE, COLUMNS, ROWS)
	if _put.has(i):
		_held = {"d": _put[i], "from": i, "at": at, "start": at}
		_put.erase(i)
	elif at.y > 468.0 and _free() > 0:
		_held = {"d": 1, "from": -1, "at": at, "start": at}


func drag(at: Vector2) -> void:
	if not _held.is_empty():
		_held["at"] = at


func release(at: Vector2) -> void:
	if _held.is_empty():
		return
	var i := cell_at(at, ORIGIN, SIDE, COLUMNS, ROWS)
	var from: int = _held["from"]
	if at.distance_to(_held["start"]) < 12.0 and from >= 0:
		_put[from] = 3 - _held["d"]  # a tap turns the mirror
		Sfx.play("tap")
	elif i >= 0 and not _fixed.has(i) and not _crystals.has(i) and not _put.has(i):
		_put[i] = _held["d"]
		Sfx.play("build")
		burst(cell_mid(i, ORIGIN, SIDE, COLUMNS), Color("fff0a0"), 14, 80.0)
	elif i >= 0 and from >= 0:
		_put[from] = _held["d"]
	_held = {}


func is_won() -> bool:
	return _held.is_empty() and _count(trace(_put)["lit"]) == _crystals.size()


func hint() -> bool:
	for i: int in _put:
		if _put[i] != _solution.get(i, 0):
			_put.erase(i)
			return true
	for i: int in _solution:
		if not _put.has(i):
			_put[i] = _solution[i]
			burst(cell_mid(i, ORIGIN, SIDE, COLUMNS), Color("ffc964"), 30, 110.0)
			return true
	return false


func status() -> String:
	return Lang.t("%d of 3 crystals · a tap turns a mirror") % _count(trace(_put)["lit"])


func tick(_delta: float) -> void:
	var lit: Dictionary = trace(_put)["lit"]
	for i: int in _crystals:
		var on: bool = lit.has(i) and lit[i].has(_crystals[i])
		if on and not _was_lit.has(i):
			Sfx.play("star")
			burst(cell_mid(i, ORIGIN, SIDE, COLUMNS), LIGHT[_crystals[i]], 40, 140.0)
		if on:
			_was_lit[i] = true
		else:
			_was_lit.erase(i)


func _mirror(at: Vector2, d: int, width: float) -> void:
	brush.shade(at + Vector2(3, 8), width * 0.34, width * 0.26)
	brush.spr("mirror", at, width, {"rot": -PI / 4.0 if d == 1 else PI / 4.0})


func paint() -> void:
	brush.plank(Rect2(ORIGIN - Vector2(12, 8), Vector2(COLUMNS, ROWS) * SIDE + Vector2(24, 16)))
	for i in COLUMNS * ROWS:
		var at := cell_mid(i, ORIGIN, SIDE, COLUMNS)
		brush.spr("tile", at, SIDE - 3)
		brush.box(Rect2(at - Vector2.ONE * (SIDE / 2.0 - 2), Vector2.ONE * (SIDE - 4)), 6, Color(0.1, 0.08, 0.25, 0.63))
	var traced := trace(_put)
	var half := Vector2.ONE * SIDE / 2.0
	for s: Array in traced["segments"]:
		var a := (ORIGIN + Vector2(s[0]) * SIDE + half).clamp(Vector2(4, 4), Vector2(676, 464))
		var b := (ORIGIN + Vector2(s[1]) * SIDE + half).clamp(Vector2(4, 4), Vector2(676, 464))
		var c: Color = LIGHT[s[2]]
		brush.line([a, b], Color(c, 0.22), 18)
		brush.line([a, b], Color(c, 0.85), 6)
		brush.flow(a, b, Color.WHITE, 2.0, 22.0, 60.0)
	for i: int in _fixed:
		_paint_fixed(cell_mid(i, ORIGIN, SIDE, COLUMNS), _fixed[i][0], _fixed[i][1])
	for i: int in _crystals:
		var at := cell_mid(i, ORIGIN, SIDE, COLUMNS)
		var colour: String = _crystals[i]
		var on: bool = traced["lit"].has(i) and traced["lit"][i].has(colour)
		if on:
			brush.glow(at, 56.0 + sin(time * 5.0) * 4.0, Color(LIGHT[colour], 0.87))
		brush.circle(at + Vector2(0, 16), 24, Brush.NONE, LIGHT[colour], 4)
		brush.spr("crystal_" + colour, at - Vector2(0, 2), 50, {"alpha": 1.0 if on else 0.72})
	for i: int in _put:
		_mirror(cell_mid(i, ORIGIN, SIDE, COLUMNS), _put[i], 78)
	var entry := Vector2(ORIGIN.x - 28.0, ORIGIN.y + _entry * SIDE + SIDE / 2.0)
	brush.glow(entry, 40, Color(1.0, 0.94, 0.63, 0.8))
	brush.ball(entry, 18, Color.WHITE, Color("e0a030"))
	brush.mascot("guard", Vector2(640, 532), 62, cheering())
	brush.plank(Rect2(48, 470, 420, 64))
	brush.text(Lang.t("Mirrors"), Vector2(110, 503), 20)
	for k in _free():
		_mirror(Vector2(210 + k * 80, 500), 1, 66)
	if not _held.is_empty():
		_mirror(_held["at"], _held["d"], 84)


func _paint_fixed(at: Vector2, kind: String, colour: String) -> void:
	if kind == "wall":
		brush.shade(at + Vector2(4, 10), 30, 22)
		brush.spr("boulder0", at, 66)
	elif kind == "filter":
		brush.circle(at, 25, Color(LIGHT[colour], 0.55))
		brush.circle(at, 27, Brush.NONE, Color("7a5236"), 8)
		brush.circle(at, 27, Brush.NONE, Color("e8c890"), 2)
		brush.circle(at - Vector2(8, 9), 5, Color(1, 1, 1, 0.55))
	else:
		var r := 31.0
		var corners := [at - Vector2(0, r), at + Vector2(r, 0), at + Vector2(0, r), at - Vector2(r, 0), at - Vector2(0, r)]
		brush.canvas.draw_colored_polygon(PackedVector2Array(corners.slice(0, 4)), Color(0.68, 0.91, 1.0, 0.33))
		brush.line(corners, Color("e8c890"), 5)
		brush.text("½", at, 22)
