extends Puzzle
## Molecules (chemistry): every arm of every atom needs a bond.

const SIDE := 90.0
const ORIGIN := Vector2(115, 5)
const COLUMNS := 5
const ATOMS := ["H", "O", "N", "C"]  ## by the number of arms

var _atoms: Array = []
var _edges: Array = []  ## [atom, atom, [cells in between]]
var _need: Array = []
var _solution: Array = []
var _cross: Array = []  ## per edge the edges it would cross
var _bonds: Array = []
var _from := -1
var _finger := Vector2.ZERO


func setup(task: Dictionary) -> void:
	backdrop = "bg_molecule"
	_atoms = ints(task["atoms"])
	_edges = task["edges"].map(func(e: Array) -> Array: return [int(e[0]), int(e[1]), ints(e[2])])
	_need = ints(task["need"])
	_solution = ints(task["solution"])
	_cross = task["cross"].map(func(c: Array) -> Array: return ints(c))
	_bonds.resize(_edges.size())
	_bonds.fill(0)


func bonds_of(atom: int) -> int:
	var total := 0
	for k in _edges.size():
		if _edges[k][0] == atom or _edges[k][1] == atom:
			total += _bonds[k]
	return total


func _blocked(k: int) -> bool:
	return _cross[k].any(func(j: int) -> bool: return _bonds[j] > 0)


## None, single, double, triple and none again.
func cycle(k: int) -> void:
	if _blocked(k):
		Sfx.play("no")
		burst(_mid(_edges[k][2][0]), Color("ff6060"), 20, 90.0)
		return
	_bonds[k] = (_bonds[k] + 1) % 4
	Sfx.play("tap")
	burst((_mid(_edges[k][0]) + _mid(_edges[k][1])) / 2.0, Color("8fe8ff"), 10, 70.0)


static func _mid(cell: int) -> Vector2:
	return cell_mid(cell, ORIGIN, SIDE, COLUMNS)


func _atom_at(at: Vector2) -> int:
	for a: int in _atoms:
		if at.distance_to(_mid(a)) < 40.0:
			return a
	return -1


func press(at: Vector2) -> void:
	_from = _atom_at(at)
	_finger = at
	if _from >= 0:
		return
	for k in _edges.size():
		var a := _mid(_edges[k][0])
		var b := _mid(_edges[k][1])
		var near := Geometry2D.get_closest_point_to_segment(at, a, b)
		if near.distance_to(at) < 20.0 and near.distance_to(a) > 30.0 and near.distance_to(b) > 30.0:
			cycle(k)
			return


func drag(at: Vector2) -> void:
	_finger = at


func release(at: Vector2) -> void:
	if _from < 0:
		return
	var to := _atom_at(at)
	for k in _edges.size():
		if (_edges[k][0] == _from and _edges[k][1] == to) or (_edges[k][1] == _from and _edges[k][0] == to):
			cycle(k)
			break
	_from = -1


func is_won() -> bool:
	for k in _atoms.size():
		if bonds_of(_atoms[k]) != _need[k]:
			return false
	for k in _edges.size():
		if _bonds[k] and _blocked(k):
			return false
	# Everything hangs together.
	var seen := {_atoms[0]: true}
	var queue := [_atoms[0]]
	while not queue.is_empty():
		var a: int = queue.pop_back()
		for k in _edges.size():
			var other: int = _edges[k][1] if _edges[k][0] == a else _edges[k][0] if _edges[k][1] == a else -1
			if _bonds[k] and other >= 0 and not seen.has(other):
				seen[other] = true
				queue.append(other)
	return seen.size() == _atoms.size()


func hint() -> bool:
	var wrong := -1
	for k in _edges.size():
		if _bonds[k] != _solution[k] and (wrong < 0 or _bonds[k]):
			wrong = k
	if wrong < 0:
		return false
	if _solution[wrong]:
		for j: int in _cross[wrong]:
			_bonds[j] = 0
	_bonds[wrong] = _solution[wrong]
	burst(_mid(_edges[wrong][0]), Color("ffc964"), 30, 110.0)
	return true


func status() -> String:
	var happy := 0
	for k in _atoms.size():
		happy += int(bonds_of(_atoms[k]) == _need[k])
	return Lang.t("%d of %d atoms content") % [happy, _atoms.size()]


func paint() -> void:
	brush.box(Rect2(ORIGIN - Vector2(14, 2), Vector2.ONE * COLUMNS * SIDE + Vector2(28, 4)), 20,
			Color(0.06, 0.13, 0.29, 0.72), Color(0.56, 0.85, 1.0, 0.4), 3)
	for i in COLUMNS * COLUMNS:
		brush.circle(_mid(i), 3, Color(1, 1, 1, 0.13))
	for k in _edges.size():
		var a := _mid(_edges[k][0])
		var b := _mid(_edges[k][1])
		var side := (b - a).normalized().orthogonal()
		for n in _bonds[k]:
			var off: Vector2 = side * (n - (_bonds[k] - 1) / 2.0) * 12.0
			brush.line([a + off, b + off], Color("2a4a8a"), 9)
			brush.line([a + off, b + off], Color("cfefff"), 5)
			brush.flow(a + off, b + off, Color("38b6ff"), 2.0, 17.0, 30.0)
	if _from >= 0:
		brush.line([_mid(_from), _finger], Color(1, 1, 1, 0.65), 4)
	for k in _atoms.size():
		_paint_atom(_atoms[k], _need[k])
	brush.mascot("smith", Vector2(54, 450), 64, cheering())
	brush.box(Rect2(8, 14, 90, 122), 12, Color(0.11, 0.08, 0.25, 0.8))
	for n in 4:
		brush.text("%s  %d" % [ATOMS[n], n + 1], Vector2(53, 32 + n * 28), 17)


func _paint_atom(cell: int, arms: int) -> void:
	var at := _mid(cell) + Vector2(0, sin(time * 2.0 + cell) * 2.0)
	var have := bonds_of(cell)
	if have == arms:
		brush.glow(at, 48, Color(0.56, 0.89, 0.54, 0.6))
	elif have > arms:
		brush.glow(at, 48, Color(1.0, 0.25, 0.31, 0.65))
	brush.shade(_mid(cell) + Vector2(0, 30), 24, 7)
	brush.spr("atom_" + ATOMS[arms - 1], at, 60)
	brush.text(ATOMS[arms - 1], at + Vector2(0, 1), 24)
	for d in arms:
		var spot := at + Vector2.from_angle(-PI / 4.0 + d * PI / 2.0 + time * 0.5) * 36.0
		brush.circle(spot, 5.5, Color("8fe38a") if d < have else Color.WHITE, Color("1c1440"), 2)
