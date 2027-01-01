class_name Teacher
extends RefCounted
## Bob in his village, wherever he is needed: beside his ship, or out at a
## building site when the glimmers have never seen such a house. Then he
## carries the hammer himself, curious ones run after him and watch, and when
## it stands they have an idea of their own.

const PACE := 0.3  ## of the planet's radius per second
const CROWD := 4  ## how many come along to look
const AHA := 2.4  ## seconds an idea shines over their heads
const SPOT := Vector3(-0.34, 0.02, 0.98)  ## his place at the ship
const SITE := Vector3(-0.98, 0.0, 0.62)  ## and at a house he builds
const WATCH := [Vector3(-0.5, 0, 1.3), Vector3(0.75, 0, 1.25), Vector3(-1.05, 0, 1.25), Vector3(-1.55, 0, 0.75)]
const JOBS := ["villager0", "villager1", "villager2", "carrier"]

var lesson := {}  ## the building he shows them, {} if there is none

var _all: Settlement
var _view: PlanetView
var _eco: Economy
var _bob: BobBody
var _at := Vector3.ZERO  ## where he stands, as a unit vector
var _way: Array[Vector3] = []  ## the way back home
var _speed := 0.0
var _scare := 0.0
var _aha := 0.0
var _seen := {}  ## crowd member -> where it is
var _place := Transform3D.IDENTITY  ## of the last lesson
var _learned := {}


func _init(settlement: Settlement, view: PlanetView) -> void:
	_all = settlement
	_view = view
	_eco = view.eco
	_bob = BobBody.new(settlement.crowd)
	_bob.crowned = view.level != null and view.level.number != 1
	settlement.crowd.add_kind("bulb", Creatures.mesh("bulb"), Materials.shaded("solid"), true, false)
	_learned = _eco.known.duplicate()


## Whether he builds `b` himself, so no builder is drawn there.
func shows(b: int) -> bool:
	return not lesson.is_empty() and lesson["id"] == b


## Finds out whether there is something to show; call before the rest is drawn.
func look_around() -> void:
	if not lesson.is_empty() and lesson["state"] != Economy.State.CONSTRUCTION:
		if lesson["state"] == Economy.State.ACTIVE:
			_aha = AHA
			_place = _all.look_of(lesson)["home"]
			Sfx.play("bonus", 400)
		_go_home()
		lesson = {}
	if lesson.is_empty() and _view.level != null and _view.level.natives:
		for b in _eco.buildings:
			if b["state"] == Economy.State.CONSTRUCTION and Craft.is_lesson(_eco, b["type"]) \
					and (b["builder_here"] or Upkeep.builder_coming(_eco, b)):
				lesson = b
				_way.clear()
				break


## The way he came, backwards.
func _go_home() -> void:
	_way.clear()
	var route := _eco._walk_route(lesson["flag"], _eco.capsule()["flag"])
	for t in route:
		_way.append(_eco.sites.spot(t))


func draw(delta: float, clock: float, eye: Vector3) -> void:
	_aha = maxf(0.0, _aha - delta)
	var home: Transform3D = _all.look_of(_eco.capsule())["home"]
	var goal := (home * SPOT).normalized()
	if not lesson.is_empty():
		goal = _lesson_goal()
	elif not _way.is_empty():
		goal = _way[0]
		if _at.distance_to(goal) < 0.012:
			_way.pop_front()
	if _at == Vector3.ZERO:
		_at = goal
	var far := _at.distance_to(goal)
	var fast: float = PACE * PlanetView.SPEEDS[_view.speed_index] * (0.0 if _view.paused else 1.0)
	if far > 0.12:
		fast *= 1.6
	var before := _at
	_at = _at.move_toward(goal, fast * delta).normalized()
	var walks := _at.distance_to(before) > 0.02 * delta
	_speed = move_toward(_speed, 1.0 if walks else 0.0, delta * 6.0)
	if walks:
		_walk(goal, clock, eye)
	elif shows_now():
		_hammer(clock, eye)
	else:
		_stand(delta, clock, eye)
	_pupils(delta, clock)


