extends Puzzle
## Lamps (circuits): close the right switches until every lamp glows as wanted.

const COLUMNS := 4
const ROWS := 3

var _wires: Array = []  ## [node, node]
var _lamps: Array = []  ## wires that carry a lamp
var _switches: Array = []  ## wires that carry a switch
var _count := 0
var _want: Array = []
var _solution: Array = []
var _closed: Array = []
var _state := {}


func setup(task: Dictionary) -> void:
	backdrop = "bg_circuit"
	for i in COLUMNS * ROWS:
		if i % COLUMNS < COLUMNS - 1:
			_wires.append([i, i + 1])
		if i + COLUMNS < COLUMNS * ROWS:
			_wires.append([i, i + COLUMNS])
	_lamps = ints(task["lamps"])
	_switches = ints(task["switches"])
	_count = int(task["count"])
	_want = ints(task["want"])
	_solution = ints(task["solution"])
	_closed.resize(_switches.size())
	_closed.fill(0)
	_state = power(_closed)


## Node voltages after Kirchhoff. A lamp is 1 ohm, a closed switch nearly 0.
## Returns {short, light: brightness 0..3 of each lamp}.
func power(closed: Array) -> Dictionary:
	var n := COLUMNS * ROWS
	var g: Array = []
	for k in _wires.size():
		var s := _switches.find(k)
		g.append(1.0 if k in _lamps else 1e5 if s >= 0 and closed[s] else 0.0)
	var m: Array = []
	for i in n:
		var row := PackedFloat64Array()
		row.resize(n + 1)
		row[i] = 1e-9
		m.append(row)
	for k in _wires.size():
		var a: int = _wires[k][0]
		var b: int = _wires[k][1]
		m[a][a] += g[k]
		m[b][b] += g[k]
		m[a][b] -= g[k]
		m[b][a] -= g[k]
	for fixed: Array in [[0, 1.0], [n - 1, 0.0]]:
		var row := PackedFloat64Array()
		row.resize(n + 1)
		row[fixed[0]] = 1.0
		row[n] = fixed[1]
		m[fixed[0]] = row
	for c in n:
		var best := c
		for i in range(c + 1, n):
			if absf(m[i][c]) > absf(m[best][c]):
				best = i
		var swap: PackedFloat64Array = m[c]
		m[c] = m[best]
		m[best] = swap
		for i in n:
			if i != c and m[i][c] != 0.0:
				var f: float = m[i][c] / m[c][c]
				for k in range(c, n + 1):
					m[i][k] -= f * m[c][k]
	var volt := range(n).map(func(i: int) -> float: return m[i][n] / m[i][i])
	var total := 0.0
	for k in _wires.size():
		if _wires[k][0] == 0:
			total += g[k] * absf(volt[_wires[k][0]] - volt[_wires[k][1]])
	var light := _lamps.map(func(k: int) -> int:
		var u := absf(volt[_wires[k][0]] - volt[_wires[k][1]])
		return 0 if u < 0.05 else 1 if u < 0.4 else 2 if u < 0.75 else 3)
	return {"short": total > 50.0, "light": light}


static func _node(i: int) -> Vector2:
	return Vector2(88 + (i % COLUMNS) * 168, 62 + floori(i / float(COLUMNS)) * 158)


func _centre(k: int) -> Vector2:
	return (_node(_wires[k][0]) + _node(_wires[k][1])) / 2.0


func closed_count() -> int:
	return _closed.count(1)


func press(at: Vector2) -> void:
	for i in _switches.size():
		if at.distance_to(_centre(_switches[i])) < 42.0:
			_closed[i] = 1 - _closed[i]
			_state = power(_closed)
			Sfx.play("no" if _state["short"] else "tap")
			burst(_centre(_switches[i]), Color("ff5050") if _state["short"] else Color("fff0a0"),
					60 if _state["short"] else 14, 200.0 if _state["short"] else 80.0)
			return


func is_won() -> bool:
	return closed_count() == _count and not _state["short"] and _state["light"] == _want


func hint() -> bool:
	for wanted: int in [0, 1]:
		for i in _closed.size():
			if _solution[i] == wanted and _closed[i] != wanted:
				_closed[i] = wanted
				_state = power(_closed)
				burst(_centre(_switches[i]), Color("ffc964"), 30, 110.0)
				return true
	return false


func status() -> String:
	if _state["short"]:
		return Lang.t("Short circuit! Open a switch.")
	return Lang.t("%d of %d switches closed") % [closed_count(), _count]


func paint() -> void:
	brush.plank(Rect2(24, 8, 632, 420))
	for k in _wires.size():
		_paint_wire(k)
	for i in COLUMNS * ROWS:
		brush.ball(_node(i), 11, Color("ffe7a8"), Color("8a5a20"))
	for n in _lamps.size():
		_paint_lamp(_centre(_lamps[n]), _state["light"][n], _want[n])
	for pole: Array in [[_node(0), "+", Color("d84040")], [_node(COLUMNS * ROWS - 1), "−", Color("3060c0")]]:
		brush.box(Rect2(pole[0] - Vector2(26, 26), Vector2(52, 52)), 12, pole[2], Color.WHITE, 3)
		brush.text(pole[1], pole[0], 34)
	brush.mascot("builder", Vector2(45, 456), 56, cheering())
	brush.text(Lang.t("Dots under a lamp: how bright it shall glow"), Vector2(366, 446), 16)


func _paint_wire(k: int) -> void:
	var a := _node(_wires[k][0])
	var b := _node(_wires[k][1])
	var s := _switches.find(k)
	if s >= 0 and not _closed[s]:
		var from := a.lerp(b, 0.33)
		var to := a.lerp(b, 0.67)
		brush.line([a, from], Color("c87840"), 9)
		brush.line([b, to], Color("c87840"), 9)
		brush.line([from, from + (to - from).rotated(-0.6)], Color("d8dcf0"), 8)
		brush.circle(from, 9, Color("ffe7a8"), Color("8a5a20"), 3)
		brush.circle(to, 9, Color("ffe7a8"), Color("8a5a20"), 3)
		return
	brush.line([a, b], Color("8a4a20"), 12)
	brush.line([a, b], Color("ff5060") if _state["short"] else Color("e8a050"), 6)
	if s >= 0:
		brush.circle((a + b) / 2.0, 11, Color("ffe7a8"), Color("8a5a20"), 3)


func _paint_lamp(at: Vector2, level: int, want: int) -> void:
	var lit: bool = level > 0 and not _state["short"]
	var good: bool = not _state["short"] and level == want
	if lit:
		var colour: Color = [Color(1, 0.69, 0.19, 0.55), Color(1, 0.82, 0.38, 0.75), Color(1, 0.95, 0.63, 0.93)][level - 1]
		brush.glow(at, 26.0 + level * 17.0 + sin(time * 6.0) * 2.0, colour)
	brush.spr("bulb_on" if lit else "bulb_off", at - Vector2(0, 6), 52)
	brush.box(Rect2(at + Vector2(-34, 20), Vector2(68, 24)), 8, Color(0.11, 0.08, 0.25, 0.93),
			Color("8fe38a") if good else Color(1, 1, 1, 0.27), 3.0 if good else 1.5)
	for d in 3:
		var fill := Color("2a2a4a")
		if d < want:
			fill = Color("ffd060") if d < level and lit else Color("6a5a30")
		brush.circle(at + Vector2(-18 + d * 18, 32), 6, fill, Color("ffe08a") if d < want else Brush.NONE, 1.5)
