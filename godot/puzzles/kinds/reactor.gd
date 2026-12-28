extends Puzzle
## Reactor core (nuclear physics): control rods stop the neutrons just right.

const SIDE := 72.0
const ORIGIN := Vector2(124, 14)
const N := 6
const RODS := 7
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var _clues := {}  ## cell -> cells its neutrons shall reach
var _solution: Array = []
var _rods: Array = []


func setup(task: Dictionary) -> void:
	backdrop = "bg_sonar"
	for c: Array in task["clues"]:
		_clues[int(c[0])] = int(c[1])
	_solution = ints(task["solution"])
	_rods.resize(N * N)
	_rods.fill(0)


## Free cells from `at` in one direction up to the next rod.
func _ray(at: int, d: Vector2i) -> int:
	var n := 0
	var c := Vector2i(at % N, floori(at / float(N))) + d
	while c.x >= 0 and c.y >= 0 and c.x < N and c.y < N and not _rods[c.y * N + c.x]:
		n += 1
		c += d
	return n


func sees(at: int) -> int:
	var total := 1
	for d in DIRS:
		total += _ray(at, d)
	return total


func _touches_rod(at: int) -> bool:
	for d in DIRS:
		var c := Vector2i(at % N, floori(at / float(N))) + d
		if c.x >= 0 and c.y >= 0 and c.x < N and c.y < N and _rods[c.y * N + c.x]:
			return true
	return false


func _right() -> int:
	return _clues.keys().filter(func(i: int) -> bool: return sees(i) == _clues[i]).size()


func press(at: Vector2) -> void:
	var i := cell_at(at, ORIGIN, SIDE, N, N)
	if i < 0 or _clues.has(i):
		return
	_rods[i] = 1 - _rods[i]
	Sfx.play("tap")
	burst(cell_mid(i, ORIGIN, SIDE, N), Color("b8c8ff") if _rods[i] else Color("8090b0"), 14, 80.0)


func is_won() -> bool:
	if _rods.count(1) != RODS or _right() != _clues.size():
		return false
	for i in N * N:
		if _rods[i] and _touches_rod(i):
			return false
	return true


func hint() -> bool:
	for wanted: int in [0, 1]:
		for i in N * N:
			if _solution[i] == wanted and _rods[i] != wanted:
				_rods[i] = wanted
				burst(cell_mid(i, ORIGIN, SIDE, N), Color("ffc964"), 30, 110.0)
				return true
	return false


func status() -> String:
	return Lang.t("%d of %d rods · %d of %d probes right") % [_rods.count(1), RODS, _right(), _clues.size()]


func paint() -> void:
	var field := Rect2(ORIGIN, Vector2.ONE * N * SIDE)
	brush.box(field.grow(16), 26, Color("5a6490"), Color("c8d0ec"), 5)
	brush.box(field.grow(4), 14, Color("0e2a4a"))
	for i in N * N:
		brush.box(Rect2(cell_mid(i, ORIGIN, SIDE, N) - Vector2.ONE * (SIDE / 2.0 - 2), Vector2.ONE * (SIDE - 4)), 8,
				Color(0.1, 0.29, 0.45, 0.6), Color(0.34, 0.77, 1.0, 0.2), 1)
	# Neutrons fly from every probe to the next rod.
	for i: int in _clues:
		var at := cell_mid(i, ORIGIN, SIDE, N)
		for d in DIRS:
			var n := _ray(i, d)
			if n == 0:
				continue
			var length := n * SIDE + 20.0
			for k in n:
				var f := fposmod(time * 70.0 + k * length / n + i * 13, length)
				if f > 26.0:
					brush.glow(at + Vector2(d) * f, 9, Color(0.56, 0.94, 1.0, 0.8))
	for i: int in _clues:
		var at := cell_mid(i, ORIGIN, SIDE, N)
		var have := sees(i)
		var want: int = _clues[i]
		var fill := Color("2a7a4a") if have == want else Color("a83a4a") if have < want else Color("10305a")
		brush.circle(at, 27, fill, Color("8fe38a") if have == want else Color("8fd8ff"), 3)
		brush.text(str(want), at + Vector2(0, 1), 25)
		if have != want:
			brush.text(str(have), at + Vector2(22, -22), 13, Color("ffe08a"))
	for i in N * N:
		if not _rods[i]:
			continue
		var at := cell_mid(i, ORIGIN, SIDE, N)
		var clash := _touches_rod(i)
		brush.shade(at + Vector2(3, 10), 28, 20)
		brush.spr("drum", at, 60)
		brush.circle(at, 9, Color("ff4050") if clash else Color("8fe38a"), Color("1c1440"), 2)
		if clash:
			brush.glow(at, 40, Color(1.0, 0.25, 0.31, 0.55))
	brush.mascot("chemist", Vector2(56, 450), 64, cheering())
	brush.box(Rect2(578, 20, 94, 118), 12, Color(0.11, 0.08, 0.25, 0.8))
	brush.text(Lang.t("Rods"), Vector2(625, 42), 16)
	var full := _rods.count(1) == RODS
	brush.text("%d/%d" % [_rods.count(1), RODS], Vector2(625, 78), 30, Color("8fe38a") if full else Color("ffc964"))
	brush.text(Lang.t("never side"), Vector2(625, 108), 13)
	brush.text(Lang.t("by side"), Vector2(625, 124), 13)
