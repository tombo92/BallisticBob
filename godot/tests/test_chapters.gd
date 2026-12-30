extends TestCase
## Long levels in chapters, and keeping a run.


func test_long_levels_have_chapters() -> void:
	for n in [2, 3]:
		var lv := Level.load_level(n)
		check(lv.chapters.size() == n + 1, "level %d explains the new things, then one big goal" % n)
		check(not lv.chapters.back()["goal"].has("buildings") and not lv.chapters.back()["goal"].has("store"),
				"the big goal leaves the way open")
		check(lv.chapter == 0 and not lv.combat.waves.is_empty(), "the first one is open")
		check(Chapters.summary(lv) != "", "and says what it asks for")
		for part: Dictionary in lv.chapters:
			var store: Dictionary = part["goal"].get("store", {})
			for key: String in store:
				check(int(store[key]) <= Economy.FULL[Level.WARE_KEYS[key]], "the store can hold %d %s" % [store[key], key])


func test_a_chapter_ends_and_the_next_begins() -> void:
	var lv := Level.load_level(2)
	lv.army = null
	lv.combat.waves.clear()
	check(DemoLevel.place_near(lv.eco, "hunter", lv.eco.capsule()["tile"]) != -1, "a lodge is asked for")
	lv.advance(90.0)
	check(lv.chapter == 1, "nothing left of chapter 1, on to 2")
	check(not lv.combat.waves_done(), "with waves of its own")
	check(lv.result == "", "the level goes on")


func test_a_kept_run_goes_on_exactly_as_before() -> void:
	for n in [2, 3]:
		var lv := Level.load_level(n)
		var id := DemoLevel.place_near(lv.eco, "barracks", lv.eco.capsule()["tile"])
		lv.eco.buildings[id]["drill"] = "ram"
		lv.advance(130.0)
		var bytes := Snapshot.take(lv)
		var other := Level.load_level(n)
		check(Snapshot.restore(other, bytes), "level %d takes it" % n)
		for _i in 3:
			lv.advance(60.0)
			other.advance(60.0)
			check(other.eco.state_hash() == lv.eco.state_hash(), "level %d: same economy" % n)
			check(other.combat.state_hash() == lv.combat.state_hash(), "level %d: same fight" % n)
		if lv.army != null:
			check(other.army.state_hash() == lv.army.state_hash(), "same warriors")
		check(not Snapshot.restore(Level.load_level(5 - n), bytes), "not onto another level")


func test_the_long_levels_can_be_won_and_take_half_an_hour() -> void:
	for n in [2, 3]:
		var player := ChapterPlayer.new(Level.load_level(n))
		player.play()
		var lv := player.level
		print("        level %d, chapters at %s" % [n, ", ".join(player.log)])
		check(lv.result == "won", "level %d is won (%s, %s)" % [n, lv.result, Chapters.summary(lv)])
		check(lv.eco.time >= 1800.0, "level %d takes half an hour (%s)" % [n, Names.clock(lv.eco.time)])
