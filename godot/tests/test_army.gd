extends TestCase
## Warriors drilled at watch posts and the Fizzer camps they are sent to.


func _level() -> Level:
	return skirmish()


func test_camps_stand_outside_the_border() -> void:
	var lv := _level()
	check(lv.army.camps.size() == 2, "two camps")
	for camp in lv.army.camps:
		check(not lv.eco.border.holds(camp["tile"]), "outside the first border")
		check(lv.army.camp_at(camp["tile"]) == camp["id"], "found where it stands")


func test_a_watch_post_drills_what_it_is_told() -> void:
	var lv := _level()
	var post := DemoLevel.place_near(lv.eco, "outpost", lv.eco.capsule()["tile"])
	lv.eco.capsule()["stock"][Economy.Ware.METAL] = 3
	lv.advance(60.0)
	check(lv.army.at_home() == 0, "nobody drills without a word")
	lv.eco.buildings[post]["drill"] = "hopper"
	lv.advance(40.0)
	check(lv.army.pool["hopper"] >= 2, "hoppers are ready (%d)" % lv.army.pool["hopper"])
	check(lv.eco.stored(Economy.Ware.METAL) < 3, "metal was used")


func test_the_right_kind_wins_and_the_wrong_one_does_not() -> void:
	for kind: String in ["thrower", "hopper"]:
		var lv := _level()
		lv.combat.waves.clear()
		lv.army.camps[0]["guards"] = [{"kind": "thrower", "hp": Army.HP}, {"kind": "thrower", "hp": Army.HP}]
		lv.army.pool["shield" if kind == "thrower" else kind] = 3
		var wanted := {"shield": 3, "hopper": 3}
		check(lv.army.send(0, wanted) == "", "they set out")
		var weaker := lv.combat.weaker
		lv.advance(60.0)
		if kind == "thrower":
			check(lv.army.camps[0]["razed"], "shields take a camp of throwers")
			check(lv.army.pool["shield"] >= 1, "who is left comes home")
			check(lv.combat.weaker == weaker + 1 and lv.eco.border.holds(lv.army.camps[0]["tile"]), "its land is yours")
		else:
			check(not lv.army.camps[0]["razed"], "hoppers fail against throwers")
			check(lv.army.at_home() == 0 and lv.army.squads.is_empty(), "and do not come back")


func test_the_tower_of_a_camp_shoots_back() -> void:
	var lv := _level()
	lv.combat.waves.clear()
	lv.army.camps[0]["guards"] = [{"kind": "thrower", "hp": Army.HP}]
	lv.army.pool["shield"] = 1
	lv.army.send(0, {"shield": 1})
	for _i in 600:
		lv.tick()
		if lv.army.camps[0]["shot_at"] > 0.0:
			break
	check(not lv.army.squads[0]["fighting"], "it shoots before they are at the walls")
	check(lv.army.squads[0]["units"][0]["hp"] < Army.HP, "and they are hurt")


func test_poisoned_ground_is_cleaned_once_the_camp_has_fallen() -> void:
	var lv := _level()
	lv.combat.waves.clear()
	var tile: int = lv.army.camps[0]["tile"]
	var beside: int = lv.eco.planet.neighbours[tile][0]
	check(lv.eco.blight.holds(beside), "the ground round a camp is poisoned")
	lv.advance(30.0)
	check(lv.eco.blight.holds(beside), "and stays while the camp stands")
	lv.army.camps[0]["razed"] = true
	lv.advance(400.0)
	check(not lv.eco.blight.holds(beside), "the Glimmers clean it")


func test_nobody_leaves_an_empty_house() -> void:
	var lv := _level()
	check(lv.army.send(0, {"shield": 3}) == "no warriors", "nobody to send")


func test_level_two_is_won_with_posts_and_warriors() -> void:
	var lv := _level()
	var home: int = lv.eco.capsule()["tile"]
	lv.eco.capsule()["stock"][Economy.Ware.METAL] = 2 * Forge.COST
	var posts: Array[int] = []
	for _i in 2:
		posts.append(DemoLevel.place_near(lv.eco, "outpost", home))
	DemoLevel.place_near(lv.eco, "mine", home)
	DemoLevel.place_near(lv.eco, "smelter", home)
	lv.advance(60.0)
	for id in posts:
		Forge.fit(lv.eco, lv.eco.buildings[id], "twin")
	for second in 1500:
		var camp := -1
		for c in lv.army.camps:
			if not c["razed"]:
				camp = c["id"]
				break
		if camp != -1:
			# Drill what beats most of the guards, send when there are enough.
			var guards: Array = lv.army.camps[camp]["guards"]
			var i := 0
			for id in posts:
				var foe: String = guards[mini(i, guards.size() - 1)]["kind"]
				lv.eco.buildings[id]["drill"] = Army.BEATS.find_key(foe)
				i += 2
			if lv.army.at_home() >= guards.size() + 2 and lv.army.squads.is_empty():
				lv.army.send(camp, lv.army.pool)
		lv.advance(1.0)
		if lv.result != "":
			break
	check(lv.result == "won", "won (%s, %s after %s)" % [lv.result, lv.goal_text(), Names.clock(lv.eco.time)])
	print("        level 2 in %s, %d buildings lost" % [Names.clock(lv.eco.time), lv.eco.fallen])
