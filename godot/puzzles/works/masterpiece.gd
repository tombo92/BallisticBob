class_name Masterpiece
extends Workpiece
## A bigger machine that joins what the village knows: pipes carry water or
## steam to a wheel, gears carry its turning on, and for the last one mirrors
## heat the boiler first. Each section answers as soon as it runs. The machines
## themselves (hammer.gd, furnace.gd, dynamo.gd) only say what is where.

const UNIT := 42.0  ## of the gears
const PEGS := 100  ## slots from here on are pegs, those below are cells of the pipes
const PIC := 2.2
const SMALL := 0.6  ## a gear in the tray
const TRAY_PIPE := 78.0
const MIRROR_HIT := 36.0
const ROCK_HIT := 40.0
const PULL := 0.06  ## radians by which the light finds its goal itself
const SPEEDS := 1.5
const WHEEL := 1.5  ## radius of the wheel and the targets
const LASTS := 2.2  ## seconds everything has to run

# The pipes.
var origin := Vector2.ZERO
var side := 100.0
var columns := 3
var rows := 3
var fixed := {}
var rocks: Array = []
var entry_at := [0, Pump.LEFT]  ## cell and the side it comes in from
var outlets: Array = []  ## {cell, side, to}: the first one drives the wheel
var fluid := Color("2f9bea")
var foam := Color("b9ecff")
# The gears.
var motor := Vector2.ZERO
var targets: Array = []  ## {at, way}: wheels of radius WHEEL that have to turn that way
var pegs: Array = []
# The light; without a lamp there is none.
var lamp := Vector2.INF
var mirrors: Array = []
var angles: Array = []
var goal := Vector2.ZERO
var rock := Vector2.ZERO
var right := {}  ## slot -> kind

var gauge := 0.0  ## how long everything has been running, up to 1
var heat := 0.0  ## of the boiler
var spins: Array = []  ## of the wheel, the targets and the gears in `_on`
var turned := 0.0
var stuck := false

var _wet := {}
var _leaks: Array = []
var _out := {}  ## outlet -> true
var _on: Array = []
var _path: Array = []
var _lit := false
var _mirror := -1
var _from := 0.0
var _for_peg := false


## Lays pipes and gears side by side into the tray.
func lay_out(pipes: Array, gears: Array) -> void:
	var wide := pipes.map(func(_k: int) -> float: return TRAY_PIPE + 8.0) \
			+ gears.map(func(r: float) -> float: return r * UNIT * SMALL * PIC + 8.0)
	var kinds := pipes + gears
	var all: float = wide.reduce(func(sum: float, w: float) -> float: return sum + w, 0.0)
	var x := TRAY.get_center().x - all / 2.0
	for i in kinds.size():
		parts.append({"kind": kinds[i], "slot": -1, "home": Vector2(x + wide[i] / 2.0, TRAY.get_center().y)})
		x += wide[i]


static func _is_gear(p: Dictionary) -> bool:
	return p["kind"] is float


func solution() -> Dictionary:
	return right


func slot_at(i: int) -> Vector2:
	return pegs[i - PEGS] if i >= PEGS else cell_mid(i, origin, side, columns)


func slot_under(at: Vector2) -> int:
	if not _for_peg:
		var i := cell_at(at, origin, side, columns, rows)
		return -1 if i in rocks or fixed.has(i) else i
	var best := -1
	var far := 62.0
	for i in pegs.size():
		if pegs[i].distance_to(at) < far:
			far = pegs[i].distance_to(at)
			best = PEGS + i
	return best


# --- The finger --------------------------------------------------------------------------


func press(at: Vector2) -> void:
	_mirror = -1
	for i in mirrors.size():
		if mirrors[i].distance_to(at) < 90.0:
			_mirror = i
			_from = (at - mirrors[i]).angle()
			Sfx.play("tap")
			return
	super(at)
	_for_peg = not held.is_empty() and _is_gear(held)


func drag(at: Vector2) -> void:
	if _mirror < 0:
		super(at)
	elif at.distance_to(mirrors[_mirror]) > 18.0:
		var now: float = (at - mirrors[_mirror]).angle()
		angles[_mirror] = fposmod(angles[_mirror] + angle_difference(_from, now), PI)
		_from = now


func release(at: Vector2) -> void:
	if _mirror >= 0:
		_mirror = -1
	else:
		super(at)


func hint() -> bool:
	_mirror = -1
	var from := lamp
	for i in mirrors.size():
		var to: Vector2 = mirrors[i + 1] if i + 1 < mirrors.size() else goal
		var normal: Vector2 = (to - mirrors[i]).normalized() - (mirrors[i] - from).normalized()
		var want := fposmod(normal.angle() + PI / 2.0, PI)
		if absf(angle_difference(angles[i] * 2.0, want * 2.0)) > 0.02:
			angles[i] = want
			burst(mirrors[i], GOLD, 10, 90.0)
			return true
		from = mirrors[i]
	return super()


# --- What runs ---------------------------------------------------------------------------


