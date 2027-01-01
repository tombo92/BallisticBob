class_name Army
extends RefCounted
## Warriors and the Fizzer camps on Bob's planet. The tower of a camp shoots at
## whoever comes near. An attack needs a barracks, which drills free Glimmers:
## swordfighters and archers, and war engines only where a level allows them,
## late in the story. The player sends a squad to a camp and the fight runs by
## itself. A camp that falls weakens the raids, and the squad
## moves into its tower: from then on it is a watch post of yours, land and all,
## and can be lost like any other. Watch posts close by can send guards along.
##
## Same rules as Economy: fixed tick, no randomness.

## The attackers that a barracks drills, and what the camps guard themselves
## with. Archers stand behind and shoot along, but a shield stops their arrows.
const BASIC := ["sword", "archer"]
const ENGINES := ["ram", "catapult"]  ## researched, and named as "engines" by the level
const KINDS := BASIC + ENGINES
const GUARDS := ["shield", "thrower", "hopper"]
const BEATS := {
	"sword": ["thrower"], "archer": ["hopper"], "ram": ["shield"], "catapult": ["hopper"],
	"shield": ["archer"], "thrower": ["catapult"], "hopper": ["sword", "ram"],
}
const RAM_HULL := 0.35  ## what a shot of the tower takes from a ram, as a factor
const SHOOTERS := ["archer", "catapult"]  ## fight from behind
const AFAR := 0.5  ## how hard a guard hits one of them
const ALONG := 0.12  ## what each archer adds per second while others fight in front
const BLUNT := 0.3  ## how much of an arrow gets through a shield
const RUSH := 1.25  ## how much faster a squad without war engines walks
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
const NEAR := 6  ## tiles; posts this close to a camp can send guards along
const GUARD_BLOW := 0.75  ## how hard a guard hits away from his walls, as a factor
const SETTLER := 1  ## rank of an attacker who stays to hold a camp
const RANGE := 2.5  ## tiles of the way the tower of a camp can shoot along
const SHOT := 1.2  ## seconds between two of its shots
const BUSY_SHOT := 3.0  ## and once they are at the walls, among its own guards
const HURT := 0.6  ## what one of them takes

var eco: Economy
var walk_speed := WALK_SPEED
var toughness := 1.0  ## how much more the attackers stand, as a factor
var drill_speed := 1.0
var combat: Combat
var kinds: Array = BASIC  ## what the barracks here can drill
var pool := {"sword": 0, "archer": 0, "ram": 0, "catapult": 0}  ## warriors waiting at home
var camps: Array[Dictionary] = []  ## {id, tile, guards, loot, razed, hit_at, reload, shot_at, shot_to}
var squads: Array[Dictionary] = []  ## {id, camp, path, pos, before, units, fighting}
var posts: Array[Dictionary] = []  ## {id, tile, kind, hp, reload}: warriors lying in wait

var captain: Captain  ## null where there is none
var fords: Fords  ## where bridges lead to camps behind a river
var goal_camps := 0  ## camps the level began with, without the towers the Fizzers take later
var _next_id := 0
var _far := -1  ## where Fizzers land that come from no tower


func _init(economy: Economy, home_combat: Combat, data: Array) -> void:
	eco = economy
	combat = home_combat
	_far = combat.landing_tile
	fords = Fords.new(eco)
	for spec: Dictionary in data:
		add_camp(spec, _site(int(spec.get("far", 9))) if not spec.has("at") else _near(spec["at"]))


## A camp as a level file describes it, on `tile`.
func add_camp(spec: Dictionary, tile: int) -> void:
	var guards := []
	for kind: String in spec["guards"]:
		guards.append({"kind": kind, "hp": HP})
	# The last to stand is their chieftain.
	guards[-1]["hp"] = HP * CHIEF_HP
	guards[-1]["chief"] = true
	var loot := {}
	for key: String in spec.get("loot", {}):
		loot[Level.WARE_KEYS[key]] = int(spec["loot"][key])
	var camp := {"id": camps.size(), "tile": tile, "guards": guards, "loot": loot, "razed": false,
		"hit_at": -INF, "reload": 0.0, "shot_at": -INF, "shot_to": Vector3.ZERO}
	for mark: String in ["cold", "last", "ink"]:
		if spec.has(mark):
			camp[mark] = spec[mark]
	camps.append(camp)
	goal_camps += 1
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
					or eco.planet.way(home, t).is_empty():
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


