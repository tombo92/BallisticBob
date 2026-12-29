extends Puzzle
## Gear works (mechanics): connect the motor with the saw, turning the right way.

const U := 40.0
const OY := 6.0

var _motor: Dictionary
var _saw: Dictionary
var _pegs: Array = []
var _solution: Array = []
var _need := 4
var _want := 1
var _put: Array = []  ## per peg a radius, or 0.0
var _tray: Array[Dictionary] = []
var _held := {}
var _angle := 0.0
var _cut := 0.0
var _unlike := false  ## wheels of the same size may not touch


func setup(task: Dictionary) -> void:
	board = Vector2(680, 540)
	backdrop = "bg_gears"
	_motor = _gear(task["motor"])
	_saw = _gear(task["saw"])
	_need = int(task["need"])
	_want = int(task["want"])
	_unlike = task.get("unlike", false)
	_pegs = task["pegs"].map(func(p: Array) -> Vector2: return Vector2(p[0], p[1]))
	_solution = task["solution"]
	_put.resize(_pegs.size())
	_put.fill(0.0)
	var apart := minf(128.0, 500.0 / maxi(1, task["tray"].size() - 1))
	for i in task["tray"].size():
		_tray.append({"r": float(task["tray"][i]), "peg": -1, "at": Vector2(75 + i * apart, 478)})


static func _gear(g: Array) -> Dictionary:
	return {"at": Vector2(g[0], g[1]), "r": float(g[2])}


static func _px(at: Vector2) -> Vector2:
	return at * U + Vector2(0, OY)


func _wheels() -> Array:
	var out := [_motor, _saw]
	for i in _pegs.size():
		if _put[i] > 0.0:
			out.append({"at": _pegs[i], "r": _put[i]})
	return out


## Turning direction of every wheel (the motor is first) and whether it jams.
static func train(wheels: Array) -> Dictionary:
	var spin := []
	spin.resize(wheels.size())
	spin.fill(0)
	spin[0] = 1
	var jam := false
	var overlap := false
	for i in wheels.size():
		for j in range(i + 1, wheels.size()):
			if wheels[i]["at"].distance_to(wheels[j]["at"]) < wheels[i]["r"] + wheels[j]["r"] - 0.08:
				overlap = true
	var queue := [0]
	while not queue.is_empty():
		var i: int = queue.pop_back()
		for j in wheels.size():
			if j == i or absf(wheels[j]["at"].distance_to(wheels[i]["at"]) - wheels[j]["r"] - wheels[i]["r"]) > 0.08:
				continue
			if spin[j] == 0:
				spin[j] = -spin[i]
				queue.append(j)
			elif spin[j] == spin[i]:
				jam = true
	return {"spin": spin, "jam": jam, "overlap": overlap}


## Whether two wheels of the same size mesh.
static func twins(wheels: Array) -> bool:
	for i in wheels.size():
		for j in range(i + 1, wheels.size()):
			var far: float = wheels[i]["at"].distance_to(wheels[j]["at"])
			if wheels[i]["r"] == wheels[j]["r"] and absf(far - wheels[i]["r"] * 2.0) <= 0.08:
				return true
	return false


func _runs() -> bool:
	var wheels := _wheels()
	if wheels.size() != _need + 2 or (_unlike and twins(wheels)):
		return false
	var t := train(wheels)
	return not t["jam"] and not t["overlap"] and t["spin"][1] == _want and not 0 in t["spin"]


func _fits(peg: int, r: float) -> bool:
	var wheels := [_motor, _saw]
	for i in _pegs.size():
		if i != peg and _put[i] > 0.0:
			wheels.append({"at": _pegs[i], "r": _put[i]})
	return wheels.all(func(w: Dictionary) -> bool: return w["at"].distance_to(_pegs[peg]) >= w["r"] + r - 0.08)


func press(at: Vector2) -> void:
	for t in _tray:
		var on_peg: bool = t["peg"] >= 0 and at.distance_to(_px(_pegs[t["peg"]])) < t["r"] * U
		if on_peg or (t["peg"] < 0 and at.distance_to(t["at"]) < 54.0):
			if t["peg"] >= 0:
				_put[t["peg"]] = 0.0
			t["peg"] = -1
			_held = {"gear": t, "at": at}
			return


func drag(at: Vector2) -> void:
	if not _held.is_empty():
		_held["at"] = at


func release(at: Vector2) -> void:
	if _held.is_empty():
		return
	var t: Dictionary = _held["gear"]
	var best := -1
	var near := 46.0
	for i in _pegs.size():
		var d := at.distance_to(_px(_pegs[i]))
		if _put[i] == 0.0 and d < near:
			best = i
			near = d
	if best >= 0 and _fits(best, t["r"]):
		_put[best] = t["r"]
		t["peg"] = best
		Sfx.play("build")
		burst(_px(_pegs[best]), Color("fff0a0"), 14, 80.0)
	elif best >= 0:
		Sfx.play("no")
		burst(_px(_pegs[best]), Color("ff7a7a"), 24, 110.0)
	_held = {}


