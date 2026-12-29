extends TestCase
## Upgrading and resting a workshop, calling a squad back, tapping a unit.


func test_an_upgrade_costs_and_changes_the_house() -> void:
	var lv := skirmish()
	var mill: Dictionary = lv.eco.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "sawmill")[0]
	var planks := lv.eco.stored(Economy.Ware.PLANK)
	check(Upgrades.apply(lv.eco, mill, "swift") == "", "it can be upgraded")
	check(lv.eco.stored(Economy.Ware.PLANK) == planks - 2, "and is paid for")
	near(Upgrades.work(mill), 1.0, 0.01, "but it takes its time")
	check(Upgrades.apply(lv.eco, mill, "sturdy") == "no upgrade", "one thing at a time")
	Upgrades.advance(mill, Upgrades.TAKES)
	near(Forge.full_hp(mill), Economy.TYPES["sawmill"]["hp"] * 0.5, 0.01, "swift is fragile")
	near(Combat.health(mill), 1.0, 0.01, "but unhurt")
	check(Upgrades.apply(lv.eco, mill, "sturdy") == "no upgrade", "only one direction")
	check(Upgrades.options(mill) == ["master"], "then the third stage is next")
	lv.eco.capsule()["stock"][Economy.Ware.PLANK] = 4
	lv.eco.capsule()["stock"][Economy.Ware.STONE] = 4
	lv.eco.capsule()["stock"][Economy.Ware.METAL] = 0
	lv.eco.known.erase("smelter")
	check(Upgrades.apply(lv.eco, mill, "master") == "no metal yet", "not before there is metal")
	lv.eco.capsule()["stock"][Economy.Ware.METAL] = 3
	check(Upgrades.apply(lv.eco, mill, "master") == "", "a master workshop")
	Upgrades.advance(mill, Upgrades.MASTER_TAKES)
	near(Upgrades.work(mill), 1.4 * 1.3, 0.01, "both stages count")
	check(Upgrades.options(mill).is_empty(), "nothing further")
	check(Upgrades.options({"state": Economy.State.ACTIVE, "type": "dryer"}) == ["oven"], "racks become an oven")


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
	lv.army.pool["shield"] = 2
	check(lv.army.send(0, {"shield": 2}) == "", "they set out")
	lv.advance(3.0)
	var who := UnitPanel.find(lv, lv.army.squad_dir(lv.army.squads[0]))
	check(who.get("kind") == "squad", "a tap finds them (%s)" % who)
	lv.army.recall(lv.army.squads[0]["id"])
	lv.advance(20.0)
	check(lv.army.squads.is_empty() and lv.army.pool["shield"] == 2, "all home again")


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
