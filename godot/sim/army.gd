class_name Army
extends RefCounted
## Warriors and the Fizzer camps on Bob's planet. The tower of a camp shoots at
## whoever comes near. An attack needs a barracks, which drills free Glimmers:
## raiders, battering rams and catapults. The player sends a squad to a camp and
## the fight runs by itself; a camp that falls weakens the raids and its land is
## yours. Watch posts keep their guards for the defence.
##
## Same rules as Economy: fixed tick, no randomness.

## The attackers that a barracks drills, and what the camps guard themselves
## with. Each attacker beats one guard and is beaten by another.
const KINDS := ["raider", "ram", "catapult"]
const GUARDS := ["shield", "thrower", "hopper"]
const BEATS := {
	"raider": "thrower", "ram": "shield", "catapult": "hopper",
	"shield": "raider", "thrower": "catapult", "hopper": "ram",
}
const RAM_HULL := 0.35  ## what a shot of the tower takes from a ram, as a factor
const AFAR := 0.5  ## how hard a guard hits a catapult, which throws from behind
const RUSH := 1.5  ## how much faster a squad of nothing but raiders walks
const COST := {Economy.Ware.FOOD: 1, Economy.Ware.METAL: 1}
const DRILL := 10.0  ## seconds until a warrior is ready
const CAP := 12  ## warriors at home and on the way together
const HP := 3.0
const DPS := 0.6
const STRONG := 2.0  ## how much harder a warrior hits the kind it beats
const WALK_SPEED := 0.8  ## tiles per second
const CLAIM := 3  ## tiles of land around a fallen camp
const RANGE := 2.5  ## tiles of the way the tower of a camp can shoot along
const SHOT := 1.2  ## seconds between two of its shots
const BUSY_SHOT := 3.0  ## and once they are at the walls, among its own guards
const HURT := 0.6  ## what one of them takes

var eco: Economy
var combat: Combat
var pool := {"raider": 0, "ram": 0, "catapult": 0}  ## warriors waiting at home
var camps: Array[Dictionary] = []  ## {id, tile, guards, loot, razed, hit_at, reload, shot_at, shot_to}
var squads: Array[Dictionary] = []  ## {id, camp, path, pos, before, units, fighting}

var _next_id := 0


func _init(economy: Economy, home_combat: Combat, data: Array) -> void:
	eco = economy
	combat = home_combat
	for spec: Dictionary in data:
		var guards := []
		for kind: String in spec["guards"]:
			guards.append({"kind": kind, "hp": HP})
		var tile := _site(int(spec.get("far", 9)))
		var loot := {}
		for key: String in spec.get("loot", {}):
			loot[Level.WARE_KEYS[key]] = int(spec["loot"][key])
		camps.append({"id": camps.size(), "tile": tile, "guards": guards, "loot": loot, "razed": false,
			"hit_at": -INF, "reload": 0.0, "shot_at": -INF, "shot_to": Vector3.ZERO})
		eco._occupied[tile] = "camp"


## A free tile about `far` steps from the ship, as far from other camps as possible.
func _site(far: int) -> int:
	var home: int = eco.capsule()["tile"]
	var best := -1
	var room := -1.0
	for reach: int in [far, far - 1, far + 1, far - 2, far + 2]:
		var inner := eco.planet.tiles_within(home, reach - 1)
		for t in eco.planet.tiles_within(home, reach):
			if t in inner or not eco.planet.is_buildable(t) or eco.tile_use(t) != "" or eco.flags.has(t) \
					or _way(home, t).is_empty():
				continue
			var gap := 4.0
			for camp in camps:
				gap = minf(gap, eco.planet.centers[t].distance_to(eco.planet.centers[camp["tile"]]))
			if gap > room + 1e-6:
				room = gap
				best = t
		if best != -1:
			return best
	push_error("Army: no room for a camp")
	return home


func camps_left() -> int:
	return camps.filter(func(c: Dictionary) -> bool: return not c["razed"]).size()


## The camp on `tile` or next to it, or -1.
func camp_at(tile: int) -> int:
	for camp in camps:
		if not camp["razed"] and (camp["tile"] == tile or eco.planet.are_neighbours(camp["tile"], tile)):
			return camp["id"]
	return -1


func at_home() -> int:
	return pool["raider"] + pool["ram"] + pool["catapult"]


## Warriors at home, on the way and in the drill.
func count() -> int:
	var n := at_home()
	for squad in squads:
		n += squad["units"].size()
	for b in eco.buildings:
		n += int(b.get("training", "") != "" and b["state"] == Economy.State.ACTIVE)
	return n


## Sends `wanted` (kind -> how many) from the ship to `camp`. "" or the problem.
func send(camp: int, wanted: Dictionary) -> String:
	if camps[camp]["razed"]:
		return "already yours"
	var units := []
	for kind: String in KINDS:
		for _i in mini(int(wanted.get(kind, 0)), pool[kind]):
			units.append({"kind": kind, "hp": HP})
	if units.is_empty():
		return "no warriors"
	for u in units:
		pool[u["kind"]] -= 1
	squads.append({"id": _next_id, "camp": camp, "path": _way(eco.capsule()["tile"], camps[camp]["tile"]),
		"pos": 0.0, "before": 0.0, "units": units, "fighting": false})
	_next_id += 1
	return ""


## Where a squad is, as a unit vector; `part` blends from the step before.
func squad_dir(squad: Dictionary, part := 1.0) -> Vector3:
	var path: PackedInt32Array = squad["path"]
	var pos := clampf(lerpf(squad["before"], squad["pos"], part), 0.0, path.size() - 1.0)
	var i := mini(int(pos), path.size() - 2)
	return eco.planet.centers[path[i]].slerp(eco.planet.centers[path[i + 1]], pos - i).normalized()


