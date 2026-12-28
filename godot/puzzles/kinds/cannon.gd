extends Puzzle
## Moon cannon (ballistics): hold the finger where it should aim, then FIRE.

const GRAVITY := 140.0
const DT := 1.0 / 120.0
const GUN := Vector2(55, 360)
const FIRE := Vector2(622, 362)
const FIRE_RADIUS := 46.0

var _rocks: Array = []  ## Rect2
var _targets: Array = []  ## Vector2
var _solution: Array = []
var _lit: Array = []
var _trails: Array = []
var _aim := Vector2(250, 210)
var _aiming := false
var _shot: Array = []
var _shot_at := 0
var _shots := 5
var _shown := -1
var _kick := 0.0


func setup(task: Dictionary) -> void:
	board = Vector2(680, 420)
	backdrop = "bg_cannon"
	_rocks = task["rocks"].map(func(r: Array) -> Rect2: return Rect2(r[0], r[1], r[2], r[3]))
	_targets = task["targets"].map(func(t: Array) -> Vector2: return Vector2(t[0], t[1]))
	_solution = task["solution"]
	_lit.resize(_targets.size())
	_lit.fill(false)


## The way of a shot until it leaves the field or hits ground or rock. Each
## step is Vector2(x, y); float steps match the puzzle bank.
static func flight(rocks: Array, degrees: float, speed: float) -> Array:
	var path := []
	var x := GUN.x
	var y := GUN.y
	var vx := cos(deg_to_rad(degrees)) * speed
	var vy := -sin(deg_to_rad(degrees)) * speed
	for t in 1400:
		vy += GRAVITY * DT
		x += vx * DT
		y += vy * DT
		path.append(Vector2(x, y))
		if x > 680.0 or x < 0.0 or y > 380.0 or rocks.any(func(r: Rect2) -> bool:
				return x > r.position.x - 5 and x < r.end.x + 5 and y > r.position.y - 5 and y < r.end.y + 5):
			break
	return path


static func hits(path: Array, target: Vector2) -> bool:
	return path.any(func(p: Vector2) -> bool: return p.distance_to(target) < 22.0)


## Elevation and speed that the aimed point stands for.
func _launch() -> Vector2:
	var d := _aim - GUN
	return Vector2(clampf(rad_to_deg(atan2(-d.y, d.x)), 5.0, 88.0), clampf(130.0 + d.length() * 0.92, 150.0, 420.0))


func _point(at: Vector2) -> void:
	_aim = Vector2(maxf(GUN.x + 6.0, at.x), minf(GUN.y - 5.0, at.y))


func press(at: Vector2) -> void:
	if at.distance_to(FIRE) < FIRE_RADIUS + 8.0:
		fire()
	else:
		_aiming = true
		_point(at)


func drag(at: Vector2) -> void:
	if _aiming:
		_point(at)


func release(_at: Vector2) -> void:
	_aiming = false


func fire() -> void:
	if not _shot.is_empty() or _shots <= 0:
		return
	var l := _launch()
	_shot = flight(_rocks, l.x, l.y)
	_shot_at = 0
	_shots -= 1
	_kick = 1.0
	Sfx.play("cannon")
	burst(GUN + Vector2(30, -24), Color("ffd070"), 30, 140.0)


func is_won() -> bool:
	return not false in _lit


func is_lost() -> bool:
	return _shots <= 0 and _shot.is_empty() and false in _lit


func hint() -> bool:
	for i in _lit.size():
		if not _lit[i] and i != _shown:
			_shown = i
			return true
	return false


func status() -> String:
	var l := _launch()
	var numbers := [_lit.count(true), _shots, roundi(l.x), roundi(l.y / 4.2)]
	return Lang.t("%d of 3 crystals · %d shots · %d° · charge %d %%") % numbers


func tick(delta: float) -> void:
	_kick = maxf(0.0, _kick - delta * 4.0)
	if _shot.is_empty():
		return
	var before := _shot_at
	_shot_at = mini(_shot.size() - 1, _shot_at + roundi(delta / DT * 1.6))
	for k in range(before, _shot_at + 1):
		for i in _targets.size():
			if not _lit[i] and _shot[k].distance_to(_targets[i]) < 22.0:
				_lit[i] = true
				Sfx.play("star")
				burst(_targets[i], Color("7ff0ff"), 60, 180.0)
	if _shot_at >= _shot.size() - 1:
		burst(_shot[_shot_at], Color("d9c8b0"), 36, 100.0)
		_trails.append(_shot)
		_shot = []


