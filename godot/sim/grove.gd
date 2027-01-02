class_name Grove
extends RefCounted
## The mushroom gardener. Felled woods take very long to come back by
## themselves, so somebody has to plant: one tile after the other inside a bed
## the player lays out. Where woods were felled they stand again soon, and open
## meadow in a bed the player has laid becomes new wood, as long as it keeps
## clear of houses and roads. Seedlings keep nobody from building: then they are gone.
##
## Same rules as Economy: fixed tick, no randomness.

const RANGE := 6  ## tiles from the house to the middle of the furthest bed
const SIZES := [1, 2]  ## radius of a small and a large bed
const RIPE := 60.0  ## seconds until a planted tile is wood again
const ASTRAY := 0.2  ## what wood is worth where no cutter goes
const LOOK := 2.0  ## seconds between two looks for a free spot


static func tick(eco: Economy) -> void:
	for t: int in eco.seedlings.keys():
		_grow(eco, t)
	for b in eco.buildings:
		if b["type"] == "grower" and b["state"] == Economy.State.ACTIVE:
			_work(eco, b)


## The middle of the bed of `b`. Until the player chooses one, the gardener does, and moves on when it is full.
static func bed(eco: Economy, b: Dictionary) -> int:
	if not b.has("bed"):
		b["bed_size"] = SIZES[1]
		b["bed"] = _best_bed(eco, b)
	return b["bed"]


static func tiles(eco: Economy, b: Dictionary) -> PackedInt32Array:
	var middle := bed(eco, b)
	return eco.planet.tiles_within(middle, b["bed_size"])


## Moves the bed to `tile`, or as near to it as the gardener walks. Returns where it is now.
static func move_bed(eco: Economy, b: Dictionary, tile: int) -> int:
	var goal := eco.planet.centers[tile]
	var best := -1
	for t in eco.planet.tiles_within(b["tile"], RANGE):
		if best == -1 or eco.planet.centers[t].distance_to(goal) < eco.planet.centers[best].distance_to(goal):
			best = t
	bed(eco, b)
	b["bed"] = best
	b["bed_chosen"] = true
	_start_over(b)
	return best


## Small bed or large bed, by turns.
static func resize_bed(eco: Economy, b: Dictionary) -> void:
	bed(eco, b)
	b["bed_size"] = SIZES[1] if b["bed_size"] == SIZES[0] else SIZES[0]
	b["bed_chosen"] = true
	_start_over(b)


## {"wood", "young", "free"}: tiles of the bed that stand, that grow, and that can still be planted.
static func count(eco: Economy, b: Dictionary) -> Dictionary:
	var out := {"wood": 0, "young": 0, "free": 0}
	for t in tiles(eco, b):
		if eco.seedlings.has(t):
			out["young"] += 1
		elif eco.planet.terrain[t] == Planet.Terrain.FOREST and not eco.cleared.has(t):
			out["wood"] += 1
		elif _wants(eco, b, t):
			out["free"] += 1
	return out


## A gardener whose bed is planted all over, or {}.
static func idler(eco: Economy) -> Dictionary:
	for b in eco.buildings:
		if b["type"] == "grower" and b["state"] == Economy.State.ACTIVE and count(eco, b)["free"] == 0:
			return b
	return {}


## Whether `b` would plant `tile`. Meadow is building ground: only where the player has laid the bed, or where a
## cutter has nothing left to fell.
static func _wants(eco: Economy, b: Dictionary, tile: int) -> bool:
	return can_plant(eco, tile) and (b.get("bed_chosen", false) or b.get("in_need", false) \
			or eco.planet.terrain[tile] == Planet.Terrain.FOREST)


static func can_plant(eco: Economy, tile: int) -> bool:
	if eco.seedlings.has(tile) or not _can_stand(eco, tile):
		return false
	if eco.planet.terrain[tile] == Planet.Terrain.FOREST:
		return eco.cleared.has(tile)
	# New wood leaves a tile free all round whatever is built, or it would wall the village in.
	return eco.planet.is_buildable(tile) \
			and not Array(eco.planet.neighbours[tile]).any(func(n: int) -> bool: return eco.tile_use(n) != "")