## The free tile closest to the place `at`, see Landscape.
func _near(at: Array) -> int:
	var middle := Landscape.place(eco.planet, eco.capsule()["tile"], at)
	for t in eco.planet.tiles_within(middle, 4):
		if eco.planet.is_buildable(t) and eco.tile_use(t) == "" and not eco.flags.has(t):
			return t
	return _site(9)


## Why nobody can be sent to `camp`, or "": the cold machine is out of reach
## while another tower still feeds it.
func send_problem(camp: int) -> String:
	if camps[camp]["razed"]:
		return "already yours"
	if camps[camp].has("ink") and eco.ink.peace:
		return "friends"
	if camps[camp].get("last", false) and camps_left() > 1:
		return "towers first"
	if fords.to(camps[camp]["tile"]) != -1:
		return "needs bridge"
	return "" if Sight.clear(eco, camps[camp]["tile"]) else "not found"


## The next camp to attack, or an empty dictionary. One that still hides in the
## fog comes after those that are known, one behind a river after both, and lost
## towers count for no goal.
func next_camp() -> Dictionary:
	var cut := {}
	var hidden := {}
	for camp in camps:
		if camp.get("stolen", false):
			continue
		var problem := send_problem(camp["id"])
		if problem == "":
			return camp
		if problem == "needs bridge" and cut.is_empty():
			cut = camp
		elif problem == "not found" and hidden.is_empty():
			hidden = camp
	return cut if hidden.is_empty() else hidden


## Camps of the level that still stand; lost watch posts are not among them.
func camps_left() -> int:
	return camps.filter(func(c: Dictionary) -> bool: return not c["razed"] and not c.get("stolen", false)).size()


## The camp on `tile` or next to it, or -1.
func camp_at(tile: int) -> int:
	for camp in camps:
		if not camp["razed"] and (camp["tile"] == tile or eco.planet.are_neighbours(camp["tile"], tile)):
			return camp["id"]
	return -1


func at_home() -> int:
	return pool.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)


## Warriors at home, on the way and in the drill.
func count() -> int:
	var n := at_home()
	for squad in squads:
		n += squad["units"].size()
	n += posts.size()
	for b in eco.buildings:
		n += int(b.get("training", "") in KINDS and b["state"] == Economy.State.ACTIVE)
	return n


## Watch posts close to `camp` that can spare somebody; one always stays.
func _posts_near(camp: int) -> Array:
	var near := eco.planet.tiles_within(camps[camp]["tile"], NEAR)
	return eco.buildings.filter(func(b: Dictionary) -> bool:
		return b["type"] == "outpost" and b["state"] == Economy.State.ACTIVE and Garrison.inside(b) > 1 \
				and b["tile"] in near and eco.time - b["hit_at"] > Garrison.REST)


## Guards who could go along to `camp`.
func guards_near(camp: int) -> int:
	return _posts_near(camp).reduce(func(n: int, b: Dictionary) -> int: return n + Garrison.inside(b) - 1, 0)


## Up to `count` guards set out from the posts close by, each post its own squad.
func _send_guards(camp: int, count: int) -> int:
	var gone := 0
	for b: Dictionary in _posts_near(camp):
		var units := []
		while gone < count and Garrison.inside(b) > 1:
			var man: Dictionary = b["men"].pop_back()
			units.append({"kind": "guard", "hp": man["hp"], "rank": man["rank"], "post": b["id"]})
			gone += 1
		if not units.is_empty():
			_set_out(camp, b["tile"], units)
	return gone


func _set_out(camp: int, from: int, units: Array) -> void:
	if camps[camp].has("ink"):
		eco.ink.attacked()
	squads.append({"id": _next_id, "camp": camp, "path": eco.planet.way(from, camps[camp]["tile"]),
		"pos": 0.0, "before": 0.0, "units": units, "fighting": false})
	_next_id += 1


## Sends `wanted` (kind -> how many) to `camp`: attackers from the ship, and
## "guard" from the posts close by. "" or the problem.
func send(camp: int, wanted: Dictionary) -> String:
	var problem := send_problem(camp)
	if problem != "":
		return problem
	var first := _next_id
	var units := []
	for kind: String in KINDS:
		for _i in mini(int(wanted.get(kind, 0)), pool[kind]):
			units.append({"kind": kind, "hp": HP})
	var guards := _send_guards(camp, int(wanted.get("guard", 0)))
	if units.is_empty():
		_follow(first)
		return "" if guards > 0 else "no warriors"
	for u in units:
		pool[u["kind"]] -= 1
	_set_out(camp, eco.capsule()["tile"], units)
	_follow(_next_id - 1)
	return ""


