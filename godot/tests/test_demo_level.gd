extends TestCase
## The M0 demo settlement: the whole chain runs and the run is repeatable.


func test_demo_places_every_building() -> void:
	var eco := DemoLevel.build()
	check(eco.capsule_id == 0, "capsule first")
	check(eco.buildings.size() == 1 + DemoLevel.BUILD_ORDER.size(),
		"%d buildings placed" % eco.buildings.size())
	check(eco.roads.size() >= DemoLevel.BUILD_ORDER.size(), "every building is on the road network")


func test_chain_turns_mushrooms_into_planks() -> void:
	var eco := DemoLevel.build()
	eco.advance(240.0)
	for b in eco.buildings:
		check(b["state"] == Economy.State.ACTIVE, "%s finished" % b["type"])
	var by_type := {}
	for b in eco.buildings:
		by_type[b["type"]] = b
	check(by_type["woodcutter"]["produced"] > 5, "woodcutter cut %d logs" % by_type["woodcutter"]["produced"])
	check(by_type["sawmill"]["produced"] > 3, "sawmill made %d planks" % by_type["sawmill"]["produced"])
	check(by_type["quarry"]["produced"] > 3, "quarry broke %d stones" % by_type["quarry"]["produced"])
	var start_planks: int = DemoLevel.START_STOCK[Economy.Ware.PLANK]
	check(eco.stored(Economy.Ware.PLANK) > start_planks - 9 + 2,
		"new planks reached the capsule (%d)" % eco.stored(Economy.Ware.PLANK))


func test_runs_are_deterministic() -> void:
	var a := DemoLevel.build()
	var b := DemoLevel.build()
	for i in 6:
		a.advance(15.0)
		b.advance(15.0)
		check(a.state_hash() == b.state_hash(), "same state after %d s" % ((i + 1) * 15))
