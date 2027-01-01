extends TestCase
## The Inkcaps of level 5: their land, their anger, raids, war and the pact.


func _level() -> Level:
	var lv := Level.load_level(5)
	lv.combat.waves.clear()
	return lv


func _rob(lv: Level) -> void:
	lv.eco.ink._raid()
	check(not lv.combat.enemies.is_empty(), "a band sets out")


func test_their_land_is_not_ours() -> void:
	var lv := _level()
	var ink := lv.eco.ink
	check(ink.posts().size() == 4 and not ink.hall().is_empty(), "three posts and a hall")
	for camp in ink.posts():
		check(not lv.eco.border.holds(camp["tile"]), "outside of ours")
		check(lv.eco.border.problem(camp["tile"]) == "ink land", "and it says whose it is")
		check(not lv.eco.blight.holds(camp["tile"]), "they poison nothing")
	for t: int in ink.land():
		check(not lv.eco.border.holds(t), "no tile belongs to both")


func test_felling_angers_and_planting_calms() -> void:
	var lv := _level()
	var ink := lv.eco.ink
	var before := ink.anger
	ink.felled()
	near(ink.anger, before + Inkfolk.FELLED, 0.001, "a felled tile")
	lv.eco.planted += 2
	lv.tick()
	near(ink.anger, before + Inkfolk.FELLED - 2.0 * Inkfolk.PLANTED, 0.01, "two planted ones")
	check(ink.trees == 2, "they count")
	ink.answer(true)
	before = ink.anger
	ink.felled()
	near(ink.anger, before + 1.5 * Inkfolk.FELLED, 0.001, "a promise makes them strict")
	lv = _level()
	before = lv.eco.ink.anger
	var start := lv.eco.time
	while lv.eco.cleared.is_empty() and lv.eco.time < start + 600.0:
		lv.advance(1.0)
	var calmed := (lv.eco.time - start) * Inkfolk.CALMS
	near(lv.eco.ink.anger, before - calmed + Inkfolk.FELLED, 0.1, "the cutter is noticed")


func test_moods_decide_who_comes() -> void:
	var lv := _level()
	var ink := lv.eco.ink
	ink.anger = 10.0
	ink.next_raid = lv.eco.time
	lv.tick()
	check(ink.mood() == "calm" and lv.combat.enemies.is_empty(), "the calm stay at home")
	ink.anger = 40.0
	_rob(lv)
	check(lv.combat.enemies.all(func(e: Dictionary) -> bool: return e["ink"] == "hopper"), "the wary send robbers")
	lv.combat.enemies.clear()
	ink.anger = 90.0
	_rob(lv)
	check(lv.combat.enemies.any(func(e: Dictionary) -> bool: return e["heavy"]), "the angry send cap bearers too")
	check(lv.combat.fizzers() == 0 and lv.combat.waves_done(), "but they are no wave")


func test_the_alarm_shows_where_robbers_come_from() -> void:
	var lv := Level.load_level(5)
	lv.eco.sight.lift_all()
	lv.eco.ink._raid()
	check(Raids.alarm_tile(lv.combat) == lv.combat.enemies[0]["home"], "their post")


func test_robbers_take_wares_from_roads_nobody_watches() -> void:
	var lv := _level()
	var eco := lv.eco
	var far := -1
	for t in eco.planet.tiles_within(eco.capsule()["tile"], 6):
		if not t in eco.planet.tiles_within(eco.capsule()["tile"], 4) and eco.road_to(eco.capsule()["flag"], t) == "":
			far = t
			break
	check(far != -1, "a long road")
	eco.people.crew["carrier"] = 1  # too few hands to fetch it in time
	for _i in 4:
		eco._spawn_ware(Economy.Ware.STONE, far, eco.capsule_id)
	_rob(lv)
	lv.advance(1.0)
	var goals := lv.combat.enemies.map(func(e: Dictionary) -> int: return e.get("goal", -1))
	check(goals.any(func(t: int) -> bool: return t != -1), "they know where to go")
	lv.eco.ink.next_raid = INF
	lv.advance(70.0)
	check(lv.eco.ink.robbed > 0, "something is gone")
	check(lv.combat.enemies.is_empty(), "and so are they")


