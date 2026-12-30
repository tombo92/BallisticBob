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
		most_carrying = maxi(most_carrying, Crew.busy(lv.eco, "carrier"))
		most_building = maxi(most_building, Crew.busy(lv.eco, "builder"))
	check(most_carrying <= 2, "two carry (%d)" % most_carrying)
	check(most_building == 1, "one builds (%d)" % most_building)
	check(lv.count_active("woodcutter") >= 4, "and all get built, one after the other")
