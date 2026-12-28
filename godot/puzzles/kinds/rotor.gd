extends Puzzle
## Centrifuge (centre of mass): set the tubes so the drum runs smoothly.

const CENTRE := Vector2(260, 230)
const RADIUS := 150.0
const TUBES := [Color("888888"), Color("888888"), Color("57c4ff"), Color("8fe38a"), Color("ffc964"), Color("ff7a9a")]

var _fixed: Array = []  ## per slot a mass, or 0
var _blocked: Array = []
var _solution: Array = []
var _slots: Array = []
var _tray: Array[Dictionary] = []
var _held := {}
var _spin := 0.0
var _speed := 0.0
var _run := 0.0
var _wobble := 0.0


func setup(task: Dictionary) -> void:
	backdrop = "bg_rotor"
	go_text = Lang.t("Start")
	_fixed = ints(task["fixed"])
	_blocked = ints(task["blocked"])
	_solution = ints(task["solution"])
	_slots.resize(12)
	_slots.fill(0)
	for i in task["tray"].size():
		_tray.append({"m": int(task["tray"][i]), "slot": -1, "home": Vector2(540 + (i % 2) * 90, 60 + floori(i / 2.0) * 100)})


## Masses on the twelve slots balance, and every tube of the tray is in.
func balanced() -> bool:
	if _tray.any(func(t: Dictionary) -> bool: return t["slot"] < 0):
		return false
	var pull := Vector2.ZERO
	for i in 12:
		pull += Vector2.from_angle(i * PI / 6.0) * (_fixed[i] if _fixed[i] else _slots[i])
	return pull.length() < 0.001


func _slot(i: int) -> Vector2:
	return CENTRE + Vector2.from_angle(i * PI / 6.0 + _spin) * RADIUS


func go() -> void:
	if _run == 0.0:
		_run = 0.001
		_held = {}
		Sfx.play("tap")


func press(at: Vector2) -> void:
	if _run > 0.0:
		return
	for t in _tray:
		if at.distance_to(t["home"] if t["slot"] < 0 else _slot(t["slot"])) < 38.0:
			if t["slot"] >= 0:
				_slots[t["slot"]] = 0
			t["slot"] = -1
			_held = {"tube": t, "at": at}
			return


func drag(at: Vector2) -> void:
	if not _held.is_empty():
		_held["at"] = at


func release(at: Vector2) -> void:
	if _held.is_empty():
		return
	for i in 12:
		if not _slots[i] and not _fixed[i] and not i in _blocked and at.distance_to(_slot(i)) < 40.0:
			_put(_held["tube"], i)
			Sfx.play("tap")
			burst(_slot(i), Color("cfefff"), 14, 70.0)
			break
	_held = {}


func _put(tube: Dictionary, i: int) -> void:
	if tube["slot"] >= 0:
		_slots[tube["slot"]] = 0
	for other in _tray:
		if other["slot"] == i:
			other["slot"] = -1
	tube["slot"] = i
	_slots[i] = tube["m"]


func is_won() -> bool:
	return _run > 2.0 and balanced()


func hint() -> bool:
	if _run > 0.0:
		return false
	for t in _tray:
		if t["slot"] >= 0 and _solution[t["slot"]] == t["m"]:
			continue
		for i in 12:
			if _solution[i] == t["m"] and _slots[i] != t["m"]:
				_put(t, i)
				burst(_slot(i), Color("ffc964"), 30, 110.0)
				return true
	return false


func status() -> String:
	if _run > 0.0:
		return Lang.t("Runs smoothly!") if balanced() else Lang.t("Out of balance! The drum shakes.")
	return Lang.t("%d tubes to go") % _tray.filter(func(t: Dictionary) -> bool: return t["slot"] < 0).size()


func tick(delta: float) -> void:
	_wobble = 0.0
	if _run <= 0.0:
		return
	_run += delta
	if balanced():
		_speed = minf(14.0, _speed + delta * 9.0)
		_spin += _speed * delta
	else:
		_spin = sin(_run * 14.0) * 0.08
		_wobble = sin(_run * 40.0) * 11.0
		if _run > 1.8:
			_run = 0.0
			_spin = 0.0


func _paint_tube(m: int, at: Vector2, k := 1.0) -> void:
	var glass := Rect2(at + Vector2(-17, -30) * k, Vector2(34, 60) * k)
	brush.box(glass, 17 * k, Color(0.91, 0.96, 1.0, 0.8), Color("5a6a9a"), 3)
	brush.box(Rect2(at + Vector2(-13, 26 - m * 10) * k, Vector2(26, m * 10) * k), 6, TUBES[m])
	brush.box(Rect2(at + Vector2(-19, -36) * k, Vector2(38, 10) * k), 4, Color("7a5236"))
	brush.line([at + Vector2(-9, -18) * k, at + Vector2(-9, 14) * k], Color(1, 1, 1, 0.65), 3)
	brush.text("%d g" % m, at + Vector2(0, 2), roundi(15 * k) + 1)


func paint() -> void:
	var shift := Vector2(_wobble, _wobble * 0.4)
	brush.shade(CENTRE + Vector2(0, 14), RADIUS + 52, RADIUS + 46)
	brush.circle(CENTRE + shift, RADIUS + 48, Color("8a93b8"), Color("3a4270"), 8)
	brush.circle(CENTRE + shift, RADIUS + 36, Color("c8d0ec"))
	brush.circle(CENTRE + shift, RADIUS - 44, Color("7a84ac"), Color("e8ecff"), 3)
	brush.spr("drum", CENTRE + shift, 150, {"rot": _spin})
	for i in 12:
		var at := _slot(i) + shift
		var mass: int = _fixed[i] if _fixed[i] else _slots[i]
		brush.line([CENTRE + shift + Vector2.from_angle(i * PI / 6.0 + _spin) * 72.0, at], Color("5a6390"), 6)
		brush.circle(at, 33, Color("2a3054"), Color("ffc964") if _fixed[i] else Color("e8ecff"), 3)
		if i in _blocked:
			brush.line([at - Vector2(13, 13), at + Vector2(13, 13)], Color("ff6070"), 8)
			brush.line([at + Vector2(13, -13), at + Vector2(-13, 13)], Color("ff6070"), 8)
		elif mass:
			_paint_tube(mass, at, 0.86)
	brush.ball(CENTRE + shift, 24, Color("fff1cc"), Color("a87830"))
	brush.plank(Rect2(494, 6, 182, 320))
	for t in _tray:
		if t["slot"] < 0 and (_held.is_empty() or _held["tube"] != t):
			_paint_tube(t["m"], t["home"] + Vector2(4, 0))
	if not _held.is_empty():
		_paint_tube(_held["tube"]["m"], _held["at"], 1.15)
	brush.mascot("chemist", Vector2(620, 450), 66, cheering())
