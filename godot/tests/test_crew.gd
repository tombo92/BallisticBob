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
		most_carrying = maxi(most_carrying, lv.eco.roads.filter(func(r: Dictionary) -> bool:
			return not r["gone"] and r["carrier"].get("manned", false) and not r["carrier"].get("stuck", false)).size())
		most_building = maxi(most_building, Crew.busy(lv.eco, "builder"))
	check(most_carrying <= 2, "two carry (%d)" % most_carrying)
	check(most_building == 1, "one builds (%d)" % most_building)
	check(lv.count_active("woodcutter") >= 4, "and all get built, one after the other")


func test_a_carrier_keeps_its_road() -> void:
	var lv := _village()
	for tile in lv.eco.planet.centers.size():
		if lv.eco.build_with_road("woodcutter", tile) == "":
			break
	lv.advance(60.0)
	var served := func() -> Array:
		return lv.eco.roads.filter(func(r: Dictionary) -> bool:
			return not r["gone"] and r["carrier"].get("manned", false)).map(func(r: Dictionary) -> int: return r["id"])
	var before: Array = served.call()
	check(before.size() == mini(2, lv.eco.roads.size()), "both have a road")
	var changes := 0
	for i in 120:
		lv.advance(0.5)
		if served.call() != before:
			before = served.call()
			changes += 1
	check(changes <= 6, "they do not hop about (%d changes in a minute)" % changes)
