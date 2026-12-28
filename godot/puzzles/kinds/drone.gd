extends Puzzle
## Builder drone (programming): fetch the plank, bring it to the house.

const SIDE := 74.0
const ORIGIN := Vector2(10, 6)
const COLUMNS := 7
const ROWS := 5
const TWICE := 4
const BACK := 5
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var _start := 0
var _plank := 0
var _house := 0
var _rocks: Array = []
var _slots := 8
var _solution: Array = []
var _program: Array = []
var _path: Array = []  ## [cell, carries]
var _result := {}
var _t := 0.0
var _message := ""


func setup(task: Dictionary) -> void:
	backdrop = "bg_drone"
	go_text = Lang.t("Start")
	_start = int(task["start"])
	_plank = int(task["plank"])
	_house = int(task["house"])
	_rocks = ints(task["rocks"])
	_slots = int(task["slots"])
	_solution = ints(task["solution"])


## {path, crash, won}; "×2" doubles the next arrow.
func flight(program: Array) -> Dictionary:
	var at := Vector2i(_start % COLUMNS, floori(_start / float(COLUMNS)))
	var carry := false
	var times := 1
	var path := [[_start, false]]
	for c: int in program:
		if c == TWICE:
			times *= 2
			continue
		for k in times:
			at += DIRS[c]
			var i := at.y * COLUMNS + at.x
			if at.x < 0 or at.y < 0 or at.x >= COLUMNS or at.y >= ROWS or i in _rocks:
				return {"path": path, "crash": true, "won": false}
			carry = carry or i == _plank
			path.append([i, carry])
			if carry and i == _house:
				return {"path": path, "crash": false, "won": true}
		times = 1
	return {"path": path, "crash": false, "won": false}


static func _key(k: int) -> Rect2:
	return Rect2(548 + (k % 2) * 68, 24 + floori(k / 2.0) * 70, 62, 62)


func _slot(i: int) -> Rect2:
	var step := minf(58.0, 654.0 / _slots)
	return Rect2(16 + i * step, 398, minf(52.0, step - 4.0), 48)


func go() -> void:
	if _path.is_empty() and not _program.is_empty():
		_result = flight(_program)
		_path = _result["path"]
		_t = 0.0
		_message = ""
		Sfx.play("fly")


func press(at: Vector2) -> void:
	if not _path.is_empty():
		return
	for k in 6:
		if _key(k).has_point(at):
			enter(k)
			return
	for i in _program.size():
		if _slot(i).has_point(at):
			_program.remove_at(i)
			Sfx.play("tap")
			return


## A command key; BACK takes the last one away.
func enter(k: int) -> void:
	if k == BACK:
		_program.pop_back()
	elif _program.size() < _slots:
		_program.append(k)
	_message = ""
	Sfx.play("tap")


func is_won() -> bool:
	return _result.get("won", false) and _t >= _path.size() - 0.7


func hint() -> bool:
	if not _path.is_empty():
		return false
	var k := 0
	while k < _program.size() and k < _solution.size() and _program[k] == _solution[k]:
		k += 1
	if k >= _solution.size():
		return false
	_program.resize(k)
	_program.append(_solution[k])
	return true


func status() -> String:
	return _message if _message != "" else Lang.t("%d of %d commands") % [_program.size(), _slots]


func tick(delta: float) -> void:
	if _path.is_empty():
		return
	var before := int(_t)
	_t += delta * 4.5
	var now := mini(int(_t), _path.size() - 1)
	if now != before and _path[now][1] and not _path[mini(before, _path.size() - 1)][1]:
		Sfx.play("star")
		burst(_mid(_plank), Color("e8c080"), 30, 100.0)
	if not _result["won"] and _t >= _path.size() + 1.0:
		_message = Lang.t("Crash! Change the program.") if _result["crash"] else Lang.t("Not there yet.")
		Sfx.play("no")
		burst(_mid(_path.back()[0]), Color("ff8060"), 30, 120.0)
		_path = []
		_result = {}


