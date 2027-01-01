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
	lv.eco.garrison = Garrison.new(lv.eco, 9)
	var post := _post(lv)
	check(not lv.eco.garrison.walkers.is_empty(), "the first is on his way")
	lv.advance(30.0)
	check(Garrison.inside(post) == 3 and lv.eco.garrison.home.size() == 6, "they fill it by themselves")
	check(not lv.eco.garrison.want(post, 1), "three is all a first stage holds")
	check(lv.eco.garrison.want(post, -1) and lv.eco.garrison.want(post, -1), "one is enough here")
	check(not lv.eco.garrison.want(post, -1), "but one has to stay")
	lv.advance(30.0)
	check(Garrison.inside(post) == 1 and lv.eco.garrison.home.size() == 8, "the others walk home")
	post.erase("wish")
	post["stage"] = 2
	lv.advance(40.0)
	check(Garrison.inside(post) == 5, "a second stage holds five")


func test_some_stay_with_the_ship() -> void:
	var lv := skirmish()
	lv.combat.waves.clear()
	lv.eco.garrison = Garrison.new(lv.eco, 4)
	var post := _post(lv)
	lv.advance(40.0)
	check(Garrison.inside(post) == 2 and lv.eco.garrison.home.size() == Garrison.RESERVE, "a reserve is kept")
	lv.eco.garrison.home.resize(1)
	var other := _post(lv)
	lv.advance(40.0)
	check(Garrison.inside(other) == 1 and lv.eco.garrison.home.is_empty(), "but no post stays empty")
	Upkeep.demolish(lv.eco, post)
	lv.advance(40.0)
	check(lv.eco.garrison.home.size() + Garrison.inside(other) == 3, "who loses his post is not lost")


## Puts `count` Fizzers at the walls of `b`.
func _besiege(lv: Level, b: Dictionary, count: int) -> void:
	for i in count:
		lv.combat.enemies.append({"id": 900 + i, "tile": lv.eco.planet.neighbours[b["tile"]][i % 5], "next": -1,
			"step": 0.0, "hp": 1000.0, "heavy": false, "phase": Combat.Phase.ATTACKING, "timer": 0.0,
			"target": b["id"]})


func test_man_against_man() -> void:
	var lv := skirmish()
	lv.combat.waves.clear()
	lv.eco.garrison = Garrison.new(lv.eco, 5)
	var post := _post(lv)
	lv.advance(30.0)
	_besiege(lv, post, 3)
	lv.tick()
	var busy := lv.combat.enemies.filter(func(e: Dictionary) -> bool: return e["duel"] >= 0)
	check(busy.size() == 1, "one fights, two wait (%d)" % busy.size())
	near(post["men"][-1]["hp"], Garrison.HP - Economy.TICK * lv.eco.garrison.shelter(post), 0.001, "one blow, not three")


func test_posts_close_by_send_help() -> void:
	var lv := skirmish()
	lv.combat.waves.clear()
	lv.eco.garrison = Garrison.new(lv.eco, 12)
	var post := _post(lv)
	var other := _post(lv)
	lv.advance(40.0)
	check(Garrison.inside(post) == 3 and Garrison.inside(other) == 3, "both are full")
	_besiege(lv, post, 3)
	lv.advance(8.0)
	check(Garrison.inside(other) < 3 and not (post.get("aid", []) as Array).is_empty(), "help has come")
	var busy := lv.combat.enemies.filter(func(e: Dictionary) -> bool: return e["duel"] >= 0)
	check(busy.size() > 1, "and takes on another one")
	lv.combat.enemies.clear()
	lv.advance(40.0)
	check(Garrison.inside(other) == 3 and not post.has("aid"), "then it goes home")


func test_metal_makes_better_warriors() -> void:
	var lv := skirmish()
	lv.combat.waves.clear()
	lv.eco.garrison = Garrison.new(lv.eco, 5)
	lv.eco.capsule()["stock"][Economy.Ware.METAL] = 9
	var post := _post(lv)
	lv.advance(60.0)
	check(post["men"].all(func(m: Dictionary) -> bool: return m["rank"] == 0), "nobody asks for metal unbidden")
	lv.eco.garrison.set_promoting(post, true)
	lv.advance(200.0)
	check(post["men"].all(func(m: Dictionary) -> bool: return m["rank"] == 1), "each is one rank better")
	check(lv.eco.stored(Economy.Ware.METAL) == 6, "for one bar each (%d)" % lv.eco.stored(Economy.Ware.METAL))
	lv.eco.powered = true
	check(lv.eco.garrison.top_rank() == 2, "power opens the last rank")


func test_fizzers_go_for_the_posts() -> void:
	var lv := skirmish()
	lv.eco.garrison = Garrison.new(lv.eco, 3)
	var way := lv.combat.attack_path()
	check(not way.is_empty() and lv.combat._adjacent_building(way[-1], Combat.PRIZES) != -1, "they end at a prize")
	lv.combat.waves = [{"at": lv.eco.time + 1.0, "count": 4, "heavy": 0}]
	lv.advance(40.0)
	for b in lv.eco.buildings:
		if not b["type"] in Combat.PRIZES:
			check(b["hp"] == Forge.full_hp(b), "the %s is left alone" % b["type"])


func test_a_post_falls_with_its_last_warrior() -> void:
	var lv := skirmish()
	lv.combat.waves.clear()
	lv.eco.garrison = Garrison.new(lv.eco, 2)
	var post := _post(lv)
	lv.advance(20.0)
	var foe := {"hp": 1000.0}
	check(lv.eco.garrison.defend(post, foe, 1.0), "the warrior steps out")
	check(post["hp"] == Forge.full_hp(post) and foe["hp"] < 1000.0, "the walls are spared, the foe is hit")
	for i in 400:
		lv.eco.garrison.defend(post, foe, 1.0)
		if post["state"] == Economy.State.DESTROYED:
			break
		lv.eco.garrison._line.clear()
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
