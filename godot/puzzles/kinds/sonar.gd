extends Puzzle
## Echo sounder (geophysics): a knock tells how far the nearest ore vein is.

const SIDE := 76.0
const ORIGIN := Vector2(36, 8)
const COLUMNS := 8
const ROWS := 5
const KNOCK := Rect2(150, 404, 180, 48)
const DIG := Rect2(350, 404, 180, 48)

var _ores: Array = []
var _heard := {}  ## cell -> distance
var _found := {}
var _dug := {}
var _waves: Array = []
var _left := 12
var _digging := false


func setup(task: Dictionary) -> void:
	backdrop = "bg_sonar"
	lost_text = Lang.t("Your strength is used up. Tap “New”.")
	_ores = ints(task["ores"])
	_left = int(task["actions"])


## Steps (not diagonal) from `at` to the nearest of the veins.
static func distance(ores: Array, at: int) -> int:
	var best := 99
	for o: int in ores:
		best = mini(best, absi(o % COLUMNS - at % COLUMNS) + absi(floori(o / float(COLUMNS)) - floori(at / float(COLUMNS))))
	return best


func press(at: Vector2) -> void:
	if at.y > 396.0:
		if KNOCK.has_point(at):
			_digging = false
		elif DIG.has_point(at):
			_digging = true
		Sfx.play("tap")
		return
	var i := cell_at(at, ORIGIN, SIDE, COLUMNS, ROWS)
	if i >= 0 and _left > 0 and _found.size() < _ores.size() and not _dug.has(i):
		if _digging:
			_dig(i)
		else:
			_listen(i)


func _dig(i: int) -> void:
	_left -= 1
	_dug[i] = true
	if i in _ores:
		_found[i] = true
		Sfx.play("star")
		burst(cell_mid(i, ORIGIN, SIDE, COLUMNS), Color("ffd070"), 60, 180.0)
	else:
		Sfx.play("ware")
		burst(cell_mid(i, ORIGIN, SIDE, COLUMNS), Color("b09070"), 30, 100.0)


func _listen(i: int) -> void:
	if not _heard.has(i):
		_left -= 1
		_heard[i] = distance(_ores, i)
	Sfx.play("pick")
	_waves.append({"i": i, "t": 0.0})


func is_won() -> bool:
	return _found.size() == _ores.size()


func is_lost() -> bool:
	return _left <= 0 and not is_won()


func hint() -> bool:
	for o: int in _ores:
		if not _found.has(o) and _left > 0:
			_dug[o] = true
			_found[o] = true
			burst(cell_mid(o, ORIGIN, SIDE, COLUMNS), Color("ffc964"), 50, 140.0)
			return true
	return false


func status() -> String:
	return Lang.t("%d of %d veins · %d actions left") % [_found.size(), _ores.size(), _left]


func tick(delta: float) -> void:
	for w: Dictionary in _waves:
		w["t"] += delta
	_waves = _waves.filter(func(w: Dictionary) -> bool: return w["t"] < 2.4)


func paint() -> void:
	var field := Rect2(ORIGIN, Vector2(COLUMNS, ROWS) * SIDE)
	brush.box(Rect2(field.position - Vector2(10, 4), field.size + Vector2(20, 8)), 18, Color(0.29, 0.23, 0.2, 0.87),
			Color(0.79, 0.64, 0.42, 0.55), 3)
	for i in COLUMNS * ROWS:
		var at := cell_mid(i, ORIGIN, SIDE, COLUMNS)
		var shade := Color("8a7058") if (i + floori(i / float(COLUMNS))) % 2 else Color("80664f")
		brush.box(Rect2(at - Vector2.ONE * (SIDE / 2.0 - 3), Vector2.ONE * (SIDE - 6)), 12,
				Color("241a18") if _dug.has(i) else shade)
		if _found.has(i):
			brush.glow(at, 46, Color(1.0, 0.82, 0.44, 0.55))
			brush.spr("ore", at, 64)
		elif _dug.has(i):
			brush.spr("boulder1", at + Vector2(0, 10), 36)
		elif _heard.has(i):
			brush.circle(at, 22, Color(0.06, 0.19, 0.37, 0.87), Color("7fd8ff"), 3)
			brush.text(str(_heard[i]), at + Vector2(0, 1), 24)
	# The wave has the shape of what the number means: a square on its corner.
	for w: Dictionary in _waves:
		var at := cell_mid(w["i"], ORIGIN, SIDE, COLUMNS)
		var alpha := clampf(2.4 - w["t"], 0.0, 1.0)
		for part: Array in [[1.0, 5.0, 1.0], [0.6, 3.0, 0.35]]:
			var r: float = minf(1.0, w["t"] * 1.6) * _heard[w["i"]] * SIDE * part[0]
			var ring := [at - Vector2(r, 0), at - Vector2(0, r), at + Vector2(r, 0), at + Vector2(0, r), at - Vector2(r, 0)]
			brush.line(ring.map(func(p: Vector2) -> Vector2: return p.clamp(field.position, field.end)),
					Color(0.5, 0.91, 1.0, alpha * part[2]), part[1])
	for key: Array in [[KNOCK, Lang.t("Knock"), not _digging], [DIG, Lang.t("Dig"), _digging]]:
		var r: Rect2 = key[0]
		brush.box(r, 14, Color("ffc964") if key[2] else Color("36427a"), Color.WHITE if key[2] else Color("141a44"), 3)
		brush.text(key[1], r.get_center(), 19)
	brush.mascot("miner", Vector2(640, 456), 56, cheering())
