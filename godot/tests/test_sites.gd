extends TestCase
## Free placing: houses beside the middle of a tile, neighbours, and roads that
## are drawn with a finger.


func _level() -> Level:
	return Level.load_level(1, [])


func _meadow(lv: Level, type: String) -> int:
	return Tutorial.new(lv).suggest(type)


## A direction along the ground, `angle` round from the capsule.
func _aside(at: Vector3, angle: float) -> Vector3:
	return Flora.tangent(at).rotated(at, angle)


func test_a_house_stands_where_the_finger_is() -> void:
	var eco := _level().eco
	eco.border = null  # open ground anywhere on the planet
	var tried := 0
	for t in eco.planet.tile_count():
		var ring := eco.planet.tiles_within(t, 2)
		if not Array(ring).all(func(n: int) -> bool: return eco.planet.is_buildable(n) and eco.tile_use(n) == ""):
			continue
		for i in 6:
			var wish := (eco.planet.centers[t] + _aside(eco.planet.centers[t], i) * 0.012 * i).normalized()
			var site := eco.sites.settle("sawmill", wish)
			check(not site.is_empty() and site["at"].distance_to(wish) < 0.002, "open ground takes it anywhere")
		tried += 1
	check(tried > 3, "there is open ground (%d)" % tried)


func test_houses_keep_their_distance() -> void:
	var lv := _level()
	var eco := lv.eco
	var home := eco.sites.spot(eco.capsule()["tile"])
	for w in eco.capsule()["stock"]:
		eco.capsule()["stock"][w] = 200
	for i in 14:
		var wish := (home + _aside(home, i * 2.4) * (0.13 + 0.03 * i)).normalized()
		var site := eco.sites.settle("sawmill", wish)
		if site.is_empty():
			continue
		var door := _aside(site["at"], i * 1.3)
		check(eco.build_with_road("sawmill", site["tile"], site["at"], door) in ["", "no road"], "it can be built")
	check(eco.buildings.size() > 7, "many fit around the ship (%d)" % eco.buildings.size())
	for a in eco.buildings:
		for b in eco.buildings:
			var gap := eco.sites.spot(a["tile"]).distance_to(eco.sites.spot(b["tile"]))
			check(a == b or gap > Sites.HOUSE_ROOM - 0.003, "%d and %d are %.3f apart" % [a["id"], b["id"], gap])
	eco.advance(400.0)
	var done := eco.buildings.filter(func(b: Dictionary) -> bool: return b["state"] == Economy.State.ACTIVE).size()
	check(done == eco.buildings.size(), "carriers find every one of them (%d of %d)" % [done, eco.buildings.size()])


func test_nothing_is_built_on_water_wood_or_rock() -> void:
	var lv := _level()
	var eco := lv.eco
	var placed := 0
	for t in eco.planet.tile_count():
		var at := eco.sites.fit(t, eco.planet.centers[t]) if eco.planet.is_buildable(t) else Vector3.ZERO
		if at != Vector3.ZERO:
			for n in eco.planet.neighbours[t]:
				if not eco.planet.is_buildable(n):
					check(at.distance_to(eco.planet.centers[n]) > Sites.SHORE_ROOM - 0.003, "%d keeps off %d" % [t, n])
					placed += 1
		if not eco.planet.is_buildable(t):
			check(eco.site_problem("sawmill", t) != "" and not eco.can_place_flag(t), "no house and no road on %d" % t)
	check(placed > 20, "there are shores and forest edges (%d)" % placed)


