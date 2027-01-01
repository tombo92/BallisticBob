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
