class_name Conquest
extends RefCounted
## The war on the Rauscher's own planet. Their forts are taken one after the
## other: cannons at home break the shield of the fort the player tapped, then
## landing ships bring glimmers who fight the guards. A fort that fell flies
## Bob's flag, fires at the next one and makes the attacks on Bob weaker. The
## level is won with the keep.
##
## Cannons use up stone and shipyards planks, so the settlement has to keep
## working meanwhile. Same rules as Economy: fixed tick, no randomness.

const SHELL_TIME := 2.4  ## seconds a shell flies to the other planet
const SHELL_COOLDOWN := 4.0
const FORT_COOLDOWN := 5.0  ## captured forts fire too, slower and for free
const SHIP_TIME := 5.0
const PLANK_TIME := 4.0  ## seconds the shipyard works on one plank
const SHIP_PLANKS := 3
const SHIPS_PER_YARD := 2  ## then it waits for the player
const CREW := 3
const WALK_SPEED := 0.8  ## tiles per second
const TROOP_HP := 3.0
const TROOP_DPS := 0.5
const GUARD_HP := 3.0
const GUARD_DPS := 0.35
const FORT_GAP := 4  ## tiles between a fort and the next

var eco: Economy
var combat: Combat
var planet: Planet
var crew := CREW
var troop_hp := TROOP_HP
var shell_power := 1.0  ## points of a shield one shell takes
var shell_wait := SHELL_COOLDOWN  ## seconds a cannon loads
var charge := 1.0  ## how much faster cannons load with power from a reactor (sim/power.gd)
var ship_time := SHIP_TIME  ## seconds a ship flies
var walk_speed := WALK_SPEED
var forts: Array[Dictionary] = []  ## {id, tile, after, keep, shield, hard, full, guards, own, garrison, wait, hit_at}
var target := -1  ## the fort the cannons fire at
var limit := 99  ## no further tower can be attacked once this many are taken
var shells: Array[Dictionary] = []  ## {id, from (building, or -1), source (fort, or -1), fort, age}
var ships: Array[Dictionary] = []  ## {id, from, fort, pad, age}
var troops: Array[Dictionary] = []  ## {id, fort, path, pos, before, hp, fighting}

var _next_id := 0


func _init(economy: Economy, home_combat: Combat, data: Dictionary) -> void:
	eco = economy
	combat = home_combat
	planet = Planet.new(int(data["frequency"]), int(data["seed"]))
	for spec in data["forts"]:
		var after: Array = spec.get("after", []).map(func(n: float) -> int: return int(n))
		var guards: Array[float] = []
		for _i in int(spec["guards"]):
			guards.append(GUARD_HP)
		forts.append({
			"id": forts.size(), "tile": _site(after), "after": after, "keep": bool(spec.get("keep", false)),
			"shield": float(spec["shield"]), "hard": bool(spec.get("hard", false)),
			"full": float(spec["shield"]), "guards": guards,
			"own": false, "garrison": 0, "wait": 0.0, "hit_at": -INF,
		})


## Where the next fort stands: a few tiles from the one before it, as far from
## all others as possible.
func _site(after: Array) -> int:
	var near := planet.tile_count() / 2
	var options := range(planet.tile_count())
	if not after.is_empty():
		near = forts[after[0]]["tile"]
		var inner := planet.tiles_within(near, FORT_GAP - 1)
		options = Array(planet.tiles_within(near, FORT_GAP)).filter(func(t: int) -> bool: return not t in inner)
		options.sort()
	var best := -1
	var best_room := -1.0
	for t in options:
		if not planet.is_buildable(t):
			continue
		if after.is_empty():
			if absf(planet.centers[t].y) < 0.3:
				return t
			continue
		var room := INF
		for f in forts:
			room = minf(room, planet.centers[f["tile"]].distance_to(planet.centers[t]))
		if room > best_room + 1e-6 and not _way(near, t).is_empty():
			best_room = room
			best = t
	return best if best != -1 else near


# --- Commands ---------------------------------------------------------------------


## Why the player cannot attack `fort` yet, or "".
func attack_problem(fort: int) -> String:
	var f := forts[fort]
	if f["own"]:
		return "already yours"
	if captured() >= limit:
		return "not yet"
	if not f["after"].is_empty() and not f["after"].any(func(n: int) -> bool: return forts[n]["own"]):
		return "fort before it"
	return ""


func aim(fort: int) -> String:
	var problem := attack_problem(fort)
	if problem == "":
		target = fort
	return problem


## Why nobody can land at `fort` right now, or "".
func landing_problem(fort: int) -> String:
	var problem := attack_problem(fort)
	if problem == "" and forts[fort]["shield"] > 0.0:
		problem = "shield up"
	if problem == "" and force_for(fort) == 0:
		problem = "no ship"
	return problem


## How many glimmers would go: the crews of all ships that are ready, and
## whoever holds a fort next to it.
func force_for(fort: int) -> int:
	var n := ready_ships() * crew
	for near in forts[fort]["after"]:
		n += forts[near]["garrison"]
	return n


