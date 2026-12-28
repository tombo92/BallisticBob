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
	var before := eco.roads.size()
	var inner: int = eco.roads[0]["path"][1]
	var flags := eco.flags.size()
	var bow := PackedVector3Array()
	for k in 30:
		var out := sin(PI * k / 29.0) * 0.3
		bow.append((line[k] + line[k].cross(line[-1]).normalized() * out).normalized())
	check(Roadworks.redraw(eco, inner, bow) == "", "it takes another way")
	check(eco.roads[0]["gone"] and eco.roads.size() > before, "the old one is gone")
	check(eco._distance(eco.capsule()["flag"], goal) < INF, "and both ends are still joined")
	check(eco.flags.size() >= flags - 1, "with flags on the way")
	var near := 0
	var tiles := 0
	for r in eco.roads:
		if not r["gone"]:
			for t in r["path"]:
				tiles += 1
				near += int(Roadworks._nearest_on(bow, eco.sites.spot(t)).distance_to(eco.sites.spot(t)) < 0.06)
	check(near >= tiles * 0.7, "it lies along the line (%d of %d)" % [near, tiles])
	for r in eco.roads:
		if not r["gone"] and r["path"].size() > 2:
			check(Roadworks.remove(eco, r["path"][1]) == "", "nobody needs it, so it can go")
			break
	check(eco.roads.all(func(r: Dictionary) -> bool: return r["gone"]), "with all of its parts")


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


func test_wares_survive_roadworks() -> void:
	var lv := _level()
	var eco := lv.eco
	eco.capsule()["stock"][Economy.Ware.PLANK] = 12
	eco.build_with_road("woodcutter", _meadow(lv, "woodcutter"))
	var cutter := eco.buildings[-1]
	var redrawn := 0
	for i in 60:
		eco.advance(0.7)
		var before := eco.wares.size()
		for r in eco.roads.duplicate():
			if r["gone"] or r["path"].size() < 3:
				continue
			var tile: int = r["path"][1]
			var at := eco.sites.spot(tile)
			var line := PackedVector3Array([(at + _aside(at, i) * 0.1).normalized(), at])
			check(Roadworks.redraw(eco, tile, line) == "", "redrawn in full use")
			redrawn += 1
			break
		check(eco.wares.size() == before, "no ware is lost")
		for r in eco.roads:
			if not r["gone"]:
				check(Roadworks.remove(eco, r["path"][1]) != "" if r["path"].size() > 2 else true, "the only road stays")
	check(redrawn > 5, "there was something to redraw (%d)" % redrawn)
	eco.advance(60.0)
	check(cutter["state"] == Economy.State.ACTIVE, "the cutter is finished all the same")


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
	var road := -1
	for r in lv.eco.roads:
		if r["path"].size() > 2:
			road = r["path"][1]
	if road != -1:
		ui._start_redraw(road)
		var at := lv.eco.sites.spot(road)
		check(hand.press(at), "a road is drawn from any point of it")
		for k in 8:
			hand.drag((at + _aside(at, 0.5) * 0.02 * k).normalized())
		hand.release()
		check(ui.road_edit == -1, "one swipe is enough")
	await tree.process_frame
	main.queue_free()
	DirAccess.remove_absolute("user://test_sites_progress.json")
	await tree.process_frame
