class_name Saw
extends Workpiece
## The sawmill: gears carry the turning of the mill wheel to the saw blade.

const SIDE := 45.0  ## of a unit of the gears
const ORIGIN := Vector2(585, 76)
const MOTOR := Vector3(2.2, 3.4832, 1.5)  ## x, y, radius
const BLADE := Vector3(12.43, 3.534, 1.5)
const PEGS: Array[Vector2] = [Vector2(9.0492, 2.6282), Vector2(9.9551, 6.0089), Vector2(6.5492, 2.6282),
	Vector2(4.5492, 2.6282), Vector2(9.0212, 4.3279), Vector2(6.3833, 7.1), Vector2(4.2, 6.6)]
const TOUCH := 0.08  ## how far from touching still counts
const PIC := 2.2  ## the picture of a wheel reaches beyond its radius: teeth
const CUT := 0.42  ## stalks per second

var stuck := false
var clash := false
var spin: Array = []  ## of the motor, the blade and the wheels in `_on`
var log_share := 0.0  ## of the stalk that is cut

var _on: Array[Dictionary] = []
var _turn := 0.0


func _init() -> void:
	super()
	folk = ["sawyer", "builder"]
	var x := 604.0
	for radius: float in [1.0, 2.0, 1.0, 1.5, 2.0]:
		var wide := radius * 40.0 + 7.0
		parts.append({"kind": radius, "slot": -1, "home": Vector2(x + wide, TRAY.get_center().y)})
		x += wide * 2.0


func solution() -> Dictionary:
	return {0: 1.5, 1: 2.0, 2: 1.0, 3: 1.0}


func slot_at(i: int) -> Vector2:
	return ORIGIN + PEGS[i] * SIDE


func slot_under(at: Vector2) -> int:
	var best := -1
	var far := 62.0
	for i in PEGS.size():
		if slot_at(i).distance_to(at) < far:
			far = slot_at(i).distance_to(at)
			best = i
	return best


## Turns the whole train: 1 or -1 for each wheel, 0 where nothing drives it.
func train(wheels: Array) -> void:
	var out := turn_all(wheels)
	spin = out["spin"]
	stuck = out["stuck"]
	clash = out["clash"]


## {spin, stuck, clash} of a train of wheels (x, y, radius); the first drives.
static func turn_all(wheels: Array) -> Dictionary:
	var spins := wheels.map(func(_w: Vector3) -> int: return 0)
	spins[0] = -1
	var jams := false
	var collide := false
	for i in wheels.size():
		for j in range(i + 1, wheels.size()):
			collide = collide or _gap(wheels[i], wheels[j]) < -TOUCH
	var open := [0]
	while not open.is_empty():
		var i: int = open.pop_back()
		for j in wheels.size():
			if j == i or absf(_gap(wheels[i], wheels[j])) > TOUCH:
				continue
			if spins[j] == 0:
				spins[j] = -spins[i]
				open.append(j)
			elif spins[j] == spins[i]:
				jams = true
	return {"spin": spins, "stuck": jams or collide, "clash": collide}


static func _gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.y - b.y).length() - a.z - b.z


func tick(delta: float) -> void:
	_on = parts.filter(func(p: Dictionary) -> bool: return p["slot"] >= 0 and not is_same(p, held))
	train([MOTOR, BLADE] + _on.map(func(p: Dictionary) -> Vector3:
		return Vector3(PEGS[p["slot"]].x, PEGS[p["slot"]].y, p["kind"])))
	if stuck:
		return
	_turn += delta * 1.5
	log_share = clampf(log_share + spin[1] * delta * CUT, -0.25, 1.0)
	if spin[1] == 0 and not done:
		log_share = lerpf(log_share, 0.0, minf(1.0, delta * 2.0))
	if spin[1] > 0 and log_share > 0.1 and log_share < 1.0 and randf() < 0.6:
		burst(_mid(BLADE) + Vector2(10, 108), Color("f2dcae"), 2, 130.0)


func is_won() -> bool:
	return held.is_empty() and log_share >= 1.0


func say() -> String:
	if done:
		return Lang.t("Do you hear that? The first planks!")
	if stuck:
		return Lang.t("Two wheels have no room side by side there.") if clash \
				else Lang.t("It jams: two wheels want to turn different ways.")
	if not spin.is_empty() and spin[1] != 0:
		return Lang.t("Yes! The saw pulls the stalk in.") if spin[1] > 0 \
				else Lang.t("Backwards! The saw spits the stalk out again.")
	if _on.is_empty():
		return Lang.t("The mill wheel turns already. Drag gears onto the pegs until the saw turns too.")
	return Lang.t("The wheels have to touch, all the way to the saw.")


static func _mid(wheel: Vector3) -> Vector2:
	return ORIGIN + Vector2(wheel.x, wheel.y) * SIDE


func paint_machine() -> void:
	wall()
	tray()
	for i in PEGS.size():
		brush.ball(slot_at(i), 15, Color("fbe3a0"), Color("b9812c"))
	var shake := sin(time * 50.0) * 0.03 if stuck else 0.0
	var blade := _mid(BLADE)
	_bench(blade)
	var motor := _mid(MOTOR)
	_wheel("motor", motor, MOTOR.z, (0.0 if stuck else -_turn) + shake)
	_wheel("gear15", blade, BLADE.z, (0.0 if stuck or spin.is_empty() else spin[1] * _turn) + shake)
	brush.text(Lang.t("Mill wheel"), motor + Vector2(0, 102), 26)
	for p in parts:
		if is_same(p, held):
			continue
		var radius: float = p["kind"]
		var at := _on.find(p)
		if p["slot"] >= 0 and at >= 0:
			var way: int = 0 if stuck else spin[at + 2]
			_wheel(_pic(radius), slot_at(p["slot"]), radius, way * _turn * 1.5 / radius + shake)
		else:
			_wheel(_pic(radius), p["home"], radius * 0.72, 0.2)
	if not held.is_empty():
		_wheel(_pic(held["kind"]), finger, held["kind"], 0.2)


## The stalk runs into the blade from the right, and the planks pile up.
func _bench(blade: Vector2) -> void:
	var y := blade.y + 112.0
	draw_rect(Rect2(blade.x - 20, y + 34, 222, 14), Color("7a4a2c"))
	for x: float in [0.0, 176.0]:
		draw_rect(Rect2(blade.x + x, y + 48, 14, 120), Color("4e2d1b"))
	var cut := clampf(log_share, 0.0, 1.0)
	if cut < 0.98:
		var left := 1.0 - cut
		brush.spr("log", Vector2(blade.x + 10 + 70 * left - minf(log_share, 0.0) * 120.0, y + 6), 56,
				{"rot": PI / 2.0, "h": 140.0 * left})
	for i in 4:
		if cut > 0.2 + i * 0.25:
			brush.spr("plank", Vector2(blade.x + 95 + i % 2 * 6, y + 150 - i * 22), 30, {"rot": PI / 2.0, "h": 140.0})
	_wheel("blade", blade, 1.85, (0.0 if stuck or spin.is_empty() else spin[1] * _turn * 3.0))


static func _pic(radius: float) -> String:
	return "gear%d" % roundi(radius * 10.0)


func _wheel(pic: String, at: Vector2, radius: float, turned: float) -> void:
	brush.circle(at + Vector2(4, 7), radius * SIDE, Color(0, 0, 0, 0.3))
	brush.spr(pic, at, radius * SIDE * PIC, {"rot": turned})
