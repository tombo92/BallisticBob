class_name Battlefield
extends Node3D
## The Rauscher's forts and the fight for them, drawn every frame from
## sim/conquest.gd: shields and guards, shells coming down, ships landing,
## glimmers marching and fighting.

const U := Settlement.U
const FORT := 0.17  ## size of a tower
const KEEP := 0.115
const DOME := {false: 0.2, true: 0.31}  ## radius of the shield, for tower and keep
const ANGRY := Color(1.0, 0.36, 0.46)
const STAY := 9.0  ## seconds a ship waits on the ground before it flies home
const LINE := 3  ## glimmers who fight man to man, the others shoot

var effects := Effects.new()
var _view: FoeView
var _war: Conquest
var _crowd := Crowd.new()
var _folk: Folk
var _clock := 0.0
var _delta := 0.0
var _eye := Vector3.ZERO
var _screen := Basis.IDENTITY
var _state: Array[Dictionary] = []  ## fort id -> what was drawn last, to notice changes
var _landed: Array[Dictionary] = []  ## {at: Transform3D, age}
var _flying := {}  ## ship id -> its pad, to notice the landing
var _next_firework := 0.0
var _newest := -1  ## the last shell whose blast was shown
var _faces := {}  ## glimmer id -> the direction it looks
var _cast := Cast.new()
var _fallen := Fallen.new(effects)


func _init(view: FoeView) -> void:
	_view = view
	_war = view.war
	add_child(_crowd)
	add_child(effects)
	_folk = Folk.new(_crowd)
	for name in ["foe_tower", "keep", "banner"]:
		_crowd.add_kind(name, Creatures.mesh(name), Materials.shaded("solid"), true)
	for name in ["shell", "flame", "bolt"]:
		_crowd.add_kind(name, Creatures.mesh(name), Materials.shaded("solid"), true, false)
	_crowd.add_kind("lander", Houses.part_mesh("lander"), Materials.shaded("solid"), true)
	var dome := SphereMesh.new()
	dome.radius = 1.0
	dome.height = 2.0
	_crowd.add_kind("shield", dome, Materials.shaded("shield"), true, false)
	_crowd.add_signs()
	TarFoe.add_kinds(_crowd)
	for f in _war.forts:
		_state.append(_look(f))


func _look(f: Dictionary) -> Dictionary:
	return {"own": f["own"], "shield": f["shield"], "guards": f["guards"].size(), "flash": 0.0, "raise": float(f["own"]),
		"places": {}}


## After the player was away: what happened meanwhile is not shown again.
func catch_up() -> void:
	for f in _war.forts:
		_state[f["id"]] = _look(f)
	_flying.clear()
	_landed.clear()
	_cast = Cast.new()
	_fallen.clear()


func show_state(delta: float, part: float, eye: Vector3, screen: Basis) -> void:
	_delta = delta
	_clock += delta
	_folk.clock = _clock
	_folk.age = Upgrades.age(_war.eco)
	_eye = eye
	_screen = screen
	_crowd.begin()
	_cast.begin()
	for f in _war.forts:
		_fort(f)
	for shell in _war.shells:
		_shell(shell, part)
	_ships(part)
	_troops(part)
	_celebrate()
	_fallen.show(_crowd, _folk, delta, eye)
	_crowd.finish()
	effects.update(delta)


## Fireworks over the keep once it has fallen.
func _celebrate() -> void:
	_next_firework -= _delta
	if not _war.won() or _next_firework > 0.0:
		return
	_next_firework = randf_range(0.2, 0.5)
	var up := _view.planet.centers[_war.forts[-1]["tile"]]
	var side := Flora.tangent(up).rotated(up, randf() * TAU) * randf_range(0.1, 0.5)
	effects.firework((up + side).normalized() * randf_range(1.3, 1.55))


func _ground(up: Vector3) -> Vector3:
	return up * _view.ground.height_at(up, _view.nearest_tile(up))


## A fort looks at whoever attacks it, else at the player.
func _front(f: Dictionary) -> Vector3:
	for t in _war.troops:
		if t["fort"] == f["id"]:
			return _war.troop_dir(t)
	return _eye.normalized()


