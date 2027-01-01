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
# A warrior posted in the terrain fights without a tower.
const POST_REACH := {Planet.Terrain.ROCK: 3, Planet.Terrain.FOREST: 1}  ## tiles; from a rock one sees far
const POST_SHOT := 1.2  ## seconds between two of its shots
const POST_DAMAGE := 0.5
const AMBUSH := 2.0  ## how much harder it hits out of the mushroom woods
const IN_THE_OPEN := 0.5  ## what a Fizzer next to a rock post takes from it per second
const COST := {Economy.Ware.FOOD: 1, Economy.Ware.METAL: 1}
const DRILL := 10.0  ## seconds until a warrior is ready
const CAP := 12  ## warriors at home and on the way together
const HP := 3.0
const CHIEF_HP := 2.0  ## how much more the chieftain of a camp stands, as a factor
const THICK_SKIN := 0.75  ## what hits a chieftain who is not his weakness, as a factor
const DPS := 0.6
const STRONG := 2.0  ## how much harder a warrior hits the kind it beats
const WALK_SPEED := 0.8  ## tiles per second
const CLAIM := 3  ## tiles of land around a fallen camp
const FREED := 3  ## glimmers held in a camp, who come home with its fall
const RANGE := 2.5  ## tiles of the way the tower of a camp can shoot along
const SHOT := 1.2  ## seconds between two of its shots
const BUSY_SHOT := 3.0  ## and once they are at the walls, among its own guards
const HURT := 0.6  ## what one of them takes

var eco: Economy
var walk_speed := WALK_SPEED
var combat: Combat
var pool := {"raider": 0, "ram": 0, "catapult": 0}  ## warriors waiting at home
var camps: Array[Dictionary] = []  ## {id, tile, guards, loot, razed, hit_at, reload, shot_at, shot_to}
var squads: Array[Dictionary] = []  ## {id, camp, path, pos, before, units, fighting}
var posts: Array[Dictionary] = []  ## {id, tile, kind, hp, reload}: warriors lying in wait

var _next_id := 0


func _init(economy: Economy, home_combat: Combat, data: Array) -> void:
	eco = economy
	combat = home_combat
	for spec: Dictionary in data:
		var guards := []
		for kind: String in spec["guards"]:
			guards.append({"kind": kind, "hp": HP})
		# The last to stand is their chieftain.
		guards[-1]["hp"] = HP * CHIEF_HP
		guards[-1]["chief"] = true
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
	n += posts.size()
	for b in eco.buildings:
		n += int(b.get("training", "") in KINDS and b["state"] == Economy.State.ACTIVE)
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


## Whether a warrior can lie in wait on `tile`.
func is_cover(tile: int) -> bool:
	return POST_REACH.has(eco.planet.terrain[tile]) and not eco.cleared.has(tile) and eco.tile_use(tile) == ""


## The post on `tile`, or an empty dictionary.
func post_at(tile: int) -> Dictionary:
	for post in posts:
		if post["tile"] == tile:
			return post
	return {}


## Posts a warrior of `kind` from home on `tile`. "" or the problem.
func station(kind: String, tile: int) -> String:
	if pool[kind] == 0:
		return "no warriors"
	if not is_cover(tile) or not post_at(tile).is_empty():
		return "tile taken"
	pool[kind] -= 1
	posts.append({"id": _next_id, "tile": tile, "kind": kind, "hp": HP, "reload": 0.0})
	_next_id += 1
	return ""


func call_back(tile: int) -> void:
	var post := post_at(tile)
	if not post.is_empty():
		pool[post["kind"]] += 1
		posts.erase(post)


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
	for post in posts.duplicate():
		_lie_in_wait(post)


## A posted warrior shoots the nearest Fizzer in reach. In the woods nobody
## finds it; on a rock the Fizzers below can strike back.
func _lie_in_wait(post: Dictionary) -> void:
	var tile: int = post["tile"]
	var hidden: bool = eco.planet.terrain[tile] == Planet.Terrain.FOREST and not eco.cleared.has(tile)
	if not hidden:
		var close := combat.enemies.filter(func(e: Dictionary) -> bool:
			return e["tile"] == tile or eco.planet.are_neighbours(e["tile"], tile)).size()
		post["hp"] -= IN_THE_OPEN * close * Economy.TICK
		if post["hp"] <= 0.0:
			posts.erase(post)
			return
	post["reload"] = maxf(0.0, post["reload"] - Economy.TICK)
	if post["reload"] > 0.0:
		return
	# Woods that have been cut down hide nobody and give no height.
	var reach: int = POST_REACH.get(eco.planet.terrain[tile], 1) if not eco.cleared.has(tile) else 1
	var near := eco.planet.tiles_within(tile, reach)
	for t in near:
		for e in combat.enemies:
			if e["tile"] == t:
				post["reload"] = POST_SHOT
				combat.strike(e, eco.planet.centers[tile], POST_DAMAGE * (AMBUSH if hidden else 1.0))
				return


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
			_graduate(b)
		return
	var kind: String = b.get("drill", "")
	if kind == "":
		return
	var price: Dictionary = Garrison.COST.get(kind, COST)
	var full := not Garrison.COST.has(kind) and count() >= CAP
	if full or (kind == "veteran" and not eco.powered) \
			or not price.keys().all(func(w: int) -> bool: return eco.stored(w) >= price[w]):
		return
	if eco.people != null and not eco.people.enlist(1):
		return
	for w: int in price:
		eco.capsule()["stock"][w] -= price[w]
	b["training"] = kind
	b["drilled"] = 0.0


func _graduate(b: Dictionary) -> void:
	if Garrison.COST.has(b["training"]):
		eco.garrison.enlist(b["training"] == "veteran")
	else:
		pool[b["training"]] += 1
	b["training"] = ""


func _march(squad: Dictionary) -> void:
	var camp: Dictionary = camps[squad["camp"]]
	squad["before"] = squad["pos"]
	if camp["razed"]:
		_go_home(squad)
		return
	if squad.get("home", false):
		squad["pos"] = maxf(0.0, squad["pos"] - walk_speed * Economy.TICK * eco.vigor)
		if squad["pos"] == 0.0:
			_go_home(squad)
		return
	var last: float = squad["path"].size() - 1.6  # they stop in front of the walls
	var rush := RUSH if squad["units"].all(func(u: Dictionary) -> bool: return u["kind"] == "raider") else 1.0
	squad["pos"] = minf(last, squad["pos"] + walk_speed * rush * Economy.TICK * eco.vigor)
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
	var bite := STRONG if BEATS[fighter["kind"]] == guard["kind"] else THICK_SKIN if guard.get("chief", false) else 1.0
	guard["hp"] -= DPS * Economy.TICK * bite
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
	if eco.people != null:
		eco.people.free += FREED  # they were here all along, beyond what the woods hold
	if eco.border != null:
		eco.border.claim_for_good(camp["tile"], CLAIM)


## The attacker that beats the guard `kind`.
static func weakness(kind: String) -> String:
	for attacker: String in KINDS:
		if BEATS[attacker] == kind:
			return attacker
	return ""


## Hit points all guards of `camp` have when fresh.
static func full_strength(camp: Dictionary) -> float:
	var chief: bool = not camp["guards"].is_empty() and camp["guards"][-1].get("chief", false)
	return (camp["guards"].size() + (CHIEF_HP - 1.0 if chief else 0.0)) * HP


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
	for post in posts:
		parts.append([post["tile"], post["kind"], snappedf(post["hp"], 0.01)])
	return str(parts).hash()