## The captain goes along with squad `id` if he is at home.
func _follow(id: int) -> void:
	if captain != null and captain.is_home() and squads.any(func(s: Dictionary) -> bool: return s["id"] == id):
		captain.lead(id)


func _order(squad: Dictionary) -> String:
	return captain.order_of(squad) if captain != null else ""


## A squad is gone: beaten, or home again.
func _disband(squad: Dictionary, beaten: bool) -> void:
	squads.erase(squad)
	if captain != null:
		captain.leave(squad["id"], beaten)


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
			if captain != null and captain.squad == id:
				captain.order = ""


# --- Simulation ----------------------------------------------------------------------


## Call right after Combat.tick().
func tick() -> void:
	if eco.lost:
		return
	for b in eco.buildings:
		if b["type"] == "barracks" and b["state"] == Economy.State.ACTIVE:
			_drill(b)
	if captain != null:
		captain.tick(squads)
	for squad in squads.duplicate():
		_march(squad)
	_choose_gate()
	for camp in camps:
		if not camp["razed"]:
			_shoot(camp)
	for post in posts.duplicate():
		_lie_in_wait(post)


## Waves that come out of the towers take turns between those still standing.
func _choose_gate() -> void:
	if combat.next_wave >= combat.waves.size():
		return
	var standing := camps.filter(func(c: Dictionary) -> bool: return not c["razed"])
	var from_tower: bool = combat.waves[combat.next_wave].get("towers", false) and not standing.is_empty()
	if from_tower:
		combat.landing_tile = standing[combat.next_wave % standing.size()]["tile"]
	elif not combat.scouting:
		combat.landing_tile = _far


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
	hit["hp"] -= HURT * (RAM_HULL if hit["kind"] == "ram" else 1.0) * Captain.HURT[_order(prey)] / toughness
	if hit["hp"] <= 0.0:
		units.erase(hit)
	if units.is_empty():
		_disband(prey, true)


func _drill(b: Dictionary) -> void:
	if eco.people != null and b["skill"] < 0.0:
		return
	if b.get("training", "") != "":
		b["drilled"] += Economy.TICK * eco.vigor * drill_speed
		if b["drilled"] >= DRILL - 1e-6:
			_graduate(b)
		return
	var kind: String = b.get("drill", "")
	if not kind in kinds and not Garrison.COST.has(kind):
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
		eco.garrison.enlist(2 if b["training"] == "veteran" else 0)
	else:
		pool[b["training"]] += 1
	b["training"] = ""


func _march(squad: Dictionary) -> void:
	var camp: Dictionary = camps[squad["camp"]]
	squad["before"] = squad["pos"]
	if squad.get("foe", -1) != -1:
		return  # somebody is in the way, see Skirmish
	if camp["razed"]:
		_go_home(squad)
		return
	if squad.get("home", false):
		squad["pos"] = maxf(0.0, squad["pos"] - walk_speed * Economy.TICK * eco.vigor)
		if squad["pos"] == 0.0:
			_go_home(squad)
		return
	var last: float = squad["path"].size() - 1.6  # they stop in front of the walls
	var order := _order(squad)
	var rush := RUSH if squad["units"].all(func(u: Dictionary) -> bool: return not u["kind"] in ENGINES) else 1.0
	squad["pos"] = minf(last, squad["pos"] + walk_speed * rush * Captain.PACE[order] * Economy.TICK * eco.vigor)
	squad["fighting"] = squad["pos"] >= last
	if squad["fighting"]:
		_fight(squad, camp)


## Whether `one` has the upper hand over `other`.
static func beats(one: String, other: String) -> bool:
	return other in BEATS.get(one, [])


## Of the squad, whoever beats the guard in front steps up, else one who is not
## at a loss against him and does not have to shoot.
static func _champion(units: Array, guard: String) -> Dictionary:
	var best: Dictionary = units[0]
	var most := -INF
	for u: Dictionary in units:
		var fit := 4.0 * float(beats(u["kind"], guard)) - 2.0 * float(beats(guard, u["kind"])) \
				- float(u["kind"] in SHOOTERS)
		if fit > most:
			most = fit
			best = u
	return best