func _fort(f: Dictionary) -> void:
	var look := _state[f["id"]]
	var up := _view.planet.centers[f["tile"]]
	var foot := _ground(up)
	var size: float = KEEP if f["keep"] else FORT
	var frame := Flora.stand(up, foot.length(), Flora.tangent(up).rotated(up, f["id"] * 1.3), size)
	look["flash"] = maxf(0.0, look["flash"] - _delta * 3.0)
	if f["shield"] < look["shield"]:
		look["shield"] = f["shield"]
		look["flash"] = 1.0
		if f["shield"] <= 0.0:
			_shatter(up, DOME[f["keep"]])
	while look["guards"] > f["guards"].size():
		_guard_falls(look)
	look["guards"] = f["guards"].size()
	if f["own"] and not look["own"]:
		look["own"] = true
		_captured(foot, up)
	look["raise"] = move_toward(look["raise"], float(f["own"]), _delta * 0.7)
	var glare: float = 1.0 + look["flash"] * 0.8
	var body := Color(glare, glare, glare).lerp(Color(1.5, 2.1, 2.7), look["raise"])
	_crowd.put("keep" if f["keep"] else "foe_tower", frame, body)
	if f["shield"] > 0.0:
		var share: float = 0.45 + 0.55 * f["shield"] / f["full"]
		var tint := ANGRY.lerp(Color(1.6, 1.3, 1.3), look["flash"])
		var wide: float = DOME[f["keep"]] * (1.0 + sin(_clock * 2.0 + f["id"]) * 0.01 + look["flash"] * 0.03)
		_crowd.put("shield", Transform3D(Basis.from_scale(Vector3.ONE * wide), foot), Color(tint, share))
	if look["raise"] > 0.0:
		_flag(f, foot, up, look["raise"])
	else:
		_guards(f, up)
	_bars(f, foot, up)


func _bars(f: Dictionary, foot: Vector3, up: Vector3) -> void:
	if f["own"] or _war.attack_problem(f["id"]) != "":
		return
	var top := foot + up * (0.36 if f["keep"] else 0.31)
	if f["shield"] > 0.0:
		_crowd.bar(top, f["shield"] / f["full"], 0.12, _screen, ANGRY)


func _flag(f: Dictionary, foot: Vector3, up: Vector3, raise: float) -> void:
	var side := Flora.tangent(up).rotated(up, f["id"] * 1.3 + 0.8)
	var at := Flora.stand(up, foot.length() + 0.26 - 0.17 * (1.0 - raise), side, 0.2)
	var wind := Basis(Vector3.UP, sin(_clock * 2.2 + f["id"]) * 0.35)
	_crowd.put("banner", at * Transform3D(wind, Vector3.ZERO))
	for i in mini(f["garrison"], 6):
		var turn := TAU * i / 6.0 + 0.4
		var spot := (up + side.rotated(up, turn) * 0.12).normalized()
		var glad := absf(sin(_clock * 6.0 + i)) * 0.12 * float(raise < 1.0 or fposmod(_clock + i * 1.7, 6.0) < 1.0)
		var frame := Flora.stand(up, _ground(spot).length(), _eye - spot, Settlement.FOLK)
		frame.origin = _ground(spot)
		_folk.put(frame * Transform3D(Basis.IDENTITY, Vector3(0, glad, 0)), "soldier", i, Folk.HANG,
			-2.7 if glad > 0.0 else Folk.HANG)


func _guard_spot(up: Vector3, front: Vector3, i: int) -> Vector3:
	var ahead := (front - up * front.dot(up)).normalized()
	var turn := ((i + 1) / 2) * (0.42 if i % 2 == 0 else -0.42)
	return (up + ahead.rotated(up, turn) * 0.105).normalized()


func _fighters(f: Dictionary) -> int:
	return _war.troops.filter(func(t: Dictionary) -> bool: return t["fort"] == f["id"] and t["fighting"]).size()


