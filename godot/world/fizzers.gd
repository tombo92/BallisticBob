class_name Fizzers
extends RefCounted
## The Rauscher of the waves on Bob's planet, drawn into the crowd of
## Settlement: their pods come down, they stomp along, fight and melt away.

const HEAVY := 1.4  ## size of one in armour
const EYE_HIGH := 0.25

var fallen: Fallen
var _all: Settlement
var _view: PlanetView
var _crowd: Crowd
var _effects: Effects
var _minds := {}  ## enemy id -> {one, phase, at, hurt, hp, out, dying, face, frame, wears}
var _was := {}  ## enemy id -> where it was before the last step
var _wrecks: Array[Dictionary] = []  ## landed pods, {at: Transform3D, age}
var _clock := 0.0
var _delta := 0.0
var _part := 0.0
var _eye := Vector3.ZERO
var _screen := Basis.IDENTITY


func _init(all: Settlement, view: PlanetView) -> void:
	_all = all
	_view = view
	_crowd = all.crowd
	_effects = all.effects
	fallen = Fallen.new(_effects)


## Call right before every step of the simulation.
func remember() -> void:
	_was.clear()
	for e in _view.level.combat.enemies:
		_was[e["id"]] = _view.level.combat.enemy_dir(e)


## After the player was away: who fell meanwhile does not fall again.
func catch_up() -> void:
	_minds.clear()
	_was.clear()
	_wrecks.clear()
	fallen.clear()


## Where number `id` is drawn, as a unit vector, or ZERO if it is not.
func at(id: int) -> Vector3:
	return (_minds[id]["at"] as Vector3).normalized() if _minds.has(id) else Vector3.ZERO


func count() -> int:
	return _minds.size()


func show(clock: float, delta: float, part: float, eye: Vector3, screen: Basis) -> void:
	_clock = clock
	_delta = delta
	_part = part
	_eye = eye
	_screen = screen
	var here := {}
	var crowded := {}  ## "house:tile" -> Fizzers who stand there already
	for e in _view.level.combat.enemies:
		if not e.has("ink"):  # those are Raiders
			here[e["id"]] = true
			_one(e, crowded)
	for id: int in _minds.keys():
		if not here.has(id):
			_falls(id)
	fallen.show(_crowd, _all.folk, delta, eye)
	for wreck in _wrecks.duplicate():
		wreck["age"] += delta
		var sink := clampf(wreck["age"] - 4.0, 0.0, 1.0)
		_crowd.put("pod", wreck["at"] * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, -0.15 - sink * 1.4, 0)))
		if sink >= 1.0:
			_wrecks.erase(wreck)


func _one(e: Dictionary, crowded: Dictionary) -> void:
	var now := _view.level.combat.enemy_dir(e)
	var before: Vector3 = _was.get(e["id"], now)
	var up := before.lerp(now, _part).normalized()
	if e["phase"] == Combat.Phase.ATTACKING and e["target"] >= 0 and _minds.has(e["id"]):
		var key := Vector2i(e["target"], e["tile"])
		var place: int = crowded.get(key, 0)
		crowded[key] = place + 1
		var house := _view.eco.sites.spot(_view.eco.buildings[e["target"]]["tile"])
		var goal := Bouts.stand_by(house, up, place, e.get("duel", 0) >= 0)
		up = at(e["id"]).slerp(goal, 1.0 - exp(-5.0 * _delta)).normalized()
	var spot := up * _view.ground.height_at(up, _view.nearest_tile(up))
	if not _minds.has(e["id"]):
		_minds[e["id"]] = {"one": e, "phase": e["phase"], "at": spot, "hp": e["hp"], "hurt": 0.0,
			"out": 0.0, "dying": 0.0}
		if e["phase"] == Combat.Phase.LANDING:
			_view.launch()
	var mind: Dictionary = _minds[e["id"]]
	mind["at"] = spot
	if e["hp"] < mind["hp"]:
		mind["hp"] = e["hp"]
		mind["hurt"] = 0.35 + Settlement.BOLT_TIME
	mind["hurt"] = maxf(0.0, mind["hurt"] - _delta)
	if e["phase"] == Combat.Phase.LANDING:
		_lands(e, spot, up)
		return
	if mind["phase"] == Combat.Phase.LANDING:
		_touchdown(spot, up)
	mind["phase"] = e["phase"]
	mind["out"] = minf(1.0, mind["out"] + _delta * 1.8)
	if _view.knows(e["tile"]):
		_stomp(e, mind, up, now - before)
	else:
		mind.erase("frame")


## The simulation takes it away when the shot is fired; it stays until the bolt arrives.
func _falls(id: int) -> void:
	var mind: Dictionary = _minds[id]
	mind["dying"] += _delta
	if not mind.has("frame"):
		_minds.erase(id)  # out in the fog, where nobody sees it
	elif mind["one"]["hp"] > 0.0:
		_minds.erase(id)  # has moved into a tower
	elif mind["dying"] >= Settlement.BOLT_TIME:
		fallen.tar(mind["frame"], id, mind["wears"])
		_minds.erase(id)
	else:
		TarFoe.put(_crowd, mind["frame"], _clock, id, Transform3D.IDENTITY)
		if mind["wears"] != "":
			_crowd.put(mind["wears"], mind["frame"])


