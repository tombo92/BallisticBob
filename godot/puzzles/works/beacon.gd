extends Workpiece
## The watch post: mirrors lead the light of the lamp past the border stones
## to the beacon. A mirror turns with the finger.

const FIELD := Rect2(575, 60, 790, 640)
const LAMP := Vector2(640, 610)
const MIRRORS: Array[Vector2] = [Vector2(930, 610), Vector2(700, 230), Vector2(1110, 330), Vector2(1290, 590)]
const START: Array[float] = [1.25, 0.35, 2.5, 1.1]
const BEACON := Vector2(1270, 140)
const STONES: Array[Vector2] = [Vector2(815, 420), Vector2(905, 280)]
const ROCK := Vector2(1030, 455)
const ROUTE := [0, 1, 2]  ## the mirrors that matter, in order
const HIT := 32.0
const ROCK_HIT := 52.0
const PASS := 24.0  ## how near the light has to pass a border stone
const PULL := 0.045  ## radians by which the light finds its goal itself

var angles: Array[float] = START.duplicate()
var lit := [false, false]
var beacon := false

var _path: Array = []  ## corners of the light
var _hold := -1
var _from := 0.0
var _warm := 0.0


func _init() -> void:
	super()
	folk = ["guard", "builder"]


## Which way mirror `i` has to lie to throw the light to `to`.
static func aim(i: int, from: Vector2, to: Vector2) -> float:
	var at := MIRRORS[i]
	var normal := (to - at).normalized() - (at - from).normalized()
	return fposmod(normal.angle() + PI / 2.0, PI)


func press(at: Vector2) -> void:
	var far := 110.0
	for i in MIRRORS.size():
		if MIRRORS[i].distance_to(at) < far:
			far = MIRRORS[i].distance_to(at)
			_hold = i
	if _hold >= 0:
		_from = (at - MIRRORS[_hold]).angle()
		Sfx.play("tap")


func drag(at: Vector2) -> void:
	if _hold < 0 or at.distance_to(MIRRORS[_hold]) < 18.0:
		return
	var now := (at - MIRRORS[_hold]).angle()
	angles[_hold] = fposmod(angles[_hold] + angle_difference(_from, now), PI)
	_from = now


func release(_at: Vector2) -> void:
	_hold = -1


func hint() -> bool:
	var from := LAMP
	for n in ROUTE.size():
		var i: int = ROUTE[n]
		var to: Vector2 = MIRRORS[ROUTE[n + 1]] if n + 1 < ROUTE.size() else BEACON
		var want := aim(i, from, to)
		if absf(angle_difference(angles[i] * 2.0, want * 2.0)) > 0.02:
			angles[i] = want
			burst(MIRRORS[i], GOLD, 10, 90.0)
			return true
		from = MIRRORS[i]
	return false


## Follows the light from the lamp until something swallows it.
func shine() -> void:
	lit = [false, false]
	beacon = false
	_path = [LAMP]
	var at := LAMP
	var way := Vector2.RIGHT
	var last := -1
	for _bounce in 8:
		var hit := _cast(at, way, last)
		var to: Vector2 = hit["at"]
		for s in STONES.size():
			lit[s] = lit[s] or Geometry2D.get_closest_point_to_segment(STONES[s], at, to).distance_to(STONES[s]) < PASS
		_path.append(to)
		if hit["mirror"] < 0:
			beacon = hit["beacon"]
			return
		last = hit["mirror"]
		var normal := Vector2.from_angle(angles[last]).orthogonal()
		at = to
		way = _drawn(at, way.bounce(normal), last)


## The next thing in the way of the light: {at, mirror, beacon}.
func _cast(at: Vector2, way: Vector2, last: int) -> Dictionary:
	var out := {"at": at + way * 2000.0, "mirror": -1, "beacon": false}
	var far := _edge(at, way)
	out["at"] = at + way * far
	var things: Array = []
	for i in MIRRORS.size():
		if i != last:
			things.append([MIRRORS[i], HIT, i])
	things.append([BEACON, HIT, -1])
	things.append([ROCK, ROCK_HIT, -2])
	for t: Array in things:
		var along: float = (t[0] - at).dot(way)
		if along <= 0.0 or along >= far or absf((t[0] - at).cross(way)) > t[1]:
			continue
		far = along
		out = {"at": t[0] if t[2] > -2 else at + way * (along - ROCK_HIT * 0.7), "mirror": maxi(t[2], -1),
			"beacon": t[2] == -1}
	return out


