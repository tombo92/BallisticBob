extends TestCase
## Carriers and builders are glimmers, so many as the player puts there.


func _village() -> Level:
	var lv := skirmish()
	lv.combat.waves.clear()
	lv.eco.people.free = 6
	lv.eco.people.staff({"carrier": 2, "builder": 1})
	return lv


func test_glimmers_change_between_jobs_and_crew() -> void:
	var lv := _village()
	var all := lv.eco.people.count()
	check(Crew.assign(lv.eco, "carrier", 1), "one more carries")
	check(lv.eco.people.crew["carrier"] == 3 and lv.eco.people.free == 5, "taken from the free ones")
	check(lv.eco.people.count() == all, "nobody is lost")
	check(Crew.assign(lv.eco, "builder", -1) == false, "one builder stays")
	lv.eco.people.free = 0
	check(not Crew.assign(lv.eco, "builder", 1), "nobody left to send")


func test_only_so_many_carry_and_build_at_once() -> void:
	var lv := _village()
	var sites := 0
	for tile in lv.eco.planet.centers.size():
		if sites == 3:
			break
		if lv.eco.build_with_road("woodcutter", tile) == "":
			sites += 1
	check(sites == 3, "three sites")
	lv.eco.capsule()["stock"][Economy.Ware.PLANK] = 20
	var most_carrying := 0
	var most_building := 0
	for i in 600:
		lv.advance(0.5)
		most_carrying = maxi(most_carrying, lv.eco.porters.filter(func(p: Dictionary) -> bool:
			return not Porters.is_home(lv.eco, p)).size())
		most_building = maxi(most_building, Crew.busy(lv.eco, "builder"))
	check(most_carrying <= 2, "two carry (%d)" % most_carrying)
	check(most_building == 1, "one builds (%d)" % most_building)
	check(lv.count_active("woodcutter") >= 4, "and all get built, one after the other")


## Tom, 1.1.: one carrier is enough for everything, only slowly.
func test_one_carrier_keeps_a_village_going() -> void:
	var needed := {}
	for carriers in [1, 8]:
		var lv := Level.load_level(2)
		lv.combat.waves.clear()
		lv.eco.people.crew["carrier"] = carriers
		for w in [Economy.Ware.PLANK, Economy.Ware.STONE]:
			lv.eco.capsule()["stock"][w] = 30
		for type in ["woodcutter", "dryer", "sawmill", "quarry", "well"]:
			DemoLevel.place_near(lv.eco, type, lv.eco.capsule()["tile"])
		var open := func(b: Dictionary) -> bool: return b["state"] == Economy.State.CONSTRUCTION
		while lv.eco.buildings.any(open) and lv.eco.time < 600.0:
			lv.advance(1.0)
		check(not lv.eco.buildings.any(open), "%d: all is built" % carriers)
		needed[carriers] = lv.eco.time
		var mill: Dictionary = lv.eco.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "sawmill")[-1]
		var planks: int = mill["produced"]
		lv.advance(240.0)
		check(mill["produced"] > planks, "%d: and the whole plank chain runs" % carriers)
	check(needed[1] > needed[8] * 1.5, "one is a lot slower (%s)" % [needed])


func test_a_carrier_brings_a_ware_all_the_way() -> void:
	var lv := _village()
	lv.eco.people.crew["carrier"] = 1
	lv.eco.capsule()["stock"][Economy.Ware.PLANK] = 10
	lv.eco.capsule()["stock"][Economy.Ware.STONE] = 10
	var far := -1
	for t in lv.eco.planet.tile_count():
		if Upkeep.way_length(lv.eco, t) >= 6 and lv.eco.build_with_road("outpost", t) == "":
			far = lv.eco.buildings[-1]["flag"]
			break
	check(far != -1, "a post far off")
	var seen := {}
	for i in 600:
		lv.advance(0.1)
		for id: int in lv.eco.wares:
			if lv.eco.wares[id]["dest"] == lv.eco.buildings[-1]["id"] and lv.eco.wares[id]["flag"] != -1:
				seen[lv.eco.wares[id]["flag"]] = true
	check(seen.size() > 0 and seen.keys().all(func(f: int) -> bool:
		return f in [far, lv.eco.capsule()["flag"]]), "its goods lie nowhere on the way")
