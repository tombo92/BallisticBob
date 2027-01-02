extends TestCase
## The war on the other planet: shields, landings, forts taken one by one.


func _level() -> Level:
	return war_level()


func _place(lv: Level, type: String) -> Dictionary:
	var id := DemoLevel.place_near(lv.eco, type, lv.eco.capsule()["tile"])
	return lv.eco.buildings[id]


func _tick(lv: Level, seconds: float) -> void:
	for _i in roundi(seconds / Economy.TICK):
		lv.conquest.tick()


func test_forts_stand_apart_on_dry_ground() -> void:
	var war := _level().conquest
	check(war.forts.size() == 4, "four forts")
	for f in war.forts:
		check(war.planet.is_buildable(f["tile"]), "fort %d stands on a meadow" % f["id"])
		for other in war.forts:
			if other["id"] < f["id"]:
				var steps := war.planet.tile_path(f["tile"], other["tile"]).size() - 1
				check(steps >= 3, "forts %d and %d are %d tiles apart" % [other["id"], f["id"], steps])
		for near in f["after"]:
			check(not war.planet.way(war.forts[near]["tile"], f["tile"]).is_empty(), "there is a way to fort %d" % f["id"])


func test_forts_open_one_after_the_other() -> void:
	var war := _level().conquest
	check(war.attack_problem(0) == "", "the first one can be attacked")
	check(war.aim(3) == "fort before it" and war.target == -1, "the keep cannot yet")
	war.forts[0]["own"] = true
	check(war.attack_problem(1) == "" and war.attack_problem(2) == "", "then both behind it")
	war.forts[2]["own"] = true
	check(war.attack_problem(3) == "", "one of the two opens the keep")
	check(war.aim(0) == "already yours", "no shooting at own forts")


func test_cannons_break_the_shield_with_stone() -> void:
	var lv := _level()
	var gun := _place(lv, "cannon")
	Level._finish_now(lv.eco, gun["id"])
	var war := lv.conquest
	war.aim(0)
	_tick(lv, 10.0)
	check(war.forts[0]["shield"] == 4.0, "no stone, no shots")
	gun["stock"][Economy.Ware.STONE] = 9
	_tick(lv, 32.0)
	check(war.forts[0]["shield"] == 0.0, "the shield breaks")
	check(war.forts[0]["guards"].size() == 1, "the last guard hides from shells")
	check(gun["stock"][Economy.Ware.STONE] == 2, "no stone is wasted (%d left)" % gun["stock"][Economy.Ware.STONE])


func test_a_landing_takes_the_fort() -> void:
	var lv := _level()
	var yard := _place(lv, "shipyard")
	Level._finish_now(lv.eco, yard["id"])
	var war := lv.conquest
	check(war.landing_problem(0) == "shield up", "nobody lands under a shield")
	war.forts[0]["shield"] = 0.0
	check(war.landing_problem(0) == "no ship", "and not without a ship")
	yard["stock"][Economy.Ware.PLANK] = 20
	_tick(lv, 60.0)
	check(war.ready_ships() == Conquest.SHIPS_PER_YARD, "the yard waits when its pads are full")
	check(yard["stock"][Economy.Ware.PLANK] == 14, "a ship takes three planks")
	check(war.land(0) == "" and war.ready_ships() == 0, "all ships go")
	_tick(lv, 30.0)
	check(war.forts[0]["own"], "six glimmers beat two guards")
	check(war.forts[0]["garrison"] >= 3, "most of them stay to hold it (%d)" % war.forts[0]["garrison"])
	check(lv.combat.weaker == 1 and lv.combat.wave_size(1) == lv.combat.waves[1]["count"] - 1, "waves get smaller")
	war.forts[1]["shield"] = 0.0
	yard["ships"] = 0
	check(war.force_for(1) == war.forts[0]["garrison"], "they can march on to the next one")


func test_too_few_glimmers_lose() -> void:
	var war := _level().conquest
	war.forts[0]["own"] = true
	war.forts[0]["garrison"] = 1
	war.forts[1]["shield"] = 0.0
	war.land(1)
	for _i in 400:
		war.tick()
	check(not war.forts[1]["own"] and war.troops.is_empty(), "one against three does not work")


## A simple player: cannons and a shipyard, two watch posts, always the next
## fort. Has to win with the economy the level starts with.
func _affords(lv: Level, type: String) -> bool:
	var cost: Dictionary = Economy.TYPES[type]["cost"]
	return cost.keys().all(func(w: int) -> bool: return lv.eco.stored(w) >= cost[w])


func test_level_three_can_be_won_and_repeats_exactly() -> void:
	var hashes := []
	for run in 2:
		var lv := _level()
		var war := lv.conquest
		lv.eco.people.free += 8  # this test is about the war, not about where crews come from
		lv.eco.people.home += 8
		var plan := ["cannon", "shipyard", "outpost", "woodcutter", "quarry", "outpost", "pit", "enricher", "reactor",
			"cannon", "outpost"]
		var guide := Tutorial.new(lv)
		for second in 900:
			if not plan.is_empty() and _affords(lv, plan[0]):
				# Like a player: posts go where the attackers' way is shown.
				var post: bool = plan[0] == "outpost"
				lv.eco.build_with_road(plan[0], WaveGuide.new(lv).best_post() if post else guide.suggest(plan[0]))
				plan.pop_front()
			for b in lv.eco.buildings:
				if b["type"] == "reactor":
					b["use"] = "cannons"
			var next := war.next_fort()
			if next != -1:
				war.aim(next)
				var need: int = war.forts[next]["guards"].size() + 2
				if war.landing_problem(next) == "" and war.force_for(next) >= need and war.on_the_way(next) == 0:
					war.land(next)
			lv.advance(1.0)
			if lv.result != "":
				break
		check(lv.result == "won", "won (%s, %s after %s)" % [lv.result, lv.goal_text(), Names.clock(lv.eco.time)])
		print("        level 3 in %s, %d buildings lost" % [Names.clock(lv.eco.time), lv.eco.fallen])
		hashes.append([lv.combat.state_hash(), war.state_hash()])
	check(hashes[0] == hashes[1], "the same moves give the same war")


func test_the_reward_reaches_further() -> void:
	var tile: int = skirmish().eco.capsule()["tile"]
	var plain := skirmish().combat.reach_of("outpost", tile).size()
	check(skirmish(["reach"]).combat.reach_of("outpost", tile).size() > plain, "watch posts reach further")
	var p := Progress.new()
	check(p.perks().is_empty(), "nothing won, no reward")
	p.best["3"] = 400.0
	check(p.perks() == ["reach"], "level 3 gives it")
