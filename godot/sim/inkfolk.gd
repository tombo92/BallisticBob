class_name Inkfolk
extends RefCounted
## The Inkcaps: glimmers with a tall dripping cap who share a planet with Bob.
## To them the mushroom woods are holy. Every tile a cutter empties makes them
## angrier, every one that is planted again calms them. Their village grows by
## plan, not by an economy: posts with guards, and the land round them, kept as
## camps of the Army, so Bob's warriors can take them.
##
## Wary Inkcaps rob wares from roads nobody watches, angry ones storm the watch
## posts, and a post that falls to them is theirs. The player ends it either way:
## by taking their Great Hall, or with a pact for gifts, new woods and calm.
##
## Same rules as Economy: fixed tick, no randomness.

const WARY := 25.0  ## from here on they rob
const ANGRY := 60.0  ## and from here on they storm
const FELLED := 3.0  ## anger for a tile of mushrooms that was cut down
const PLANTED := 2.0  ## and what a planted one takes away
const CALMS := 0.012  ## anger that passes in a second
const ATTACKED := 12.0  ## anger when a squad sets out against them
const LAND := 3  ## tiles of land round a post
const HALL_LAND := 4
const MOST := 4  ## posts beside the hall, once the village has grown
const GROWS := 260.0  ## seconds from one new post to the next
const NEW_GUARDS := ["hopper", "shield", "thrower"]
const SETTLERS := ["thrower", "hopper"]  ## who hold a post they have taken
const ROOM := 3  ## tiles a new post keeps from Bob's houses
const FIRST_RAID := 200.0
const EVERY_WARY := 150.0  ## seconds between two raids
const EVERY_ANGRY := 115.0
const BAND := ["hopper", "shield", "thrower", "hopper", "shield", "hopper"]  ## who comes to a storm
const TRIES := 3  ## flags a robber looks at before he goes home
const BLIND := 18.0  ## seconds one guard needs to clean an inked post
const SPROUT := 60.0  ## seconds until mushrooms grow where an Inkcap melted away
const GIFT := {Economy.Ware.PLANK: 10, Economy.Ware.FOOD: 6}
const GIFT_CALMS := 10.0
const GIFT_REST := 80.0  ## seconds until they take the next one
const DEAF := 75.0  ## so angry they take nothing at all
const GIFTS := 5  ## what a pact asks for
const WELCOME := 2  ## gifts after which Bob may dig in the land round their ore
const TREES := 14
const LAST_WAIT := 60.0  ## seconds from the pact to the next wave of the Baron
const LAST_EVERY := 75.0  ## and between those after it
const ALLY_REACH := 4
const ALLY_SHOT := 2.0

var anger := 32.0
var course := ""  ## "peace" or "war": what Bob is after, as far as he has shown it
var care := 1.0  ## how much a felled mushroom counts, as a factor
var gifts := 0
var trees := 0  ## tiles planted since they came to trust
var peace := false
var robbed := 0  ## wares that were stolen
var spots := {}  ## tile of a melted Inkcap -> when
var next_raid := FIRST_RAID
var next_post := GROWS
var gift_at := 0.0  ## when they take the next gift

var _eco: Economy
var _army: Army
var _combat: Combat
var _next_id := 1000000  ## enemies of theirs, so that no Fizzer has the same id
var _planted := 0
var _shots := {}  ## camp id -> seconds until an allied post shoots again
var _land := {}
var _land_of := 0  ## hash of the posts `_land` was counted with


func _init(eco: Economy, army: Army, combat: Combat) -> void:
	_eco = eco
	_army = army
	_combat = combat
	for camp in posts():
		camp["land"] = PackedInt32Array()
	for camp in posts():
		_stake(camp)


## Their posts and the hall, those that still stand.
func posts() -> Array:
	return _army.camps.filter(func(c: Dictionary) -> bool: return c.has("ink") and not c["razed"])


## The Great Hall, standing or taken.
func hall() -> Dictionary:
	for camp in _army.camps:
		if camp.has("ink") and camp.get("last", false):
			return camp
	return {}


## Whether the quarrel is over, one way or the other.
func settled() -> bool:
	return peace or hall()["razed"]


## "calm", "wary", "angry", or "friends" once there is a pact.
func mood() -> String:
	if peace:
		return "friends"
	return "angry" if anger >= ANGRY else "wary" if anger >= WARY else "calm"


