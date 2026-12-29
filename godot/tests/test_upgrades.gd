extends TestCase
## Upgrading and resting a workshop, calling a squad back, tapping a unit.


func _stock(lv: Level, planks: int, stones: int, metal: int) -> void:
	lv.eco.capsule()["stock"][Economy.Ware.PLANK] = planks
	lv.eco.capsule()["stock"][Economy.Ware.STONE] = stones
	lv.eco.capsule()["stock"][Economy.Ware.METAL] = metal


func test_a_house_grows_through_four_stages() -> void:
	var lv := skirmish()
	var mill: Dictionary = lv.eco.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "sawmill")[0]
	_stock(lv, 2, 2, 0)
	check(Upgrades.apply(lv.eco, mill) == "", "it can grow")
	check(lv.eco.stored(Economy.Ware.PLANK) == 0, "and is paid for")
	near(Upgrades.work(mill), 1.0, 0.01, "but it takes its time")
	check(Upgrades.apply(lv.eco, mill) == "no upgrade", "one thing at a time")
	Upgrades.advance(mill, Upgrades.takes(2))
	check(Upgrades.stage(mill) == 2, "the craft age")
	near(Forge.full_hp(mill), Economy.TYPES["sawmill"]["hp"] * 1.25, 0.01, "tougher")
	near(Combat.health(mill), 1.0, 0.01, "and unhurt")
	_stock(lv, 3, 3, 0)
	lv.eco.known.erase("smelter")
	check(Upgrades.apply(lv.eco, mill) == "no metal yet", "not before there is metal")
	_stock(lv, 3, 3, 2)
	check(Upgrades.apply(lv.eco, mill) == "", "the metal age")
	Upgrades.advance(mill, Upgrades.takes(3))
	_stock(lv, 4, 4, 4)
	lv.eco.powered = false
	check(Upgrades.apply(lv.eco, mill) == "no power yet", "not before there is power")
	lv.eco.powered = true
	check(Upgrades.apply(lv.eco, mill) == "", "the power age")
	Upgrades.advance(mill, Upgrades.takes(4))
	near(Upgrades.work(mill), 2.2, 0.01, "much faster")
	check(Upgrades.next(mill) == 0, "nothing further")


func test_a_growing_house_rests() -> void:
	var lv := skirmish()
	lv.combat.waves.clear()
	var cutter: Dictionary = lv.eco.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "woodcutter")[0]
	_stock(lv, 2, 2, 0)
	check(Upgrades.apply(lv.eco, cutter) == "", "it grows")
	var made: int = cutter["produced"]
	lv.advance(10.0)
	check(cutter["produced"] == made, "nothing while it grows")
	lv.advance(90.0)
	check(Upgrades.stage(cutter) == 2 and cutter["produced"] > made, "and on it goes")


func test_a_resting_workshop_makes_nothing() -> void:
	var lv := skirmish()
	lv.combat.waves.clear()  # the camps keep the level going
	var cutter: Dictionary = lv.eco.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "woodcutter")[0]
	cutter["paused"] = true
	lv.advance(60.0)
	check(cutter["produced"] == 0, "nothing while resting")
	cutter["paused"] = false
	lv.advance(60.0)
	check(cutter["produced"] > 0, "and on it goes")


func test_a_squad_comes_back_when_called() -> void:
	var lv := skirmish()
	lv.combat.waves.clear()
	lv.army.pool["raider"] = 2
	check(lv.army.send(0, {"raider": 2}) == "", "they set out")
	lv.advance(3.0)
	var who := UnitPanel.find(lv, lv.army.squad_dir(lv.army.squads[0]))
	check(who.get("kind") == "squad", "a tap finds them (%s)" % who)
	lv.army.recall(lv.army.squads[0]["id"])
	lv.advance(20.0)
	check(lv.army.squads.is_empty() and lv.army.pool["raider"] == 2, "all home again")


func test_a_house_tells_what_it_holds_and_how_long_it_takes() -> void:
	var lv := skirmish()
	var mill: Dictionary = lv.eco.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "sawmill")[0]
	mill["stock"][Economy.Ware.DRIED] = 2
	check("2" in SidePanel.holds_text(lv.eco, mill), "the logs in the house are named")
	var seen := -1.0
	for _i in 120:
		lv.advance(0.5)
		seen = maxf(seen, SidePanel.seconds_left(lv.eco, mill))
	check(seen > 0.0 and seen <= 20.0, "and the seconds to the next plank (%s)" % seen)
