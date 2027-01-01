extends TestCase
## The bar that says what to do next, and time running faster when idle.


func test_the_bar_walks_through_level_one() -> void:
	var lv := Level.load_level(1)
	var guide := FirstGuide.new(lv)
	var next := Objective.of(lv, guide)
	check(next["kind"] == "build" and next["tile"] != -1, "first something to build (%s)" % [next])
	for type: String in lv.goal["buildings"]:
		lv.eco.build_with_road(type, guide.suggest(type))
	next = Objective.of(lv, guide)
	check(next["kind"] == "wait", "then waiting (%s)" % [next])
	for _i in 150:
		host(lv)
		lv.advance(1.0)
	next = Objective.of(lv, guide)
	check(next["tile"] == lv.eco.capsule()["tile"], "then the ship (%s)" % [next])
	lv.result = "won"
	check(Objective.of(lv, guide).is_empty(), "nothing after the level")


func test_the_logbook_has_a_page_for_every_step() -> void:
	var ids := Notes.PAGES.map(func(p: Dictionary) -> String: return p["id"])
	for n in Level.COUNT:
		var lv := Level.load_level(n + 1)
		var readable := Notes.pages(n + 1).map(func(p: Dictionary) -> String: return p["id"])
		for type: String in lv.allowed:
			check(Notes.SAME.get(type, type) in readable, "level %d: a page about the %s" % [n + 1, type])
	check(Notes.page_for(Level.load_level(1), {"kind": "ship"}) == "ship" and "story" in ids, "the ship has one")


func test_a_house_on_the_only_uranium_is_named() -> void:
	var lv := Level.load_level(3)
	var vein := Array(lv.eco.planet.terrain).find(Planet.Terrain.VEIN)
	for t in lv.eco.planet.tiles_within(vein, 2):
		lv.eco.build_with_road("house", t)
	var guide := WarGuide.new(lv)
	check(guide.suggest("pit") == -1, "nowhere to dig")
	var out := Objective._chapter_build(lv, guide, {"key": "pit", "have": 0, "need": 1})
	check("Tear something down" in out["text"] and lv.eco.tile_use(out["tile"]) == "building", str(out))


func test_ruins_still_to_be_found_are_named_and_shown() -> void:
	var lv := Level.load_level(2)
	lv._open_chapter(2)
	# All towers taken and every wave beaten, as on Tom's screen.
	for camp in lv.army.camps:
		camp["razed"] = true
	lv.combat.next_wave = lv.combat.waves.size()
	for i in 3:
		lv.finds.spots[i]["found"] = true
	var next := Objective.of(lv, null)
	check(next["kind"] == "finds" and next["text"] == "Find the ruins: 3/6", "it asks for ruins (%s)" % [next])
	check(lv.finds.spots.any(func(s: Dictionary) -> bool: return s["tile"] == next["tile"] and not s["found"]),
			"and leads to one that is not found yet")
	for spot in lv.finds.spots:
		spot["found"] = true
	lv.tick()
	check(lv.result == "won", "with the last one the level is won")


func test_idle_carriers_are_named_when_nobody_is_free() -> void:
	var lv := Level.load_level(5)
	lv.eco.people.free = 0
	lv.eco.people.cap = 0
	lv.advance(1.0)
	check(Objective.of(lv, null)["kind"] != "crew", "no empty house, nothing to say")
	var id := DemoLevel.place_near(lv.eco, "farm", lv.eco.capsule()["tile"])
	Level._finish_now(lv.eco, id)
	lv.eco.buildings[id]["skill"] = -1.0
	check(Objective.of(lv, null)["kind"] == "crew", "an empty one and idle carriers")
