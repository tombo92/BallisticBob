extends TestCase
## Rivers, bridges, mountains and valleys.


func test_nothing_is_shut_off_and_the_ship_has_room() -> void:
	for n in [2, 3]:
		var lv := Level.load_level(n)
		var p := lv.eco.planet
		var home: int = lv.eco.capsule()["tile"]
		check(p.river.size() > 8, "level %d has a river" % n)
		check(p.terrain.count(Planet.Terrain.PEAK) > 5, "level %d has mountains" % n)
		check(not p.fertile.is_empty(), "level %d has a valley" % n)
		var walk := Landscape._walk_from(p, home)
		var lost := 0
		for t in p.tile_count():
			lost += int(p.is_walkable(t) and not walk.has(t))
		if n == 3:
			check(lost == 0, "level %d: every walkable tile can be reached" % n)
		for t in p.tiles_within(home, 4):
			check(p.terrain[t] != Planet.Terrain.PEAK and not p.river.has(t), "the ship has room")


func test_a_bridge_opens_the_river() -> void:
	var lv := Level.load_level(2)
	var eco := lv.eco
	var border: Territory = eco.border
	eco.border = null  # as if watch posts already held the river
	var p := eco.planet
	var home: int = eco.capsule()["tile"]
	var spans: Array = p.river.keys().filter(func(t: int) -> bool: return eco.site_problem("bridge", t) == "")
	spans.sort_custom(func(a: int, b: int) -> bool:
		return p.centers[a].dot(p.centers[home]) > p.centers[b].dot(p.centers[home]))
	var tile: int = -1 if spans.is_empty() else spans[0]
	check(tile != -1, "there is a place for a bridge")
	check(not p.is_walkable(tile), "water stops walkers")
	eco.capsule()["stock"][Economy.Ware.PLANK] = 30
	eco.capsule()["stock"][Economy.Ware.STONE] = 30
	var problem := eco.build_with_road("bridge", tile)
	check(problem == "", "a bridge can be ordered: " + problem)
	for i in 900:
		lv.advance(0.1)
		if eco.bridged.has(tile):
			break
	check(eco.bridged.has(tile), "the bridge was built")
	check(p.is_walkable(tile), "one can walk over it")
	check(eco.tile_use(tile) == "", "a road may cross it")
	check(eco.site_problem("house", tile) != "", "no house on a bridge")
	eco.border = border
	var again := Level.load_level(2)
	check(Snapshot.restore(again, Snapshot.take(lv)), "the run is taken up")
	check(again.eco.planet.terrain[tile] == Planet.Terrain.FORD, "a kept run keeps its bridge")


func test_stone_at_a_mountain_is_rich_and_valleys_bear_more() -> void:
	var lv := Level.load_level(2)
	var p := lv.eco.planet
	var rich := 0
	for t in p.tile_count():
		rich += int(p.terrain[t] == Planet.Terrain.ROCK and Land.is_rich(lv.eco, t))
	check(rich > 0, "stone lies at the foot of the mountains")
	var floor_tile: int = p.fertile.keys()[0]
	var bare := lv.eco.sites.ground("farm", floor_tile)
	p.fertile.erase(floor_tile)
	check(bare > lv.eco.sites.ground("farm", floor_tile), "a valley garden bears more")


func test_ruins_lie_in_the_valleys() -> void:
	for n in [2, 3]:
		var lv := Level.load_level(n)
		var low := lv.finds.spots.filter(func(s: Dictionary) -> bool: return lv.eco.planet.fertile.has(s["tile"]))
		check(low.size() >= 2, "level %d has two ruins in its valleys" % n)
