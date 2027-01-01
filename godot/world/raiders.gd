class_name Raiders
extends RefCounted
## Inkcaps out on a raid, drawn into the crowd of Warfront: bent over and
## quick, with what they stole over their heads.

var _view: PlanetView
var _crowd: Crowd
var _folk: Folk
var _effects: Effects
var _clock := 0.0
var _seen := {}  ## id -> {at, hp, hurt, out, dying, pose, kind, face, home}


func _init(view: PlanetView, crowd: Crowd, folk: Folk, effects: Effects) -> void:
	_view = view
	_crowd = crowd
	_folk = folk
	_effects = effects


## Where raider `id` is drawn, as a unit vector, or ZERO if he is not.
func foe_at(id: int) -> Vector3:
	return (_seen[id]["at"] as Vector3).normalized() if _seen.has(id) else Vector3.ZERO


func show(part: float, delta: float, screen: Basis, eye: Vector3) -> void:
	_clock += delta
	var here := {}
	var crowded := {}  ## "house:tile" -> who stand there already
	for e in _view.level.combat.enemies:
		if not e.has("ink"):
			continue
		here[e["id"]] = true
		if not _seen.has(e["id"]):
			_seen[e["id"]] = {"at": Vector3.ZERO, "hp": e["hp"], "hurt": 0.0, "out": 0.0, "dying": 0.0, "kind": e["ink"],
				"face": Vector3.ZERO, "home": false}
		var mind: Dictionary = _seen[e["id"]]
		var up := _place(e, mind, crowded, part, delta)
		mind["hurt"] = 0.35 if e["hp"] < mind["hp"] else maxf(0.0, mind["hurt"] - delta)
		mind["hp"] = e["hp"]
		if _view.knows(e["tile"]) or not mind.has("pose"):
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
			_melt(mind["at"])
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
	var blow := 0.0
	if fights and e.get("duel", 0) >= 0:
		blow = Garde.blow(fposmod(_clock / Warfront.BLOW + own * 0.3, 1.0))
	var lean := Basis(Vector3.RIGHT, 0.2 + blow * 0.3)
	var pose := frame * Transform3D(lean, Vector3(0, absf(sin(step)) * 0.02, blow * 0.25))
	var loaded: bool = e.has("loot")
	var left := Folk.CARRY if loaded else -sin(step) * 0.7
	var right := sin(step) * 0.7
	if loaded:
		right = Folk.CARRY
	elif fights:
		right = -1.6 - blow * 1.2
	var hurt: float = mind["hurt"]
	var glare := 1.0 + hurt * 4.0
	Inkcaps.put(_crowd, pose, e["ink"], _folk.blink(own * 1.9, Glimmer.EYES), left, right, step,
			Color(glare, glare, glare))
	if loaded:
		_crowd.put("ink_loot", pose)
	_crowd.halo(pose * Vector3(0, 0.3, 0.1), Inkcaps.GLOW, 0.045, 0.6, eye)
	mind["pose"] = pose
	# He goes in at his own door and does not melt.
	mind["home"] = e.get("done", false) and (e["tile"] == e["home"] or _view.planet.are_neighbours(e["tile"], e["home"]))
	var whole: float = Combat.ENEMY_HP * (Combat.HEAVY["hp"] if e["heavy"] else 1.0)
	if e["hp"] < whole:
		_crowd.bar(frame * Vector3(0, 0.85, 0), e["hp"] / whole, 0.05, screen, Palette.HURT)


func _melt(at: Vector3) -> void:
	Sfx.play("zap", 60)
	var heart := at + at.normalized() * 0.03
	_effects.burst("chip", heart, Inkcaps.INK, 14, 0.012, 0.3, 0.9)
	_effects.burst("spark", heart, Inkcaps.GLOW, 5, 0.025, 0.2, 0.5)