func test_workshops_clear_their_surroundings() -> void:
	var lv := _level()
	var eco := lv.eco
	eco.capsule()["stock"][Economy.Ware.PLANK] = 20
	check(eco.build_with_road("woodcutter", _meadow(lv, "woodcutter")) == "", "a cutter stands")
	var cutter := eco.buildings[-1]
	Level._finish_now(eco, cutter["id"])
	var tile := Land.next_to_clear(eco, cutter)
	check(tile != -1 and not Land.is_open(eco, tile), "there is forest next to it")
	for i in Land.LOADS:
		cutter["produced"] += 1
		Land.work(eco, cutter)
	check(Land.is_open(eco, tile) and eco.planet.terrain[tile] == Planet.Terrain.FOREST, "it is cleared")
	check(eco.site_problem("sawmill", tile) != "not buildable", "and can be built on")
	Upkeep.demolish(eco, cutter)
	eco.advance(Land.REGROW + 1.0)
	check(not Land.is_open(eco, tile), "the mushrooms are back")
	eco.cleared[tile] = eco.time - Land.REGROW - 1.0
	eco.planet.terrain[tile] = Planet.Terrain.ROCK
	eco.advance(1.0)
	check(Land.is_open(eco, tile), "rock never comes back")


func test_the_door_decides_where_the_flag_is() -> void:
	var lv := _level()
	var eco := lv.eco
	var tile := _meadow(lv, "sawmill")
	var at := eco.planet.centers[tile]
	var seen := {}
	for i in 6:
		var door := _aside(at, i * TAU / 6.0)
		var flag := eco.flag_for("sawmill", tile, at, door)
		check(flag != -1, "there is a flag whichever way it looks")
		seen[flag] = true
	check(seen.size() > 1, "and it goes round with the door")


func test_the_ground_decides_what_a_workshop_brings() -> void:
	var eco := _level().eco
	var shares := {}
	for t in eco.planet.tile_count():
		shares[eco.sites.feeding("woodcutter", t)] = eco.sites.ground("woodcutter", t)
	check(shares.size() > 3 and shares.keys().min() == 0, "places differ (%s)" % [shares])
	check(shares[shares.keys().max()] >= shares[1] * 2.0, "the thick of the forest gives twice the edge")
	check(eco.sites.ground("sawmill", 0) == 1.0, "a mill does not care")


func test_neighbours_help_and_bother() -> void:
	var lv := _level()
	var eco := lv.eco
	var tile := _meadow(lv, "farm")
	eco.build_with_road("farm", tile)
	var farm := eco.buildings[-1]
	Level._finish_now(eco, farm["id"])
	var alone: float = farm["ground"]
	check(eco.sites.share(farm) == alone, "alone the ground decides")
	var mill := eco.sites.settle("sawmill", eco.sites.spot(tile))
	check(eco.sites.effect_on("sawmill", mill["at"])[0]["gain"] < 0.0, "the player is told about the dust")
	eco.build_with_road("sawmill", mill["tile"], mill["at"])
	var dusty := eco.buildings[-1]
	check(eco.sites.share(farm) == alone, "a site makes no dust yet")
	Level._finish_now(eco, dusty["id"])
	check(eco.sites.share(farm) < alone * 0.8, "a sawmill does")
	Upkeep.demolish(eco, dusty)
	check(eco.sites.share(farm) == alone, "and it is over when it goes")
	for type in Sites.LIKES:
		for other in Sites.LIKES[type]:
			check(Economy.TYPES.has(type) and Economy.TYPES.has(other), "%s and %s exist" % [type, other])


func test_a_road_follows_the_finger() -> void:
	var lv := _level()
	var eco := lv.eco
	var home := eco.sites.spot(eco.capsule()["flag"])
	var line := PackedVector3Array()
	var goal := -1
	for i in 6:
		line = PackedVector3Array()
		for k in 30:
			line.append((home + _aside(home, i) * 0.5 * k / 29.0).normalized())
		goal = eco.sites.nearest_tile(line[-1])
		if Roadworks.draw(eco, eco.capsule()["flag"], line) == "":
			break
	check(not eco.roads.is_empty() and eco.flags.has(goal), "a new road leads to the end of the line")
	for r in eco.roads:
		if not r["gone"] and r["path"].size() > 2:
			check(Roadworks.remove(eco, r["path"][1]) == "", "nobody needs it, so it can go")
			break
	check(eco.roads.all(func(r: Dictionary) -> bool: return r["gone"]), "with all of its parts")