## The first of them falls first. So each is known by how many stand behind him.
func _guards(f: Dictionary, up: Vector3) -> void:
	var front := _front(f)
	var foes := mini(_fighters(f), LINE)
	var count: int = f["guards"].size()
	var places: Dictionary = _state[f["id"]]["places"]
	for i in count:
		var mind: Dictionary = places.get_or_add(count - 1 - i,
				{"up": Vector3.ZERO, "goal": Vector3.ZERO, "off": Vector3.ZERO})
		var spot := Cast.glide(mind, _guard_spot(up, front, i), _delta)
		var at := _ground(spot)
		var frame := Flora.stand(spot, at.length() + 0.002, front - spot, U * 0.92)
		mind["frame"] = frame
		var own: float = i * 1.9 + f["id"]
		var blink := _folk.blink(i * 1.9, 0.25)
		var id: int = f["id"] * 7 + i
		if i < foes and not Cast.runs(mind):
			var now := Moves.turn(_clock, id)
			TarFoe.act(_crowd, frame, _clock, own, blink, Moves.fight(now, id, false, Moves.TAR, "stagger"))
			if not now["ours"]:
				var reach := func(p: PackedFloat32Array) -> Vector3: return TarFoe.fist(frame, p)
				Moves.trail(_crowd, now, Moves.pick(Moves.TAR, now["n"], id), reach, Paint.EYE, 0.026, _eye)
		elif foes > 0:
			TarFoe.act(_crowd, frame, _clock, own, blink, Moves.wait(_clock * 1.4, own))
		else:
			var hop := absf(sin(_clock * 2.6 + i * 1.7)) * 0.08
			TarFoe.put(_crowd, frame * Transform3D(Basis.IDENTITY, Vector3(0, hop, 0)), _clock, own, blink)
		_crowd.health(at + spot * 0.095, f["guards"][i] / Conquest.GUARD_HP, _screen, Palette.HURT)


func _guard_falls(look: Dictionary) -> void:
	look["guards"] -= 1
	var mind: Dictionary = look["places"].get(look["guards"], {})
	look["places"].erase(look["guards"])
	if mind.has("frame"):
		_fallen.tar(mind["frame"], look["guards"])


func _shatter(up: Vector3, wide: float) -> void:
	Sfx.play("break")
	_view.shake(0.01)
	var side := Flora.tangent(up)
	for i in 26:
		var out := (side.rotated(up, i * 2.4) * (1.0 - i / 40.0) + up * (i / 26.0)).normalized()
		effects.add("spark", up + out * wide, out * randf_range(0.1, 0.3), ANGRY, 0.07, 0.015, randf_range(0.6, 1.1), 0.25)
	effects.flash(up * 1.1, Color(1.0, 0.7, 0.75), wide * 3.0, 0.4)


func _captured(foot: Vector3, up: Vector3) -> void:
	Sfx.play("win")
	effects.dust(foot, Settlement.DUST, 14, 0.04, 0.2)
	for i in 3:
		effects.confetti(foot + up * (0.12 + i * 0.07))
	effects.firework(foot + up * 0.45)


# --- Shells and ships ---------------------------------------------------------------


func _shell(shell: Dictionary, part: float) -> void:
	var f := _war.forts[shell["fort"]]
	var up := _view.planet.centers[f["tile"]]
	var goal: Vector3 = up * (1.06 if f["shield"] <= 0.0 else 1.0 + DOME[f["keep"]] * 0.9)
	var age: float = shell["age"] + part * Economy.TICK
	var k := clampf((age / Conquest.SHELL_TIME - 0.5) * 2.0, 0.0, 1.0)
	if k <= 0.0:
		return
	var from := _view.home_place()
	var at: Vector3
	if shell["source"] >= 0:
		# From a captured fort: a high arc over the horizon.
		var start := _view.planet.centers[_war.forts[shell["source"]]["tile"]] * 1.3
		at = start.slerp(goal, k) * (1.0 + 0.35 * sin(k * PI))
	else:
		var near: Vector3 = goal + (from - goal).normalized() * 2.2
		at = near.lerp(goal, k * k)
	var spin := Basis(Vector3(0.6, 0.64, 0.48), _clock * 9.0) * Basis.from_scale(Vector3.ONE * 0.15)
	_crowd.put("shell", Transform3D(spin, at))
	_crowd.halo(at, Color(1.0, 0.6, 0.25), 0.13, 1.0, _eye)
	for i in 2:
		effects.add("spark", at, Vector3.ZERO, Color(1.0, 0.55, 0.2), 0.09, 0.015, 0.4)
	if k >= 0.97 and shell["id"] > _newest:
		_newest = shell["id"]
		Sfx.play("boom", 150)
		_view.shake(0.006)
		effects.flash(at, Color(1.0, 0.75, 0.4), 0.42, 0.3)
		effects.burst("spark", at, Color(1.0, 0.65, 0.3), 10, 0.035, 0.36, 0.6)
		if f["shield"] <= 0.0:
			effects.dust(up, Settlement.GLOOM, 10, 0.035, 0.18)
			effects.burst("chip", at, Paint.RAUSCHER, 8, 0.012, 0.35, 0.9)


