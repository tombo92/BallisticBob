class_name Patrols
extends RefCounted
## Single warriors who go out into the fog and look round. A patrol walks to
## where it was sent, goes on from there to what is still unknown close by, and
## comes home by itself. Whoever finds a camp turns back at once to tell. Camps
## that are known already it walks around, or sneaks past where there is no other
## way. Fizzers on the way are fought, and some patrols are
## never seen again.
##
## Same rules as Economy: fixed tick, no randomness.

const SIGHT := 3  ## tiles a patrol sees around itself
const PACE := 1.0  ## tiles per second
const MOST := 2  ## patrols out at the same time
const LEGS := 2  ## places it goes on to after the first
const LEG := 6  ## tiles to such a place at most
const DANGER := 2  ## tiles around a camp where no patrol sets foot

## {id, man, path, pos, before, legs, home, foe, knew}; `knew`: camps known when it left
var out: Array[Dictionary] = []
var lost := 0  ## patrols that fell
var back := 0  ## patrols that came home
var _eco: Economy
var _next_id := 0


func _init(eco: Economy) -> void:
	_eco = eco


## Why no patrol can go now, or "".
func problem() -> String:
	if out.size() >= MOST:
		return "patrols out"
	return "" if _ready() > 0 else "no scouts"


func _ready() -> int:
	var n := _eco.garrison.home.size() if _eco.garrison != null else 0
	return n + (_eco.army.at_home() if _eco.army != null else 0)


## Sends somebody to `goal`, or as close to it as there is a way. "" or the problem.
func send(goal: int) -> String:
	var why := problem()
	if why != "":
		return why
	var path := _way(_eco.capsule()["tile"], goal)
	if path.size() < 2:
		return "no way there"
	out.append({"id": _next_id, "man": _call_up(), "path": path, "pos": 0.0, "before": 0.0, "legs": LEGS,
		"home": false, "foe": -1, "knew": _camps().map(func(c: Dictionary) -> int: return c["id"])})
	_next_id += 1
	return ""


## A guard of the lowest rank, else one of the attackers.
func _call_up() -> Dictionary:
	if _eco.garrison != null and not _eco.garrison.home.is_empty():
		var men := _eco.garrison.home
		var best := 0
		for i in men.size():
			if men[i]["rank"] < men[best]["rank"]:
				best = i
		var man: Dictionary = men[best]
		men.remove_at(best)
		return man
	for kind: String in _eco.army.pool:
		if _eco.army.pool[kind] > 0:
			_eco.army.pool[kind] -= 1
			return {"hp": Army.HP, "rank": 0, "kind": kind}
	return {}


func recall(id: int) -> void:
	for p in out:
		if p["id"] == id and not p["home"]:
			_turn_home(p)


## The patrol is beaten.
func fall(p: Dictionary) -> void:
	out.erase(p)
	lost += 1


func dir_of(p: Dictionary, part := 1.0) -> Vector3:
	var path: PackedInt32Array = p["path"]
	if path.size() < 2:
		return _eco.planet.centers[path[0]]
	var pos := clampf(lerpf(p["before"], p["pos"], part), 0.0, path.size() - 1.0)
	var i := mini(int(pos), path.size() - 2)
	return _eco.planet.centers[path[i]].slerp(_eco.planet.centers[path[i + 1]], pos - i).normalized()


## Call before Sight.tick().
func tick() -> void:
	for p in out.duplicate():
		p["before"] = p["pos"]
		if p["foe"] != -1:
			continue  # fights, see Skirmish
		var step := int(p["pos"])
		p["pos"] = minf(p["pos"] + PACE * Economy.TICK * _eco.vigor, p["path"].size() - 1.0)
		if int(p["pos"]) == step and p["pos"] < p["path"].size() - 1.0:
			continue
		var here: int = p["path"][int(p["pos"])]
		_eco.sight.look(here, SIGHT)
		if p["home"]:
			if p["pos"] >= p["path"].size() - 1.0:
				_arrive(p)
		elif _has_found_a_camp(p, here):
			_turn_home(p)
		elif p["pos"] >= p["path"].size() - 1.0:
			_go_on(p, here)


func _go_on(p: Dictionary, here: int) -> void:
	p["legs"] -= 1
	var steps := _steps(here)
	var next := -1
	if p["legs"] >= 0:
		for t: int in steps:  # in the order of their distance
			if steps[t][1] > LEG:
				break
			if not _eco.sight.knows(t):
				next = t
				break
	if next == -1:
		_turn_home(p)
	else:
		_walk(p, _way(here, next))


func _turn_home(p: Dictionary) -> void:
	p["home"] = true
	_walk(p, _eco.planet.way(p["path"][roundi(p["pos"])], _eco.capsule()["tile"]))


func _walk(p: Dictionary, path: PackedInt32Array) -> void:
	p["path"] = path
	p["pos"] = 0.0
	p["before"] = 0.0


func _arrive(p: Dictionary) -> void:
	out.erase(p)
	back += 1
	var man: Dictionary = p["man"]
	if man.has("kind"):
		_eco.army.pool[man["kind"]] += 1
	else:
		_eco.garrison.home.append(man)


## Camps the village knows and has to fear.
func _camps() -> Array:
	if _eco.army == null:
		return []
	return _eco.army.camps.filter(func(c: Dictionary) -> bool:
		return not c["razed"] and _eco.sight.knows(c["tile"]) and not (c.has("ink") and _eco.ink.peace))


func _has_found_a_camp(p: Dictionary, tile: int) -> bool:
	var near := _eco.planet.tiles_within(tile, SIGHT)
	return _camps().any(func(c: Dictionary) -> bool: return c["tile"] in near and not c["id"] in p["knew"])


## Tile -> [the one before it, steps] for all that can be walked to from `from`
## without coming too close to a known camp, unless it is `bold`; the nearest first.
func _steps(from: int, bold := false) -> Dictionary:
	var shut := {}
	for camp: Dictionary in [] if bold else _camps():
		for t in _eco.planet.tiles_within(camp["tile"], DANGER):
			shut[t] = true
	var steps := {from: [-1, 0]}
	var queue := [from]
	var head := 0
	while head < queue.size():
		var t: int = queue[head]
		head += 1
		for n in _eco.planet.neighbours[t]:
			if not steps.has(n) and not shut.has(n) and _eco.planet.is_walkable(n):
				steps[n] = [t, steps[t][1] + 1]
				queue.append(n)
	return steps


## The way to `goal`, or to the place closest to it that can be reached.
func _way(from: int, goal: int) -> PackedInt32Array:
	var steps := _steps(from)
	var end := _closest(steps, goal)
	if not goal in _eco.planet.tiles_within(end, SIGHT):
		steps = _steps(from, true)
		end = _closest(steps, goal)
	var path := PackedInt32Array()
	while end != -1:
		path.append(end)
		end = steps[end][0]
	path.reverse()
	return path


func _closest(steps: Dictionary, goal: int) -> int:
	var end: int = steps.keys()[0]
	for t: int in steps:
		if _eco.planet.centers[t].distance_to(_eco.planet.centers[goal]) \
				< _eco.planet.centers[end].distance_to(_eco.planet.centers[goal]) - 1e-6:
			end = t
	return end


func state_hash() -> int:
	return str([out.map(func(p: Dictionary) -> Array: return [p["id"], snappedf(p["pos"], 0.001), p["path"], p["man"]]),
		lost, back]).hash()
