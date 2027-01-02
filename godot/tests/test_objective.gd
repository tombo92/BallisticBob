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
	lv.eco.border.claim_for_good(vein, 9)
	for t in lv.eco.planet.tiles_within(vein, 2):
		lv.eco.build_with_road("house", t)
	var guide := WarGuide.new(lv)
	check(guide.suggest("pit") == -1, "nowhere to dig")
	var out := Objective._chapter_build(lv, guide, {"key": "pit", "have": 0, "need": 1})
	check("Tear something down" in out["text"] and lv.eco.tile_use(out["tile"]) == "building", str(out))


func test_uranium_beyond_the_border_wants_watch_posts() -> void:
	var lv := Level.load_level(3)
	var guide := WarGuide.new(lv)
	lv._open_chapter(2)
	var vein := Array(lv.eco.planet.terrain).find(Planet.Terrain.VEIN)
	check(guide.out_of_reach("pit") == vein, "the border does not reach the uranium")
	check(guide.out_of_reach("mine") == -1, "ore is in every rock here")
	var task := {"key": "pit", "have": 0, "need": 1}
	var gap := INF
	for i in 4:
		var next := Objective._chapter_build(lv, guide, task)
		if next["type"] != "outpost":
			break
		check("towards the uranium" in next["text"], str(next))
		var now := lv.eco.planet.centers[next["tile"]].distance_to(lv.eco.planet.centers[vein])
		check(now < gap, "every post comes closer")
		gap = now
		check(lv.eco.build_with_road("outpost", next["tile"]) == "", "and can be built")
		Level._finish_now(lv.eco, lv.eco.buildings[-1]["id"])
		lv.eco.buildings[-1]["men"] = [{"hp": 1.0, "rank": 0}]
	var last := Objective._chapter_build(lv, guide, task)
	check(last["type"] == "pit" and guide.suggest("pit") != -1, "then the mine has its place (%s)" % last)


func test_the_ore_of_the_inkcaps_is_won_or_given() -> void:
	var lv := Level.load_level(5)
	var ink := lv.eco.ink
	var guide := InkGuide.new(lv)
	lv._open_chapter(2)
	lv.eco.sight.lift_all()
	var task := {"key": "mine", "have": 0, "need": 1}
	check(lv.eco.planet.ore.size() == DemoLevel.ORE_TILES, "only these rocks have ore")
	check(guide._metal_step() == "", "nobody is sent for ore that is not there yet")
	check("take the post or bring gifts" in Objective._chapter_build(lv, guide, task)["text"], "both ways are named")
	var beside := -1
	for t in lv.eco.planet.tiles_within(lv.eco.planet.ore.keys()[0], 2):
		if Land.is_open(lv.eco, t) and beside == -1:
			beside = t
	check(lv.eco._terrain_problem("mine", beside) == "ink ore", "the ore is theirs")
	ink.course = "peace"
	check("Gifts open the way" in Objective._chapter_build(lv, guide, task)["text"], "a friend brings gifts")
	ink.gifts = Inkfolk.WELCOME
	check(lv.eco._terrain_problem("mine", beside) == "", "after two he may dig")
	check(ink.land().has(ink.hall()["tile"]), "but the rest stays closed")
	ink.attacked()
	check(lv.eco._terrain_problem("mine", beside) == "ink ore", "whoever attacks them loses that")
	check(Objective._chapter_build(lv, guide, task)["text"] == "Drill attackers at the barracks"
			or "barracks" in Objective._chapter_build(lv, guide, task)["text"], "war needs attackers first")
	lv.army.camps[0]["razed"] = true
	check(lv.eco._terrain_problem("mine", beside) == "", "a conquered post gives the ore")


func test_quarries_leave_the_ore_alone_and_it_never_ends() -> void:
	var lv := Level.load_level(5)
	var ore: int = lv.eco.planet.ore.keys()[0]
	check(Land.feeds(lv.eco, "mine", ore) and not Land.feeds(lv.eco, "quarry", ore), "ore is for mines")
	var mine := {"type": "mine", "tile": ore, "produced": Land.ORE_LOADS}
	Land.work(lv.eco, mine)
	check(not lv.eco.cleared.has(ore), "and there is no end to it")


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


func test_a_village_without_water_is_told_so() -> void:
	var lv := Level.load_level(5)
	lv._open_chapter(1)
	check(not "No water" in Objective.of(lv, InkGuide.new(lv))["text"], "there is a pump")
	for b in lv.eco.buildings:
		if b["type"] == "well":
			b["state"] = Economy.State.DESTROYED
	lv.eco.capsule()["stock"][Economy.Ware.WATER] = 0
	check(Objective.of(lv, InkGuide.new(lv))["type"] == "well", "now it is the first thing to build")


func test_the_house_that_shuts_off_the_ore_is_named() -> void:
	var lv := Level.load_level(5)
	var eco := lv.eco
	eco.ink.course = "peace"
	eco.ink.gifts = Inkfolk.WELCOME
	eco.border.claim_for_good(eco.planet.ore.keys()[0], 9)
	var ore: int = eco.planet.ore.keys()[0]
	check(Objective._shuts_off(lv, ore) == -1, "the way is open")
	# Water all round but for one gap, and there stands a house.
	var camp: int = lv.army.camps[0]["tile"]
	var inner := eco.planet.tiles_within(camp, 2)
	var gap := -1
	for t in eco.planet.way(eco.capsule()["tile"], camp):
		if t in eco.planet.tiles_within(camp, 3) and not t in inner and gap == -1:
			gap = t
	for t in eco.planet.tiles_within(camp, 3):
		if t != gap and not t in inner:
			eco.planet.terrain[t] = Planet.Terrain.LAKE
	check(eco.build_with_road("outpost", gap) == "", "a post fits into the gap")
	check(Objective._shuts_off(lv, ore) == gap, "nothing gets past it")
	lv._open_chapter(2)
	eco.sight.lift_all()
	var guide := InkGuide.new(lv)
	var task := {"key": "mine", "have": 0, "need": 1}
	var next := Objective._chapter_build(lv, guide, task)
	check("No road to" in next["text"] and next["tile"] == gap, str(next))
	Upkeep.demolish(eco, eco.building_at(gap))
	next = Objective._chapter_build(lv, guide, task)
	check(next["type"] == "mine", "once it is gone the mine has its place (%s)" % next)


func test_a_war_without_metal_is_told_the_other_way() -> void:
	var lv := Level.load_level(5)
	lv._open_chapter(2)
	lv.eco.sight.lift_all()
	lv.eco.ink.course = "war"
	lv.eco.capsule()["stock"][Economy.Ware.METAL] = 0
	var next := Objective._chapter_build(lv, InkGuide.new(lv), {"key": "mine", "have": 0, "need": 1})
	check("bring gifts" in next["text"] and next["kind"] == "ink", str(next))