func test_a_post_that_falls_to_them_is_theirs() -> void:
	var lv := _level()
	var eco := lv.eco
	var id := DemoLevel.place_near(eco, "outpost", eco.capsule()["tile"])
	Level._finish_now(eco, id)
	var post: Dictionary = eco.buildings[id]
	post["men"] = [{"hp": 0.01, "rank": 0}]
	var before := lv.army.camps.size()
	eco.garrison.defend(post, {"ink": "shield", "hp": 9.0, "heavy": true}, 5.0)
	check(post["state"] == Economy.State.DESTROYED, "it falls")
	check(lv.army.camps.size() == before + 1 and lv.army.camps[-1]["tile"] == post["tile"], "and they move in")
	check(lv.army.send_problem(before) == "", "it can be won back")


func test_ink_blinds_a_post_until_it_is_wiped_off() -> void:
	var lv := _level()
	var id := DemoLevel.place_near(lv.eco, "outpost", lv.eco.capsule()["tile"])
	Level._finish_now(lv.eco, id)
	var post: Dictionary = lv.eco.buildings[id]
	post["men"] = [{"hp": 6.0, "rank": 0}, {"hp": 6.0, "rank": 0}, {"hp": 6.0, "rank": 0}]
	lv.combat._strike_at({"ink": "thrower", "hp": 3.0, "heavy": false, "id": 1}, post)
	check(post["blind"] == Inkfolk.BLIND, "blind")
	lv.advance(Inkfolk.BLIND / 3.0 + 0.5)
	check(post["blind"] <= 0.0, "three guards are quick")


func test_mushrooms_grow_out_of_their_ink() -> void:
	var lv := _level()
	var wood := -1
	for t in lv.eco.planet.tile_count():
		if lv.eco.planet.terrain[t] == Planet.Terrain.FOREST and lv.eco.tile_use(t) == "":
			wood = t
			break
	lv.eco.cleared[wood] = lv.eco.time
	lv.eco.ink.melt({"tile": wood})
	lv.advance(Inkfolk.SPROUT + 1.0)
	check(not lv.eco.cleared.has(wood), "the wood is back")


func test_the_village_grows_by_plan() -> void:
	var lv := _level()
	lv.eco.ink.next_raid = INF
	lv.advance(Inkfolk.GROWS * 4.0)
	check(lv.eco.ink.posts().size() == Inkfolk.MOST + 1, "up to its size (%d)" % lv.eco.ink.posts().size())


func test_a_taken_post_changes_sides_with_its_land() -> void:
	var lv := _level()
	var camp: Dictionary = lv.army.camps[0]
	var land: PackedInt32Array = camp["land"]
	camp["guards"] = [{"kind": "hopper", "hp": 0.1}]
	lv.army.pool["sword"] = 4
	var anger := lv.eco.ink.anger
	check(lv.army.send(0, {"sword": 4}) == "", "they go")
	check(lv.eco.ink.anger > anger and lv.eco.ink.course == "war", "that is war")
	lv.eco.ink.next_raid = INF
	lv.advance(60.0)
	check(camp["razed"], "it falls")
	check(lv.eco.border.holds(camp["tile"]) and lv.eco.border.holds(land[1]), "the land is ours")
	check(lv.combat.weaker == 0, "the Baron does not care")


