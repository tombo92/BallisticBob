extends Puzzle
## Seesaw (law of the lever): put three stones so that the beam rests level.

const CENTRE := Vector2(340, 250)
const STEP := 58.0
const NOTCHES := [-5, -4, -3, -2, -1, 1, 2, 3, 4, 5]

var _fixed := {}  ## notch -> weight
var _solution := {}
var _apart := false  ## no two stones on neighbouring notches
var _tray: Array[Dictionary] = []  ## {m, notch (0: not on the beam), home}
var _held := {}
var _tilt := 0.0
var _rest := 0.0


func setup(task: Dictionary) -> void:
	backdrop = "bg_seesaw"
	for pair: Array in task["fixed"]:
		_fixed[int(pair[0])] = int(pair[1])
	for pair: Array in task["solution"]:
		_solution[int(pair[0])] = int(pair[1])
	_apart = task.get("apart", false)
	var n: int = task["tray"].size()
	for i in n:
		var home := Vector2(340 + (i - (n - 1) / 2.0) * (120 if n < 4 else 90), 416)
		_tray.append({"m": int(task["tray"][i]), "notch": 0,
				"home": home})


func torque() -> int:
	var t := 0
	for n: int in _fixed:
		t += n * _fixed[n]
	for s in _tray:
		t += s["notch"] * s["m"]
	return t


func _spot(n: int) -> Vector2:
	return CENTRE + Vector2(cos(_tilt), sin(_tilt)) * n * STEP


static func _width(m: int) -> float:
	return 38.0 + m * 4.0


## Whether a stone already hangs next to notch `n`.
func _beside(n: int) -> bool:
	return _fixed.keys().any(func(o: int) -> bool: return absi(o - n) == 1) \
			or _tray.any(func(s: Dictionary) -> bool: return s["notch"] != 0 and absi(s["notch"] - n) == 1)


func press(at: Vector2) -> void:
	for s in _tray:
		var here: Vector2 = s["home"] if s["notch"] == 0 else _spot(s["notch"])
		if at.distance_to(here - Vector2(0, _width(s["m"]) * 0.4)) < 40.0:
			s["notch"] = 0
			_held = {"stone": s, "at": at}
			return


func drag(at: Vector2) -> void:
	if not _held.is_empty():
		_held["at"] = at


func release(at: Vector2) -> void:
	if _held.is_empty():
		return
	var stone: Dictionary = _held["stone"]
	_held = {}
	if at.y >= 340.0:
		return
	var best := 0
	var near := STEP
	for n: int in NOTCHES:
		var d := absf(_spot(n).x - at.x)
		if d < near and not _fixed.has(n) and not (_apart and _beside(n)) \
				and _tray.all(func(s: Dictionary) -> bool: return s["notch"] != n):
			best = n
			near = d
	if best != 0:
		stone["notch"] = best
		Sfx.play("ware")
		burst(_spot(best), Color("e8d0a0"), 18, 90.0)


func is_won() -> bool:
	return _held.is_empty() and _tray.all(func(s: Dictionary) -> bool: return s["notch"] != 0) \
			and torque() == 0 and _rest > 0.8


func hint() -> bool:
	for s in _tray:
		if _solution.get(s["notch"], 0) == s["m"]:
			continue
		for n: int in _solution:
			if _solution[n] == s["m"]:
				for other in _tray:
					if other["notch"] == n:
						other["notch"] = 0
				s["notch"] = n
				burst(_spot(n), Color("ffc964"), 30, 110.0)
				return true
	return false


func status() -> String:
	var t := torque()
	var text := Lang.t("In balance")
	if t != 0:
		text = Lang.t("The right side is too heavy") if t > 0 else Lang.t("The left side is too heavy")
	var left := _tray.filter(func(s: Dictionary) -> bool: return s["notch"] == 0).size()
	return text + (" · " + Lang.t("%d stones to go") % left if left else "")


func tick(delta: float) -> void:
	_tilt += (clampf(torque() / 110.0, -0.17, 0.17) - _tilt) * minf(1.0, delta * 4.0)
	_rest = _rest + delta if torque() == 0 and _held.is_empty() else 0.0


func _paint_stone(m: int, at: Vector2, mine: bool) -> void:
	var w := _width(m)
	brush.spr("block" if mine else "boulder0", at + Vector2(0, 4), w, {"bottom": true})
	var label := at - Vector2(0, w * 0.4)
	brush.circle(label, 13, Color(0.54, 0.35, 0.13, 0.93) if mine else Color(0.11, 0.08, 0.25, 0.87), Color.WHITE, 1.5)
	brush.text(str(m), label + Vector2(0, 1), 17)


func paint() -> void:
	brush.shade(CENTRE + Vector2(0, 82), 90, 16)
	var stand := PackedVector2Array([CENTRE + Vector2(0, 8), CENTRE + Vector2(58, 80), CENTRE + Vector2(-58, 80)])
	brush.canvas.draw_colored_polygon(stand, Color("8a8fa8"))
	brush.line([stand[0], stand[1], stand[2], stand[0]], Color("4a4f6a"), 4)
	var along := Vector2.from_angle(_tilt)
	var down := along.orthogonal() * -1.0
	brush.line([CENTRE - along * 320.0 + down * 9.0, CENTRE + along * 320.0 + down * 9.0], Color("7a5236"), 24)
	brush.line([CENTRE - along * 318.0 + down * 5.0, CENTRE + along * 318.0 + down * 5.0], Color("9a6b45"), 12)
	for n: int in NOTCHES:
		brush.circle(_spot(n) + down * 9.0, 11, Color("3b2416"))
		brush.text(str(absi(n)), _spot(n) + down * 36.0, 15, Color("ffe08a"))
	for n: int in _fixed:
		_paint_stone(_fixed[n], _spot(n), false)
	brush.plank(Rect2(160, 364, 360, 90))
	for s in _tray:
		if _held.is_empty() or _held["stone"] != s:
			_paint_stone(s["m"], s["home"] + Vector2(0, 24) if s["notch"] == 0 else _spot(s["notch"]), true)
	if not _held.is_empty():
		_paint_stone(_held["stone"]["m"], _held["at"] + Vector2(0, 16), true)
	brush.circle(CENTRE + Vector2(0, 10), 9, Color("ffc964"), Color("8a5a20"), 3)
	brush.mascot("mason", Vector2(80, 440), 66, cheering())
