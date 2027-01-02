class_name Pathways
extends RefCounted
## Finds where roads go: the shortest way, along what is there already as far as
## that is no detour, and never over poisoned ground. A new road may join or
## cross another one anywhere, not only at its flags.
##
## It also looks after the network while the game runs: what poison has covered
## is given up, whoever was cut off is joined again, and where goods go a long
## way round although the next road is close by, a short cut is laid.
##
## Same rules as Economy: fixed tick, no randomness.

const NEW := 3  ## what a step costs that needs a new road
const KNOWN := 2  ## and one along a road that is there
const JOIN := 2  ## a new flag in the middle of a road
const SHIP_GAIN := 4  ## so much shorter must the way to the ship get for a short cut
const NEXT_DOOR := 21  ## how far houses count as neighbours
const NEXT_DOOR_GAIN := 8  ## and the way to them
const EVERY := 1.0  ## seconds between two looks at the network

var _eco: Economy
var _key := []
var _looked := {}  ## building id -> _key when its ways were looked at last
var _home := {}  ## the ways from the ship's flag, see ways()


func _init(eco: Economy) -> void:
	_eco = eco


## Whether poison keeps roads off `tile`.
static func is_foul(eco: Economy, tile: int) -> bool:
	return eco.blight != null and eco.blight.holds(tile)


# --- Finding a way ----------------------------------------------------------------------


## The best ways from `from` to every tile within `most`: {cost, prev}, both by
## tile. None leads over `blocked`.
func ways(from: int, most := 1 << 30, blocked := -1) -> Dictionary:
	var cost := {from: 0}
	var prev := {from: -1}
	var lanes := _lanes()
	# The costs are small whole numbers: what is reached for n waits in reached[n].
	var reached := [[from]]
	var now := 0
	while now < reached.size():
		for t: int in reached[now]:
			if cost[t] != now:
				continue
			for n in _eco.planet.neighbours[t]:
				if cost.get(n, 1 << 30) <= now + KNOWN or n == blocked:
					continue
				var step := KNOWN if lanes.get(t, {}).has(n) else _new_step(t, n, from)
				var c := now + step
				if step == 0 or c > most or c >= cost.get(n, 1 << 30) or is_foul(_eco, n):
					continue
				cost[n] = c
				prev[n] = t
				while reached.size() <= c:
					reached.append([])
				(reached[c] as Array).append(n)
		now += 1
	return {"cost": cost, "prev": prev}


## What a new road from `t` to its neighbour `n` costs, 0 if there can be none.
func _new_step(t: int, n: int, from: int) -> int:
	var c := NEW
	var use := _eco.tile_use(n)
	if use == "road":
		if not _can_join(n):
			return 0
		c += JOIN
	elif use == "building" or use == "camp" or (use == "" and not Roadworks.is_free(_eco, n)):
		return 0
	if t != from and _eco.tile_use(t) == "road":
		if not _can_join(t):
			return 0
		c += JOIN
	return c


## Nobody puts a flag on a bridge.
func _can_join(tile: int) -> bool:
	return _eco.planet.terrain[tile] != Planet.Terrain.FORD


## tile -> {neighbour -> true} for every step along a road.
func _lanes() -> Dictionary:
	var out := {}
	for r in _eco.roads:
		if r["gone"]:
			continue
		var path: PackedInt32Array = r["path"]
		for i in path.size() - 1:
			out.get_or_add(path[i], {})[path[i + 1]] = true
			out.get_or_add(path[i + 1], {})[path[i]] = true
	return out


## The ways from the ship, kept until something changes.
func _from_ship() -> Dictionary:
	var key := [_eco._occupied.hash(), _eco.flags.keys().hash(), _eco.roads.size(), _eco.cleared.size(),
		hash(_eco.planet.terrain), _eco.blight.tiles().hash() if _eco.blight != null else 0]
	if key != _key:
		_key = key
		_home = ways(_eco.capsule()["flag"])
	return _home


## The tiles from `tile` to the ship, not leading over `taken`; empty if there is no way.
func to_ship(tile: int, taken := -1) -> PackedInt32Array:
	if _eco.capsule_id < 0:
		return PackedInt32Array()
	var path := _back(_from_ship(), tile)
	return path if not taken in path else _back(ways(_eco.capsule()["flag"], 1 << 30, taken), tile)