func test_the_pact() -> void:
	var lv := _level()
	var ink := lv.eco.ink
	check(ink.open_points().size() == 3 and not ink.make_pact(), "not for nothing")
	var stock: Dictionary = lv.eco.capsule()["stock"]
	stock[Economy.Ware.PLANK] = 50
	stock[Economy.Ware.FOOD] = 90
	ink.anger = 90.0
	check(ink.give() == "angry", "the furious take nothing")
	ink.anger = 20.0
	check(ink.give() == "" and ink.give() == "resting", "one at a time")
	check(stock[Economy.Ware.PLANK] == 50 - Inkfolk.GIFT[Economy.Ware.PLANK], "it costs planks")
	for _i in Inkfolk.GIFTS - 1:
		stock[Economy.Ware.PLANK] = 50
		ink.gift_at = 0.0
		ink.give()
	lv.eco.planted += Inkfolk.TREES
	lv.tick()
	_rob(lv)
	check(ink.make_pact(), "agreed")
	check(ink.settled() and ink.land().is_empty(), "their land is open")
	check(lv.army.send_problem(0) == "friends", "nobody attacks friends")
	lv.advance(60.0)
	check(lv.combat.enemies.is_empty(), "the robbers go home")
	lv.combat.enemies.append({"id": 1, "tile": lv.eco.planet.neighbours[lv.army.camps[0]["tile"]][0], "next": -1,
		"step": 0.0, "hp": 1.0, "heavy": false, "phase": Combat.Phase.WALKING, "timer": 0.0, "target": -1})
	lv.advance(3.0)
	check(lv.combat.fizzers() == 0, "their posts shoot at Fizzers")


func test_the_baron_hears_of_the_pact() -> void:
	var lv := _level()
	lv.combat.waves = [] as Array[Dictionary]
	for at: float in [1000.0, 2000.0, 3000.0]:
		lv.combat.waves.append({"at": at, "count": 1, "heavy": 0})
	lv.eco.ink._provoke()
	var last: float = lv.combat.waves[-1]["at"]
	check(is_equal_approx(last, lv.eco.time + Inkfolk.LAST_WAIT + 2.0 * Inkfolk.LAST_EVERY), "all he has comes soon")


func test_robbers_sneak_under_tall_mushrooms() -> void:
	var lv := _level()
	var ink := lv.eco.ink
	var wood := Array(lv.eco.planet.terrain).find(Planet.Terrain.FOREST)
	var far := lv.eco.planet.tiles_within(wood, 2)[-1]
	var e := {"ink": "hopper", "tile": wood}
	check(not ink.is_seen(e, far), "nobody sees the robber")
	check(ink.is_seen(e, lv.eco.planet.neighbours[wood][0]), "but right beside him")
	check(ink.is_seen({"ink": "shield", "tile": wood}, far), "warriors do not hide")
	check(ink.is_seen({"ink": "hopper", "tile": wood, "loot": 1}, far), "nor does he with his loot")
	lv.eco.cleared[wood] = 0.0
	check(ink.is_seen(e, far), "felled woods hide nobody")


func test_both_ways_win_and_take_half_an_hour() -> void:
	for peaceful: bool in [true, false]:
		var player := ChapterPlayer.new(Level.load_level(5))
		player.peaceful = peaceful
		player.play()
		var lv := player.level
		check(lv.result == "won" and lv.eco.ink.peace == peaceful, "won, peaceful %s: %s" % [peaceful, lv.result])
		check(lv.eco.time / Economy.PACE >= 1800.0, "half an hour (%s)" % Names.clock(lv.eco.time))


func test_war_forgets_the_gifts() -> void:
	var lv := _level()
	lv.eco.ink.gifts = 3
	lv.army.pool["sword"] = 1
	lv.army.send(0, {"sword": 1})
	check(lv.eco.ink.gifts == 0, "all for nothing")


func test_a_kept_run_remembers_the_inkcaps() -> void:
	var lv := _level()
	lv.eco.ink.anger = 70.0
	lv.advance(Inkfolk.GROWS + 5.0)
	var other := Level.load_level(5)
	check(Snapshot.restore(other, Snapshot.take(lv)), "it is taken up")
	for one: Level in [lv, other]:
		one.advance(60.0)
	check(other.eco.ink.state_hash() == lv.eco.ink.state_hash(), "the same mood")
	check(other.combat.state_hash() == lv.combat.state_hash(), "the same raid")
	check(other.eco.border.tiles().size() == lv.eco.border.tiles().size(), "the same border")