## Whether their warriors are out, and not only robbers.
func storming() -> bool:
	return _combat.enemies.any(func(e: Dictionary) -> bool: return e.has("ink") and not strays(e))


## Their land, as tile -> true. With a pact it is open to Bob.
func land() -> Dictionary:
	var now := [peace, digs(), posts().map(func(c: Dictionary) -> int: return c["id"])].hash()
	if now != _land_of:
		_land_of = now
		_land = {}
		for camp in posts() if not peace else []:
			if digs() and _has_ore(camp):
				continue
			for t: int in camp["land"]:
				_land[t] = true
	return _land


## Whether their gifts have earned Bob a mine at their ore, before any pact.
func digs() -> bool:
	return course == "peace" and gifts >= WELCOME


func _has_ore(camp: Dictionary) -> bool:
	return Array(camp["land"]).any(func(t: int) -> bool: return _eco.planet.ore.has(t))


## Their post that stands over the ore, or {}.
func ore_post() -> Dictionary:
	for camp in posts():
		if _has_ore(camp):
			return camp
	return {}


## What a post holds when it is founded: nothing that is Bob's or another post's already.
func _stake(camp: Dictionary) -> void:
	camp["land"] = PackedInt32Array()
	var wide := HALL_LAND if camp.get("last", false) else LAND
	var mine := _eco.border.tiles() if _eco.border != null else {}
	var theirs := land()
	var out := PackedInt32Array([camp["tile"]])
	for t in _eco.planet.tiles_within(camp["tile"], wide):
		if t != camp["tile"] and not mine.has(t) and not theirs.has(t):
			out.append(t)
	camp["land"] = out
	_land_of = 0


# --- Anger and pact ---------------------------------------------------------------------


## A cutter has emptied a tile.
func felled() -> void:
	_stir(FELLED * care)


func _stir(by: float) -> void:
	if not settled():
		anger = clampf(anger + by, 0.0, 100.0)


## Bob sends warriors against them: what was given is forgotten.
func attacked() -> void:
	gifts = 0
	course = "war"
	_stir(ATTACKED)


## Why they take no gift now: "angry", "resting", "no goods" or "".
func gift_problem() -> String:
	if anger >= DEAF:
		return "angry"
	if _eco.time < gift_at:
		return "resting"
	if not GIFT.keys().all(func(w: int) -> bool: return _eco.stored(w) >= GIFT[w]):
		return "no goods"
	return ""


func give() -> String:
	var problem := gift_problem() if not settled() else "settled"
	if problem == "":
		for w: int in GIFT:
			_eco.capsule()["stock"][w] -= GIFT[w]
		gifts += 1
		course = "peace"
		gift_at = _eco.time + GIFT_REST
		_stir(-GIFT_CALMS)
	return problem


## What the pact still asks for, as {kind, have, need}; empty once they agree.
func open_points() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if gifts < GIFTS:
		out.append({"kind": "gifts", "have": gifts, "need": GIFTS})
	if trees < TREES:
		out.append({"kind": "trees", "have": trees, "need": TREES})
	if mood() != "calm":
		out.append({"kind": "calm", "have": roundi(anger), "need": roundi(WARY) - 1})
	return out


func make_pact() -> bool:
	if settled() or not open_points().is_empty():
		return false
	peace = true
	_provoke()
	for e in _combat.enemies:
		if e.has("ink"):
			e["done"] = true
	for squad in _army.squads:
		if _army.camps[squad["camp"]].has("ink"):
			_army.recall(squad["id"])
	return true


## The Baron hears of the pact: what he still has comes sooner.
func _provoke() -> void:
	var at := _eco.time + LAST_WAIT
	for i in range(_combat.next_wave, _combat.waves.size()):
		_combat.waves[i]["at"] = minf(_combat.waves[i]["at"], at)
		at = _combat.waves[i]["at"] + LAST_EVERY


## The player's answer to their envoy, see Meetings.
func answer(peaceful: bool) -> void:
	course = "peace" if peaceful else "war"
	_stir(-20.0 if peaceful else 30.0)
	if peaceful:
		care = 1.5
	else:
		next_raid = minf(next_raid, _eco.time + 10.0)


# --- Simulation ------------------------------------------------------------------------