## He is at the site and the material is there.
func shows_now() -> bool:
	return not lesson.is_empty() and lesson["builder_here"]


func _lesson_goal() -> Vector3:
	var at: Transform3D = _all.look_of(lesson)["home"]
	if lesson["builder_here"]:
		return (at * SITE).normalized()
	for w in _eco.builders:
		if w["building"] == lesson["id"]:
			return _view.roads.at(w["route"], w["pos"]).normalized()
	return _at


func _frame(up: Vector3, ahead: Vector3) -> Transform3D:
	var high := _view.ground.height_at(up, _view.nearest_tile(up))
	return Flora.stand(up, high + 0.002, _all.face("bob", up, ahead), Settlement.BOB)


func _walk(goal: Vector3, clock: float, eye: Vector3) -> void:
	var step := clock * 14.0
	var frame := _frame(_at, goal - _at)
	var peek := frame.basis.inverse() * (eye - frame.origin)
	var nod := Basis(Vector3.UP, clampf(atan2(peek.x, peek.z), -0.7, 0.7)) \
			* _look_up(eye, 0.4) * Basis(Vector3.BACK, sin(step) * 0.09)
	_bob.put(frame, sin(step) * 0.85, -sin(step) * 0.85, step, 0.95, nod, _shut(clock))
	if randf() < 0.05:
		_all.effects.add("puff", frame.origin, _at * 0.015, Settlement.DUST, 0.008, 0.022, 0.5)


## Slowly up, fast down: so everybody can see how it is done.
func _hammer(clock: float, eye: Vector3) -> void:
	var at: Transform3D = _all.look_of(lesson)["home"]
	var busy: bool = lesson["progress"] > 0.0
	var k := fposmod(clock, 0.8) / 0.8
	var blow := smoothstep(0.0, 0.6, k) * (1.0 - smoothstep(0.7, 0.8, k)) if busy else 0.15
	# Half towards the house and half towards whoever looks on, so his face shows.
	var seen := (eye - _at * eye.dot(_at)).normalized()
	var frame := _frame(_at, (at.origin.normalized() - _at).normalized() + seen)
	var arm := Folk.hammer_arm(blow)
	var peek := 0.6 * smoothstep(0.55, 0.9, sin(clock * 0.9))  # looks round at his pupils
	_bob.put(frame, arm, -0.3, 0.0, 0.0, _look_up(eye, 0.55) * Basis(Vector3.UP, peek) * Basis(Vector3.RIGHT,
			0.1 - blow * 0.2), _shut(clock))
	var grip := frame * BobBody.hand(-1.0, arm) * Transform3D(Basis(Vector3.RIGHT, 0.95 * (1.0 - blow)), Vector3.ZERO)
	_all.crowd.put("hammer", grip)
	if busy and k > 0.78 and randf() < 0.5:
		var nail := grip * Vector3(0, 0, 0.22)
		_all.effects.burst("spark", nail, Color(1.0, 0.8, 0.4), 3, 0.014, 0.16, 0.35)
		_all.hear("hammer")


## Beside his ship he looks at the player, cheers when a house is finished and
## trembles while Rauscher are about.
func _stand(delta: float, clock: float, eye: Vector3) -> void:
	var lv := _view.level
	var danger := 1.0 if lv != null and not lv.combat.enemies.is_empty() else 0.0
	_scare = lerpf(_scare, danger, 1.0 - exp(-delta * 3.0))
	var won: bool = lv != null and lv.result == "won"
	var glee := 1.0 if won else clampf(_all.cheer, 0.0, 1.0)
	var beat := absf(sin(clock * 7.0))
	var land := (1.0 + sin(clock * 2.0) * 0.015) * (1.0 - 0.12 * glee * (1.0 - beat))
	var around := eye.rotated(_at, sin(clock * 0.6) * 0.3 * (1.0 - glee))
	var turn := TAU * smoothstep(0.0, 1.0, fposmod(clock * 0.55, 1.0)) if won else 0.0
	var pose := Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(2.0 - land, land, 2.0 - land)),
		Vector3(sin(clock * 48.0) * 0.02 * _scare, beat * 0.3 * glee, 0))
	var hello := smoothstep(0.86, 0.95, sin(clock * 0.5)) * (1.0 - glee)
	var up := -2.7 + sin(clock * 12.0) * 0.35
	var nod := _look_up(eye, 0.75) * Basis(Vector3.BACK, sin(clock * 1.3) * 0.05 + sin(clock * 7.0) * 0.1 * glee)
	_bob.put(_frame(_at, around - _at) * pose, lerpf(-0.05, up, glee), lerpf(-0.05, up, maxf(glee, hello)), 0.0, 0.0,
		nod, _shut(clock))


