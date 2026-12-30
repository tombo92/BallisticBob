extends TestCase
## Water and food, the glimmers as workers, what they learn, and Bob's ship.


func _place(lv: Level, type: String) -> Dictionary:
	return lv.eco.buildings[DemoLevel.place_near(lv.eco, type, lv.eco.capsule()["tile"])]


func test_everybody_eats_and_drinks() -> void:
	var lv := Level.load_level(1)
	var had := [lv.eco.stored(Economy.Ware.WATER), lv.eco.stored(Economy.Ware.FOOD)]
	lv.advance(Needs.EVERY + 0.2)
	check([lv.eco.stored(Economy.Ware.WATER), lv.eco.stored(Economy.Ware.FOOD)] == [had[0] - 1, had[1] - 1], "one of each")
	check(lv.eco.vigor == 1.0, "nobody is weak")


func test_a_shortage_slows_but_never_loses() -> void:
	var lv := Level.load_level(1)
	lv.eco.capsule()["stock"][Economy.Ware.WATER] = 0
	check(lv.needs.lasts(Economy.Ware.WATER) <= Needs.EVERY, "it can be seen coming")
	lv.advance(Needs.EVERY + 0.2)
	check(lv.needs.missing == [Economy.Ware.WATER], "water is missing")
	check(lv.eco.vigor == Needs.WEAK, "everybody is slower")
	lv.advance(600.0)
	check(lv.result == "" and lv.eco.fallen == 0, "that alone never loses a level")
	lv.eco.capsule()["stock"][Economy.Ware.WATER] = 5
	lv.eco.capsule()["stock"][Economy.Ware.FOOD] = 5
	lv.advance(0.3)
	check(lv.eco.vigor == 1.0 and lv.needs.missing.is_empty(), "a drink helps at once")


func test_a_building_needs_somebody_who_learns_it() -> void:
	var lv := Level.load_level(1)
	var free := lv.eco.people.free
	var pump := _place(lv, "well")
	check(Craft.is_lesson(lv.eco, "well"), "nobody has seen a pump before")
	while pump["state"] == Economy.State.CONSTRUCTION and lv.eco.time < 60.0:
		lv.tick()
	lv.tick()
	check(not Craft.is_lesson(lv.eco, "well"), "now they have")
	check(lv.eco.people.free == free - 1 and not Craft.is_manned(lv.eco, pump), "one glimmer starts to learn")
	lv.advance(People.LESSON + 0.2)
	check(Craft.is_manned(lv.eco, pump), "and knows the job soon")
	check(Craft.practice(lv.eco, "well") > 1.0, "the next pump goes up faster")
	Upkeep.demolish(lv.eco, pump)
	check(lv.eco.people.free >= free and lv.eco.people.skilled["well"] == 1, "whoever leaves keeps what they learned")


func test_without_glimmers_nothing_works() -> void:
	var lv := skirmish()
	lv.eco.people.free = 0
	lv.needs.next_at = INF
	var post := _place(lv, "outpost")
	Level._finish_now(lv.eco, post["id"])
	post["skill"] = -1.0
	lv.advance(20.0)
	check(not Craft.is_manned(lv.eco, post), "an empty watch post does not shoot")
	check(SidePanel.status_text(lv.eco, post).contains("free Glimmer"), "and says why")
	lv.eco.people.free = 1
	lv.eco.capsule()["stock"][Economy.Ware.FOOD] = 1
	lv.advance(People.LESSON + 0.3)
	check(not Craft.is_manned(lv.eco, post), "a warrior trains longer than a worker")
	lv.advance(People.DRILL - People.LESSON)
	check(Craft.is_manned(lv.eco, post) and lv.eco.people.free == 0, "a free glimmer becomes its warrior")


func test_a_free_guard_learns_another_job() -> void:
	var lv := skirmish()
	lv.needs.next_at = INF
	lv.eco.people.free = 2
	lv.eco.people.skilled = {"outpost": 2}
	var well := _place(lv, "well")
	Level._finish_now(lv.eco, well["id"])
	well["skill"] = -1.0
	lv.advance(People.LESSON + 0.3)
	check(Craft.is_manned(lv.eco, well), "nobody else is free, so a guard learns it")
	check(lv.eco.people.free == 1 and lv.eco.people.skilled["outpost"] == 1, "and is a guard no more")


func test_a_crew_takes_its_skills_along() -> void:
	var people := skirmish().eco.people
	people.free = 5
	people.skilled = {"outpost": 2, "mine": 1}
	check(people.enlist(3), "three board")
	check(people.free == 2, "two stay")
	check(people.skilled["outpost"] + people.skilled["mine"] == 2, "and not three skills")


