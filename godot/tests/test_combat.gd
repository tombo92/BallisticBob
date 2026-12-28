extends TestCase
## Rauscher waves: landing, walking to buildings, damage, walls and towers.


func _level2() -> Level:
	var lv := Level.load_level(2)
	lv.army = null  # these tests are about the waves, see test_army.gd
	return lv


func test_wave_lands_far_from_the_capsule() -> void:
	var lv := _level2()
	var home: int = lv.eco.capsule()["tile"]
	var steps := lv.eco.planet.tile_path(home, lv.combat.landing_tile).size()
	check(steps > 8, "landing site is %d tiles away" % steps)
	lv.advance(lv.combat.waves[0]["at"] + 0.1)
	check(lv.combat.enemies.size() == int(lv.combat.waves[0]["count"]), "first wave landed")
	check(lv.combat.enemies[0]["phase"] == Combat.Phase.LANDING, "pods still coming down")


func test_undefended_settlement_takes_damage() -> void:
	var lv := _level2()
	lv.advance(140.0)
	var hurt := false
	for b in lv.eco.buildings:
		if b["hp"] < Economy.TYPES[b["type"]]["hp"]:
			hurt = true
	check(hurt, "the first wave hits a building")


func test_buildings_fall_and_free_their_tile() -> void:
	var lv := _level2()
	var quarry := {}
	for b in lv.eco.buildings:
		if b["type"] == "quarry":
			quarry = b
	check(lv.eco.damage(quarry["id"], 100.0), "enough damage destroys it")
	check(quarry["state"] == Economy.State.DESTROYED, "state is destroyed")
	check(lv.eco.tile_use(quarry["tile"]) == "", "its tile is free again")
	check(not lv.eco.lost, "only the capsule loses the level")
	lv.eco.damage(lv.eco.capsule_id, 1000.0)
	check(lv.eco.lost, "losing the capsule loses")
	lv.tick()
	check(lv.result == "lost", "level reports the loss")


func test_watch_post_shoots_rauscher() -> void:
	var lv := _level2()
	var home: int = lv.eco.capsule()["tile"]
	var post := DemoLevel.place_near(lv.eco, "outpost", home)
	Level._finish_now(lv.eco, post)
	var tile: int = lv.eco.buildings[post]["tile"]
	var spot := -1
	for t in lv.eco.planet.tiles_within(tile, 2):
		if lv.eco.tile_use(t) == "" and lv.eco.planet.is_walkable(t):
			spot = t
	lv.combat.enemies.append({
		"id": 99, "tile": spot, "next": -1, "step": 0.0, "hp": Combat.ENEMY_HP, "heavy": false,
		"phase": Combat.Phase.ATTACKING, "timer": 0.0, "target": post,
	})
	lv.advance(6.0)
	check(lv.combat.killed == 1, "the post took the Rauscher down (killed %d)" % lv.combat.killed)
	check(lv.combat.enemies.is_empty(), "no Rauscher left")


func test_wall_stops_the_way() -> void:
	var lv := _level2()
	var home: int = lv.eco.capsule()["tile"]
	var wall := DemoLevel.place_near(lv.eco, "wall", home)
	check(wall != -1, "a wall can be placed")
	var wall_tile: int = lv.eco.buildings[wall]["tile"]
	var first := lv.combat._first_step(lv.combat.landing_tile)
	check(first != wall_tile, "Rauscher never step onto a building")


func test_defended_level_two_is_won() -> void:
	var lv := _level2()
	var home: int = lv.eco.capsule()["tile"]
	lv.eco.capsule()["stock"][Economy.Ware.METAL] = 2 * Forge.COST
	var posts: Array[int] = []
	for _i in 2:
		posts.append(DemoLevel.place_near(lv.eco, "outpost", home))
	lv.advance(60.0)
	for id in posts:
		check(Forge.fit(lv.eco, lv.eco.buildings[id], "twin") == "", "a finished post can be fitted")
	lv.advance(340.0)
	check(lv.result == "won", "two fitted watch posts hold four waves (result '%s')" % lv.result)
	check(lv.combat.killed == 17, "all of them stopped (%d)" % lv.combat.killed)


func test_level_two_needs_metal() -> void:
	var lv := _level2()
	for _i in 2:
		DemoLevel.place_near(lv.eco, "outpost", lv.eco.capsule()["tile"])
	lv.advance(400.0)
	check(lv.result == "lost", "plain posts do not stop the armour (result '%s')" % lv.result)


func test_undefended_level_two_is_lost() -> void:
	var lv := _level2()
	lv.advance(400.0)
	check(lv.result == "lost", "without defence the capsule falls (result '%s')" % lv.result)


func test_combat_is_deterministic() -> void:
	var a := _level2()
	var b := _level2()
	for lv in [a, b]:
		DemoLevel.place_near(lv.eco, "outpost", lv.eco.capsule()["tile"])
	for i in 5:
		a.advance(50.0)
		b.advance(50.0)
		check(a.combat.state_hash() == b.combat.state_hash(), "same fight after %d s" % ((i + 1) * 50))
