extends Puzzle
## Pipe network (hydraulics): turn the pipes until water reaches every piece.

const SIDE := 96.0
const ORIGIN := Vector2(84, 8)
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const SHAPES := [1, 5, 3, 7, 15]  ## the pictures; every other shape is one of them turned

var _now: Array = []
var _solution: Array = []
var _spin: Array = []
var _level: Array = []
var _links := {}  ## cell -> the cell whose valve turns with it
var _turns := -1  ## turns left, -1: as many as you like


func setup(task: Dictionary) -> void:
	board = Vector2(560, 400)
	backdrop = "bg_pipes"
	_now = ints(task["start"])
	_solution = ints(task["solution"])
	for pair: Array in task.get("links", []):
		_links[int(pair[0])] = int(pair[1])
		_links[int(pair[1])] = int(pair[0])
	_turns = int(task.get("turns", -1))
	_spin.resize(16)
	_spin.fill(0.0)
	_level.resize(16)
	_level.fill(0.0)
	_level[0] = 1.0


static func turned(m: int) -> int:
	return ((m << 1) | (m >> 3)) & 15


## Wet cells with their distance from the pump.
static func wet(s: Array) -> Dictionary:
	var out := {0: 0}
	var queue := [0]
	while not queue.is_empty():
		var i: int = queue.pop_front()
		for k in 4:
			var c := Vector2i(i % 4, floori(i / 4.0)) + DIRS[k]
			var j := c.y * 4 + c.x
			var inside := c.x >= 0 and c.y >= 0 and c.x < 4 and c.y < 4
			if inside and s[i] & (1 << k) and s[j] & (1 << (k + 2) % 4) and not out.has(j):
				out[j] = out[i] + 1
				queue.append(j)
	return out


## Every opening meets another one and every cell is wet.
static func solved_by(s: Array) -> bool:
	for i in 16:
		var x := i % 4
		var y := floori(i / 4.0)
		var m: int = s[i]
		if (y == 0 and m & 1) or (x == 3 and m & 2) or (y == 3 and m & 4) or (x == 0 and m & 8):
			return false
		if y > 0 and bool(m & 1) != bool(s[i - 4] & 4):
			return false
		if x > 0 and bool(m & 8) != bool(s[i - 1] & 2):
			return false
	return wet(s).size() == 16


func press(at: Vector2) -> void:
	var i := cell_at(at, ORIGIN, SIDE, 4, 4)
	if i < 0 or _turns == 0:
		return
	_turns -= int(_turns > 0)
	for k: int in [i, _links.get(i, i)] if _links.has(i) else [i]:
		_now[k] = turned(_now[k])
		_spin[k] = -PI / 2.0
	Sfx.play("tap")


func is_won() -> bool:
	return solved_by(_now) and _level.all(func(v: float) -> bool: return v >= 1.0)


func is_lost() -> bool:
	return _turns == 0 and not solved_by(_now)


func hint() -> bool:
	for i in 16:
		if _now[i] != _solution[i]:
			for k: int in [i, _links.get(i, i)] if _links.has(i) else [i]:
				_now[k] = _solution[k]
				_spin[k] = -PI
			burst(cell_mid(i, ORIGIN, SIDE, 4), Color("ffc964"), 20, 90.0)
			return true
	return false


func status() -> String:
	var text := Lang.t("%d of 16 basins filled") % wet(_now).size()
	return text + (" · " + Lang.t("%d turns left") % _turns if _turns >= 0 else "")


func tick(delta: float) -> void:
	var d := wet(_now)
	for i in 16:
		_spin[i] = minf(0.0, _spin[i] + delta * 10.0)
		var before: float = _level[i]
		if not d.has(i):
			_level[i] = maxf(0.0, _level[i] - delta * 6.0)
		elif i == 0:
			_level[i] = 1.0
		elif _fed(i, d):
			_level[i] = minf(1.0, _level[i] + delta * 7.0)
		if before < 1.0 and _level[i] >= 1.0:
			burst(cell_mid(i, ORIGIN, SIDE, 4), Color("bfe9ff"), 6, 50.0)


func _fed(i: int, d: Dictionary) -> bool:
	for k in 4:
		var c := Vector2i(i % 4, floori(i / 4.0)) + DIRS[k]
		var j := c.y * 4 + c.x
		if c.x >= 0 and c.y >= 0 and c.x < 4 and c.y < 4 and d.has(j) and _now[i] & (1 << k) \
				and _now[j] & (1 << (k + 2) % 4) and d[j] < d[i] and _level[j] >= 1.0:
			return true
	return false


func paint() -> void:
	brush.plank(Rect2(ORIGIN - Vector2(10, 6), Vector2(4 * SIDE + 20, 4 * SIDE + 14)))
	for i in 16:
		var at := cell_mid(i, ORIGIN, SIDE, 4)
		var m: int = _now[i]
		var shape := 15
		var quarter := 0
		for base_shape: int in SHAPES:
			var t := base_shape
			for k in 4:
				if t == m:
					shape = base_shape
					quarter = k
				t = turned(t)
		brush.spr("pipe%d" % shape, at, SIDE - 3, {"rot": quarter * PI / 2.0 + _spin[i]})
		var arms := []
		for k in 4:
			if m & (1 << k):
				arms.append(Vector2(DIRS[k]).rotated(_spin[i]))
		# Dry channels are dark, so the water shows at a glance.
		for a: Vector2 in arms:
			brush.line([at, at + a * SIDE * 0.47], Color(0.23, 0.14, 0.09, 0.85), SIDE * 0.19)
		brush.circle(at, SIDE * 0.1, Color("3b2416"))
		if _level[i] > 0.0:
			for a: Vector2 in arms:
				var end: Vector2 = at + a * SIDE / 2.0 * _level[i]
				brush.line([at, end], Color(0.11, 0.64, 0.95, 0.9), SIDE * 0.18)
				brush.flow(at, end, Color("d9f6ff"), 3.0, 17.0, 40.0)
			brush.circle(at, SIDE * 0.11, Color("38b6ff"))
		if _links.has(i):
			# Linked valves wear a dot of the same colour.
			var colour := Color("ffc964") if mini(i, _links[i]) == _links.keys().min() else Color("ff8aa0")
			brush.circle(at + Vector2(30, -30), 9, colour, Color("3b2416"), 2)
	brush.spr("h_well", Vector2(40, 74), 84)
	brush.mascot("pumper", Vector2(40, 390), 62, cheering())