static func _mid(i: int) -> Vector2:
	return cell_mid(i, ORIGIN, SIDE, COLUMNS)


func paint() -> void:
	brush.meadow(Rect2(ORIGIN - Vector2(6, 4), Vector2(COLUMNS, ROWS) * SIDE + Vector2(12, 8)))
	for i in COLUMNS * ROWS:
		brush.box(Rect2(_mid(i) - Vector2.ONE * (SIDE / 2.0 - 3), Vector2.ONE * (SIDE - 6)), 10,
				Color(1, 1, 1, 0.08) if (i + floori(i / float(COLUMNS))) % 2 else Color(0, 0, 0, 0.07))
	var k := 0 if _path.is_empty() else mini(_path.size() - 1, int(_t))
	var here: Array = [_start, false] if _path.is_empty() else _path[k]
	for r: int in _rocks:
		brush.shade(_mid(r) + Vector2(0, 20), 26, 8)
		brush.spr("boulder0" if r % 2 else "boulder1", _mid(r) + Vector2(0, 30), 62, {"bottom": true})
	brush.shade(_mid(_house) + Vector2(0, 26), 32, 9)
	brush.spr("house", _mid(_house) + Vector2(0, 33), 74, {"bottom": true})
	if not here[1]:
		brush.glow(_mid(_plank), 40, Color(1.0, 0.88, 0.54, 0.4))
		brush.spr("plank", _mid(_plank), 24, {"h": 64.0, "rot": PI / 2.0})
	brush.circle(_mid(_start), 26, Brush.NONE, Color(1, 1, 1, 0.55), 3)
	var at := _mid(here[0])
	if k < _path.size() - 1:
		at = at.lerp(_mid(_path[k + 1][0]), clampf(_t - k, 0.0, 1.0))
	var lift := 16.0 + sin(time * 8.0) * 3.0
	brush.shade(at + Vector2(0, 22), 20, 7)
	if here[1]:
		brush.spr("plank", at + Vector2(0, 24 - lift), 16, {"h": 44.0, "rot": PI / 2.0})
	brush.spr("drone", at - Vector2(0, lift), 64)
	_paint_keys()
	brush.mascot("builder", Vector2(615, 340), 58, cheering())


func _paint_keys() -> void:
	for i in 6:
		var r := _key(i)
		brush.box(Rect2(r.position + Vector2(0, 3), r.size), 12, Color("141a44"))
		brush.box(r, 12, Color("8a5ac8") if i == TWICE else Color("a84a4a") if i == BACK else Color("4a5aa8"),
				Color(1, 1, 1, 0.33), 2)
		_paint_sign(i, r.get_center(), 1.0)
	brush.plank(Rect2(6, 390, 668, 64))
	for i in _slots:
		var r := _slot(i)
		var fill := Color(0, 0, 0, 0.33)
		if i < _program.size():
			fill = Color("8a5ac8") if _program[i] == TWICE else Color("4a5aa8")
		brush.box(r, 10, fill, Color(1, 1, 1, 0.2), 2)
		if i < _program.size():
			_paint_sign(_program[i], r.get_center(), 0.7)


## Arrows are drawn: the game's font has none.
func _paint_sign(command: int, at: Vector2, k: float) -> void:
	if command == TWICE:
		brush.text("×2", at, roundi(28 * k))
	elif command == BACK:
		var tip := at - Vector2(18, 0) * k
		brush.line([tip, tip + Vector2(10, -12) * k, at + Vector2(18, -12) * k, at + Vector2(18, 12) * k,
				tip + Vector2(10, 12) * k, tip], Color.WHITE, 3)
		brush.line([at + Vector2(-2, -6) * k, at + Vector2(10, 6) * k], Color.WHITE, 3)
		brush.line([at + Vector2(10, -6) * k, at + Vector2(-2, 6) * k], Color.WHITE, 3)
	else:
		var d := Vector2(DIRS[command]) * 16.0 * k
		brush.arrow(at - d, at + d, Color.WHITE, 6.0 * k)