## Call right after Army.tick().
func tick() -> void:
	if _eco.lost:
		return
	_count_trees()
	_grow_wood()
	if peace:
		_stand_by()
	if settled():
		return
	anger = maxf(0.0, anger - CALMS * Economy.TICK)
	if _eco.time >= next_raid:
		next_raid = _eco.time + (EVERY_ANGRY if mood() == "angry" else EVERY_WARY)
		if mood() != "calm":
			_raid()
	if _eco.time >= next_post:
		next_post = _eco.time + GROWS
		if posts().size() <= MOST:
			_found_post()


func _count_trees() -> void:
	var fresh := _eco.planted - _planted
	_planted = _eco.planted
	if fresh > 0:
		trees += fresh
		_stir(-PLANTED * fresh)


## An Inkcap is beaten and melts into a puddle.
func melt(e: Dictionary) -> void:
	spots[e["tile"]] = _eco.time


## Out of their ink the mushrooms come back, where there were some before.
func _grow_wood() -> void:
	for t: int in spots.keys():
		if _eco.time - spots[t] < SPROUT:
			continue
		spots.erase(t)
		if _eco.cleared.has(t) and _eco.planet.terrain[t] == Planet.Terrain.FOREST and _eco.tile_use(t) == "":
			_eco.cleared.erase(t)
			_eco.sites.changes += 1


## With a pact their posts shoot at Fizzers that come near.
func _stand_by() -> void:
	for camp in posts():
		var left: float = _shots.get(camp["id"], 0.0) - Economy.TICK
		if left <= 0.0:
			var foe := _combat._nearest_enemy(camp["tile"], ALLY_REACH)
			if not foe.is_empty():
				_combat.strike(foe, _eco.planet.centers[camp["tile"]], 1.0)
				left = ALLY_SHOT
		_shots[camp["id"]] = maxf(left, 0.0)


# --- The village ------------------------------------------------------------------------


## A new post, from one that stands towards Bob's ship, on land nobody holds.
func _found_post() -> void:
	var ship: Vector3 = _eco.planet.centers[_eco.capsule()["tile"]]
	var mine := _eco.border.tiles() if _eco.border != null else {}
	var houses := {}
	for b in _eco.buildings:
		if b["state"] != Economy.State.DESTROYED:
			for t in _eco.planet.tiles_within(b["tile"], ROOM):
				houses[t] = true
	var best := -1
	var near := INF
	for camp in posts():
		var inner := _eco.planet.tiles_within(camp["tile"], LAND)
		for t in _eco.planet.tiles_within(camp["tile"], LAND + 2):
			if t in inner or mine.has(t) or houses.has(t) or land().has(t) or not _eco.planet.is_buildable(t) \
					or _eco.tile_use(t) != "" or _eco.planet.way(_eco.capsule()["tile"], t).is_empty():
				continue
			var gap := ship.distance_to(_eco.planet.centers[t])
			if gap < near - 1e-6:
				near = gap
				best = t
	if best != -1:
		_found(best, NEW_GUARDS)


func _found(tile: int, guards: Array) -> void:
	_army.add_camp({"ink": true, "guards": guards}, tile)
	_stake(_army.camps[-1])


## They have taken the watch post on `tile`.
func settle(tile: int) -> void:
	_found(tile, SETTLERS)


# --- Raids -----------------------------------------------------------------------------


## Whether a watch post on `from` can make out `e`: robbers sneak along under
## tall mushrooms, where only somebody right beside them sees them.
func is_seen(e: Dictionary, from: int) -> bool:
	return not strays(e) or e.has("loot") or not _in_wood(e["tile"]) or e["tile"] == from \
			or _eco.planet.are_neighbours(from, e["tile"])


func _in_wood(tile: int) -> bool:
	return _eco.planet.terrain[tile] == Planet.Terrain.FOREST and not _eco.cleared.has(tile)


## The post nearest to Bob's ship; robbers set out where no watch post looks.
func _gate(robbers := false) -> Dictionary:
	var seen := _watched() if robbers else {}
	var ship: Vector3 = _eco.planet.centers[_eco.capsule()["tile"]]
	var best := {}
	var near := INF
	for camp in posts():
		var gap := ship.distance_to(_eco.planet.centers[camp["tile"]])
		if seen.has(camp["tile"]):
			gap += 2.0
		if gap < near:
			near = gap
			best = camp
	return best


