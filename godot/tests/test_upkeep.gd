extends TestCase
## Repairing, tearing down, calling waves early, stars and the way out when
## the material is gone.


func _place(lv: Level, type: String) -> Dictionary:
	return lv.eco.buildings[DemoLevel.place_near(lv.eco, type, lv.eco.capsule()["tile"])]


func test_repair_costs_stones_and_needs_calm() -> void:
	var lv := skirmish()
	var mill: Dictionary = lv.eco.buildings[1]
	var full: float = mill["hp"]
	check(Upkeep.repair_problem(lv.eco, mill) == "not hurt", "nothing to repair")
	lv.eco.damage(mill["id"], full * 0.5)
	check(Upkeep.repair_cost(mill) == 2, "half gone costs 2 (%d)" % Upkeep.repair_cost(mill))
	check(Upkeep.repair(lv.eco, mill) == "under attack", "not while it is being hit")
	lv.advance(Upkeep.REPAIR_CALM + 0.1)
	var stones := lv.eco.stored(Economy.Ware.STONE)
	check(Upkeep.repair(lv.eco, mill) == "", "repaired")
	near(mill["hp"], full, 0.001, "whole again")
	check(lv.eco.stored(Economy.Ware.STONE) == stones - 2, "paid from the capsule")
	lv.eco.damage(mill["id"], 1.0)
	lv.advance(Upkeep.REPAIR_CALM + 0.1)
	lv.eco.capsule()["stock"][Economy.Ware.STONE] = 0
	check(Upkeep.repair(lv.eco, mill) == "no stone", "no stones, no repair")


func test_demolish_gives_material_back() -> void:
	var lv := Level.load_level(1)
	var before := [lv.eco.stored(Economy.Ware.PLANK), lv.eco.stored(Economy.Ware.STONE)]
	var site := _place(lv, "outpost")
	var tile: int = site["tile"]
	lv.advance(1.0)
	check(Upkeep.demolish(lv.eco, site) == "", "a site can go")
	check(lv.eco.tile_use(tile) == "", "its tile is free")
	check(lv.eco.fallen == 0, "that is no loss in battle")
	lv.advance(60.0)
	check([lv.eco.stored(Economy.Ware.PLANK), lv.eco.stored(Economy.Ware.STONE)] == before,
		"a misplaced site costs nothing (%d, %d)" % [lv.eco.stored(1), lv.eco.stored(2)])
	var done := _place(lv, "woodcutter")
	Level._finish_now(lv.eco, done["id"])
	check(Upkeep.refund(done) == {Economy.Ware.PLANK: 1}, "a finished building gives half back")
	check(Upkeep.demolish(lv.eco, lv.eco.capsule()) != "", "the capsule stays")


func test_calling_a_wave_moves_all_waves_and_pays() -> void:
	var lv := skirmish()
	lv.advance(20.0)
	var gap: float = lv.combat.waves[1]["at"] - lv.combat.waves[0]["at"]
	var planks := lv.eco.stored(Economy.Ware.PLANK)
	var bonus := lv.combat.call_next_wave()
	check(bonus == 4, "60 s early pays 4 (%d)" % bonus)
	check(lv.eco.stored(Economy.Ware.PLANK) == planks + bonus, "into the capsule")
	lv.advance(0.2)
	check(lv.combat.enemies.size() == 2, "the wave lands")
	near(lv.combat.waves[1]["at"] - lv.combat.waves[0]["at"], gap, 0.001, "the gaps stay the same")
	check(lv.combat.call_next_wave() == 0, "not while Rauscher are here")


func test_attack_path_leads_to_a_building() -> void:
	var lv := skirmish()
	var path := lv.combat.attack_path()
	check(path[0] == lv.combat.landing_tile, "starts at the landing site")
	check(lv.combat._adjacent_building(path[-1]) != -1, "ends next to a building")
	for i in range(1, path.size()):
		check(lv.eco.planet.are_neighbours(path[i - 1], path[i]), "step %d is one tile" % i)
	check(lv.combat.reach_of("outpost", path[-1]).size() > 7, "a watch post reaches tiles around it")
	check(lv.combat.reach_of("sawmill", path[-1]).is_empty(), "a sawmill does not shoot")


