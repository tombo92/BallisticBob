extends TestCase
## Long levels in chapters, and keeping a run.


func test_long_levels_have_chapters() -> void:
	for n in [2, 3, 4]:
		var lv := Level.load_level(n)
		check(lv.chapters.size() == [3, 4, 3][n - 2], "level %d explains the new things, then one big goal" % n)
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
	for n in [2, 3, 4]:
		var lv := Level.load_level(n)
		var id := DemoLevel.place_near(lv.eco, "barracks", lv.eco.capsule()["tile"])
		lv.eco.buildings[id]["drill"] = "archer"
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
		check(not Snapshot.restore(Level.load_level(2 if n > 2 else 3), bytes), "not onto another level")


func test_the_long_levels_can_be_won_and_take_half_an_hour() -> void:
	for n in [2, 3, 4]:
		var player := ChapterPlayer.new(Level.load_level(n))
		player.play()
		var lv := player.level
		print("        level %d, chapters at %s" % [n, ", ".join(player.log)])
		check(lv.result == "won", "level %d is won (%s, %s)" % [n, lv.result, Chapters.summary(lv)])
		check(lv.eco.time / Economy.PACE >= 1800.0, "level %d takes half an hour (%s)" % [n, Names.clock(lv.eco.time)])


func test_a_kept_run_remembers_warriors_and_poisoned_ground() -> void:
	var lv := Level.load_level(2)
	lv.eco.garrison.home.resize(3)
	lv.eco.blight.foul(lv.eco.planet.neighbours[lv.eco.capsule()["tile"]][0])
	var other := Level.load_level(2)
	check(Snapshot.restore(other, Snapshot.take(lv)), "it is taken up")
	check(other.eco.garrison.state_hash() == lv.eco.garrison.state_hash(), "nobody came back to life")
	check(other.eco.blight.state_hash() == lv.eco.blight.state_hash(), "the spots are still there")
	var old: Dictionary = bytes_to_var(Snapshot.take(lv))
	old.erase("garrison")
	old.erase("blight")
	check(Snapshot.restore(Level.load_level(2), var_to_bytes(old)), "a run from before that still opens")


## Until 0.13 each road had a carrier of its own.
func test_a_run_with_a_carrier_per_road_goes_on() -> void:
	var lv := Level.load_level(2)
	lv.eco.capsule()["stock"][Economy.Ware.PLANK] = 10
	lv.eco.capsule()["stock"][Economy.Ware.STONE] = 10
	for t in lv.eco.planet.tile_count():
		if Upkeep.way_length(lv.eco, t) >= 4 and lv.eco.build_with_road("outpost", t) == "":
			break
	lv.advance(0.2)
	var old: Dictionary = bytes_to_var(Snapshot.take(lv))
	var id: int = old["eco"]["wares"].keys()[0]
	for f in old["eco"]["flags"]:
		old["eco"]["flags"][f].erase(id)
	old["eco"]["wares"][id].merge({"carried": true, "flag": -1}, true)
	for r in old["eco"]["roads"]:
		r["carrier"] = {"pos": 1.0, "ware": id, "target": 2.0, "from": -1}
	old["eco"]["porters"] = [{"road": 0, "route": PackedInt32Array([0]), "pos": 0.0}]
	for key in ["next_porter", "maps", "unwanted"]:
		old["eco"].erase(key)
	var other := Level.load_level(2)
	check(Snapshot.restore(other, var_to_bytes(old)), "it is taken up")
	other.advance(90.0)
	check(other.eco.buildings[-1]["state"] == Economy.State.ACTIVE, "and what was carried still arrives")


func test_a_friend_costs_something_in_every_chapter() -> void:
	var plain := Level.load_level(2)
	var lv := Level.load_level(2)
	lv.choose("friend")
	for level: Level in [plain, lv]:
		level._open_chapter(1)
	for i in plain.combat.waves.size():
		check(lv.combat.waves[i]["count"] == plain.combat.waves[i]["count"] + 1, "wave %d has one more" % (i + 1))


func test_the_last_chapter_lets_the_player_call_waves() -> void:
	for n in [2, 3, 4]:
		var lv := Level.load_level(n)
		check(lv.combat.call_bonus() == 0, "not while things are explained")
		lv.combat.waves.clear()
		lv._open_chapter(lv.chapters.size() - 1)
		check(lv.combat.call_bonus() > 0, "level %d: at the end whoever is ready may go on" % n)


func test_level_three_can_replace_its_warriors() -> void:
	var lv := Level.load_level(3)
	check("barracks" in lv.allowed, "a barracks can be built")
	lv.combat.waves.clear()
	var id := DemoLevel.place_near(lv.eco, "barracks", lv.eco.capsule()["tile"])
	Level._finish_now(lv.eco, id)
	lv.eco.buildings[id]["drill"] = "guard"
	var before: int = lv.eco.garrison.home.size()
	lv.advance(Army.DRILL + 20.0)
	check(lv.eco.garrison.home.size() > before, "and drills")