func land(fort: int) -> String:
	var problem := landing_problem(fort)
	if problem != "":
		return problem
	target = fort
	for b in _yards():
		for i in int(b.get("ships", 0)):
			ships.append({"id": _next_id, "from": b["id"], "fort": fort, "pad": _pad(fort, ships.size()), "age": -0.5 * i})
			_next_id += 1
		b["ships"] = 0
	for near in forts[fort]["after"]:
		var f := forts[near]
		for i in f["garrison"]:
			_send(f["tile"], fort, -0.4 * i)
		f["garrison"] = 0
	return ""


# --- Read-outs ---------------------------------------------------------------------


func ready_ships() -> int:
	var n := 0
	for b in _yards():
		n += int(b.get("ships", 0))
	return n


## The Rauscher learn that Bob is coming: `count` more guards for the next fort.
func warn_next_fort(count: int) -> void:
	var next := next_fort()
	for _i in (count if next != -1 else 0):
		forts[next]["guards"].append(GUARD_HP)


func captured() -> int:
	return forts.filter(func(f: Dictionary) -> bool: return f["own"]).size()


func won() -> bool:
	return forts.any(func(f: Dictionary) -> bool: return f["keep"] and f["own"])


## Whether only shells from cannons with power break the shield of `fort`.
func needs_power(fort: int) -> bool:
	return forts[fort]["hard"] and forts[fort]["shield"] > 0.0


## The fort on `tile`, or -1.
func fort_at(tile: int) -> int:
	for f in forts:
		if f["tile"] == tile or planet.are_neighbours(f["tile"], tile):
			return f["id"]
	return -1


## The first fort that can be attacked, or -1.
func next_fort() -> int:
	for f in forts:
		if attack_problem(f["id"]) == "":
			return f["id"]
	return -1


func cannons() -> Array:
	return _active("cannon")


func on_the_way(fort: int) -> int:
	var n := troops.filter(func(t: Dictionary) -> bool: return t["fort"] == fort).size()
	return n + ships.filter(func(s: Dictionary) -> bool: return s["fort"] == fort).size() * crew


## Where a glimmer stands, as a unit vector; `part` (0..1) blends from the
## step before to this one.
func troop_dir(t: Dictionary, part := 1.0) -> Vector3:
	var path: PackedInt32Array = t["path"]
	var pos := clampf(lerpf(t["before"], t["pos"], part), 0.0, path.size() - 1.0)
	var i := mini(int(pos), path.size() - 2)
	return planet.centers[path[i]].slerp(planet.centers[path[i + 1]], pos - i).normalized()


# --- Simulation ----------------------------------------------------------------------


## Call right after Combat.tick().
func tick() -> void:
	if eco.lost or won():
		return
	_update_yards()
	_update_cannons()
	_update_shells()
	_update_ships()
	for t in troops:
		_walk(t)
	for f in forts:
		if not f["own"]:
			_fight(f)
	combat.weaker = captured()


func _active(type: String) -> Array:
	return eco.buildings.filter(func(b: Dictionary) -> bool:
		return b["type"] == type and b["state"] == Economy.State.ACTIVE and Craft.is_manned(eco, b))


func _yards() -> Array:
	return _active("shipyard")


func _update_yards() -> void:
	for b in _yards():
		if b.get("ships", 0) >= SHIPS_PER_YARD:
			continue
		if b["timer"] == 0.0 and not _use_input(b):
			continue
		b["timer"] += Economy.TICK
		if b["timer"] >= PLANK_TIME - 1e-6:
			var last: bool = b["produced"] % SHIP_PLANKS == SHIP_PLANKS - 1
			if last and eco.people != null and not eco.people.enlist(crew):
				b["timer"] = PLANK_TIME  # finished, but nobody is there to fly it
				continue
			b["timer"] = 0.0
			b["produced"] += 1
			if b["produced"] % SHIP_PLANKS == 0:
				b["ships"] = b.get("ships", 0) + 1


## True while shells still do something: the last guard hides from them.
func worth_firing() -> bool:
	if target == -1 or attack_problem(target) != "":
		return false
	var f := forts[target]
	if needs_power(target) and charge <= 1.0:
		return false
	var coming := shells.filter(func(s: Dictionary) -> bool: return s["fort"] == target).size()
	return f["shield"] > coming or (f["shield"] <= 0.0 and f["guards"].size() > 1 and coming == 0)


func _update_cannons() -> void:
	for b in cannons():
		b["timer"] = maxf(0.0, b["timer"] - Economy.TICK * charge)
		if b["timer"] == 0.0 and worth_firing() and _use_input(b):
			b["timer"] = shell_wait
			b["produced"] += 1
			_fire(b["id"], -1, 0.0)
	for f in forts:
		f["wait"] = maxf(0.0, f["wait"] - Economy.TICK)
		if f["own"] and f["wait"] == 0.0 and worth_firing() and f["id"] in forts[target]["after"] \
				and not needs_power(target):
			f["wait"] = FORT_COOLDOWN
			_fire(-1, f["id"], SHELL_TIME * 0.5)


