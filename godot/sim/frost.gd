class_name Frost
extends RefCounted
## A moon so cold that nothing stands but where it is warm. Bob's ship, mushroom
## stoves and heat wells each warm the ground around them; houses may only go up
## there, and one that gets cold rests until it is warm again. Water is frozen
## and anybody can walk over it. Where it gets warm it thaws: pumps find water,
## and a river stops the Fizzers. Some Glimmers sit in the ice and join the
## village once it melts. Cold towers of the Fizzers freeze the ground around
## them until they are taken; then they warm it.
##
## Same rules as Economy: fixed tick, no randomness.

const HOME := 3  ## tiles the ship warms around itself
const REACH := {"stove": 3, "heatwell": 4}
const BURN := 50.0  ## seconds one dried stalk burns
const TURNED := 4  ## tiles a cold tower warms once it has been taken and turned round
const CHILL := 33.0  ## seconds until the ground round a cold stove freezes again

var sleepers: Array[Dictionary] = []  ## {tile, count, freed} Glimmers in the ice
var army: Army  ## whose cold towers keep the ground around them frozen, or null
var _eco: Economy
var _warm := {}  ## tile -> true
var _cursed := {}  ## tile -> true, round the cold towers that stand
var _sources: Array = []  ## [tile, reach] of all that `_warm` was counted with


## `groups` are the Glimmers in the ice, as {"at": place (see Landscape), "count"}.
func _init(eco: Economy, groups: Array = []) -> void:
	_eco = eco
	_spread()
	for group: Dictionary in groups:
		var tile := _free_near(Landscape.place(eco.planet, eco.capsule()["tile"], group["at"]))
		eco._occupied[tile] = "ice"
		sleepers.append({"tile": tile, "count": int(group["count"]), "freed": false})


func warm(tile: int) -> bool:
	return _warm.has(tile)


func tiles() -> Dictionary:
	return _warm


## Whether a cold tower freezes `tile`, whatever burns beside it.
func cursed(tile: int) -> bool:
	return _cursed.has(tile)


## Share of the moon that is warm, in percent.
func share() -> int:
	return floori(100.0 * _warm.size() / _eco.planet.tile_count())


## Whether a `type` can go up on `tile`: warriors bring their own brazier, and what heats may stand in the cold, as
## long as it is right beside the warm ground.
func takes(type: String, tile: int) -> bool:
	if type == "outpost":
		return not cursed(tile)
	return warm(tile) or (not cursed(tile) and REACH.has(type) and Array(_eco.planet.neighbours[tile]).any(warm))


## Whether `b` gives warmth now. A stove holds it for a while without fuel.
static func heats(b: Dictionary) -> bool:
	if b["state"] != Economy.State.ACTIVE or not REACH.has(b["type"]):
		return false
	return b["type"] != "stove" or b.get("cold", CHILL) < CHILL


## Seconds until the ground round stove `b` freezes, or -1 while it burns.
static func freezes_in(b: Dictionary) -> float:
	return -1.0 if b["timer"] > 0.0 else maxf(0.0, CHILL - b.get("cold", CHILL))


## How many groups have been thawed out.
func freed() -> int:
	return sleepers.filter(func(s: Dictionary) -> bool: return s["freed"]).size()


## Whether a stove inside the border could reach `tile`, once the warmth gets there.
func in_reach(tile: int) -> bool:
	return Array(_eco.planet.tiles_within(tile, REACH["stove"])).any(func(t: int) -> bool:
		return _eco.site_problem("stove", t) in ["", "frozen ground"])


func asleep_at(tile: int) -> Dictionary:
	for s in sleepers:
		if s["tile"] == tile and not s["freed"]:
			return s
	return {}


## Call right after Economy.tick().
func tick() -> void:
	for b in _eco.buildings:
		if b["type"] == "stove" and b["state"] == Economy.State.ACTIVE:
			_burn(b)
	_spread()
	for s in sleepers:
		if not s["freed"] and warm(s["tile"]):
			s["freed"] = true
			_eco._occupied.erase(s["tile"])
			_eco.people.free += s["count"]  # they were here all along, beyond what the woods hold


func _burn(b: Dictionary) -> void:
	b["timer"] = maxf(0.0, b["timer"] - Economy.TICK)
	if b["timer"] == 0.0 and Conquest._use_input(b):
		b["timer"] = BURN
		b["produced"] += 1
	b["cold"] = 0.0 if b["timer"] > 0.0 else minf(CHILL, b.get("cold", CHILL) + Economy.TICK)


func _spread() -> void:
	var now: Array = [[_eco.capsule()["tile"], HOME]]
	for b in _eco.buildings:
		if heats(b):
			now.append([b["tile"], REACH[b["type"]]])
	var cold := []
	for camp: Dictionary in army.camps if army != null else []:
		if not camp["razed"]:
			cold.append([camp["tile"], camp.get("cold", 0)])
		elif camp.has("post") and _eco.buildings[camp["post"]]["state"] == Economy.State.ACTIVE:
			now.append([camp["tile"], TURNED])
	if [now, cold] == _sources:
		return
	_sources = [now, cold]
	_cursed = {}
	for source: Array in cold:
		for t in _eco.planet.tiles_within(source[0], source[1]):
			_cursed[t] = true
	_warm = {}
	for source: Array in now:
		for t in _eco.planet.tiles_within(source[0], source[1]):
			if not _cursed.has(t):
				_warm[t] = true
	freeze()
	_eco.thaws += 1
	_eco.sites.touch()
	_eco.sites.changes += 1


## Water is ice wherever it is not warm.
func freeze() -> void:
	_eco.planet.frozen = {}
	for t in _eco.planet.tile_count():
		if _eco.planet.terrain[t] == Planet.Terrain.LAKE and not _warm.has(t):
			_eco.planet.frozen[t] = true


func _free_near(tile: int) -> int:
	for t in _eco.planet.tiles_within(tile, 4):
		if _eco.planet.is_buildable(t) and _eco.tile_use(t) == "" and not warm(t):
			return t
	return tile


func state_hash() -> int:
	return str([_sources, sleepers, _warm.size()]).hash()
