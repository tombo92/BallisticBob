extends Puzzle
## Felling plan (statics): a falling mushroom tree knocks over what it reaches.

const SIDE := 86.0
const ORIGIN := Vector2(82, 12)
const COLUMNS := 6
const ROWS := 5
const HOUSE := -1
const ROCK := -2
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var _cells := {}  ## cell -> height 1..3, HOUSE or ROCK
var _blows := 3
var _keep := -1  ## the old mushroom that has to stay
var _wind := false  ## every direction only once
var _used: Array = []  ## directions struck so far
var _plan: Array = []  ## [cell, direction] still to do, empty once the player left it
var _held := {}
var _falls: Array = []
var _tip: Array = []
var _stuck := false


func setup(task: Dictionary) -> void:
	backdrop = "bg_trees"
	lost_text = Lang.t("Not every mushroom can fall now. Tap “New”.")
	for pair: Array in task["cells"]:
		_cells[int(pair[0])] = int(pair[1])
	_blows = int(task["blows"])
	_keep = int(task.get("keep", -1))
	_wind = task.get("wind", false)
	_plan = task["solution"].map(func(s: Array) -> Array: return ints(s))


static func standing(cells: Dictionary) -> Array:
	return cells.keys().filter(func(i: int) -> bool: return cells[i] > 0)


## The board after the tree on `at` fell to `d`: {cells, order}, or {} if it
## would hit a house. `order` lists what falls and after how many knocks.
static func fell(cells: Dictionary, at: int, d: int) -> Dictionary:
	var out := cells.duplicate()
	var order := []
	var queue := [[at, 0]]
	while not queue.is_empty():
		var next: Array = queue.pop_front()
		var i: int = next[0]
		if not out.has(i):
			continue
		var height: int = out[i]
		out.erase(i)
		order.append({"i": i, "d": d, "h": height, "wait": next[1]})
		for j in _reach(out, i, d, height):
			if out.get(j, 0) == HOUSE:
				return {}
			if out.get(j, 0) > 0:
				queue.append([j, next[1] + 1])
	return {"cells": out, "order": order}


## The cells a tree of `height` on `at` comes down on.
static func _reach(cells: Dictionary, at: int, d: int, height: int) -> Array:
	var out := []
	var c := Vector2i(at % COLUMNS, floori(at / float(COLUMNS)))
	for k in height:
		c += DIRS[d]
		var j := c.y * COLUMNS + c.x
		if c.x < 0 or c.y < 0 or c.x >= COLUMNS or c.y >= ROWS or cells.get(j, 0) == ROCK:
			break
		out.append(j)
	return out


## The blows that clear the board with at most `blows`, or null.
static func plan(cells: Dictionary, blows: int, keep := -1, wind := false,
		used: Array = []) -> Variant:
	if standing(cells).all(func(i: int) -> bool: return i == keep):
		return []
	if blows <= 0:
		return null
	for i: int in standing(cells):
		for d in 4:
			if i == keep or (wind and d in used):
				continue
			var r := fell(cells, i, d)
			if r.is_empty() or (keep >= 0 and not r["cells"].has(keep)):
				continue
			var rest: Variant = plan(r["cells"], blows - 1, keep, wind, used + [d])
			if rest != null:
				return [[i, d]] + rest
	return null


static func _way(v: Vector2) -> int:
	if absf(v.x) > absf(v.y):
		return 1 if v.x > 0 else 3
	return 2 if v.y > 0 else 0


func _busy() -> bool:
	return _falls.any(func(f: Dictionary) -> bool: return f["t"] < 1.0)


func press(at: Vector2) -> void:
	var i := cell_at(at, ORIGIN, SIDE, COLUMNS, ROWS)
	if _blows > 0 and _cells.get(i, 0) > 0 and not _busy():
		_held = {"i": i, "at": at}


func drag(at: Vector2) -> void:
	if not _held.is_empty():
		_held["at"] = at


func release(at: Vector2) -> void:
	if _held.is_empty():
		return
	var i: int = _held["i"]
	_held = {}
	var from := cell_mid(i, ORIGIN, SIDE, COLUMNS)
	if at.distance_to(from) > 28.0:
		strike(i, _way(at - from))


## One blow: the tree on `i` falls to `d`, unless a house is in the way.
func strike(i: int, d: int) -> void:
	var r := fell(_cells, i, d)
	if r.is_empty() or _forbidden(i, d, r["cells"]):
		Sfx.play("no")
		burst(cell_mid(i, ORIGIN, SIDE, COLUMNS), Color("ff6060"), 40, 130.0)
		return
	Sfx.play("fall")
	_falls = r["order"]
	for f: Dictionary in _falls:
		f["t"] = -f["wait"] * 0.55
		f["down"] = false
	_cells = r["cells"]
	_blows -= 1
	_used.append(d)
	_tip = []
	if not _plan.is_empty() and _plan[0] == [i, d]:
		_plan.pop_front()
	else:
		var found: Variant = plan(_cells, _blows, _keep, _wind, _used)
		_plan = found if found != null else []
		_stuck = found == null


func _forbidden(i: int, d: int, after: Dictionary) -> bool:
	return i == _keep or (_wind and d in _used) or (_keep >= 0 and not after.has(_keep))


func is_won() -> bool:
	return standing(_cells).all(func(i: int) -> bool: return i == _keep) \
			and _falls.all(func(f: Dictionary) -> bool: return f["t"] > 1.0)


func is_lost() -> bool:
	return _stuck and _falls.all(func(f: Dictionary) -> bool: return f["t"] > 1.0)


