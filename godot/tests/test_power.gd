extends TestCase
## Metal, uranium and energy: from the ore to the fitting, from the vein to
## the reactor, and what the power does.


func _rich(number: int) -> Level:
	var lv := war_level() if number == 3 else skirmish()
	for w in [Economy.Ware.PLANK, Economy.Ware.STONE, Economy.Ware.METAL]:
		lv.eco.capsule()["stock"][w] = 40
	return lv


## Builds `type` where it works and waits until it stands.
func _build(lv: Level, type: String) -> Dictionary:
	var tile := Tutorial.new(lv).suggest(type)
	check(lv.eco.build_with_road(type, tile) == "", "%s can be placed" % type)
	var b: Dictionary = lv.eco.buildings.back()
	for _i in 60:
		if b["state"] != Economy.State.ACTIVE:
			lv.eco.advance(1.0)
	check(b["state"] == Economy.State.ACTIVE, "%s gets finished" % type)
	return b


## A burning reactor, without the way there.
func _reactor(lv: Level) -> Dictionary:
	var b := _build(lv, "reactor")
	b["timer"] = Power.BURN
	return b


func test_ore_becomes_metal() -> void:
	var lv := _rich(2)
	lv.eco.capsule()["stock"][Economy.Ware.METAL] = 0
	_build(lv, "mine")
	_build(lv, "smelter")
	lv.eco.advance(60.0)
	check(lv.eco.stored(Economy.Ware.METAL) > 0, "metal reaches the store")


func test_the_whole_way_to_power() -> void:
	var lv := _rich(3)
	check(lv.build_problem("reactor", Tutorial.new(lv).suggest("pit")) == "needs enricher first", "one after the other")
	var pit := _build(lv, "pit")
	var beside := Array(lv.eco.planet.tiles_within(pit["tile"], Economy.TYPES["pit"]["reach"])).any(
		func(t: int) -> bool: return lv.eco.planet.terrain[t] == Planet.Terrain.VEIN)
	check(beside, "the pit stands at the vein")
	_build(lv, "enricher")
	_build(lv, "reactor")
	for _i in 120:
		if not lv.power.is_on():
			lv.eco.advance(1.0)
			lv.power.tick()
	check(lv.power.is_on(), "uranium, fuel rods, energy")


func test_power_goes_to_one_place() -> void:
	var lv := _rich(3)
	var b := _reactor(lv)
	for use in Power.USES:
		b["use"] = use
		lv.power.tick()
		near(lv.eco.current, Power.WORKS if use == "works" else 1.0, 0.001, "%s: workshops" % use)
		near(lv.conquest.charge, Power.CANNONS if use == "cannons" else 1.0, 0.001, "%s: cannons" % use)
		near(lv.eco.screen, Power.FIELD if use == "field" else 1.0, 0.001, "%s: field" % use)
	b["timer"] = 0.0
	b["stock"].clear()
	lv.power.tick()
	check(not lv.power.is_on() and lv.eco.screen == 1.0, "no fuel, no power")


func test_the_field_takes_hits() -> void:
	var lv := _rich(3)
	var b := _reactor(lv)
	b["use"] = "field"
	lv.power.tick()
	var before: float = b["hp"]
	lv.eco.damage(b["id"], 5.0)
	near(before - b["hp"], 5.0 * Power.FIELD, 0.001, "only a part gets through")


func test_a_falling_reactor_bursts_once() -> void:
	var lv := _rich(3)
	var b := _reactor(lv)
	var post: Dictionary = lv.eco.buildings[DemoLevel.place_near(lv.eco, "outpost", b["tile"])]
	check(post["tile"] in lv.eco.planet.tiles_within(b["tile"], Power.BLAST_REACH), "a post right beside it")
	var before: float = post["hp"]
	var home: float = lv.eco.capsule()["hp"]
	lv.eco.damage(b["id"], 1000.0)
	lv.power.tick()
	var after: float = post["hp"]
	check(after < before, "it hurts what is near")
	lv.power.tick()
	check(post["hp"] == after, "but only once")
	check(lv.eco.capsule()["hp"] == home, "and never the ship")


func test_a_demolished_reactor_is_harmless() -> void:
	var lv := _rich(3)
	var b := _reactor(lv)
	var hp := lv.eco.buildings.map(func(o: Dictionary) -> float: return o["hp"])
	lv.eco.remove(b)
	check(b["state"] == Economy.State.DESTROYED, "it is torn down")
	lv.power.tick()
	for other in lv.eco.buildings:
		check(other == b or other["hp"] == hp[other["id"]], "%s is unhurt" % other["type"])


func test_only_power_breaks_the_hard_shield() -> void:
	var lv := _rich(3)
	var war := lv.conquest
	for i in 3:
		war.forts[i]["own"] = true
	war.aim(3)
	check(war.needs_power(3) and not war.worth_firing(), "without power the cannons rest")
	war.charge = Power.CANNONS
	check(war.worth_firing(), "with it they fire")
	war.charge = 1.0
	war.forts[3]["shield"] = 0.0
	check(not war.needs_power(3) and war.worth_firing(), "the guards are hit without it")


func test_fittings_have_two_sides() -> void:
	var lv := _rich(2)
	var plain: float = Economy.TYPES["outpost"]["hp"]
	var plate := _build(lv, "outpost")
	var twin := _build(lv, "outpost")
	plate["hp"] = plain / 2.0
	var metal := lv.eco.stored(Economy.Ware.METAL)
	check(Forge.fit(lv.eco, plate, "plate") == "" and Forge.fit(lv.eco, twin, "twin") == "", "both can be fitted")
	check(lv.eco.stored(Economy.Ware.METAL) == metal - 2 * Forge.COST, "each costs metal")
	near(Combat.health(plate), 0.5, 0.001, "a fitting repairs nothing")
	check(Forge.full_hp(plate) > plain and Forge.wait(plate) > 1.0, "the plate holds more and is slower")
	check(Forge.full_hp(twin) < plain and Forge.wait(twin) < 1.0, "the twin is faster and weaker")
	check(Forge.fit(lv.eco, plate, "twin") == "no fitting", "it is for good")
	lv.eco.capsule()["stock"][Economy.Ware.METAL] = Forge.COST - 1
	check(Forge.fit(lv.eco, _build(lv, "outpost"), "twin") != "", "not without metal")


func test_metal_goes_through_armour() -> void:
	var lv := _rich(2)
	var combat := lv.combat
	combat._land(2, 1)
	var heavy: Dictionary = combat.enemies[0]
	check(heavy["heavy"] and not combat.enemies[1]["heavy"], "one of two wears armour")
	var hp: float = heavy["hp"]
	check(hp > combat.enemies[1]["hp"], "it stands more")
	combat._hit(heavy, Vector3.UP, 1.0)
	near(hp - heavy["hp"], Combat.DENT, 0.001, "a plain shot only dents")
	combat._hit(heavy, Vector3.UP, 1.0, true)
	near(hp - heavy["hp"], Combat.DENT + 1.0, 0.001, "metal goes through")