func test_a_feast_brings_friends_while_there_is_room_and_somebody_left() -> void:
	var lv := skirmish()
	var people := lv.eco.people
	people.free = 0
	people.home = people.count() + 4
	people.cap = 4
	for w in Needs.WARES:
		lv.eco.capsule()["stock"][w] = 12
	check(people.feast() == 3, "three come to the feast")
	check(lv.eco.stored(Economy.Ware.FOOD) == 10, "which eats from the store")
	check(people.feast_problem() == "resting", "not at once again")
	people.rest_until = 0.0
	check(people.feast() == 1, "one roof left")
	people.rest_until = 0.0
	check(people.feast_problem() == "no room", "then a house is needed")
	people.home += 9
	check(people.feast() == 0 and lv.eco.stored(Economy.Ware.FOOD) == 8, "the woods are quiet, nothing is eaten")


func test_the_hungry_move_on_and_machines_free_their_glimmer() -> void:
	var lv := skirmish()
	var people := lv.eco.people
	people.free = 8
	people.starve()
	check(people.gone == 0, "one missed meal is forgiven")
	people.starve()
	check(people.gone == 1 and people.free == 7, "after the second one leaves")
	var mill: Dictionary = lv.eco.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "sawmill")[0]
	mill["skill"] = 1.0
	mill["stage"] = People.AUTO_STAGE
	people.tick()
	check(mill["skill"] < 0.0 and Craft.is_manned(lv.eco, mill), "the mill runs by itself")


func test_ships_need_a_crew() -> void:
	var lv := war_level()
	var yard := _place(lv, "shipyard")
	Level._finish_now(lv.eco, yard["id"])
	yard["stock"][Economy.Ware.PLANK] = 9
	lv.eco.people.free = 2
	for _i in 400:
		lv.conquest.tick()
	check(lv.conquest.ready_ships() == 0, "two are too few for a ship")
	lv.eco.people.free = 4
	for _i in 100:
		lv.conquest.tick()
	check(lv.conquest.ready_ships() == 1 and lv.eco.people.free == 1, "three board it")


func test_the_ship_is_rebuilt_step_by_step() -> void:
	var lv := Level.load_level(1)
	check(lv.ship.problem() == "ship later", "first the village has to live")
	for type in lv.goal["buildings"]:
		Level._finish_now(lv.eco, _place(lv, type)["id"])
	lv.eco.capsule()["stock"][Economy.Ware.PLANK] = 10
	lv.eco.work_speed = 0.0
	lv.tick()
	check(lv.ship.problem() == "", "then the first step can be paid")
	var planks := lv.eco.stored(Economy.Ware.PLANK)
	check(lv.ship.start() == "" and lv.ship.start() == "ship in work", "one step at a time")
	check(lv.eco.stored(Economy.Ware.PLANK) == planks - 10, "it takes its material")
	lv.advance(Shipwright.WORK + 0.2)
	check(lv.ship.done == 1 and lv.progress() == [1, 3], "one of three")
	check(lv.ship.start() == "ship material", "then material is missing")
	check(Names.SHIP.size() == lv.ship.steps.size(), "every step has a name")


func test_every_level_has_a_lake() -> void:
	for n in Level.COUNT:
		var lv := Level.load_level(n + 1)
		var wet := 0
		for t in lv.eco.planet.tile_count():
			wet += int(lv.eco.planet.terrain[t] == Planet.Terrain.LAKE)
		check(wet >= 5, "level %d has a lake of %d tiles" % [n + 1, wet])
		check(Tutorial.new(lv).suggest("well") != -1, "and room for a pump beside it")


func test_a_full_store_stops_the_makers() -> void:
	var lv := skirmish()
	lv.eco.advance(400.0)
	for w in Economy.FULL:
		check(lv.eco.stored(w) <= Economy.FULL[w] + 4, "%s stops at %d" % [Names.WARES[w], lv.eco.stored(w)])


func test_long_roads_have_flags_on_the_way() -> void:
	var lv := Level.load_level(1)
	lv.eco.build_with_road("quarry", Tutorial.new(lv).suggest("quarry"))
	for road in lv.eco.roads:
		check(road["path"].size() - 1 <= 2 * Economy.LEG, "a carrier walks %d tiles" % (road["path"].size() - 1))


## Tom's game of 29.12.: the garden came last, the store ran out of food and
## nobody was left or came to tend it.
func test_a_garden_built_last_still_gets_a_gardener() -> void:
	var lv := Level.load_level(1)
	for type in ["well", "woodcutter", "dryer", "sawmill", "quarry", "outpost"]:
		Level._finish_now(lv.eco, _place(lv, type)["id"])
	lv.advance(12.0)
	lv.eco.people.free = 0
	lv.eco.capsule()["stock"][Economy.Ware.FOOD] = 0
	var farm := _place(lv, "farm")
	Level._finish_now(lv.eco, farm["id"])
	farm["skill"] = -1.0  # built, but nobody there yet
	lv.advance(60.0)
	check(farm["skill"] >= 1.0, "somebody tends the garden (%d in all)" % lv.eco.people.count())
