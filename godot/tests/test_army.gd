extends TestCase
## Attackers drilled at a barracks and the Fizzer camps they are sent to.


func _level() -> Level:
	return skirmish()


func test_camps_stand_outside_the_border() -> void:
	var lv := _level()
	check(lv.army.camps.size() == 2, "two camps")
	for camp in lv.army.camps:
		check(not lv.eco.border.holds(camp["tile"]), "outside the first border")
		check(lv.army.camp_at(camp["tile"]) == camp["id"], "found where it stands")


func test_every_camp_has_a_chieftain_with_a_weakness() -> void:
	var lv := _level()
	for camp in lv.army.camps:
		var chiefs: Array = camp["guards"].filter(func(g: Dictionary) -> bool: return g.get("chief", false))
		check(chiefs.size() == 1 and chiefs[0] == camp["guards"][-1], "one chieftain, who stands last")
		check(chiefs[0]["hp"] == Army.HP * Army.CHIEF_HP, "who stands longer")
		check(Army.BEATS[Army.weakness(chiefs[0]["kind"])] == chiefs[0]["kind"], "and has a weakness")
		check(Army.full_strength(camp) == camp["guards"].size() * Army.HP + Army.HP, "the bar counts him twice")


func test_a_barracks_drills_what_it_is_told() -> void:
	var lv := _level()
	var house := DemoLevel.place_near(lv.eco, "barracks", lv.eco.capsule()["tile"])
	lv.eco.capsule()["stock"][Economy.Ware.METAL] = 3
	lv.advance(60.0)
	check(lv.army.at_home() == 0, "nobody drills without a word")
	lv.eco.buildings[house]["drill"] = "ram"
	lv.advance(40.0)
	check(lv.army.pool["ram"] >= 2, "rams are ready (%d)" % lv.army.pool["ram"])
	check(lv.eco.stored(Economy.Ware.METAL) < 3, "metal was used")


func test_a_watch_post_drills_no_attackers() -> void:
	var lv := _level()
	var post := DemoLevel.place_near(lv.eco, "outpost", lv.eco.capsule()["tile"])
	lv.eco.capsule()["stock"][Economy.Ware.METAL] = 3
	lv.eco.buildings[post]["drill"] = "raider"
	lv.advance(60.0)
	check(lv.army.at_home() == 0, "it only guards")


func test_the_right_kind_wins_and_the_wrong_one_does_not() -> void:
	for kind: String in ["raider", "catapult"]:
		var lv := _level()
		lv.combat.waves.clear()
		lv.army.camps[0]["guards"] = [{"kind": "thrower", "hp": Army.HP}, {"kind": "thrower", "hp": Army.HP}]
		lv.army.pool[kind] = 3
		check(lv.army.send(0, {kind: 3}) == "", "they set out")
		var weaker := lv.combat.weaker
		lv.advance(60.0)
		if kind == "raider":
			check(lv.army.camps[0]["razed"], "raiders take a camp of throwers")
			check(lv.army.pool["raider"] >= 1, "who is left comes home")
			check(lv.combat.weaker == weaker + 1 and lv.eco.border.holds(lv.army.camps[0]["tile"]), "its land is yours")
		else:
			check(not lv.army.camps[0]["razed"], "catapults fail against throwers")
			check(lv.army.at_home() == 0 and lv.army.squads.is_empty(), "and do not come back")


func test_the_tower_of_a_camp_shoots_back() -> void:
	var lv := _level()
	lv.combat.waves.clear()
	lv.army.camps[0]["guards"] = [{"kind": "thrower", "hp": Army.HP}]
	lv.army.pool["raider"] = 1
	lv.army.send(0, {"raider": 1})
	_until_it_shoots(lv)
	check(not lv.army.squads[0]["fighting"], "it shoots before they are at the walls")
	check(lv.army.squads[0]["units"][0]["hp"] < Army.HP, "and they are hurt")


func test_a_ram_takes_the_shots_of_the_tower() -> void:
	var lv := _level()
	lv.combat.waves.clear()
	lv.army.pool["raider"] = 1
	lv.army.pool["ram"] = 1
	lv.army.send(0, {"raider": 1, "ram": 1})
	_until_it_shoots(lv)
	for u: Dictionary in lv.army.squads[0]["units"]:
		if u["kind"] == "ram":
			near(u["hp"], Army.HP - Army.HURT * Army.RAM_HULL, 0.001, "its hull holds most of it")
		else:
			near(u["hp"], Army.HP, 0.001, "and shields the others")


func test_a_warrior_in_the_woods_is_hidden_and_shoots() -> void:
	var lv := _level()
	lv.combat.waves.clear()
	var tile := -1
	for t in lv.eco.planet.centers.size():
		if lv.eco.planet.terrain[t] == Planet.Terrain.FOREST and lv.army.is_cover(t):
			tile = t
			break
	check(lv.army.station("raider", tile) == "no warriors", "nobody to post")
	lv.army.pool["raider"] = 1
	check(lv.army.station("raider", tile) == "", "posted")
	var beside: int = lv.eco.planet.neighbours[tile][0]
	lv.combat.enemies.append({"id": 900, "tile": beside, "next": -1, "step": 0.0, "hp": Combat.ENEMY_HP,
		"heavy": false, "phase": Combat.Phase.ATTACKING, "timer": 0.0, "target": -1})
	lv.army.tick()
	near(lv.combat.enemies[-1]["hp"], Combat.ENEMY_HP - Army.POST_DAMAGE * Army.AMBUSH, 0.001, "out of the dark")
	near(lv.army.posts[0]["hp"], Army.HP, 0.001, "nobody finds it")
	lv.army.call_back(tile)
	check(lv.army.pool["raider"] == 1 and lv.army.posts.is_empty(), "and it comes home")