## Follows the light from the lamp. True if it ends in the boiler.
func shine() -> bool:
	_path = [lamp]
	var at := lamp
	var way := Vector2.RIGHT
	var last := -1
	for _bounce in 4:
		var far := 900.0
		var hit := -2
		for i in mirrors.size() + 2:
			var thing: Vector2 = mirrors[i] if i < mirrors.size() else goal if i == mirrors.size() else rock
			var along := (thing - at).dot(way)
			var wide := ROCK_HIT if i > mirrors.size() else MIRROR_HIT
			if i != last and along > 0.0 and along < far and absf((thing - at).cross(way)) < wide:
				far = along
				hit = i
		if hit < 0 or hit > mirrors.size():
			_path.append(_in_panel(at, at + way * (far - (ROCK_HIT if hit >= 0 else 0.0))))
			return false
		at = mirrors[hit] if hit < mirrors.size() else goal
		_path.append(at)
		if hit == mirrors.size():
			return true
		way = way.bounce(Vector2.from_angle(angles[hit]).orthogonal())
		last = hit
		for i in mirrors.size() + 1:
			var aim: Vector2 = mirrors[i] if i < mirrors.size() else goal
			if i != last and absf(way.angle_to(aim - at)) < PULL:
				way = (aim - at).normalized()
				break
	return false


static func _in_panel(a: Vector2, b: Vector2) -> Vector2:
	var inner := PANEL.grow(-8)
	for n in 60:
		if inner.has_point(b):
			break
		b = a.lerp(b, 0.94)
	return b


func cells() -> Array:
	var out := []
	for i in columns * rows:
		out.append(fixed.get(i, part_in(i).get("kind", 0)))
	return out


## Lets it flow: what is wet, where it leaks and which outlets it reaches.
func flow(pipes: Array) -> void:
	_wet = {}
	_leaks = []
	_out = {}
	if not pipes[entry_at[0]] & entry_at[1]:
		_leaks.append(entry_at)
		return
	_wet[entry_at[0]] = true
	var open := [entry_at[0]]
	while not open.is_empty():
		var i: int = open.pop_back()
		for to: int in Pump.WAYS:
			if not pipes[i] & to or (i == entry_at[0] and to == entry_at[1]):
				continue
			var gone := false
			for n in outlets.size():
				if outlets[n]["cell"] == i and outlets[n]["side"] == to:
					_out[n] = true
					gone = true
			if gone:
				continue
			var spot := Vector2i(i % columns, floori(i / float(columns))) + Vector2i(Pump.WAYS[to])
			var next := spot.y * columns + spot.x
			if not Rect2i(0, 0, columns, rows).has_point(spot) or not pipes[next] & Pump.across(to):
				_leaks.append([i, to])
			elif not _wet.has(next):
				_wet[next] = true
				open.append(next)


func is_driven() -> bool:
	return heat >= 1.0 and _out.has(0) and _leaks.is_empty()


func runs() -> bool:
	if not is_driven() or stuck or _out.size() < outlets.size():
		return false
	for n in targets.size():
		if spins[n + 1] != targets[n]["way"]:
			return false
	return true


func tick(delta: float) -> void:
	_lit = lamp == Vector2.INF or shine()
	heat = 1.0 if lamp == Vector2.INF else clampf(heat + (delta if _lit else -delta), 0.0, 1.0)
	flow(cells())
	if heat < 1.0:
		_wet = {}
	_on = parts.filter(func(p: Dictionary) -> bool: return p["slot"] >= PEGS and not is_same(p, held))
	var wheels := [_wheel_of(motor, WHEEL)]
	for t: Dictionary in targets:
		wheels.append(_wheel_of(t["at"], WHEEL))
	for p: Dictionary in _on:
		wheels.append(_wheel_of(slot_at(p["slot"]), p["kind"]))
	var train := Saw.turn_all(wheels)
	spins = train["spin"]
	stuck = train["stuck"]
	if is_driven() and not stuck:
		turned += delta * SPEEDS
	gauge = clampf(gauge + (delta / LASTS if runs() else -delta), 0.0, 1.0)
	if heat >= 1.0 and not done:
		for leak: Array in _leaks:
			if randf() < 0.5:
				burst(slot_at(leak[0]) + Pump.WAYS[leak[1]] * side * 0.55, foam, 1, 110.0)


static func _wheel_of(at: Vector2, radius: float) -> Vector3:
	return Vector3(at.x / UNIT, at.y / UNIT, radius)


func is_won() -> bool:
	return held.is_empty() and _mirror < 0 and gauge >= 1.0


func say() -> String:
	if done:
		return Lang.t(entry["done"])
	if is_driven():
		return _say_gears()
	if lamp != Vector2.INF and heat >= 1.0:
		return Lang.t("The boiler steams! Now pipes from it down to the turbine.")
	return Lang.t("Almost tight! Somewhere it still drips.") if _out.has(0) and heat >= 1.0 else Lang.t(entry["first"])


## The wheel is driven: what the gears make of it.
func _say_gears() -> String:
	if stuck:
		return Lang.t("The wheels are in each other's way there.")
	for n in targets.size():
		if spins[n + 1] == -targets[n]["way"]:
			return Lang.t(entry["back"])
	if runs():
		return Lang.t("It runs! Hold on tight …")
	return Lang.t("Almost! One way is still dry.") if _out.size() < outlets.size() else Lang.t(entry["turns"])


