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
