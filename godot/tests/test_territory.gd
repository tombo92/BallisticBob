extends TestCase
## The border: houses stand inside it, a guarded watch post widens it.


func test_building_outside_the_border_is_refused() -> void:
	var lv := Level.load_level(1)
	var eco := lv.eco
	var outside := -1
	for t in eco.planet.tile_count():
		if eco.planet.is_buildable(t) and not eco.border.holds(t):
			outside = t
			break
	check(outside != -1, "some meadow is outside")
	check(eco.site_problem("outpost", outside) == "outside border", "nothing stands outside")


func test_everything_level_one_asks_for_fits_inside() -> void:
	var lv := Level.load_level(1)
	var home: int = lv.eco.capsule()["tile"]
	for type: String in lv.goal["buildings"]:
		check(DemoLevel.place_near(lv.eco, type, home) != -1, "%s fits inside the first border" % type)


func test_a_guarded_post_widens_the_border_and_loses_it_again() -> void:
	var lv := Level.load_level(2)
	var eco := lv.eco
	var before := eco.border.tiles().size()
	eco.capsule()["stock"][Economy.Ware.PLANK] += 10
	eco.capsule()["stock"][Economy.Ware.STONE] += 10
	var far := -1
	var home: int = eco.capsule()["tile"]
	for r in range(6, 2, -1):
		var inner := eco.planet.tiles_within(home, r - 1)
		for t in eco.planet.tiles_within(home, r):
			if not t in inner and eco.build_with_road("outpost", t) == "":
				far = eco.building_at(t)["id"]
				break
		if far != -1:
			break
	check(far != -1, "a post was placed")
	check(eco.border.tiles().size() == before, "an empty site holds no land")
	lv.advance(70.0)
	check(eco.border.tiles().size() > before, "the guard holds more land")
	eco.remove(eco.buildings[far])
	check(eco.border.tiles().size() == before, "without the post the land is gone")