## What the way from `tile` to the ship costs without `taken`, or -1.
func cost_to_ship(tile: int, taken := -1) -> int:
	if _eco.capsule_id < 0:
		return -1
	var path := _back(_from_ship(), tile)
	var found := _from_ship() if not taken in path else ways(_eco.capsule()["flag"], 1 << 30, taken)
	return found["cost"].get(tile, -1)


static func _back(found: Dictionary, tile: int) -> PackedInt32Array:
	var path := PackedInt32Array()
	var at: int = tile if found["prev"].has(tile) else -1
	while at != -1:
		path.append(at)
		at = found["prev"][at]
	return path


# --- Laying it --------------------------------------------------------------------------


## The stretches of `path` that still need a road, each from one flag or road to the next.
func missing(path: PackedInt32Array) -> Array[PackedInt32Array]:
	var lanes := _lanes()
	var out: Array[PackedInt32Array] = []
	var part := PackedInt32Array()
	for i in path.size():
		if i > 0 and not lanes.get(path[i - 1], {}).has(path[i]):
			if part.is_empty():
				part.append(path[i - 1])
			part.append(path[i])
			if _eco.tile_use(path[i]) != "" or i == path.size() - 1:
				out.append(part)
				part = PackedInt32Array()
	return out


## Builds what is missing of `path`. Whether all of it could be built.
func lay(path: PackedInt32Array) -> bool:
	for part in missing(path):
		for end in [part[0], part[-1]]:
			if not _eco.flags.has(end) and not Roadworks.split(_eco, end):
				return false
		for t in part.slice(1, -1):
			_eco.sites.ease_aside(t)
		if Roadworks.lay_path(_eco, part) == -1:
			return false
	return path.size() > 1


## Joins `flag` to the ship. Whether that worked.
func link(flag: int) -> bool:
	return lay(to_ship(flag))


# --- Looking after the network -------------------------------------------------------------


## Call with every step.
func tick() -> void:
	if _eco.lost or _eco.capsule_id < 0 or _eco.buildings.is_empty():
		return
	var steps := roundi(_eco.time / Economy.TICK)
	var every := roundi(EVERY / Economy.TICK)
	if steps % every != 0:
		return
	_give_up_foul()
	for b in _eco.buildings:
		if b["state"] != Economy.State.DESTROYED and not _eco._on_network(b["flag"]) and link(b["flag"]):
			return
	@warning_ignore("integer_division")
	var b := _eco.buildings[steps / every % _eco.buildings.size()]
	# As long as nothing has changed there is nothing new to find.
	_from_ship()
	if _looked.get(b["id"]) != _key:
		shorten(b)
		_looked[b["id"]] = _key


## Roads under poison are gone, with the rest of their way.
func _give_up_foul() -> void:
	if _eco.blight == null or _eco.blight.tiles().is_empty():
		return
	for r in _eco.roads:
		if not r["gone"] and Array(r["path"]).any(func(t: int) -> bool: return is_foul(_eco, t)):
			Roadworks.give_up(_eco, r)


## Lays the short cut that helps the house `b` most, if there is one.
func shorten(b: Dictionary) -> void:
	if b["state"] == Economy.State.DESTROYED or not _eco._on_network(b["flag"]):
		return
	var ship: int = _eco.capsule()["flag"]
	var best := PackedInt32Array()
	var most := 0
	if b["flag"] != ship:
		most = _gain(b["flag"], ship, cost_to_ship(b["flag"]), SHIP_GAIN)
		if most > 0:
			best = to_ship(b["flag"])
	var around := ways(b["flag"], NEXT_DOOR)
	for other in _eco.buildings:
		var flag: int = other["flag"]
		if other["state"] == Economy.State.DESTROYED or flag == b["flag"] or not around["cost"].has(flag):
			continue
		var gain := _gain(b["flag"], flag, around["cost"][flag], NEXT_DOOR_GAIN)
		if gain > most:
			most = gain
			best = _back(around, flag)
	if most > 0 and not _is_unwanted(best):
		lay(best)


## How much more than `least` a way for `cost` saves against the roads there are.
func _gain(a: int, b: int, cost: int, least: int) -> int:
	var now := _eco._distance(a, b)
	return roundi(now) * KNOWN - cost - least if now != INF and cost > 0 else 0


## The player has taken a road away there.
func _is_unwanted(path: PackedInt32Array) -> bool:
	return missing(path).any(func(part: PackedInt32Array) -> bool:
		return Array(part.slice(1, -1)).any(func(t: int) -> bool: return _eco.unwanted.has(t)))