## One against one, and the archers shoot along.
func _fight(squad: Dictionary, camp: Dictionary) -> void:
	var units: Array = squad["units"]
	var guard: Dictionary = camp["guards"][0]
	var fighter := _champion(units, guard["kind"])
	camp["hit_at"] = eco.time
	var through := BLUNT if guard["kind"] == "shield" else 1.0
	var bite := STRONG if beats(fighter["kind"], guard["kind"]) \
			else THICK_SKIN if guard.get("chief", false) else 1.0
	if fighter["kind"] == "guard":
		bite *= GUARD_BLOW * Garrison.RANKS[fighter["rank"]]
	elif fighter["kind"] == "archer":
		bite *= through
	var arrows := units.filter(func(u: Dictionary) -> bool: return u["kind"] == "archer" and u != fighter).size()
	guard["hp"] -= (DPS * bite + ALONG * arrows * through) * Economy.TICK * Captain.FORCE[_order(squad)]
	var back: float = (AFAR if fighter["kind"] in SHOOTERS else 1.0) * Captain.HURT[_order(squad)] / toughness
	fighter["hp"] -= DPS * Economy.TICK * back * (STRONG if beats(guard["kind"], fighter["kind"]) else 1.0)
	if fighter["hp"] <= 0.0:
		units.erase(fighter)
	if guard["hp"] <= 0.0:
		camp["guards"].erase(guard)
	if camp["guards"].is_empty():
		_raze(camp, squad)
		_go_home(squad)
	elif units.is_empty():
		_disband(squad, true)


func _raze(camp: Dictionary, squad: Dictionary) -> void:
	camp["razed"] = true
	eco._occupied.erase(camp["tile"])
	for w: int in camp["loot"]:
		eco.capsule()["stock"][w] += camp["loot"][w]
	var stolen: bool = camp.get("stolen", false)
	combat.weaker += int(not stolen and not camp.has("ink"))
	if eco.people != null and not stolen and not camp.has("ink"):
		eco.people.free += FREED  # they were here all along, beyond what the woods hold
	if eco.garrison != null and _move_in(camp, squad):
		return
	if eco.border != null:
		eco.border.claim_for_good(camp["tile"], CLAIM)


## A watch post on `tile`, beyond the border and on poisoned or frozen ground. Returns its
## id or -1 if there is no room for its flag.
func _take_over(tile: int) -> int:
	var land := eco.border
	var foul := eco.blight
	var cold := eco.frost
	eco.border = null
	eco.blight = null
	eco.frost = null
	var flag := eco.flag_for("outpost", tile)
	var id := eco.place_building("outpost", tile, flag, true) if flag != -1 else -1
	eco.border = land
	eco.blight = foul
	eco.frost = cold
	if id == -1:
		return -1
	eco.sites.put(tile, eco.planet.centers[tile])
	if not eco._on_network(flag):
		eco.link_to_network(flag)
	return id


## The tower of a fallen camp becomes a watch post. Guards of the squad hold it,
## and where none came along one of the attackers stays.
func _move_in(camp: Dictionary, squad: Dictionary) -> bool:
	var id := _take_over(camp["tile"])
	if id == -1:
		return false
	camp["post"] = id
	var b: Dictionary = eco.buildings[id]
	b["men"] = []
	var units: Array = squad["units"]
	for u: Dictionary in units.filter(func(u: Dictionary) -> bool: return u["kind"] == "guard"):
		if Garrison.inside(b) < Garrison.room(b):
			b["men"].append({"hp": u["hp"], "rank": u["rank"]})
			units.erase(u)
	if b["men"].is_empty():
		units.pop_back()
		b["men"].append({"hp": Garrison.HP * Garrison.RANKS[SETTLER], "rank": SETTLER})
	return true


## The attacker drilled here that beats the guard `kind`, or "".
func weakness(kind: String) -> String:
	for attacker: String in kinds:
		if beats(attacker, kind):
			return attacker
	return ""


## Hit points all guards of `camp` have when fresh.
static func full_strength(camp: Dictionary) -> float:
	var chief: bool = not camp["guards"].is_empty() and camp["guards"][-1].get("chief", false)
	return (camp["guards"].size() + (CHIEF_HP - 1.0 if chief else 0.0)) * HP


## Whoever is left is back in the pool.
func _go_home(squad: Dictionary) -> void:
	var path: PackedInt32Array = squad["path"]
	for u: Dictionary in squad["units"]:
		if u["kind"] == "guard":
			eco.garrison.walk_back(u, path[clampi(roundi(squad["pos"]), 0, path.size() - 2)])
		else:
			pool[u["kind"]] += 1
	_disband(squad, false)


func state_hash() -> int:
	var parts := [pool, captain.state_hash() if captain != null else 0]
	for camp in camps:
		parts.append([camp["razed"], camp["guards"]])
	for squad in squads:
		parts.append([squad["id"], snappedf(squad["pos"], 0.001), squad["units"]])
	for post in posts:
		parts.append([post["tile"], post["kind"], snappedf(post["hp"], 0.01)])
	return str(parts).hash()
