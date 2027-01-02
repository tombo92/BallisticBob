class_name Skirmish
extends RefCounted
## What happens when Glimmers and Fizzers meet on the way. Warriors stop and
## fight, one against one, and a squad on the march as well. Carriers and
## builders have no weapon: whoever hurries past gets away, whoever stays too
## close falls. A free Glimmer takes over the work.
##
## Same rules as Economy: fixed tick, no randomness.

const TOUCH := 0.55  ## tiles between two who meet
const SQUAD_TOUCH := 0.9
const CAUGHT := 0.8  ## seconds next to a Fizzer until a carrier or builder falls
const FULL := 30.0  ## seconds before the same Fizzer catches another
const SQUAD_FRONT := 3  ## of a squad who strike at once
const BLOW := 0.5  ## damage per second of each of them
const FEWEST := {"carrier": 6, "builder": 1}  ## the last ones always get away
const REMEMBER := 8  ## casualties kept for the view

var slain := 0  ## Glimmers who fell on the way
var casualties: Array[Dictionary] = []  ## the last of them: {id, dir, kind, from}; `from` is
## where the foe stood, `kind` what he was, "" in a squad (the view sees it there)

var _eco: Economy
var _combat: Combat
var _army: Army
var _tile := 0.0  ## how far two tiles are apart
var _close := {}  ## who ("p<carrier>", "b<building>") -> seconds next to a Fizzer


func _init(combat: Combat, army: Army) -> void:
	_combat = combat
	_eco = combat.eco
	_army = army
	_tile = _eco.planet.centers[0].distance_to(_eco.planet.centers[_eco.planet.neighbours[0][0]])


## Call right after Combat.tick().
func tick() -> void:
	for e in _combat.enemies:
		e.erase("held")
	if _eco.garrison != null:
		for w in _eco.garrison.walkers.duplicate():
			_meet_warrior(w)
	if _army != null:
		for squad in _army.squads.duplicate():
			_meet_squad(squad)
	if _eco.patrols != null:
		for p in _eco.patrols.out.duplicate():
			_meet_patrol(p)
	if Crew.manned(_eco):
		_meet_workers()


## The nearest Fizzer on its way within `reach` tiles of `dir` whom nobody holds up, or {}.
func _foe(dir: Vector3, reach: float) -> Dictionary:
	var best := {}
	var near := reach * _tile
	for e in _combat.enemies:
		if e["phase"] != Combat.Phase.WALKING or e.has("held") or _at_peace(e):
			continue
		var gap := dir.distance_to(_combat.enemy_dir(e))
		if gap < near:
			near = gap
			best = e
	return best


## Inkcaps on their way home after a pact.
func _at_peace(e: Dictionary) -> bool:
	return e.has("ink") and _eco.ink.peace


static func _force(e: Dictionary) -> float:
	return Combat.ENEMY_DPS * (Combat.HEAVY["dps"] if e["heavy"] else 1.0) * e.get("might", 1.0)


func _meet_warrior(w: Dictionary) -> void:
	var dir := _eco.garrison.walker_dir(w)
	var foe := _foe(dir, TOUCH)
	w["foe"] = foe.get("id", -1)
	if foe.is_empty():
		return
	foe["held"] = true
	var man: Dictionary = w["man"]
	man["hp"] -= _force(foe) / _eco.garrison.toughness * Economy.TICK
	_combat._wound(foe, Garrison.STRIKE * Garrison.RANKS[man["rank"]] * Economy.TICK)
	if man["hp"] <= 0.0:
		_eco.garrison.walkers.erase(w)
		_mourn(dir, "guard", foe)


