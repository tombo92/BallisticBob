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