func _ships(part: float) -> void:
	var here := {}
	for ship in _war.ships:
		here[ship["id"]] = true
		var left: float = (_war.ship_time - ship["age"] - part * Economy.TICK) / _war.ship_time
		var up := _view.planet.centers[ship["pad"]]
		var pad := _ground(up)
		_flying[ship["id"]] = ship["pad"]
		if left > 0.62:
			continue
		var k := clampf(left / 0.62, 0.0, 1.0)
		var above := pad + up * 0.55 * k
		var at := above.lerp(above.lerp(_view.home_place(), 0.5), smoothstep(0.35, 1.0, k))
		var nose := up.slerp(-(_view.home_place() - pad).normalized(), smoothstep(0.45, 0.85, k) * 0.85)
		var frame := Arsenal.ship_frame(at, nose.normalized(), U * 1.25)
		_crowd.put("lander", frame)
		var burn := Basis.from_scale(Vector3.ONE * (0.7 + 0.2 * sin(_clock * 40.0)))
		_crowd.put("flame", frame * Transform3D(burn, Vector3(0, 0.1, 0)))
		_crowd.halo(frame * Vector3(0, -0.2, 0), Color(1.0, 0.6, 0.25), 0.2, 0.9, _eye)
		if k < 0.35 and randf() < _delta * 30.0:
			effects.dust(pad, Settlement.DUST, 2, 0.025, 0.14)
	for id in _flying.keys():
		if not here.has(id):
			var up := _view.planet.centers[_flying[id]]
			_landed.append({"at": Arsenal.ship_frame(_ground(up), up, U * 1.25), "age": 0.0})
			effects.dust(_ground(up), Settlement.DUST, 14, 0.04, 0.2)
			_view.shake(0.006)
			_flying.erase(id)
	for ship in _landed.duplicate():
		ship["age"] += _delta
		var gone := maxf(0.0, ship["age"] - STAY)
		var frame: Transform3D = ship["at"]
		frame.origin += frame.basis.y.normalized() * gone * gone * 0.4
		_crowd.put("lander", frame)
		if gone > 0.0:
			_crowd.put("flame", frame * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)))
		if gone > 2.6:
			_landed.erase(ship)


# --- Glimmers -----------------------------------------------------------------------


func _troops(part: float) -> void:
	var places := {}  ## fort id -> glimmers that already have a place in front of it
	var fights := {}  ## fort id -> those of them who fight
	for t in _war.troops:
		var row: int = places.get(t["fort"], 0)
		places[t["fort"]] = row + 1
		if t["pos"] < 0.0:
			continue
		var turn: int = fights.get(t["fort"], 0)
		if t["fighting"]:
			fights[t["fort"]] = turn + 1
		var f := _war.forts[t["fort"]]
		if t["fighting"] and turn < mini(LINE, f["guards"].size()):
			_duel(t, f, turn)
		else:
			_glimmer(t, row, part)
	for mind in _cast.fallen():
		_fallen.folk(mind["frame"], "soldier", mind["one"]["id"])


func _bar(t: Dictionary, foot: Vector3) -> void:
	_crowd.health(foot * 1.075, t["hp"] / _war.troop_hp, _screen, Palette.HEALTHY)