static func _dotted(path: Array, every: int) -> Array:
	var out := []
	for k in range(0, path.size(), every):
		out.append(path[k])
	return out


func paint() -> void:
	var a: Rect2 = _rocks[0]
	var b: Rect2 = _rocks[1]
	brush.shade(Vector2(a.get_center().x, a.end.y), 34, 9)
	brush.spr("boulder1", Vector2(a.get_center().x, a.end.y + 4), a.size.x * 1.5, {"h": a.size.y + 14, "bottom": true})
	brush.spr("boulder0", b.get_center(), b.size.x * 1.25, {"h": b.size.y * 1.7})
	for n in mini(2, _trails.size()):
		for p: Vector2 in _dotted(_trails[_trails.size() - 1 - n], 10):
			brush.circle(p, 2.0, Color(1, 1, 1, 0.65 - 0.35 * n))
	if _shown >= 0 and not _lit[_shown]:
		for p: Vector2 in _dotted(flight(_rocks, _solution[_shown][0], _solution[_shown][1]), 8):
			brush.circle(p, 3.0, Color("ffc964"))
	for i in _targets.size():
		var at: Vector2 = _targets[i] + Vector2(0, sin(time * 2.0 + i * 2) * 3.0)
		brush.glow(at, 54.0 if _lit[i] else 34.0, Color(0.5, 0.94, 1.0, 0.8) if _lit[i] else Color(0.77, 0.55, 1.0, 0.4))
		brush.spr("crystal_b" if _lit[i] else "crystal_v", at, 40)
	_paint_gun()
	if not _shot.is_empty():
		var at: Vector2 = _shot[_shot_at]
		brush.line(_shot.slice(maxi(0, _shot_at - 30), _shot_at + 1), Color(1, 0.82, 0.44, 0.6), 8)
		brush.glow(at, 24, Color("ffd070"))
		brush.ball(at, 9, Color.WHITE, Color("ffb030"))
	var ready := _shot.is_empty() and _shots > 0
	brush.shade(FIRE + Vector2(0, 8), FIRE_RADIUS, FIRE_RADIUS * 0.9)
	brush.ball(FIRE, FIRE_RADIUS + (sin(time * 5.0) * 2.0 if ready else 0.0),
			Color("ff9a7a") if ready else Color("8a8aa0"), Color("b02a20") if ready else Color("44445c"))
	brush.text(Lang.t("FIRE"), FIRE, 21)
	if _trails.is_empty() and _shot.is_empty():
		brush.text(Lang.t("1. Finger on the field: the cannon aims there.  2. FIRE"), Vector2(340, 20), 17)


func _paint_gun() -> void:
	var l := _launch()
	if _shot.is_empty() and _shots > 0:
		# The first part of the way is shown.
		var part := flight(_rocks, l.x, l.y).slice(0, 150)
		for k in range(0, part.size(), 9):
			brush.circle(part[k], 4.5 - 3.0 * k / part.size(), Color.WHITE, Color("1c1440"), 1.5)
		brush.circle(_aim, 22.0 if _aiming else 16.0, Brush.NONE, Color("ffc964"), 3)
		brush.line([_aim - Vector2(8, 0), _aim + Vector2(8, 0)], Color("ffc964"), 3)
		brush.line([_aim - Vector2(0, 8), _aim + Vector2(0, 8)], Color("ffc964"), 3)
	brush.shade(GUN + Vector2(0, 30), 44, 12)
	var along := Vector2.from_angle(-deg_to_rad(l.x))
	var from := GUN - along * _kick * 10.0
	brush.line([from, from + along * 40.0], Color("22315c"), 34)
	brush.line([from, from + along * 40.0], Color("4a78d0"), 28)
	brush.line([from + along * 40.0, from + along * 46.0], Color("ffc964"), 34)
	brush.ball(GUN + Vector2(0, 8), 25, Color("d9c3a0"), Color("5a4030"))
	brush.ball(GUN + Vector2(0, 8), 9, Color("ffe7a8"), Color("b07820"))
	brush.mascot("gunner", Vector2(128, 404), 56, cheering())