## The straight way from `a` over open meadow, `steps` long, or nothing.
func _meadow_walk(eco: Economy) -> PackedInt32Array:
	var home: int = eco.capsule()["flag"]
	for t in eco.planet.tile_count():
		var path := eco._free_path(home, t)
		if path.size() == 9 and eco.can_place_flag(t):
			return path
	return PackedInt32Array()


func test_a_house_beside_a_road_joins_it_right_there() -> void:
	var eco := _level().eco
	eco.border = null
	var path := _meadow_walk(eco)
	eco.place_flag(path[-1])
	check(eco.build_road(path) != -1, "one long road without flags on it")
	var before := eco._occupied.size()
	var beside := -1
	for t in eco.planet.neighbours[path[4]]:
		if eco.site_problem("dryer", t) == "":
			beside = t
	check(eco.build_with_road("dryer", beside) == "", "a house goes up beside the middle of it")
	check(eco.buildings[-1]["flag"] in path, "its flag is on the road")
	check(eco._occupied.size() == before, "and no other road is laid")
	check(eco._distance(eco.capsule()["flag"], path[-1]) == 8.0, "the road still leads on")


func test_a_long_way_round_gets_a_short_cut() -> void:
	var eco := _level().eco
	eco.border = null
	var home: int = eco.capsule()["flag"]
	var goal := -1
	var round_about := PackedInt32Array()
	for t in eco.planet.tile_count():
		var near := eco._free_path(home, t)
		if near.size() != 5 or not eco.can_place_flag(t):
			continue
		var closed := near.slice(1, -1)
		for c in closed:
			eco._occupied[c] = "road"
		for c in closed.duplicate():
			for n in eco.planet.neighbours[c]:
				if Roadworks.is_free(eco, n) and n != t and not eco.planet.are_neighbours(n, home):
					closed.append(n)
					eco._occupied[n] = "road"
		round_about = eco._free_path(home, t)
		for c in closed:
			eco._occupied.erase(c)
		if round_about.size() >= 10:
			goal = t
			break
	check(goal != -1, "a place with a long and a short way")
	eco.place_flag(goal)
	eco.build_road(round_about)
	var house := -1
	for n in eco.planet.neighbours[goal]:
		if house == -1 and eco.placement_problem("dryer", n, goal) == "":
			house = eco.place_building("dryer", n, goal, true)
	check(eco._distance(home, goal) >= 9.0, "goods go round about")
	eco.pathways.shorten(eco.buildings[house])
	check(eco._distance(home, goal) <= 6.0, "until there is a short cut (%d)" % eco._distance(home, goal))
	var tile := -1
	for r in eco.roads:
		if r["id"] > 0 and not r["gone"] and r["path"].size() > 2 and tile == -1 and not r.get("split", false):
			tile = r["path"][1]
	check(Roadworks.remove(eco, tile) == "", "the player takes it away")
	eco.pathways.shorten(eco.buildings[house])
	check(eco._distance(home, goal) >= 9.0, "then it stays away")