# --- The picture -------------------------------------------------------------------------


func paint_machine() -> void:
	wall()
	tray()
	paint_back()
	_paint_pipes()
	for at: Vector2 in pegs:
		brush.ball(at, 15, Color("fbe3a0"), Color("b9812c"))
	var shake := sin(time * 50.0) * 0.03 if stuck and is_driven() else 0.0
	_gear("motor", motor, WHEEL, -turned + shake)
	for n in targets.size():
		_gear("gear15", targets[n]["at"], WHEEL, _turn_of(n + 1) + shake)
		brush.ball(targets[n]["at"], 13, Color("fff3c4"), Color("d89a2c"))
	paint_work()
	if lamp != Vector2.INF:
		_paint_light()
	for p in parts:
		if is_same(p, held):
			continue
		if not _is_gear(p):
			_pipe(p["kind"], place_of(p), side if p["slot"] >= 0 else TRAY_PIPE)
			if _wet.has(p["slot"]):
				_stream(p["kind"], place_of(p))
			continue
		var at := _on.find(p)
		var r: float = p["kind"]
		if at >= 0:
			_gear(_pic(r), slot_at(p["slot"]), r, _turn_of(at + 1 + targets.size()) * WHEEL / r + shake)
		else:
			_gear(_pic(r), p["home"], r * SMALL, 0.2)
	if not held.is_empty():
		if _is_gear(held):
			_gear(_pic(held["kind"]), finger, held["kind"], 0.2)
		else:
			_pipe(held["kind"], finger, side * 1.06)


## What stands behind pipes and gears.
func paint_back() -> void:
	pass


## What the machine does; `gauge` and _work_of() say how well.
func paint_work() -> void:
	pass


## 1 while target `n` turns the right way, -1 the wrong way, 0 at rest.
func _work_of(n: int) -> int:
	return spins[n + 1] * targets[n]["way"] if is_driven() and not stuck else 0


func _turn_of(i: int) -> float:
	return 0.0 if spins.size() <= i or stuck else spins[i] * turned


func _paint_pipes() -> void:
	var pipes := cells()
	for i in pipes.size():
		if i in rocks:
			brush.spr("boulder0", slot_at(i), side * 0.86)
		elif pipes[i] == 0:
			brush.box(Rect2(slot_at(i) - Vector2.ONE * side * 0.42, Vector2.ONE * side * 0.84), 14,
					Color(0, 0, 0, 0.22), Color(1.0, 0.87, 0.6, 0.45), 3)
	for i: int in fixed:
		_pipe(fixed[i], slot_at(i), side)
		if _wet.has(i):
			_stream(fixed[i], slot_at(i))


func _pipe(kind: int, at: Vector2, wide: float) -> void:
	brush.spr(Pump.LOOK[kind][0], at, wide, {"rot": Pump.LOOK[kind][1] * PI / 2.0})


func _stream(kind: int, at: Vector2) -> void:
	for way: int in Pump.WAYS:
		if kind & way:
			_jet(at, at + Pump.WAYS[way] * side * 0.5)


func _jet(from: Vector2, to: Vector2) -> void:
	brush.line([from, to], fluid, side * 0.2)
	brush.flow(from, to, foam, side * 0.05, side * 0.34, side * 0.9)


static func _pic(radius: float) -> String:
	return "gear%d" % roundi(radius * 10.0)


func _gear(pic: String, at: Vector2, radius: float, turn: float) -> void:
	brush.circle(at + Vector2(4, 7), radius * UNIT, Color(0, 0, 0, 0.3))
	brush.spr(pic, at, radius * UNIT * PIC, {"rot": turn})


func _paint_light() -> void:
	brush.spr("boulder0", rock, ROCK_HIT * 2.5)
	for ray: Array in [[18.0, Color(1.0, 0.85, 0.4, 0.22)], [8.0, Color(1.0, 0.9, 0.55, 0.6)], [3.0, Color(1, 1, 0.92)]]:
		for i in _path.size() - 1:
			draw_line(_path[i], _path[i + 1], ray[1], ray[0], true)
	for i in mirrors.size():
		var at: Vector2 = mirrors[i]
		var along := Vector2.from_angle(angles[i])
		brush.circle(at, 50, Color(1, 1, 1, 0.07), Color(1.0, 0.8, 0.34, 0.9 if i == _mirror else 0.5), 4)
		brush.ball(at, 20, Color("b98250"), Color("6a4127"))
		brush.line([at - along * 40, at + along * 40], Color("4a5a80"), 15)
		brush.line([at - along * 36, at + along * 36], Color("f4fbff"), 8)
		for end: float in [-1.0, 1.0]:
			brush.ball(at + along * 50.0 * end, 10, Color("fff0c0"), Color("d89a2c"))
	brush.glow(lamp, 74, Color(1.0, 0.9, 0.55, 0.6))
	brush.spr("bulb_on", lamp + Vector2(0, 6), 62)
