extends TestCase
## Warriors in the watch posts.


func _post(lv: Level) -> Dictionary:
	var id := DemoLevel.place_near(lv.eco, "outpost", lv.eco.capsule()["tile"])
	Level._finish_now(lv.eco, id)
	lv.advance(1.0)
	return lv.eco.buildings[id]


func test_a_new_post_is_manned_from_the_ship() -> void:
	var lv := skirmish()
	lv.combat.waves.clear()
	lv.eco.garrison = Garrison.new(lv.eco, 4)
	var post := _post(lv)
	check(Garrison.inside(post) == 1 and lv.eco.garrison.home.size() == 3, "one moves in by himself")
	check(lv.eco.garrison.move(post, 1) and lv.eco.garrison.move(post, 1), "two more")
	check(not lv.eco.garrison.move(post, 1), "three is all a first stage holds")
	post["stage"] = 2
	check(Garrison.room(post) == 5, "a second stage holds five")


func test_a_post_falls_with_its_last_warrior() -> void:
	var lv := skirmish()
	lv.combat.waves.clear()
	lv.eco.garrison = Garrison.new(lv.eco, 2)
	var post := _post(lv)
	var foe := {"hp": 1000.0}
	check(lv.eco.garrison.defend(post, foe, 1.0), "the warrior steps out")
	check(post["hp"] == Forge.full_hp(post) and foe["hp"] < 1000.0, "the walls are spared, the foe is hit")
	for i in 400:
		lv.eco.garrison.defend(post, foe, 1.0)
		if post["state"] == Economy.State.DESTROYED:
			break
	check(post["state"] == Economy.State.DESTROYED, "without warriors the post falls")
	check(lv.eco.blight == null or lv.eco.blight.holds(post["tile"]), "and leaves poisoned ground")


func test_an_old_spot_grows_into_a_nest() -> void:
	var lv := skirmish()
	lv.combat.waves.clear()
	lv.eco.blight = Blight.new(lv.eco, lv.combat, null)
	lv.eco.people.staff({"cleaner": 0})
	var tile := lv.combat.far_tile()
	lv.eco.blight.foul(tile)
	check(lv.eco.blight.nests().is_empty(), "a fresh spot is only poisoned")
	lv.advance(Blight.RIPEN + 1.0)
	check(lv.eco.blight.nests() == [tile], "left alone it grows a nest")
	var before := lv.combat.enemies.size()
	lv.combat._land(1, 0)
	var here := lv.combat.enemies.slice(before)
	check(here.any(func(e: Dictionary) -> bool: return e["tile"] == tile), "a Fizzer rises out of it")
	lv.eco.people.crew["cleaner"] = 3
	lv.combat.enemies.clear()
	lv.advance(120.0)
	check(lv.eco.blight.nests().is_empty(), "cleaned, the nest is gone")


func test_a_site_under_attack_falls_at_once() -> void:
	var lv := skirmish()
	lv.combat.waves.clear()
	var id := DemoLevel.place_near(lv.eco, "outpost", lv.eco.capsule()["tile"])
	check(lv.eco.damage(id, 0.1), "one blow is enough for what is not built yet")


func test_strong_walls_shelter_the_warriors() -> void:
	var lv := skirmish()
	lv.combat.waves.clear()
	lv.eco.garrison = Garrison.new(lv.eco, 2)
	var post := _post(lv)
	var plain := lv.eco.garrison.shelter(post)
	post["fitting"] = "plate"
	near(lv.eco.garrison.shelter(post), plain / 2.0, 0.001, "a steel coat halves the blows")
	post["fitting"] = "twin"
	check(lv.eco.garrison.shelter(post) > plain, "a twin barrel lets more through")
	post["fitting"] = ""
	post["stage"] = 4
	near(lv.eco.garrison.shelter(post), plain / 2.0, 0.001, "so does the last stage")
	post["stage"] = 1
	lv.eco.softness = 0.5
	lv.eco.screen = 0.5
	near(lv.eco.garrison.shelter(post), plain / 4.0, 0.001, "thick walls and the force field add up")