func _lands(e: Dictionary, at_spot: Vector3, up: Vector3) -> void:
	var left := clampf((e["timer"] - _part * Economy.TICK) / Combat.LANDING_TIME, 0.0, 1.0)
	var turned := Flora.tangent(up).rotated(up, _clock * 1.5)
	var frame := Flora.stand(up, at_spot.length() + left * left * 1.1, turned, Settlement.U)
	_crowd.put("pod", frame * Transform3D(Basis(Vector3.BACK, sin(_clock * 3.0) * 0.08), Vector3.ZERO))
	var burn := 0.8 + 0.25 * sin(_clock * 45.0) + 0.6 * left
	_crowd.put("flame", frame * Transform3D(Basis.from_scale(Vector3(1.0, burn, 1.0)), Vector3(0, 0.02, 0)))
	_crowd.halo(frame * Vector3(0, -0.2, 0), Color(1.0, 0.55, 0.25), 0.2, 0.9, _eye)
	if randf() < _delta * 22.0:
		_effects.add("puff", frame.origin + up * 0.06, up * 0.03, Settlement.GLOOM, 0.02, 0.055, 1.1)


func _touchdown(spot: Vector3, up: Vector3) -> void:
	Sfx.play("pod", 120)
	_effects.dust(spot, Settlement.DUST, 14, 0.045, 0.2)
	_effects.flash(spot + up * 0.03, Color(1.0, 0.7, 0.4), 0.45, 0.35)
	_effects.burst("chip", spot, Color(0.55, 0.45, 0.4), 9, 0.011, 0.34, 1.0)
	_view.shake(0.012)
	var turned := Flora.tangent(up).rotated(up, spot.x * 20.0)
	_wrecks.append({"at": Flora.stand(up, spot.length(), turned, Settlement.U), "age": 0.0})


func _stomp(e: Dictionary, mind: Dictionary, up: Vector3, moved: Vector3) -> void:
	var id: int = e["id"]
	var busy: bool = e["phase"] == Combat.Phase.ATTACKING and e["target"] >= 0
	var ahead := moved
	if busy:
		ahead = _view.eco.sites.spot(_view.eco.buildings[e["target"]]["tile"]) - up
	elif e.has("held") and _view.warfront != null:
		ahead = _view.warfront.rival_of(id, up)
	if ahead.length_squared() < 1e-9:
		ahead = mind.get("face", _eye - up)
	mind["face"] = _all.face("e%d" % id, up, ahead)
	var big: float = HEAVY if e["heavy"] else 1.0
	var size := Settlement.U * big * (0.4 + 0.6 * smoothstep(0.0, 1.0, mind["out"]))
	var frame := Flora.stand(up, (mind["at"] as Vector3).length() + 0.002, mind["face"], size)
	mind["frame"] = frame
	mind["wears"] = "armour" if e["heavy"] else ""
	var glare := 1.0
	if mind["hurt"] < 0.35:
		glare += mind["hurt"] * 6.0
	var lit := Color(glare, glare, glare)
	var blink := _all.folk.blink(id * 1.9, EYE_HIGH)
	var body := frame
	if (busy and e.get("duel", 0) >= 0) or e.has("held"):
		body = _strikes(e, frame, blink, lit)
	else:
		body = frame * _hop(id, mind["at"])
		TarFoe.put(_crowd, body, _clock, id, blink, lit)
	if e["heavy"]:
		_crowd.put("armour", body, lit)
	_crowd.halo(body * Vector3(0, 0.25, 0.2), Paint.EYE, 0.055, 0.55 + 0.2 * sin(_clock * 5.0 + id), _eye)
	_crowd.health(frame * Vector3(0, 0.82, 0), strength(e), _screen, Palette.HURT)


## Share of its strength that one of them has left.
static func strength(e: Dictionary) -> float:
	return e["hp"] / (Combat.ENEMY_HP * e.get("might", 1.0) * (Combat.HEAVY["hp"] if e["heavy"] else 1.0))


func _hop(id: int, spot: Vector3) -> Transform3D:
	var beat := _clock * 7.5 + id * 1.9
	var hop := absf(sin(beat))
	var flat := 1.0 - 0.22 * pow(1.0 - hop, 3.0)
	if hop < 0.12 and randf() < 0.25:
		_all.hear("stomp", 260)
		_effects.dust(spot, Settlement.DUST, 2, 0.013, 0.05)
	return Transform3D(Basis(Vector3.BACK, sin(beat) * 0.1) * Basis(Vector3.RIGHT, 0.12)
			* Basis.from_scale(Vector3(2.0 - flat, flat, 2.0 - flat)), Vector3(0, hop * 0.14, 0))


## It fights a warrior in turns, or beats at a wall without a pause. Returns
## where its body is.
func _strikes(e: Dictionary, frame: Transform3D, blink: Transform3D, lit: Color) -> Transform3D:
	var id: int = e["id"]
	var now := Moves.turn(_clock, id)
	if not e.has("held") and e.get("duel", -1) < 0:
		now["ours"] = false
	var pose := Moves.fight(now, id, false, Moves.TAR, "stagger")
	TarFoe.act(_crowd, frame, _clock, id, blink, pose, lit)
	if not now["ours"]:
		var reach := func(p: PackedFloat32Array) -> Vector3: return TarFoe.fist(frame, p)
		Moves.trail(_crowd, now, Moves.pick(Moves.TAR, now["n"], id), reach, Paint.EYE, 0.03, _eye)
		if Moves.lands(now, _delta):
			_all.hear("bite")
			_effects.burst("spark", frame * Vector3(0, 0.3, 0.6), Color(1.0, 0.6, 0.35), 5, 0.02, 0.2, 0.35)
	return frame * Moves.body(pose)