func _fire(from: int, source: int, age: float) -> void:
	shells.append({"id": _next_id, "from": from, "source": source, "fort": target, "age": age})
	_next_id += 1


func _update_shells() -> void:
	for s in shells.duplicate():
		s["age"] += Economy.TICK
		if s["age"] < SHELL_TIME:
			continue
		shells.erase(s)
		var f := forts[s["fort"]]
		if f["own"]:
			continue
		f["hit_at"] = eco.time
		if f["shield"] > 0.0:
			f["shield"] = maxf(0.0, f["shield"] - shell_power)
		elif f["guards"].size() > 1:
			_hurt_guard(f, 1.0)


func _update_ships() -> void:
	for s in ships.duplicate():
		s["age"] += Economy.TICK
		if s["age"] >= ship_time:
			ships.erase(s)
			for i in crew:
				_send(s["pad"], s["fort"], -0.5 * i)


## A free tile two steps from the fort, on the side away from the other forts;
## another one for each ship.
func _pad(fort: int, n: int) -> int:
	var middle: int = forts[fort]["tile"]
	var ring := Array(planet.tiles_within(middle, 2)).filter(func(t: int) -> bool:
		return planet.is_walkable(t) and planet.tile_path(middle, t).size() == 3)
	if ring.is_empty():
		return planet.neighbours[middle][0]
	var danger := Vector3.ZERO
	for f in forts:
		if f["id"] != fort:
			danger += (planet.centers[f["tile"]] - planet.centers[middle]).normalized()
	ring.sort_custom(func(a: int, b: int) -> bool:
		var da := planet.centers[a].dot(danger)
		var db := planet.centers[b].dot(danger)
		return da < db if not is_equal_approx(da, db) else a < b)
	return ring[(n * 2) % mini(6, ring.size())]


## A glimmer sets out; a negative `pos` makes it wait a moment first.
func _send(from: int, fort: int, pos: float) -> void:
	troops.append({
		"id": _next_id, "fort": fort, "path": _way(from, forts[fort]["tile"]), "pos": pos, "before": pos,
		"hp": troop_hp, "fighting": false,
	})
	_next_id += 1


## Shortest walk between two tiles over dry ground, both ends included.
func _way(a: int, b: int) -> PackedInt32Array:
	var prev := {a: -1}
	var queue := [a]
	var head := 0
	while head < queue.size() and not prev.has(b):
		var t: int = queue[head]
		head += 1
		for n in planet.neighbours[t]:
			if not prev.has(n) and (n == b or planet.is_walkable(n)):
				prev[n] = t
				queue.append(n)
	var path := PackedInt32Array()
	var at: int = b if prev.has(b) else -1
	while at != -1:
		path.append(at)
		at = prev[at]
	path.reverse()
	return path


func _walk(t: Dictionary) -> void:
	t["before"] = t["pos"]
	var last: float = t["path"].size() - 1.75  # they stop in front of the walls
	t["pos"] = minf(last, t["pos"] + walk_speed * Economy.TICK)
	t["fighting"] = t["pos"] >= last


func _fight(f: Dictionary) -> void:
	var here := troops.filter(func(t: Dictionary) -> bool: return t["fort"] == f["id"] and t["fighting"])
	if here.is_empty():
		return
	var strikes: float = f["guards"].size() * GUARD_DPS * Economy.TICK
	_hurt_guard(f, here.size() * TROOP_DPS * Economy.TICK)
	here[0]["hp"] -= strikes
	if here[0]["hp"] <= 0.0:
		troops.erase(here[0])
		here.remove_at(0)
	if f["guards"].is_empty() and not here.is_empty():
		_capture(f)


func _hurt_guard(f: Dictionary, amount: float) -> void:
	if f["guards"].is_empty():
		return
	f["guards"][0] -= amount
	if f["guards"][0] <= 1e-6:
		f["guards"].remove_at(0)


func _capture(f: Dictionary) -> void:
	f["own"] = true
	for t in troops.duplicate():
		if t["fort"] == f["id"]:
			f["garrison"] += 1
			troops.erase(t)
	# Ships still in the air simply bring more people to hold it.
	for s in ships.duplicate():
		if s["fort"] == f["id"]:
			f["garrison"] += CREW
			ships.erase(s)
	if target == f["id"]:
		target = -1


func state_hash() -> int:
	var parts := [target, shells.size(), ships.size()]
	for f in forts:
		parts.append([f["own"], f["shield"], f["guards"], f["garrison"]])
	for t in troops:
		parts.append([t["id"], snappedf(t["pos"], 0.001), snappedf(t["hp"], 0.001)])
	return str(parts).hash()


## Takes one ware out of a building's own store and orders the next one.
static func _use_input(b: Dictionary) -> bool:
	var ware: int = Economy.TYPES[b["type"]]["input"]
	if b["stock"][ware] == 0:
		return false
	b["stock"][ware] -= 1
	b["wanted"][ware] += 1
	return true