## The tile `b` plants next, or -1: felled woods before meadow, the nearest first.
static func next_spot(eco: Economy, b: Dictionary) -> int:
	var best := -1
	var least := INF
	for t in tiles(eco, b):
		if not _wants(eco, b, t):
			continue
		var gap := eco.planet.centers[t].distance_to(eco.sites.spot(b["tile"]))
		if eco.planet.terrain[t] != Planet.Terrain.FOREST:
			gap += 10.0
		if gap < least:
			least = gap
			best = t
	return best


## Share of its growth a planted tile has behind it, 0..1.
static func growth(eco: Economy, tile: int) -> float:
	return clampf(eco.seedlings.get(tile, 0.0) / RIPE, 0.0, 1.0)


## Free, clean ground. Mushrooms do not mind the cold, and the gardener may go beyond the border.
static func _can_stand(eco: Economy, tile: int) -> bool:
	if eco.tile_use(tile) != "" or Land.is_crowded(eco, tile):
		return false
	return eco.blight == null or not eco.blight.holds(tile)


static func _grow(eco: Economy, tile: int) -> void:
	if eco.tile_use(tile) != "" or Land.is_crowded(eco, tile):
		eco.seedlings.erase(tile)
		eco.sites.changes += 1
		return
	eco.seedlings[tile] += Economy.TICK
	if eco.seedlings[tile] < RIPE - 1e-6:
		return
	eco.seedlings.erase(tile)
	eco.cleared.erase(tile)
	eco.planted += 1
	if eco.planet.terrain[tile] != Planet.Terrain.FOREST:
		eco.planet.terrain[tile] = Planet.Terrain.FOREST
		eco.sown[tile] = true
	eco.sites.changes += 1


static func _work(eco: Economy, b: Dictionary) -> void:
	if not Craft.is_manned(eco, b):
		return
	if b["timer"] == 0.0:
		if eco.time < b.get("look_at", 0.0):
			return
		var spot := next_spot(eco, b)
		if spot == -1:
			b["look_at"] = eco.time + LOOK
			if not b.get("bed_chosen", false):
				b["bed"] = _best_bed(eco, b)
				b["look_at"] += LOOK * 4.0
			return
		b["spot"] = spot
	b["timer"] += Economy.TICK * eco.work_speed * eco.vigor * eco.sites.share(b)
	if b["timer"] < Economy.TYPES["grower"]["cycle"] - 1e-6:
		return
	b["timer"] = 0.0
	if can_plant(eco, b["spot"]):
		eco.seedlings[b["spot"]] = 0.0
		b["produced"] += 1
		eco.sites.changes += 1


## What was on its way to the old bed turns round.
static func _start_over(b: Dictionary) -> void:
	b["timer"] = 0.0
	b["look_at"] = 0.0


## Where the most can be planted that a cutter reaches.
static func _best_bed(eco: Economy, b: Dictionary) -> int:
	var reached := {}
	b["in_need"] = false
	for other in eco.buildings:
		if other["type"] == "woodcutter" and other["state"] != Economy.State.DESTROYED:
			if other["state"] == Economy.State.ACTIVE and Land.next_to_clear(eco, other) == -1:
				b["in_need"] = true
			for t in eco.planet.tiles_within(other["tile"], Land.REACH + Land.FURTHER):
				reached[t] = true
	var worth := {}
	for t in eco.planet.tiles_within(b["tile"], RANGE + SIZES[-1]):
		var wood := eco.planet.terrain[t] == Planet.Terrain.FOREST
		if _wants(eco, b, t):
			worth[t] = 2.0 if wood else 1.0
		else:
			worth[t] = 0.5 * float(wood and not eco.cleared.has(t))
		if not reached.has(t):
			worth[t] *= ASTRAY
	var best: int = b["tile"]
	var most := -INF
	for t in eco.planet.tiles_within(b["tile"], RANGE):
		var sum := 0.0
		for n in eco.planet.tiles_within(t, b["bed_size"]):
			sum += worth[n]
		if sum > most + 1e-6:
			most = sum
			best = t
	return best
