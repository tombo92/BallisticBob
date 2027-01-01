extends TestCase
## Three kinds of animals live in the mushroom woods, and all feed alike.


func test_every_level_has_all_kinds_near_the_ship() -> void:
	for n in range(1, Level.COUNT + 1):
		var eco := Level.load_level(n).eco
		var seen := {}
		for t in eco.planet.tiles_within(eco.capsule()["tile"], 8):
			if Land.has_game(eco, t):
				seen[Land.kind_of(t)] = true
		check(seen.size() == Land.Game.size(), "level %d: all kinds live close by (%d)" % [n, seen.size()])


func test_every_kind_brings_the_same_food() -> void:
	for kind: int in Land.Game.values():
		var eco := Level.load_level(2).eco
		eco.capsule()["stock"][Economy.Ware.PLANK] = 20
		DemoLevel.place_near(eco, "hunter", eco.capsule()["tile"])
		var lodge: Dictionary = eco.buildings[-1]
		for _i in 400:
			if lodge["timer"] > 0.0:
				break
			eco.advance(0.5)
		var prey := -1
		for t in eco.planet.tile_count():
			if Land.has_game(eco, t) and Land.kind_of(t) == kind:
				prey = t
		lodge["prey"] = prey
		eco.report = Report.new()
		var hunts: int = lodge["produced"]
		for _i in 400:
			if lodge["produced"] > hunts:
				break
			eco.advance(0.1)
		check(eco.hunted.has(prey), "the animal is gone")
		var food := roundi(eco.report.rate(Economy.Ware.FOOD) * eco.report.seconds() / Economy.PACE / 60.0)
		check(food == Land.MEALS, "kind %d feeds %d (%d)" % [kind, Land.MEALS, food])
