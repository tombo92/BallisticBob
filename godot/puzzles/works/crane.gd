extends Workpiece
## The crane of the quarry: stones on the hooks lift the boulder. Further out
## they pull harder, and the beam has to rest level.

const PIVOT := Vector2(890, 170)
const ARM := 92.0  ## between two hooks
const HOOKS := 4
const LOAD := 9  ## weight of the boulder
const LOAD_ARM := 2
const MOST := 0.2  ## how far the beam tips
const ROPE := 74.0
const STONE := 48.0

var lift := 0.0  ## how far the boulder has come up

var _tip := -MOST


func _init() -> void:
	super()
	folk = ["mason", "builder"]
	fill_tray([2, 1, 3], 750, 200)


func solution() -> Dictionary:
	return {3: 3, 2: 2}


## How much the stones pull beyond the boulder: 0 when it is level.
func pull() -> int:
	var out := -LOAD * LOAD_ARM
	for p in parts:
		if p["slot"] >= 0 and not is_same(p, held):
			out += p["kind"] * (p["slot"] + 1)
	return out


func _hook(arm: float) -> Vector2:
	return PIVOT + Vector2.from_angle(_tip) * arm * ARM


func slot_at(i: int) -> Vector2:
	return _hook(i + 1) + Vector2(0, ROPE + STONE * 0.5)


func slot_under(at: Vector2) -> int:
	if at.y > TRAY.position.y or at.x < PIVOT.x + ARM * 0.4:
		return -1
	return clampi(roundi((at.x - PIVOT.x) / ARM), 1, HOOKS) - 1


func tick(delta: float) -> void:
	var goal := clampf(pull() * 0.02, -MOST, MOST)
	_tip = lerpf(_tip, goal, 1.0 - exp(-delta * 5.0))
	var level := pull() == 0 and held.is_empty() and absf(_tip) < 0.01
	lift = clampf(lift + (delta if level else -delta * 2.0), 0.0, 1.0)


func is_won() -> bool:
	return held.is_empty() and lift >= 1.0


func say() -> String:
	if done:
		return Lang.t("Up it goes! That is how you lift a rock.")
	if not parts.any(func(p: Dictionary) -> bool: return p["slot"] >= 0):
		return Lang.t("The rock is too heavy to carry. Drag stones onto the hooks until the beam is level.")
	if pull() < 0:
		return Lang.t("The rock is still heavier. Further out, a stone pulls harder.")
	if pull() > 0:
		return Lang.t("Too much! Now the stones pull the beam down.")
	return Lang.t("Level! Hold on tight …")


func paint_machine() -> void:
	wall()
	tray()
	brush.line([PIVOT + Vector2(0, 10), Vector2(PIVOT.x, 520)], Color("4e2d1b"), 26)
	brush.line([PIVOT + Vector2(0, 10), Vector2(PIVOT.x, 520)], Color("8a5a36"), 16)
	for side: float in [-1.0, 1.0]:
		brush.line([Vector2(PIVOT.x, 440), Vector2(PIVOT.x + side * 62, 520)], Color("6a4127"), 13)
	# A level line to compare the beam with.
	brush.flow(PIVOT + Vector2(-210, 0), PIVOT + Vector2(390, 0), Color(1, 1, 1, 0.35), 3, 26, 0)
	_boulder()
	brush.line([_hook(-LOAD_ARM - 0.25), _hook(HOOKS + 0.25)], Color("4e2d1b"), 28)
	brush.line([_hook(-LOAD_ARM - 0.25), _hook(HOOKS + 0.25)], Color("c08a52") if pull() != 0 else Color("e8c36a"), 18)
	brush.ball(PIVOT, 20, Color("fbe3a0"), Color("b9812c"))
	for i in HOOKS:
		var at := _hook(i + 1)
		var p := part_in(i)
		var low := at + Vector2(0, ROPE if not p.is_empty() else 40.0)
		brush.line([at, low], Color("e8d0a0"), 5)
		brush.circle(low + Vector2(0, 8), 9, Brush.NONE, Color("dfe6f2"), 5)
		if p.is_empty():
			brush.circle(low + Vector2(0, 46), 26, Color(0, 0, 0, 0.2), Color(1.0, 0.87, 0.6, 0.5), 3)
		else:
			_stones(p["kind"], low + Vector2(0, 10))
	for p in parts:
		if p["slot"] < 0 and not is_same(p, held):
			_stones(p["kind"], p["home"] + Vector2(0, -p["kind"] * STONE * 0.37))
	if not held.is_empty():
		_stones(held["kind"], finger + Vector2(0, -held["kind"] * STONE * 0.37))


func _boulder() -> void:
	var at := _hook(-LOAD_ARM)
	var up := lift * 34.0
	var rock := at + Vector2(0, 205.0 - up)
	brush.line([at, rock - Vector2(0, 46)], Color("e8d0a0"), 6)
	brush.shade(Vector2(at.x, 502), 92, 15)
	brush.spr("boulder0", rock, 196)
	for side: float in [-1.0, 1.0]:
		brush.line([rock - Vector2(0, 66), rock + Vector2(side * 66, 6)], Color("e8d0a0"), 5)


## As many blocks as it weighs, one below the other.
func _stones(count: int, top: Vector2) -> void:
	for i in count:
		brush.spr("block", top + Vector2(0, (i + 0.5) * STONE * 0.74), STONE * 1.15)