## Two watch posts where the guide wants them: enough to win, and calling every wave
## early earns the time star, which waiting for the timetable never does.
func test_stars_reward_calling_waves() -> void:
	for early in [false, true]:
		var lv := skirmish()
		lv.army = null  # the waves alone
		lv.eco.blight = null
		lv.par = 320.0
		var guide := WaveGuide.new(lv)
		for _i in 2:
			lv.eco.build_with_road("outpost", guide.best_post())
		for type in ["mine", "smelter"]:
			lv.eco.build_with_road(type, guide.suggest(type))
		var fitted := 0
		while lv.result == "" and lv.eco.time < 600.0:
			lv.tick()
			for b in lv.eco.buildings:
				fitted += int(Forge.fit(lv.eco, b, "twin") == "")
			if early and fitted == 2:
				lv.combat.call_next_wave()
		check(lv.result == "won", "won (early %s)" % early)
		check(lv.stars()[2]["earned"] == early, "time star only when waves are called (%.0f s)" % lv.eco.time)
		check(lv.stars()[1]["earned"], "only one building lost (%d)" % lv.eco.fallen)
	var lost := skirmish()
	lost.advance(400.0)
	check(lost.star_count() == 0, "no stars for a loss")


func test_level_one_teaches_the_chain() -> void:
	var lv := Level.load_level(1)
	var guide := Tutorial.new(lv)
	check(not lv.only_waiting(), "there is something to do at first")
	for _i in 7:
		var st := guide.step()
		while Economy.TYPES[st["type"]]["cost"].keys().any(func(w: int) -> bool: return lv.eco.stored(w) < 2):
			lv.advance(1.0)
			check(not lv.is_stuck(), "following the guide never gets stuck")
		check(lv.eco.build_with_road(st["type"], st["tile"]) == "", "%s fits where the guide says" % st["type"])
		lv.advance(5.0)
	check(lv.only_waiting(), "then only waiting is left")
	_mend(lv, 300.0)
	check(lv.star_count() == 3, "the guided way earns three stars (%.0f s)" % lv.eco.time)
	var made := 0
	for b in lv.eco.buildings:
		if b["type"] == "sawmill":
			made = b["produced"]
	check(made > 0, "the ship needed planks from the sawmill")


## Starts every step of the ship as soon as it can be paid.
func _mend(lv: Level, seconds: float) -> void:
	for _i in roundi(seconds):
		lv.ship.start()
		lv.advance(1.0)


## Any order the player may choose, all placed as soon as the level allows it:
## the sites must not starve each other of the scarce planks. These stand on the
## nearest free tile whatever grows there, so it takes longer, but it can be won.
func test_level_one_can_be_won_in_any_order() -> void:
	var orders := [
		["well", "woodcutter", "dryer", "sawmill", "quarry", "farm"],
		["woodcutter", "dryer", "sawmill", "quarry", "well", "farm"],
		["sawmill", "woodcutter", "dryer", "well", "farm", "quarry"],
		["woodcutter", "dryer", "well", "sawmill", "farm", "quarry"],
		["sawmill", "quarry", "woodcutter", "dryer", "well", "farm"],
		["well", "sawmill", "farm", "quarry", "woodcutter", "dryer"]]
	for order: Array in orders:
		var lv := Level.load_level(1)
		var home: int = lv.eco.capsule()["tile"]
		check(lv.build_problem("farm", home).begins_with("needs"), "the garden needs water first")
		for type in order + ["outpost"]:
			_place(lv, type)
		_mend(lv, 800.0)
		check(lv.result == "won", "%s wins (%s)" % [order, lv.goal_text()])
		check(lv.combat.waves.size() == 1 and lv.eco.fallen <= 2,
				"one small raid, a badly placed post loses at most two houses (%d): %s" % [lv.eco.fallen, order])
	for type in ["well", "sawmill", "quarry"]:
		check(Names.PROBLEMS.has("needs %s first" % type), "%s has a text" % type)


func test_stuck_only_when_material_is_really_gone() -> void:
	var lv := Level.load_level(1)
	check(not lv.is_stuck(), "not at the start")
	lv.eco.capsule()["stock"][Economy.Ware.PLANK] = 5
	check(lv.is_stuck(), "5 planks cannot pay for cutter, racks and sawmill")
	lv.eco.capsule()["stock"][Economy.Ware.PLANK] = 6
	lv.eco.capsule()["stock"][Economy.Ware.STONE] = 2
	check(not lv.is_stuck(), "6 planks and 2 stones start the chain")
	lv.eco.capsule()["stock"][Economy.Ware.PLANK] = 0
	check(lv.is_stuck(), "nothing left")
	var fight := skirmish()
	fight.eco.capsule()["stock"][Economy.Ware.PLANK] = 0
	check(not fight.is_stuck(), "a survival level goes on")
