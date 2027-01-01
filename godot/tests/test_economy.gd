extends TestCase
## Flags, roads, carriers, builders and production on a hand-made settlement.

var eco: Economy


## A capsule with one straight road to a second flag, on a planet whose
## terrain is all meadow so placement never depends on the seed.
func _flat() -> Dictionary:
	var p := Planet.new(6, 1)
	p.terrain.fill(Planet.Terrain.MEADOW)
	eco = Economy.new(p)
	var home := 0
	var home_flag: int = p.neighbours[home][0]
	eco.place_building("capsule", home, home_flag, true)
	# A flag four steps away, along a straight walk away from the capsule.
	var path := _walk(p, home_flag, home, 4)
	eco.place_flag(path[-1])
	var road := eco.build_road(path)
	return {"home_flag": home_flag, "far_flag": path[-1], "road": road, "path": path}


func _walk(p: Planet, from: int, avoid: int, steps: int) -> PackedInt32Array:
	var path := PackedInt32Array([from])
	var used := {avoid: true, from: true}
	for i in steps:
		var cur := path[-1]
		var best := -1
		for n in p.neighbours[cur]:
			if used.has(n):
				continue
			var away := p.centers[n].distance_to(p.centers[avoid])
			if best == -1 or away > p.centers[best].distance_to(p.centers[avoid]):
				best = n
		used[best] = true
		path.append(best)
	return path


func test_flags_keep_their_distance() -> void:
	var s := _flat()
	var next_to: int = eco.planet.neighbours[s["far_flag"]][0]
	check(not eco.can_place_flag(next_to), "no flag right next to another")
	check(not eco.place_flag(s["far_flag"]), "no second flag on a flag")


func test_road_rules() -> void:
	var s := _flat()
	check(s["road"] == 0, "straight road between two flags is accepted")
	check(eco.build_road(s["path"]) == -1, "no second road between the same flags")
	check(eco.build_road(PackedInt32Array([s["home_flag"]])) == -1, "a road needs two tiles")
	var gap := PackedInt32Array([s["path"][0], s["path"][2]])
	check(eco.build_road(gap) == -1, "road tiles must touch")


func test_building_needs_a_flag_next_to_it() -> void:
	var s := _flat()
	var site: int = s["path"][2]
	check(eco.placement_problem("outpost", site, s["far_flag"]) != "", "road tile is taken")
	var far: int = s["far_flag"]
	var spot := -1
	for n in eco.planet.neighbours[far]:
		if not eco._occupied.has(n) and not eco.flags.has(n):
			spot = n
			break
	check(eco.placement_problem("outpost", spot, far) == "", "free tile next to a flag works")
	check(eco.placement_problem("castle", spot, far) == "unknown building", "unknown type refused")


func test_construction_site_gets_materials_builder_and_finishes() -> void:
	var s := _flat()
	eco.capsule()["stock"][Economy.Ware.PLANK] = 5
	eco.capsule()["stock"][Economy.Ware.STONE] = 5
	var far: int = s["far_flag"]
	var spot := -1
	for n in eco.planet.neighbours[far]:
		if eco.placement_problem("outpost", n, far) == "":
			spot = n
			break
	var id := eco.place_building("outpost", spot, far)
	check(id > 0, "outpost placed")
	check(eco.builders.size() == 1, "a builder sets off")
	var carried := false
	for _i in 50:
		eco.tick()
		for r in eco.roads:
			carried = carried or r["carrier"]["ware"] != -1
	check(carried, "the carrier picks up material within 5 s")
	eco.advance(60.0)
	var b: Dictionary = eco.buildings[id]
	check(b["builder_here"], "builder arrived")
	check(b["state"] == Economy.State.ACTIVE, "outpost finished, progress %.2f" % b["progress"])
	check(eco.stored(Economy.Ware.PLANK) == 2 and eco.stored(Economy.Ware.STONE) == 2,
		"exactly the cost left the store")
	check(eco.wares.is_empty(), "no ware left on the way")


func test_site_without_road_waits_for_one() -> void:
	var s := _flat()
	eco.capsule()["stock"][Economy.Ware.PLANK] = 5
	eco.capsule()["stock"][Economy.Ware.STONE] = 5
	# A second, unconnected flag with a site on it.
	var lonely := -1
	for t in eco.planet.tile_count():
		if eco.can_place_flag(t) and eco.planet.centers[t].dot(eco.planet.centers[0]) < -0.5:
			lonely = t
			break
	var site := -1
	for n in eco.planet.neighbours[lonely]:
		if eco.placement_problem("outpost", n, lonely) == "":
			site = n
			break
	var id := eco.place_building("outpost", site, lonely)
	eco.advance(20.0)
	check(eco.buildings[id]["state"] == Economy.State.CONSTRUCTION, "nothing arrives without a road")
	check(eco.builders.is_empty(), "no builder walks off-road")
	check(eco.connect_flags(lonely, s["far_flag"]) != -1, "road to the site")
	check(eco.builders.size() == 1, "the builder sets off once the road exists")
	eco.advance(120.0)
	check(eco.buildings[id]["state"] == Economy.State.ACTIVE, "finished after the road came")


## A lot at once, more than the roads can carry quickly: it may take a while,
## but nothing may stay unfinished because wares wait for each other.
func test_a_busy_village_never_jams() -> void:
	for number in [2, 3]:
		for stock in [20, 80]:
			var eco := Level.load_level(number).eco
			for w in [Economy.Ware.PLANK, Economy.Ware.STONE, Economy.Ware.METAL]:
				eco.capsule()["stock"][w] = stock
			for type in ["cannon", "shipyard", "outpost", "woodcutter", "cannon", "outpost", "quarry", "sawmill",
					"outpost", "wall", "woodcutter", "dryer"]:
				DemoLevel.place_near(eco, type, eco.capsule()["tile"])
			eco.advance(320.0)
			var open := eco.buildings.filter(func(b: Dictionary) -> bool: return b["state"] != Economy.State.ACTIVE)
			check(open.is_empty(), "level %d with %d of each: %d sites are never finished" % [number, stock, open.size()])


func test_a_mine_stops_when_the_ore_is_gone() -> void:
	var lv := Level.load_level(2)
	var eco := lv.eco
	lv.combat.waves.clear()
	var id := DemoLevel.place_near(eco, "mine", eco.capsule()["tile"])
	Level._finish_now(eco, id)
	var mine := eco.buildings[id]
	eco.advance(30.0)
	check(mine["produced"] > 0 and not mine["dry"], "it digs")
	for t in eco.planet.tiles_within(mine["tile"], Land.REACH + Land.FURTHER):
		if eco.planet.terrain[t] == Planet.Terrain.ROCK:
			eco.cleared[t] = eco.time
	eco.advance(20.0)
	var made: int = mine["produced"]
	eco.advance(60.0)
	check(mine["produced"] == made and mine["dry"], "without rock nothing comes out of it")
	check(SidePanel.status_text(eco, mine).begins_with("No rock left"), "and it says so")