func _raid() -> void:
	var gate := _gate(mood() != "angry")
	var band: Array = ["hopper", "hopper", "hopper"]
	if mood() == "angry":
		band = BAND.slice(0, 4 + int(anger >= 80.0) * 2)
	var doors := Array(_eco.planet.neighbours[gate["tile"]]).filter(func(t: int) -> bool:
		return _eco.planet.is_walkable(t) and _eco.tile_use(t) != "building")
	for i in band.size() if not doors.is_empty() else 0:
		var heavy: bool = band[i] == "shield"
		_combat.enemies.append({"id": _next_id, "tile": doors[i % doors.size()], "next": -1, "step": 0.0,
			"hp": Combat.ENEMY_HP * (Combat.HEAVY["hp"] if heavy else 1.0), "heavy": heavy, "ink": band[i],
			"home": gate["tile"], "tries": 0, "phase": Combat.Phase.LANDING, "timer": 0.5 + i * 0.7, "target": -1})
		_next_id += 1


## Whether `e` goes its own way instead of storming: robbers, and all who go home.
static func strays(e: Dictionary) -> bool:
	return e.get("ink", "") == "hopper" or e.get("done", false)


## The next tile on the way of a robber, -1 if he stays where he is for now.
func prowl(e: Dictionary) -> int:
	if e["tile"] == e.get("goal", -1):
		_rob(e)
	if e.get("done", false):
		if e["tile"] == e["home"] or _eco.planet.are_neighbours(e["tile"], e["home"]):
			_combat.enemies.erase(e)
			return -1
		e["goal"] = e["home"]
	elif not _eco.flags.has(e.get("goal", -1)) or _watched().has(e["goal"]):
		e["goal"] = _prey(e)
		e["done"] = e["goal"] == -1
		if e["done"]:
			return -1
	var way := _way(e["tile"], e["goal"], _watched())
	if way.size() < 2:
		way = _way(e["tile"], e["goal"])
	if way.size() < 2:
		if e["done"]:  # shut in: he slips away through the mushrooms
			_combat.enemies.erase(e)
		e["done"] = true
		return -1
	return way[1]


## He takes one ware from the flag he stands at and runs.
func _rob(e: Dictionary) -> void:
	e["goal"] = -1
	if e.get("done", false):
		return
	e["tries"] += 1
	var lying: Array = _eco.flags.get(e["tile"], [])
	if lying.is_empty():
		e["done"] = e["tries"] >= TRIES
		return
	var id: int = lying.pop_back()
	var ware: Dictionary = _eco.wares[id]
	var dest: Dictionary = _eco.buildings[ware["dest"]]
	if ware["dest"] != _eco.capsule_id:
		dest["wanted"][ware["type"]] += 1
	_eco.wares.erase(id)
	e["loot"] = ware["type"]
	e["done"] = true
	robbed += 1


## The nearest flag with wares that no watch post sees, or just the nearest.
func _prey(e: Dictionary) -> int:
	var seen := _watched()
	var here: Vector3 = _eco.planet.centers[e["tile"]]
	var best := -1
	var near := INF
	for flag: int in _eco.flags:
		if seen.has(flag):
			continue
		var gap := here.distance_to(_eco.planet.centers[flag]) + (0.0 if not _eco.flags[flag].is_empty() else 1.0)
		if gap < near:
			near = gap
			best = flag
	return best


## Tiles that the ship and watch posts with a guard keep an eye on.
func _watched() -> Dictionary:
	var out := {}
	for b in _eco.buildings:
		if b["state"] == Economy.State.ACTIVE and (b["id"] == _eco.capsule_id or b["type"] == "outpost"
				and Garrison.inside(b) > 0):
			for t in _combat.reach_of(b["type"], b["tile"]):
				out[t] = true
	return out


## The shortest way round houses; the last tile may be anything.
func _way(from: int, to: int, shun := {}) -> PackedInt32Array:
	var prev := {to: -1}
	var queue: Array[int] = [to]
	var head := 0
	while head < queue.size() and not prev.has(from):
		var t := queue[head]
		head += 1
		for n in _eco.planet.neighbours[t]:
			if prev.has(n) or n != from and shun.has(n) and not _in_wood(n):
				continue
			if _eco.planet.is_walkable(n) and not _eco.tile_use(n) in ["building", "camp"]:
				prev[n] = t
				queue.append(n)
	var out := PackedInt32Array()
	var at: int = from if prev.has(from) else -1
	while at != -1:
		out.append(at)
		at = prev[at]
	return out


func state_hash() -> int:
	return str([snappedf(anger, 0.001), gifts, trees, peace, robbed, spots, next_raid, next_post]).hash()