static func _edge(at: Vector2, way: Vector2) -> float:
	var out := INF
	for axis in 2:
		if absf(way[axis]) > 0.0001:
			var wall: float = FIELD.end[axis] if way[axis] > 0.0 else FIELD.position[axis]
			out = minf(out, (wall - at[axis]) / way[axis])
	return maxf(out, 0.0)


## A mirror or the beacon draws the light a little, so no finger has to be
## more exact than fingers are.
func _drawn(at: Vector2, way: Vector2, last: int) -> Vector2:
	for i in MIRRORS.size() + 1:
		var goal := MIRRORS[i] if i < MIRRORS.size() else BEACON
		if i != last and absf(way.angle_to(goal - at)) < PULL:
			return (goal - at).normalized()
	return way


func tick(delta: float) -> void:
	shine()
	var all: bool = beacon and lit[0] and lit[1]
	_warm = clampf(_warm + (delta * 1.4 if all else -delta * 2.0), 0.0, 1.0)


func is_won() -> bool:
	return _hold < 0 and _warm >= 1.0


func say() -> String:
	if done:
		return Lang.t("The beacon shines over the whole border!")
	if beacon and not (lit[0] and lit[1]):
		return Lang.t("The beacon burns, but a border stone is still dark. The light has to pass both.")
	if lit[0] or lit[1]:
		return Lang.t("A border stone shines! On from mirror to mirror, up to the beacon.")
	return Lang.t("Turn the mirrors with your finger: the light has to pass both border stones and reach the beacon.")


func paint_machine() -> void:
	brush.box(FIELD.grow(10), 20, Color("7a5236"))
	brush.box(FIELD, 14, Color("141238"))
	for i in 40:
		var star := Vector2(fposmod(i * 197.3, FIELD.size.x), fposmod(i * 83.7, FIELD.size.y))
		brush.circle(FIELD.position + star, 1.6, Color(1, 1, 1, 0.25 + 0.2 * sin(time * 1.5 + i)))
	brush.spr("boulder0", ROCK, 128)
	for s in STONES.size():
		if lit[s]:
			brush.glow(STONES[s], 90, Color(1.0, 0.8, 0.3, 0.6))
		brush.spr("crystal_w" if lit[s] else "crystal_b", STONES[s], 62, {"alpha": 1.0 if lit[s] else 0.75})
	brush.glow(BEACON, 110 + 150 * _warm, Color(1.0, 0.85, 0.45, 0.75 if beacon else 0.12))
	brush.spr("h_outpost", BEACON + Vector2(0, 20), 104)
	_light()
	for i in MIRRORS.size():
		_mirror(i)
	brush.glow(LAMP, 80, Color(1.0, 0.9, 0.55, 0.6))
	brush.spr("bulb_on", LAMP + Vector2(0, 8), 74)


func _light() -> void:
	if _path.size() < 2:
		return
	for ray: Array in [[18.0, Color(1.0, 0.85, 0.4, 0.18)], [8.0, Color(1.0, 0.9, 0.55, 0.5)], [3.0, Color(1, 1, 0.92)]]:
		for i in _path.size() - 1:
			draw_line(_path[i], _path[i + 1], ray[1], ray[0], true)


func _mirror(i: int) -> void:
	var at := MIRRORS[i]
	var along := Vector2.from_angle(angles[i])
	var grabbed := i == _hold
	brush.circle(at, 60, Color(1, 1, 1, 0.07), Color(1.0, 0.8, 0.34, 0.9 if grabbed else 0.4), 4)
	brush.ball(at, 24, Color("b98250"), Color("6a4127"))
	brush.line([at - along * 46, at + along * 46], Color("4a5a80"), 16)
	brush.line([at - along * 42, at + along * 42], Color("f4fbff"), 9)
	for side: float in [-1.0, 1.0]:
		brush.ball(at + along * 60.0 * side, 11, Color("fff0c0"), Color("d89a2c"))
