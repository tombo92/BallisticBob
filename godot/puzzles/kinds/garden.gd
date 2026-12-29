extends Puzzle
## Flower breeding (genetics): cross flowers until the wanted one grows.
## Colour: two, one or no big R (red, pink, white). One big G makes it tall.

const FLOWERS := ["flower_white", "flower_pink", "flower_red"]

var _beds: Array = []  ## Vector2i(colour genes, size genes), each 0..2
var _target := Vector2i.ZERO  ## colour 0..2, tall 0 or 1
var _left := 3
var _kids: Array = []
var _held := {}
var _tip := {}
var _apart := false  ## no flower is crossed with itself


func setup(task: Dictionary) -> void:
	backdrop = "bg_garden"
	lost_text = Lang.t("No crossing left. Tap “New”.")
	_beds = task["start"].map(func(f: Array) -> Vector2i: return Vector2i(int(f[0]), int(f[1])))
	_target = Vector2i(int(str(task["target"])[0]), int(str(task["target"])[1]))
	_left = int(task["crosses"])
	_apart = task.get("apart", false)


static func looks(f: Vector2i) -> Vector2i:
	return Vector2i(f.x, 1 if f.y > 0 else 0)


## Every kind of child two flowers can have.
static func cross(a: Vector2i, b: Vector2i) -> Array:
	var gametes := func(n: int) -> Array: return [0] if n == 0 else [1] if n == 2 else [0, 1]
	var out := {}
	for x: int in gametes.call(a.x):
		for y: int in gametes.call(b.x):
			for u: int in gametes.call(a.y):
				for v: int in gametes.call(b.y):
					out[Vector2i(x + y, u + v)] = true
	return out.keys()


## Whether `target` can be bred from `have` within `crosses`.
static func reachable(have: Array, target: Vector2i, crosses: int, apart := false) -> bool:
	if have.any(func(f: Vector2i) -> bool: return looks(f) == target):
		return true
	if crosses <= 0:
		return false
	for i in have.size():
		for j in range(i + int(apart), have.size()):
			for kid: Vector2i in cross(have[i], have[j]):
				if looks(kid) == target or (not kid in have and reachable(have + [kid], target, crosses - 1, apart)):
					return true
	return false


static func _bed(i: int) -> Vector2:
	return Vector2(100 + i * 112, 170)


func _kid_spot(i: int) -> Vector2:
	if _kids.size() <= 5:
		return Vector2(340.0 - (_kids.size() - 1) * 62.0 + i * 124.0, 345)
	var row := 0 if i < 5 else 1
	var in_row := _kids.size() - 5 if row else 5
	return Vector2(340.0 - (in_row - 1) * 62.0 + (i - row * 5) * 124.0, 315 + row * 100)


static func _on_card(at: Vector2, card: Vector2) -> bool:
	return absf(at.x - card.x) < 52.0 and absf(at.y - card.y + 10.0) < 60.0


func press(at: Vector2) -> void:
	if not _kids.is_empty():
		for i in _kids.size():
			if _on_card(at, _kid_spot(i)):
				pick(i)
				return
		return
	for i in _beds.size():
		if _on_card(at, _bed(i)) and _left > 0:
			_held = {"i": i, "at": at, "from": at}


func drag(at: Vector2) -> void:
	if not _held.is_empty():
		_held["at"] = at


func release(at: Vector2) -> void:
	if _held.is_empty():
		return
	for j in _beds.size():
		if _on_card(at, _bed(j)) and at.distance_to(_held["from"]) > 18.0 and not (_apart and j == _held["i"]):
			breed(_held["i"], j)
			break
	_held = {}


func breed(i: int, j: int) -> void:
	_kids = cross(_beds[i], _beds[j])
	Sfx.play("tap")
	burst(_bed(j), Color("fff0a0"), 24, 100.0)


## The child that goes into the next bed.
func pick(i: int) -> void:
	_beds.append(_kids[i])
	burst(_bed(_beds.size() - 1), Color("ffb0d0"), 40, 130.0)
	Sfx.play("build")
	_kids = []
	_left -= 1
	_tip = {}


func is_won() -> bool:
	return _beds.any(func(f: Vector2i) -> bool: return looks(f) == _target)


func is_lost() -> bool:
	return _left <= 0 and not is_won()


func hint() -> bool:
	if _left <= 0 or not _tip.is_empty() or is_won():
		return false
	for d in range(1, _left + 1):
		for i in _beds.size():
			for j in range(i + int(_apart), _beds.size()):
				for kid: Vector2i in cross(_beds[i], _beds[j]):
					if looks(kid) == _target or (d > 1 and reachable(_beds + [kid], _target, d - 1, _apart)):
						_tip = {"i": i, "j": j, "kid": kid}
						return true
	return false


func status() -> String:
	return Lang.t("Choose a flower for the bed") if not _kids.is_empty() else Lang.t("%d crossings left") % _left


func _paint_flower(f: Vector2i, at: Vector2, shrink := 1.0) -> void:
	brush.spr(FLOWERS[f.x], at + Vector2(0, 26), (86.0 if f.y > 0 else 56.0) * shrink,
			{"bottom": true, "rot": sin(time * 1.6 + at.x) * 0.03})


func _paint_card(f: Vector2i, at: Vector2, marked: bool) -> void:
	brush.box(Rect2(at - Vector2(52, 68), Vector2(104, 114)), 14, Color(0.11, 0.08, 0.25, 0.7),
			Color("ffc964") if marked else Color(1, 1, 1, 0.2), 5.0 if marked else 2.0)
	_paint_flower(f, at - Vector2(0, 2), 0.92)
	brush.text("%s %s" % [["rr", "Rr", "RR"][f.x], ["gg", "Gg", "GG"][f.y]], at + Vector2(0, 36), 15, Color("ffe08a"))


func paint() -> void:
	brush.meadow(Rect2(24, 8, 632, 236))
	brush.box(Rect2(170, 16, 340, 72), 14, Color(0.11, 0.08, 0.25, 0.85), Color("8fe38a"), 3)
	brush.text(Lang.t("Wanted:"), Vector2(238, 52), 19)
	brush.spr(FLOWERS[_target.x], Vector2(332, 84), 54.0 if _target.y > 0 else 36.0, {"bottom": true})
	var colour: String = [Lang.t("white"), Lang.t("pink"), Lang.t("red")][_target.x]
	brush.text("%s, %s" % [colour, Lang.t("tall") if _target.y > 0 else Lang.t("small")],
			Vector2(435, 52), 16, Color("ffe08a"))
	for i in _beds.size():
		_paint_card(_beds[i], _bed(i), _kids.is_empty() and not _tip.is_empty() and (i == _tip["i"] or i == _tip["j"]))
	if _kids.is_empty():
		brush.box(Rect2(130, 300, 420, 92), 16, Color(0.11, 0.08, 0.25, 0.7))
		brush.text(Lang.t("Drag one flower onto another"), Vector2(340, 332), 18)
		brush.text(Lang.t("to cross them."), Vector2(340, 360), 18)
		brush.mascot("gardener", Vector2(610, 440), 68, cheering())
	else:
		brush.box(Rect2(16, 248, 648, 210), 18, Color(0.06, 0.08, 0.23, 0.9), Color("ffc964"), 3)
		for i in _kids.size():
			_paint_card(_kids[i], _kid_spot(i), not _tip.is_empty() and _kids[i] == _tip["kid"])
	if not _held.is_empty():
		_paint_flower(_beds[_held["i"]], _held["at"], 1.1)