func is_won() -> bool:
	return _cut >= 1.0


func hint() -> bool:
	for t in _tray:
		if t["peg"] >= 0 and float(_solution[t["peg"]]) != t["r"]:
			_put[t["peg"]] = 0.0
			t["peg"] = -1
			return true
	for i in _pegs.size():
		var r := float(_solution[i])
		if r == 0.0 or _put[i] == r:
			continue
		for t in _tray:
			if t["peg"] < 0 and t["r"] == r:
				_put[i] = r
				t["peg"] = i
				burst(_px(_pegs[i]), Color("ffc964"), 30, 110.0)
				return true
	return false


func status() -> String:
	var t := train(_wheels())
	if t["jam"]:
		return Lang.t("It jams!")
	if _unlike and twins(_wheels()):
		return Lang.t("Two wheels of the same size touch")
	if t["spin"][1] == 0:
		return Lang.t("Drag the wheels onto the pegs")
	if t["spin"][1] != _want:
		return Lang.t("The saw turns the wrong way")
	return Lang.t("The saw runs!") if _runs() else Lang.t("The saw runs, but not cleanly yet")


func tick(delta: float) -> void:
	if not train(_wheels())["jam"]:
		_angle += delta * 2.4
	if _held.is_empty() and _runs():
		_cut = minf(1.0, _cut + delta * 0.45)
		if _cut < 1.0:
			burst(_px(_saw["at"]) + Vector2(45, 0), Color("f0c47a"), 1, 140.0)


func _cog(r: float, at: Vector2, turn: float, shrink := 1.0, id := "") -> void:
	var reach := (r + 0.1) * U * shrink
	brush.shade(at + Vector2(4, 7), reach, reach)
	brush.spr(id if id != "" else "gear%d" % roundi(r * 10.0), at, reach * 2.0, {"rot": turn})


func paint() -> void:
	brush.plank(Rect2(4, 4, 672, 420))
	brush.plank(Rect2(4, 430, 672, 104))
	var wheels := _wheels()
	var t := train(wheels)
	for i in _pegs.size():
		if _put[i] == 0.0:
			var at := _px(_pegs[i])
			brush.shade(at + Vector2(3, 5), 15, 15)
			brush.ball(at, 15, Color("b98a5c"), Color("4a2e1a"))
			brush.ball(at, 7, Color("fff1cc"), Color("8a6238"))
	var saw := _px(_saw["at"])
	var log_x := saw.x + 108.0 - _cut * 46.0
	for side: float in [-1.0, 1.0]:
		brush.spr("log", Vector2(log_x, saw.y + side * (13.0 + _cut * 9.0)), 30, {"h": 118.0, "rot": -PI / 2.0})
	for i in wheels.size():
		var w: Dictionary = wheels[i]
		var at := _px(w["at"])
		var turn: float = t["spin"][i] * _angle * _motor["r"] / w["r"]
		if i == 0:
			brush.glow(at, w["r"] * U + 30.0, Color(1.0, 0.79, 0.39, 0.45))
			_cog(w["r"], at, turn, 1.0, "motor")
			brush.text(Lang.t("MOTOR"), at + Vector2(0, w["r"] * U + 12.0), 15, Color("ffe08a"))
		elif i == 1:
			_paint_saw(at, turn, t["spin"][1] == _want)
		else:
			_cog(w["r"], at, turn)
			if t["jam"]:
				brush.glow(at, w["r"] * U, Color(1.0, 0.19, 0.25, 0.65))
	for g in _tray:
		if g["peg"] < 0 and (_held.is_empty() or _held["gear"] != g):
			_cog(g["r"], g["at"], 0.0, (0.66 if g["r"] > 1.5 else 0.75) * (0.85 if _tray.size() > 5 else 1.0))
	brush.mascot("sawyer", Vector2(645, 530), 58, cheering())
	if _held.is_empty():
		return
	var r: float = _held["gear"]["r"]
	for i in _pegs.size():
		if _put[i] == 0.0 and _fits(i, r):
			brush.circle(_px(_pegs[i]), r * U, Brush.NONE, Color(0.72, 1.0, 0.69, 0.65), 3)
	_cog(r, _held["at"], 0.0, 1.05)


func _paint_saw(at: Vector2, turn: float, right: bool) -> void:
	brush.shade(at + Vector2(4, 8), 66, 66)
	brush.spr("blade", at, 132, {"rot": turn, "sx": 1.0 if _want > 0 else -1.0})
	brush.ball(at, 27, Color("c8ffc0") if right else Color("ffd0d0"), Color("2f8a3a") if right else Color("a83a3a"))
	# The arrow says which way the saw has to turn.
	var points := []
	for i in 13:
		points.append(at + Vector2.from_angle((-2.4 + i * 4.4 / 12.0) * _want) * 16.0)
	brush.line(points, Color.WHITE, 4)
	var tip: Vector2 = points[12]
	var back: Vector2 = (points[11] - tip).normalized() * 11.0
	brush.line([tip + back.rotated(0.7), tip, tip + back.rotated(-0.7)], Color.WHITE, 4)