func _meet_squad(squad: Dictionary) -> void:
	var dir := _army.squad_dir(squad)
	# At the walls of a camp they have their hands full.
	var foe := _foe(dir, SQUAD_TOUCH) if not squad["fighting"] and squad["pos"] > 0.0 else {}
	squad["foe"] = foe.get("id", -1)
	if foe.is_empty():
		return
	foe["held"] = true
	var units: Array = squad["units"]
	units[0]["hp"] -= _force(foe) / _army.toughness * Economy.TICK
	_combat._wound(foe, mini(units.size(), SQUAD_FRONT) * BLOW * Economy.TICK)
	if units[0]["hp"] <= 0.0:
		units.remove_at(0)
		_mourn(dir, "", foe)
		if units.is_empty():
			_army._disband(squad, true)


func _meet_patrol(p: Dictionary) -> void:
	var dir := _eco.patrols.dir_of(p)
	var foe := _foe(dir, TOUCH) if p["pos"] > 0.0 else {}
	p["foe"] = foe.get("id", -1)
	if foe.is_empty():
		return
	foe["held"] = true
	var man: Dictionary = p["man"]
	man["hp"] -= _force(foe) * Economy.TICK
	_combat._wound(foe, Garrison.STRIKE * Garrison.RANKS[man["rank"]] * Economy.TICK)
	if man["hp"] <= 0.0:
		_eco.patrols.fall(p)
		_mourn(dir, man.get("kind", "guard"), foe)


func _meet_workers() -> void:
	var still := {}
	if _combat.enemies.is_empty():
		_close = still
		return
	for p in _eco.porters.duplicate():
		if Porters.is_home(_eco, p) and p["pos"] >= p["route"].size() - 1:
			continue  # safe at the ship
		if _caught("p%d" % p["id"], _along(p["route"], p["pos"]), "carrier", still):
			_drop_load(p)
			_eco.porters.erase(p)
	for w in _eco.builders.duplicate():
		if _caught("b%d" % w["building"], _along(w["route"], w["pos"]), "builder", still):
			_eco.builders.erase(w)
	_close = still


func _along(path: PackedInt32Array, pos: float) -> Vector3:
	var at := clampf(pos, 0.0, path.size() - 1.0)
	var i := mini(int(at), path.size() - 2)
	if path.size() == 1:
		return _eco.planet.centers[path[0]]
	return _eco.planet.centers[path[i]].slerp(_eco.planet.centers[path[i + 1]], at - i).normalized()


## Whether the worker `who` at `dir` has been next to a Fizzer for too long.
func _caught(who: String, dir: Vector3, role: String, still: Dictionary) -> bool:
	var foe := _foe(dir, TOUCH)
	if foe.is_empty() or Inkfolk.strays(foe) or _eco.time < foe.get("full", -INF):
		return false
	still[who] = _close.get(who, 0.0) + Economy.TICK
	var people := _eco.people
	if still[who] < CAUGHT or (people.free == 0 and people.crew[role] <= FEWEST[role]):
		return false
	still.erase(who)
	foe["full"] = _eco.time + FULL
	if people.free > 0:
		people.hand_over(1)  # somebody free steps in
	else:
		people.crew[role] -= 1
	_mourn(dir, role, foe)
	return true


## What the carrier had in hand lies at the nearest flag on its way, or else at the ship.
func _drop_load(p: Dictionary) -> void:
	if p["ware"] == -1:
		return
	var flag: int = _eco.capsule()["flag"]
	var near := INF
	for i in p["route"].size():
		if _eco.flags.has(p["route"][i]) and absf(i - p["pos"]) < near:
			near = absf(i - p["pos"])
			flag = p["route"][i]
	_eco.wares[p["ware"]].merge({"carried": false, "flag": flag, "since": _eco.time}, true)
	_eco.flags[flag].append(p["ware"])
	p["ware"] = -1


func _mourn(dir: Vector3, kind := "", foe := {}) -> void:
	slain += 1
	casualties.append({"id": slain, "dir": dir, "kind": kind,
		"from": dir if foe.is_empty() else _combat.enemy_dir(foe)})
	if casualties.size() > REMEMBER:
		casualties.pop_front()


func state_hash() -> int:
	return str([slain, _close]).hash()
