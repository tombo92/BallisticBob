class_name DemoLevel
extends RefCounted
## The M0 demo: a landing capsule, a small road network and the first
## production chain (mushroom cutter → sawmill, plus a stone quarry), then
## a watch post as a construction site that carriers and a builder finish.
## Used by the playable prototype and by the tests, so both see the same thing.

const PLANET_FREQUENCY := 7
const PLANET_SEED := 4
const LAKE := 5  ## steps from the capsule to the middle of the lake
const START_STOCK := {Economy.Ware.PLANK: 14, Economy.Ware.STONE: 6}
## Order matters: each building is linked by road to the nearest flag that
## already exists. The capsule is placed separately.
const PATH_WIDE := 5  ## steps before a post at the ore where the path to it is wide
const ORE_TILES := 4  ## rocks with ore in a place a level names
const DETOUR := 7  ## no house where the road to it would be longer
const BUILD_ORDER := ["woodcutter", "dryer", "quarry", "sawmill", "outpost"]


static func build() -> Economy:
	var eco := Economy.new(Planet.new(PLANET_FREQUENCY, PLANET_SEED))
	var home := capsule_site(eco.planet)
	add_lake(eco.planet, home, LAKE)
	eco.place_building("capsule", home, _flag_tile(eco, "capsule", home), true)
	for w in START_STOCK:
		eco.capsule()["stock"][w] = START_STOCK[w]
	for type in BUILD_ORDER:
		place_near(eco, type, home)
	return eco


## A meadow tile with forest and rock both close by and room around it.
static func capsule_site(planet: Planet) -> int:
	var best := -1
	var best_score := INF
	for t in planet.tile_count():
		if not planet.is_buildable(t) or absf(planet.centers[t].y) > 0.5:
			continue
		var free := 0
		var forest := 99
		var rock := 99
		var ring := planet.tiles_within(t, 4)
		for n in ring:
			if planet.is_buildable(n):
				free += 1
		for r in range(1, 6):
			for n in planet.tiles_within(t, r):
				if forest == 99 and planet.terrain[n] == Planet.Terrain.FOREST:
					forest = r
				if rock == 99 and planet.terrain[n] == Planet.Terrain.ROCK:
					rock = r
		if forest < 3 or rock < 3:
			continue  # keep the capsule out of the woods
		var score := forest + rock - free * 0.1
		if score < best_score:
			best_score = score
			best = t
	return best


## A lake near the capsule, `far` steps away, where it takes the most meadow.
## Call it before anything but the capsule stands.
static func add_lake(planet: Planet, home: int, far: int) -> int:
	var inner := planet.tiles_within(home, far - 1)
	var best := -1
	var most := 0
	for t in planet.tiles_within(home, far):
		if t in inner or not planet.is_buildable(t):
			continue
		var room := 0
		for n in planet.tiles_within(t, 1):
			room += int(planet.is_buildable(n))
		if room > most:
			most = room
			best = t
	if best != -1:
		planet.dig_lake(best, planet.tiles_within(home, far - 2))
	return best


## Uranium shines through the rock nearest to `far` steps from the capsule. Where it
## lies there is meadow close by, so somebody can dig for it.
static func add_vein(planet: Planet, home: int, far: int) -> int:
	var seen := planet.tiles_within(home, far - 1)
	for r in range(far, 9):
		for t in planet.tiles_within(home, r):
			if t in seen or planet.terrain[t] != Planet.Terrain.ROCK:
				continue
			var room := Array(planet.neighbours[t]).filter(func(n: int) -> bool: return planet.is_buildable(n)).size()
			if room >= 2:
				planet.terrain[t] = Planet.Terrain.VEIN
				return t
	return -1


## A few rocks together on the meadow around `near`, for a mine.
static func add_rocks(planet: Planet, near: int) -> void:
	for t in planet.tiles_within(near, 1):
		if planet.is_buildable(t):
			planet.terrain[t] = Planet.Terrain.ROCK


## Rocks with ore in them behind the camp on `camp`, as seen from `home`. Mines work only
## at such rocks then.
static func add_ore(planet: Planet, camp: int, home: int) -> void:
	var ground := Array(planet.tiles_within(camp, 2)).filter(func(t: int) -> bool:
		return t != camp and planet.terrain[t] in [Planet.Terrain.MEADOW, Planet.Terrain.ROCK, Planet.Terrain.FOREST])
	var middle := planet.centers[home]
	ground.sort_custom(func(a: int, b: int) -> bool:
		return planet.centers[a].distance_to(middle) > planet.centers[b].distance_to(middle))
	for t: int in ground.slice(0, ORE_TILES):
		planet.terrain[t] = Planet.Terrain.ROCK
		planet.ore[t] = true
	# The Inkcaps have trodden a path through the woods, and near their post it is so wide
	# that no single house shuts the ore off.
	var path := Array(planet.way(home, camp))
	for t: int in path.slice(-PATH_WIDE):
		path.append_array(planet.neighbours[t])
	for t: int in path:
		if not planet.ore.has(t) and planet.terrain[t] in [Planet.Terrain.FOREST, Planet.Terrain.ROCK]:
			planet.terrain[t] = Planet.Terrain.MEADOW


## Hot water comes up on the meadow nearest to `near` with room for a house beside it.
static func add_spring(planet: Planet, near: int) -> int:
	for t in planet.tiles_within(near, 4):
		var room := Array(planet.neighbours[t]).filter(func(n: int) -> bool: return planet.is_buildable(n)).size()
		if planet.is_buildable(t) and room >= 4:
			planet.terrain[t] = Planet.Terrain.SPRING
			return t
	return -1


## Places `type` on the free tile closest to `near` that works for it and can
## be reached by road, and links its flag to the nearest existing flag.
static func place_near(eco: Economy, type: String, near: int) -> int:
	var planet := eco.planet
	for r in range(1, 10):
		var ring := planet.tiles_within(near, r)
		ring.sort()
		for t in ring:
			var flag := _flag_tile(eco, type, t)
			if flag == -1:
				continue
			# The house must not stand in the way of its own road.
			var had := eco._occupied.has(t)
			if not had:
				eco._occupied[t] = "building"
			var way := Upkeep.way_length(eco, flag)
			if not had:
				eco._occupied.erase(t)
			if way == -1 or way > DETOUR:
				continue
			var had_flag := eco.flags.has(flag)
			var id := eco.place_building(type, t, flag)
			if id == -1:
				continue
			if had_flag or eco.link_to_network(flag):
				return id
			push_error("DemoLevel: no road to %s" % type)
			return id
	return -1


static func _flag_tile(eco: Economy, type: String, tile: int) -> int:
	var options := Array(eco.planet.neighbours[tile])
	options.sort()
	for f in options:
		if eco.placement_problem(type, tile, f) == "":
			return f
	return -1