## The squad turns round and walks home.
func recall(id: int) -> void:
	for squad in squads:
		if squad["id"] == id:
			squad["home"] = true
			squad["fighting"] = false


# --- Simulation ----------------------------------------------------------------------


## Call right after Combat.tick().
func tick() -> void:
	if eco.lost:
		return
	for b in eco.buildings:
		if b["type"] == "barracks" and b["state"] == Economy.State.ACTIVE:
			_drill(b)
	for squad in squads.duplicate():
		_march(squad)
	for camp in camps:
		if not camp["razed"]:
			_shoot(camp)


## The tower picks the last of the nearest squad in range.
func _shoot(camp: Dictionary) -> void:
	camp["reload"] = maxf(0.0, camp["reload"] - Economy.TICK)
	if camp["reload"] > 0.0:
		return
	var prey: Dictionary = {}
	var near := RANGE
	for squad in squads:
		var left: float = squad["path"].size() - 1.6 - squad["pos"]
		if squad["camp"] == camp["id"] and left <= near:
			near = left
			prey = squad
	if prey.is_empty():
		return
	camp["reload"] = BUSY_SHOT if prey["fighting"] else SHOT
	camp["shot_at"] = eco.time
	camp["shot_to"] = squad_dir(prey)
	var units: Array = prey["units"]
	# A ram goes in front and takes the shots on its hull.
	var hit: Dictionary = units[-1]
	for u: Dictionary in units:
		if u["kind"] == "ram":
			hit = u
	hit["hp"] -= HURT * (RAM_HULL if hit["kind"] == "ram" else 1.0)
	if hit["hp"] <= 0.0:
		units.erase(hit)
	if units.is_empty():
		squads.erase(prey)


func _drill(b: Dictionary) -> void:
	if eco.people != null and b["skill"] < 0.0:
		return
	if b.get("training", "") != "":
		b["drilled"] += Economy.TICK * eco.vigor
		if b["drilled"] >= DRILL - 1e-6:
			pool[b["training"]] += 1
			b["training"] = ""
		return
	var kind: String = b.get("drill", "")
	if kind == "" or count() >= CAP or not COST.keys().all(func(w: int) -> bool: return eco.stored(w) >= COST[w]):
		return
	if eco.people != null and not eco.people.enlist(1):
		return
	for w: int in COST:
		eco.capsule()["stock"][w] -= COST[w]
	b["training"] = kind
	b["drilled"] = 0.0


func _march(squad: Dictionary) -> void:
	var camp: Dictionary = camps[squad["camp"]]
	squad["before"] = squad["pos"]
	if camp["razed"]:
		_go_home(squad)
		return
	if squad.get("home", false):
		squad["pos"] = maxf(0.0, squad["pos"] - WALK_SPEED * Economy.TICK * eco.vigor)
		if squad["pos"] == 0.0:
			_go_home(squad)
		return
	var last: float = squad["path"].size() - 1.6  # they stop in front of the walls
	var rush := RUSH if squad["units"].all(func(u: Dictionary) -> bool: return u["kind"] == "raider") else 1.0
	squad["pos"] = minf(last, squad["pos"] + WALK_SPEED * rush * Economy.TICK * eco.vigor)
	squad["fighting"] = squad["pos"] >= last
	if squad["fighting"]:
		_fight(squad, camp)


## One against one. Of the squad, whoever beats the guard in front steps up.
func _fight(squad: Dictionary, camp: Dictionary) -> void:
	var units: Array = squad["units"]
	var guard: Dictionary = camp["guards"][0]
	var fighter: Dictionary = units[0]
	for u: Dictionary in units:
		if BEATS[u["kind"]] == guard["kind"]:
			fighter = u
			break
	camp["hit_at"] = eco.time
	guard["hp"] -= DPS * Economy.TICK * (STRONG if BEATS[fighter["kind"]] == guard["kind"] else 1.0)
	var back := AFAR if fighter["kind"] == "catapult" else 1.0
	fighter["hp"] -= DPS * Economy.TICK * back * (STRONG if BEATS[guard["kind"]] == fighter["kind"] else 1.0)
	if fighter["hp"] <= 0.0:
		units.erase(fighter)
	if guard["hp"] <= 0.0:
		camp["guards"].erase(guard)
	if camp["guards"].is_empty():
		_raze(camp)
		_go_home(squad)
	elif units.is_empty():
		squads.erase(squad)


func _raze(camp: Dictionary) -> void:
	camp["razed"] = true
	eco._occupied.erase(camp["tile"])
	for w: int in camp["loot"]:
		eco.capsule()["stock"][w] += camp["loot"][w]
	combat.weaker += 1
	if eco.border != null:
		eco.border.claim_for_good(camp["tile"], CLAIM)


## Whoever is left is back in the pool.
func _go_home(squad: Dictionary) -> void:
	for u: Dictionary in squad["units"]:
		pool[u["kind"]] += 1
	squads.erase(squad)


## Shortest walk from `a` to `b` over dry ground, both ends included.
func _way(a: int, b: int) -> PackedInt32Array:
	var planet := eco.planet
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


func state_hash() -> int:
	var parts := [pool]
	for camp in camps:
		parts.append([camp["razed"], camp["guards"]])
	for squad in squads:
		parts.append([squad["id"], snappedf(squad["pos"], 0.001), squad["units"]])
	return str(parts).hash()