## Man to man with guard `i` of the fort.
func _duel(t: Dictionary, f: Dictionary, i: int) -> void:
	var fort := _view.planet.centers[f["tile"]]
	var way := _war.troop_dir(t)
	var foe := _guard_spot(fort, _front(f), i)
	var mind := _cast.of("troops", t)
	var out := (way - foe).slide(foe).normalized()
	var up := Cast.glide(mind, (foe + out * Bouts.AHEAD).normalized(), _delta)
	var frame := Flora.stand(up, _ground(up).length() + 0.002, (foe - up).slide(up), Settlement.FOLK * 1.1)
	mind["frame"] = frame
	_bar(t, frame.origin)
	if Cast.runs(mind):
		_folk.put(frame, "soldier", t["id"], -0.9, -2.6, _clock * 16.0)
		return
	var id: int = f["id"] * 7 + i
	var now := Moves.turn(_clock, id)
	var ways := Moves.INK  # all that a blade does without a shield
	_folk.act(frame, "soldier", t["id"], Moves.fight(now, id, true, ways, "stagger"))
	if now["ours"]:
		var tip := func(p: PackedFloat32Array) -> Vector3: return Folk.tip(frame, p)
		Moves.trail(_crowd, now, Moves.pick(ways, now["n"], id), tip, Bouts.STEEL, 0.02, _eye)
	if Moves.lands(now, _delta):
		var at := _ground(foe.slerp(up, 0.4 if now["ours"] else 0.8)) + up * 0.035
		effects.flash(at, Warfront.STAR if now["ours"] else Palette.HURT, 0.12, 0.16)
		effects.burst("spark", at, Warfront.STAR if now["ours"] else Palette.HURT, 6, 0.02, 0.28, 0.3)
		Sfx.play("bite", 180)


func _glimmer(t: Dictionary, row: int, part: float) -> void:
	var own: int = t["id"]
	var way := _war.troop_dir(t, part)
	var fort := _view.planet.centers[_war.forts[t["fort"]]["tile"]]
	var ahead := fort - way
	ahead = (ahead - way * ahead.dot(way)).normalized()
	# They march in a loose bunch and stand in rows when they fight.
	var side := way.cross(ahead) * ((row % 4) - 1.5) * 0.045
	var mind := _cast.of("troops", t)
	var up := Cast.glide(mind, (way + side - ahead * (row / 4) * 0.055).normalized(), _delta)
	var at := _ground(up)
	var now: Vector3 = _faces.get(own, ahead)
	_faces[own] = now.lerp(ahead, 1.0 - exp(-_delta * 9.0)).normalized()
	var frame := Flora.stand(up, at.length() + 0.002, _faces[own], Settlement.FOLK * 1.1)
	mind["frame"] = frame
	_bar(t, frame.origin)
	var step := _clock * 12.0 + own * 2.0
	if not t["fighting"]:
		var pose := Transform3D(Basis(Vector3.BACK, sin(step) * 0.05) * Basis(Vector3.RIGHT, 0.14),
			Vector3(0, absf(cos(step)) * 0.02, 0))
		_folk.put(frame * pose, "soldier", own, -0.75 * sin(step), -1.35, step)
		return
	var beat := fposmod(_clock / Moves.BEAT + own * 0.37, 1.0)
	_folk.act(frame, "soldier", own, Moves.pose("hurl", beat))
	var hand := frame * Vector3(0.05, 0.3, 0.3)
	var goal := _ground(_guard_spot(fort, way, 0)) * 1.025
	var fly := (beat - Moves.HIT) / 0.3
	if fly < 0.0 or fly > 1.0:
		return
	Garde.shot(_crowd, hand, goal, fly, _folk.age, Paint.CRYSTAL, _eye)
	if fly + _delta / Moves.BEAT / 0.3 > 1.0:
		effects.flash(goal, Paint.CRYSTAL, 0.1, 0.2)
		effects.burst("spark", goal, Paint.CRYSTAL, 3, 0.018, 0.18, 0.35)
		Sfx.play("shot", 160)