## The player looks down on him, so he lifts his face to be seen.
func _look_up(eye: Vector3, share: float) -> Basis:
	var high := _at.angle_to(eye - _at)
	return Basis(Vector3.RIGHT, -share * clampf(PI / 2.0 - high, 0.0, 1.2))


static func _shut(clock: float) -> bool:
	return fposmod(clock, 3.2) < 0.13


## The curious ones: they come running, stand in a half circle and copy what he
## does. When the house is finished an idea lights up over every head.
func _pupils(delta: float, clock: float) -> void:
	var here := not lesson.is_empty()
	if here:
		_place = _all.look_of(lesson)["home"]
	var some := mini(CROWD, _eco.people.free) if _eco.people != null else CROWD
	for i in CROWD:
		var spot := (_place * (WATCH[i] as Vector3)).normalized()
		if not _seen.has(i):
			if not here or i >= some:
				continue
			_seen[i] = {"at": (_all.look_of(_eco.capsule())["home"] * (WATCH[i] as Vector3)).normalized(), "size": 0.0}
		var one: Dictionary = _seen[i]
		var stays := here or _aha > 0.0
		one["size"] = move_toward(one["size"], 1.0 if stays else 0.0, delta * 1.6)
		if one["size"] <= 0.0:
			_seen.erase(i)
			continue
		var before: Vector3 = one["at"]
		if here:
			one["at"] = before.move_toward(spot, PACE * 1.15 * delta * PlanetView.SPEEDS[_view.speed_index]).normalized()
		var up: Vector3 = one["at"]
		var runs := before.distance_to(up) > 0.02 * delta
		var ahead: Vector3 = spot - up if runs else (_place * SITE).normalized() - up
		var high := _view.ground.height_at(up, _view.nearest_tile(up))
		var frame := Flora.stand(up, high + 0.002, _all.face("p%d" % i, up, ahead), Settlement.FOLK * one["size"])
		_pupil(frame, i, clock, runs)


func _pupil(frame: Transform3D, i: int, clock: float, runs: bool) -> void:
	var folk := _all.folk
	if runs:
		var step := clock * 16.0 + i
		folk.put(frame * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, absf(cos(step)) * 0.02, 0)), JOBS[i], i,
			-sin(step) * 0.8, sin(step) * 0.8, step)
		return
	if _aha > 0.0:
		var pop := smoothstep(0.0, 0.25, AHA - _aha) * smoothstep(0.0, 0.3, _aha)
		var jump := absf(sin(clock * 8.0 + i)) * 0.06
		folk.put(frame * Transform3D(Basis.IDENTITY, Vector3(0, jump, 0)), JOBS[i], i, -2.7, -2.7)
		var over := frame * Transform3D(Basis.from_scale(Vector3.ONE * maxf(pop, 0.01) * 1.5), Vector3(0, 0.72 + jump, 0))
		_all.crowd.put("bulb", over)
		_all.crowd.halo(over.origin, Color(1.0, 0.85, 0.4), 0.05 * pop, 0.9, _all.eye())
		return
	# Heads tilt from side to side, arms try the blow with an empty hand.
	var tilt := Basis(Vector3.BACK, sin(clock * 1.7 + i * 2.0) * 0.16)
	var arm := Folk.HANG
	if shows_now() and lesson["progress"] > 0.0 and i % 2 == 0:
		arm = -1.2 - 1.1 * absf(sin(clock * 3.9 + i))
	folk.put(frame * Transform3D(tilt, Vector3.ZERO), JOBS[i], i, Folk.HANG, arm)
