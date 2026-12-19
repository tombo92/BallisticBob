class_name DemoLevel
extends RefCounted
## The M0 demo: a landing capsule, a small road network and the first
## production chain (mushroom cutter → sawmill, plus a stone quarry), then
## a watch post as a construction site that carriers and a builder finish.
## Used by the playable prototype and by the tests, so both see the same thing.

const PLANET_FREQUENCY := 7
const PLANET_SEED := 4
const START_STOCK := {Economy.Ware.PLANK: 14, Economy.Ware.STONE: 6}
## Order matters: each building is linked by road to the nearest flag that
## already exists. The capsule is placed separately.
const BUILD_ORDER := ["woodcutter", "quarry", "sawmill", "outpost"]


static func build() -> Economy:
	var eco := Economy.new(Planet.new(PLANET_FREQUENCY, PLANET_SEED))
	var home := capsule_site(eco.planet)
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
			var had_flag := eco.flags.has(flag)
			var id := eco.place_building(type, t, flag)
			if id == -1:
				continue
			if had_flag or _link_to_network(eco, flag):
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


static func _link_to_network(eco: Economy, flag: int) -> bool:
	var others := []
	for f in eco.flags:
		if f != flag:
			others.append([eco.planet.centers[f].distance_to(eco.planet.centers[flag]), f])
	others.sort()
	for pair in others:
		if eco.connect_flags(flag, pair[1]) != -1:
			return true
	return false
