class_name Raiders
extends RefCounted
## Inkcaps out on a raid, drawn into the crowd of Warfront: bent over and
## quick, with what they stole over their heads.

var _view: PlanetView
var _crowd: Crowd
var _folk: Folk
var _effects: Effects
var _fallen: Fallen
var _clock := 0.0
var _seen := {}  ## id -> {at, hp, hurt, out, dying, pose, kind, face, home}


func _init(view: PlanetView, crowd: Crowd, folk: Folk, effects: Effects, fallen: Fallen) -> void:
	_view = view
	_crowd = crowd
	_folk = folk
	_effects = effects
	_fallen = fallen


## Where raider `id` is drawn, as a unit vector, or ZERO if he is not.
func foe_at(id: int) -> Vector3:
	return (_seen[id]["at"] as Vector3).normalized() if _seen.has(id) else Vector3.ZERO


func show(part: float, clock: float, delta: float, screen: Basis, eye: Vector3) -> void:
	_clock = clock
	var here := {}
	var crowded := {}  ## "house:tile" -> who stand there already
	for e in _view.level.combat.enemies:
		if not e.has("ink"):
			continue
		here[e["id"]] = true
		if not _seen.has(e["id"]):
			_seen[e["id"]] = {"at": Vector3.ZERO, "hp": e["hp"], "hurt": 0.0, "out": 0.0, "dying": 0.0, "known": true,
				"kind": e["ink"], "face": Vector3.ZERO, "home": false}
		var mind: Dictionary = _seen[e["id"]]
		var up := _place(e, mind, crowded, part, delta)
		mind["hurt"] = 0.35 if e["hp"] < mind["hp"] else maxf(0.0, mind["hurt"] - delta)
		mind["hp"] = e["hp"]
		mind["known"] = _view.knows(e["tile"])
		if mind["known"] or not mind.has("pose"):
			_draw(e, mind, up, delta, screen, eye)
	for id: int in _seen.keys():
		if here.has(id):
			continue
		var mind: Dictionary = _seen[id]
		mind["dying"] += delta
		if mind["dying"] < Settlement.BOLT_TIME and not mind["home"]:
			Inkcaps.put(_crowd, mind["pose"], mind["kind"], Transform3D.IDENTITY, -2.0, -2.0)
			continue
		if not mind["home"]:
			if mind["known"]:
				_fallen.ink(mind["frame"], id, mind["kind"])
		_seen.erase(id)


func _place(e: Dictionary, mind: Dictionary, crowded: Dictionary, part: float, delta: float) -> Vector3:
	var planet := _view.planet
	var up: Vector3 = _view.level.combat.enemy_dir(e)
	if e["next"] != -1 and not e["phase"] == Combat.Phase.LANDING:
		# Between two steps of the simulation he walks on.
		var more := part * Economy.TICK * Combat.ENEMY_SPEED
		up = planet.centers[e["tile"]].slerp(planet.centers[e["next"]], minf(1.0, e["step"] + more)).normalized()
	if e["phase"] == Combat.Phase.ATTACKING and e["target"] >= 0 and mind["at"] != Vector3.ZERO:
		var key := Vector2i(e["target"], e["tile"])
		var place: int = crowded.get(key, 0)
		crowded[key] = place + 1
		var house := _view.eco.sites.spot(_view.eco.buildings[e["target"]]["tile"])
		var goal := Bouts.stand_by(house, up, place, e.get("duel", 0) >= 0)
		up = (mind["at"] as Vector3).normalized().slerp(goal, 1.0 - exp(-5.0 * delta)).normalized()
	return up


func _draw(e: Dictionary, mind: Dictionary, up: Vector3, delta: float, screen: Basis, eye: Vector3) -> void:
	var own: float = e["id"] % 97
	var fights: bool = e["phase"] == Combat.Phase.ATTACKING and e["target"] >= 0
	var ahead := Vector3.ZERO
	if fights:
		ahead = _view.eco.sites.spot(_view.eco.buildings[e["target"]]["tile"]) - up
	elif e.has("held"):
		ahead = _view.warfront.rival_of(e["id"], up)
	elif e["next"] != -1:
		ahead = _view.planet.centers[e["next"]] - _view.planet.centers[e["tile"]]
	if ahead == Vector3.ZERO:
		ahead = mind["face"] if mind["face"] != Vector3.ZERO else Flora.tangent(up)
	mind["face"] = ahead if mind["face"] == Vector3.ZERO else (mind["face"] as Vector3).lerp(ahead, minf(1.0, delta * 8.0))
	mind["out"] = minf(1.0, mind["out"] + delta * 1.8)
	mind["at"] = up * _view.ground.height_at(up, _view.nearest_tile(up))
	var size := Settlement.FOLK * (1.45 if e["heavy"] else 1.2) * maxf(0.01, smoothstep(0.0, 1.0, mind["out"]))
	var frame := Flora.stand(up, (mind["at"] as Vector3).length() + 0.002, (mind["face"] as Vector3).slide(up), size)
	var step := _clock * 15.0 + own if e["next"] != -1 and not fights else 0.0
	mind["frame"] = frame
	# He goes in at his own door and does not melt.
	mind["home"] = e.get("done", false) and (e["tile"] == e["home"] or _view.planet.are_neighbours(e["tile"], e["home"]))
	_crowd.health(frame * Vector3(0, 0.85, 0), Fizzers.strength(e), screen, Palette.HURT)
	var glare: float = 1.0 + mind["hurt"] * 4.0
	if (fights and e.get("duel", 0) >= 0) or e.has("held"):
		_strikes(e, mind, frame, glare, delta, eye)
		return
	var pose := frame * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, absf(sin(step)) * 0.02, 0))
	var loaded: bool = e.has("loot")
	var left := Folk.CARRY if loaded else -sin(step) * 0.7
	var right := sin(step) * 0.7
	if loaded:
		right = Folk.CARRY
	elif fights:
		right = -1.6
	Inkcaps.put(_crowd, pose, e["ink"], _folk.blink(own * 1.9, Glimmer.EYES), left, right, step,
			Color(glare, glare, glare))
	if loaded:
		_crowd.put("ink_loot", pose)
	_crowd.halo(pose * Vector3(0, 0.3, 0.1), Inkcaps.GLOW, 0.045, 0.6, eye)
	mind["pose"] = pose


## Blow for blow with a warrior, or against a wall.
func _strikes(e: Dictionary, mind: Dictionary, frame: Transform3D, glare: float, delta: float, eye: Vector3) -> void:
	var now := Moves.turn(_clock, e["id"])
	if not e.has("held") and e.get("duel", -1) < 0:
		now["ours"] = false
	var pose := Moves.fight(now, e["id"], false, Moves.INK, "block" if e["ink"] == "shield" else "stagger")
	Inkcaps.act(_crowd, frame, e["ink"], _folk.blink(e["id"] * 1.9, Glimmer.EYES), pose, Color(glare, glare, glare))
	mind["pose"] = frame * Moves.body(pose)
	if e.has("loot"):
		_crowd.put("ink_loot", mind["pose"])
	if now["ours"]:
		return
	var tip := func(p: PackedFloat32Array) -> Vector3: return Folk.tip(frame, p)
	Moves.trail(_crowd, now, Moves.pick(Moves.INK, now["n"], e["id"]), tip, Inkcaps.GLOW, 0.018, eye)
	if Moves.lands(now, delta):
		Sfx.play("bite", 180)