func test_a_taken_camp_is_a_watch_post() -> void:
	var lv := _level()
	lv.combat.waves.clear()
	lv.eco.garrison = Garrison.new(lv.eco, 2)
	var camp: Dictionary = lv.army.camps[0]
	camp["guards"] = [{"kind": "thrower", "hp": Army.HP}]
	lv.army.pool["raider"] = 3
	lv.army.send(0, {"raider": 3})
	lv.advance(60.0)
	check(camp["razed"] and camp.has("post"), "the squad moves in")
	var post: Dictionary = lv.eco.buildings[camp["post"]]
	check(post["type"] == "outpost" and Garrison.inside(post) >= 1, "somebody holds it")
	check(lv.eco.border.holds(camp["tile"]), "and its land")
	post["men"] = [{"hp": 0.01, "rank": 0}]
	lv.eco.garrison.home.clear()
	lv.eco.garrison.defend(post, {"hp": 9.0}, 1.0)
	check(not lv.eco.border.holds(camp["tile"]), "which can be lost again")
	check(lv.army.camps_left() == 1, "the camp itself stays beaten")


func test_guards_from_close_posts_go_along() -> void:
	var lv := _level()
	lv.combat.waves.clear()
	lv.eco.garrison = Garrison.new(lv.eco, 9)
	var camp: Dictionary = lv.army.camps[0]
	camp["guards"] = [{"kind": "thrower", "hp": Army.HP}]
	check(lv.army.guards_near(0) == 0, "nobody is close")
	var id := DemoLevel.place_near(lv.eco, "outpost", camp["tile"])
	Level._finish_now(lv.eco, id)
	lv.advance(30.0)
	var spare := lv.army.guards_near(0)
	check(spare == 2, "two can be spared (%d)" % spare)
	check(lv.army.send(0, {"guard": 2}) == "", "they set out without a barracks")
	check(Garrison.inside(lv.eco.buildings[id]) == 1, "one stays")
	lv.advance(60.0)
	check(camp["razed"] and Garrison.inside(lv.eco.buildings[camp["post"]]) >= 1, "and hold what they took")


func _until_it_shoots(lv: Level) -> void:
	for _i in 600:
		lv.tick()
		if lv.army.camps[0]["shot_at"] > 0.0:
			break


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
	check(lv.army.send(0, {"raider": 3}) == "no warriors", "nobody to send")


func test_level_two_is_won_with_posts_and_attackers() -> void:
	var lv := _level()
	var home: int = lv.eco.capsule()["tile"]
	lv.eco.capsule()["stock"][Economy.Ware.METAL] = 2 * Forge.COST
	# Posts and two barracks to begin with.
	for ware in [Economy.Ware.PLANK, Economy.Ware.STONE]:
		lv.eco.capsule()["stock"][ware] += 12
	var posts: Array[int] = []
	for _i in 2:
		posts.append(DemoLevel.place_near(lv.eco, "outpost", home))
	var houses: Array[int] = []
	for _i in 2:
		houses.append(DemoLevel.place_near(lv.eco, "barracks", home))
	DemoLevel.place_near(lv.eco, "mine", home)
	DemoLevel.place_near(lv.eco, "smelter", home)
	lv.advance(60.0)
	for id in posts:
		Forge.fit(lv.eco, lv.eco.buildings[id], "twin")
	for second in 1500:
		# A barracks that the raiders pull down is built again.
		if second % 30 == 0:
			# Nor does it farm: drills and feasts need the larder filled.
			for ware in [Economy.Ware.FOOD, Economy.Ware.WATER]:
				lv.eco.capsule()["stock"][ware] += 2
			houses = houses.filter(func(id: int) -> bool: return lv.eco.buildings[id]["state"] != Economy.State.DESTROYED)
			if houses.size() < 2:
				lv.eco.capsule()["stock"][Economy.Ware.PLANK] += 3  # this fight has no sawmill
				var again := DemoLevel.place_near(lv.eco, "barracks", home)
				if again >= 0:
					houses.append(again)
		var camp := -1
		for c in lv.army.camps:
			if not c["razed"]:
				camp = c["id"]
				break
		if camp != -1:
			# Drill what beats most of the guards, send when there are enough.
			var guards: Array = lv.army.camps[camp]["guards"]
			var i := 0
			for id in houses:
				var foe: String = guards[mini(i, guards.size() - 1)]["kind"]
				lv.eco.buildings[id]["drill"] = Army.BEATS.find_key(foe)
				i += 2
			if lv.army.at_home() >= guards.size() + 2 and lv.army.squads.is_empty():
				lv.army.send(camp, lv.army.pool)
		host(lv)
		lv.advance(1.0)
		if lv.result != "":
			break
	check(lv.result == "won", "won (%s, %s after %s)" % [lv.result, lv.goal_text(), Names.clock(lv.eco.time)])
	print("        level 2 in %s, %d buildings lost" % [Names.clock(lv.eco.time), lv.eco.fallen])


func test_the_camp_panel_names_the_guards() -> void:
	var lv := Level.load_level(2)
	var panel := CampPanel.new(lv.army)
	tree.root.add_child(panel)
	panel.open(0)
	var told := panel.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check("Guards: Shields 2, Throwers 3" in told, "it says who waits there: %s" % [told])
	panel.queue_free()
	await tree.process_frame