func test_roads_keep_off_poisoned_ground() -> void:
	var lv := Level.load_level(2)
	var eco := lv.eco
	lv.combat.waves.clear()
	eco.capsule()["stock"][Economy.Ware.PLANK] = 20
	eco.capsule()["stock"][Economy.Ware.STONE] = 20
	var tile := -1
	for t in eco.planet.tile_count():
		if tile == -1 and eco.site_problem("dryer", t) == "" and Upkeep.way_length(eco, eco.flag_for("dryer", t)) >= 5:
			tile = t
	check(eco.build_with_road("dryer", tile) == "", "a house far off")
	var flag: int = eco.buildings[-1]["flag"]
	var path := eco._walk_route(eco.capsule()["flag"], flag)
	@warning_ignore("integer_division")
	eco.blight.foul(path[path.size() / 2])
	eco.people.crew["cleaner"] = 0
	lv.advance(3.0)
	var is_clean := func() -> bool:
		return eco.roads.all(func(r: Dictionary) -> bool:
			return r["gone"] or not Array(r["path"]).any(func(t: int) -> bool: return eco.blight.holds(t)))
	check(is_clean.call(), "no road leads over poison")
	check(eco.blight.holds(flag) or eco._on_network(flag), "and the house is joined another way")
	for w: int in eco.wares:
		check(eco.wares[w]["carried"] or w in eco.flags[eco.wares[w]["flag"]], "no ware is lost")
	eco.blight.foul(eco.capsule()["flag"])
	check(not eco.blight.holds(eco.capsule()["flag"]), "the ship's own flag stays clean")
	eco.people.crew["cleaner"] = 6
	lv.advance(120.0)
	check(eco._on_network(flag) and eco.buildings[-1]["state"] == Economy.State.ACTIVE, "in the end it is built")


func test_feet_turn_a_trail_into_a_paved_road() -> void:
	var lv := _level()
	var eco := lv.eco
	eco.capsule()["stock"][Economy.Ware.PLANK] = 20
	eco.build_with_road("woodcutter", _meadow(lv, "woodcutter"))
	var road := eco.roads[0]
	check(Roadworks.level_of(road) == 0, "a new road is a trail")
	eco.advance(20.0)
	check(road["wear"] > 0, "carriers wear it in")
	for i in Roadworks.WEAR.size():
		road["wear"] = Roadworks.WEAR[i]
		check(Roadworks.level_of(road) == i and Roadworks.PACE[i] >= 1.0, "level %d" % i)
	check(Materials.ROADS.size() == Roadworks.WEAR.size() and Names.ROADS.size() == Roadworks.WEAR.size(), "all dressed")


func test_the_finger_moves_turns_and_builds() -> void:
	var main: Node = preload("res://scenes/main.tscn").instantiate()
	main.progress = Progress.new()
	main.progress.path = "user://test_sites_progress.json"
	main.progress.researched = ["sawmill"]
	main.starts_with_film = false
	tree.root.add_child(main)
	await tree.process_frame
	main.start_level(1)
	await tree.process_frame
	var ui: GameUI = main.ui
	ui.cards.close()
	var lv: Level = main.current_level
	var hand: Hand = main.view.hand
	ui.on_tile(_meadow(lv, "sawmill"))
	ui.panel.pick("sawmill")
	var from: Vector3 = hand.site["at"]
	check(hand.press(from), "the house can be taken hold of")
	hand.drag((from + _aside(from, 2.0) * 0.03).normalized())
	hand.release()
	var now: Vector3 = hand.site["at"]
	check(now.distance_to(from) > 0.004, "and moves along")
	var way := hand.facing()
	hand.turn()
	check(way.angle_to(hand.facing()) > 0.4, "the button turns it")
	check(hand.press((now + hand.facing() * Hand.KNOB).normalized()), "so does the knob")
	hand.drag((now + _aside(now, 1.0) * 0.2).normalized())
	hand.release()
	check(hand.facing().angle_to(_aside(now, 1.0)) < 0.1, "it looks to the finger")
	check(not hand.press(-now), "elsewhere the finger turns the planet")
	await tree.process_frame
	ui.panel.build()
	var b := lv.eco.buildings[-1]
	check(b["type"] == "sawmill" and lv.eco.sites.spot(b["tile"]).distance_to(now) < 0.002, "it is built right there")
	check(lv.eco.sites.thing_at(now) == b["tile"], "and a tap there finds it")
	for _i in 3:
		await tree.process_frame
	await tree.process_frame
	main.queue_free()
	DirAccess.remove_absolute("user://test_sites_progress.json")
	await tree.process_frame