func hint() -> bool:
	if _plan.is_empty() or not _tip.is_empty():
		return false
	_tip = _plan[0]
	return true


func status() -> String:
	return Lang.t("%d mushrooms standing · %d blows left") % [standing(_cells).size(), _blows]


func tick(delta: float) -> void:
	for f: Dictionary in _falls:
		f["t"] += delta * 2.2
		if not f["down"] and f["t"] >= 1.0:
			f["down"] = true
			for j in _reach(_cells, f["i"], f["d"], f["h"]):
				burst(cell_mid(j, ORIGIN, SIDE, COLUMNS), Color("c9a26a"), 10, 80.0)


func paint() -> void:
	brush.meadow(Rect2(ORIGIN - Vector2(14, 8), Vector2(COLUMNS * SIDE + 28, ROWS * SIDE + 16)))
	for i in COLUMNS * ROWS:
		var at := cell_mid(i, ORIGIN, SIDE, COLUMNS)
		var light := (i + floori(i / float(COLUMNS))) % 2 == 1
		brush.box(Rect2(at - Vector2.ONE * (SIDE / 2.0 - 3), Vector2.ONE * (SIDE - 6)), 10,
				Color(1, 1, 1, 0.05) if light else Color(0, 0, 0, 0.05))
	_paint_aim()
	var falling := {}
	for f: Dictionary in _falls:
		if f["t"] < 1.0:
			falling[f["i"]] = f
	# Back to front, so near things stand before far ones.
	for i in COLUMNS * ROWS:
		var at := cell_mid(i, ORIGIN, SIDE, COLUMNS)
		var v: int = _cells.get(i, 0)
		if v == HOUSE:
			brush.shade(at + Vector2(0, 28), 36, 11)
			brush.spr("house", at + Vector2(0, 36), 84, {"bottom": true})
		elif v == ROCK:
			brush.shade(at + Vector2(0, 24), 30, 10)
			brush.spr("boulder1", at + Vector2(0, 32), 70, {"bottom": true})
		elif v > 0 or falling.has(i):
			_paint_tree(at, i, v, falling.get(i, {}))
	_paint_logs()
	if not _tip.is_empty():
		var at := cell_mid(_tip[0], ORIGIN, SIDE, COLUMNS)
		brush.circle(at, 40.0 + sin(time * 6.0) * 3.0, Brush.NONE, Color("ffc964"), 5)
		brush.arrow(at, at + Vector2(DIRS[_tip[1]]) * 66.0, Color("ffc964"), 8)
	if _keep >= 0:
		var old := cell_mid(_keep, ORIGIN, SIDE, COLUMNS)
		brush.circle(old, 40.0, Brush.NONE, Color("8fe38a"), 4)
	brush.mascot("woodcutter", Vector2(36, 450), 58, cheering())


func _paint_tree(at: Vector2, i: int, height: int, fall: Dictionary) -> void:
	var h: int = height if height > 0 else fall["h"]
	brush.shade(at + Vector2(0, 30), 18.0 + h * 6.0, 8)
	var o := {"bottom": true}
	if not fall.is_empty():
		var k := pow(maxf(0.0, fall["t"]), 2.0)
		var d: int = fall["d"]
		o["rot"] = [0.0, PI / 2.0, PI, -PI / 2.0][d] * k
		if d == 0 or d == 2:
			o["sy"] = 1.0 - (0.55 if d == 0 else 0.3) * k
		o["alpha"] = 1.0 - 0.25 * k
	brush.spr(["shroom0", "shroom1", "shroom2"][(i + h) % 3], at + Vector2(0, 32), (44.0 + h * 17.0) * 0.8, o)
	if height > 0:
		brush.circle(at + Vector2(26, 26), 13, Color(0.11, 0.08, 0.25, 0.87), Color("ffe08a"), 2)
		brush.text(str(h), at + Vector2(26, 27), 17)


func _paint_aim() -> void:
	if _held.is_empty():
		return
	var i: int = _held["i"]
	var from := cell_mid(i, ORIGIN, SIDE, COLUMNS)
	if _held["at"].distance_to(from) <= 28.0:
		return
	var d := _way(_held["at"] - from)
	var after := fell(_cells, i, d)
	var bad := after.is_empty() or _forbidden(i, d, after["cells"])
	var hit := _reach(_cells, i, d, _cells[i])
	for j: int in hit:
		brush.box(Rect2(cell_mid(j, ORIGIN, SIDE, COLUMNS) - Vector2(36, 36), Vector2(72, 72)), 12,
				Color(1, 0.25, 0.25, 0.4) if bad else Color(1, 0.88, 0.54, 0.33))
	if not hit.is_empty():
		brush.arrow(from, cell_mid(hit.back(), ORIGIN, SIDE, COLUMNS), Color("ff6060") if bad else Color("ffe08a"), 8)


func _paint_logs() -> void:
	for f: Dictionary in _falls:
		if f["t"] < 1.0 or f["t"] >= 3.0:
			continue
		var hit := _reach(_cells, f["i"], f["d"], f["h"])
		if hit.is_empty():
			continue
		var a := cell_mid(f["i"], ORIGIN, SIDE, COLUMNS)
		var b := cell_mid(hit.back(), ORIGIN, SIDE, COLUMNS)
		brush.spr("log", (a + b) / 2.0, 30, {"h": a.distance_to(b) + 30.0, "rot": PI / 2.0 if f["d"] % 2 else 0.0,
				"alpha": minf(1.0, 3.0 - f["t"])})
