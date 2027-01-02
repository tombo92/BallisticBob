extends TestCase
## The shadow in the river: seldom, short, and only where one can see it.


func test_it_swims_only_in_open_known_river() -> void:
	for level in [2, 3, 5]:
		var eco := Level.load_level(level).eco
		eco.sight.lift_all()
		var rng := RandomNumberGenerator.new()
		var eye := _over_the_river(eco)
		for n in 40:
			rng.seed = n
			var way := RiverBeast.find_way(eco, eye, [], rng)
			check(not way.is_empty(), "level %d has room for it" % level)
			for i in way.size():
				check(eco.planet.is_open_river(way[i]), "open river")
				check(way.count(way[i]) == 1, "no tile twice")
				check(i == 0 or eco.planet.are_neighbours(way[i], way[i - 1]), "without gaps")


func test_it_hides_where_it_can_not_swim_or_be_seen() -> void:
	var eco := Level.load_level(2).eco
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var eye := _over_the_river(eco)
	var all_known := eco.sight
	eco.sight = Sight.new(eco)
	check(RiverBeast.find_way(eco, eye, [], rng).is_empty(), "nothing swims where all is fog")
	eco.sight = all_known
	eco.sight.lift_all()
	check(RiverBeast.find_way(eco, eye * 0.1, [], rng).is_empty(), "nor where one does not look down on it")
	var beside: Array[Plane] = [Plane(eye.normalized(), 0.0)]  # all that faces the eye is out of the picture
	check(RiverBeast.find_way(eco, eye, beside, rng).is_empty(), "nor beside the picture")
	var bridge := RiverBeast.find_way(eco, eye, [], rng)[2]
	eco.planet.terrain[bridge] = Planet.Terrain.FORD
	for n in 40:
		check(not RiverBeast.find_way(eco, eye, [], rng).has(bridge), "not through a bridge")
	for t: int in eco.planet.river:
		eco.planet.frozen[t] = true
	check(RiverBeast.find_way(eco, eye, [], rng).is_empty(), "nor under ice")


func test_it_keeps_to_clear_air_where_it_can() -> void:
	var eco := Level.load_level(2).eco
	eco.sight.lift_all()
	var rng := RandomNumberGenerator.new()
	var eye := _over_the_river(eco)
	# One tile at the edge of what the eye can see is all the land there is.
	var spots: Array = eco.planet.river.keys().filter(func(t: int) -> bool:
		return RiverBeast._is_open(eco, t) and RiverBeast._is_in_view(eco.planet.centers[t], eye, []))
	spots.sort_custom(func(a: int, b: int) -> bool:
		return eco.planet.centers[a].dot(eye) < eco.planet.centers[b].dot(eye))
	eco.border.home_radius = 0
	eco.border.claim_for_good(spots[0], 0)
	for n in 20:
		rng.seed = n
		var way := Array(RiverBeast.find_way(eco, eye, [], rng))
		check(way.any(func(t: int) -> bool: return RiverBeast._is_near_home(eco, t)), "it passes the land one holds")


func test_everywhere_it_shows_long_enough_and_not_too_long() -> void:
	for level in [2, 3, 5]:
		var view := _view(level)
		view.eco.sight.lift_all()
		var eye := _over_the_river(view.eco)
		for n in 15:
			view.beast._rng.seed = n
			view.beast.show_state(2000.0, eye, [])
			var lasts := 0.0
			while view.beast.is_out() and lasts < 60.0:
				view.beast.show_state(0.1, eye, [])
				lasts += 0.1
			check(lasts > 5.8 and lasts < 13.0, "level %d: it shows for %.1f s" % [level, lasts])
		view.queue_free()


func test_it_waits_while_the_game_is_paused() -> void:
	var view := _view(2)
	view.eco.sight.lift_all()
	view.beast._wait = 50.0
	view.paused = true
	view._process(0.2)
	check(view.beast._wait == 50.0, "no time passes in a pause")
	view.paused = false
	view._process(0.2)
	near(view.beast._wait, 49.8, 0.001, "the view lets it live")
	view.queue_free()


func test_it_comes_seldom_and_stays_short() -> void:
	var view := _view(2)
	view.eco.sight.lift_all()
	var eye := _over_the_river(view.eco)
	var beast := view.beast
	beast._rng.seed = 1
	beast.show_state(RiverBeast.FIRST.x - 1.0, eye, [])
	check(not beast.is_out(), "not right at the start")
	beast.show_state(RiverBeast.FIRST.y, eye, [])
	check(beast.is_out(), "then it comes")
	beast.show_state(0.0, eye, [])
	var most := 0.0
	for _i in 200:
		beast.show_state(0.1, eye, [])
		most = maxf(most, beast.seen)
		if not beast.is_out():
			break
	check(most > 0.9, "one could see it (%.2f)" % most)
	check(beast.seen == 0.0 and _in_the_water() == 0.0, "nothing is left of it")
	beast.show_state(RiverBeast.AGAIN.x - 1.0, eye, [])
	check(not beast.is_out(), "it takes its time")
	beast.show_state(RiverBeast.AGAIN.y, eye, [])
	beast.show_state(3.0, eye, [])
	check(_in_the_water() > 0.0, "it comes again")
	view.queue_free()
	var next := _view(1)
	check(next.beast == null and _in_the_water() == 0.0, "the next level does not inherit it")
	next.queue_free()


func _view(number: int) -> PlanetView:
	var view := PlanetView.new()
	view.show_level(Level.load_level(number))
	tree.root.add_child(view)
	view.set_process(false)
	return view


func _in_the_water() -> float:
	return Materials.shaded("water").get_shader_parameter("beast_seen")


func _over_the_river(eco: Economy) -> Vector3:
	var open: Array = eco.planet.river.keys().filter(eco.planet.is_open_river)
	@warning_ignore("integer_division")
	return eco.planet.centers[open[open.size() / 2]] * 2.5
