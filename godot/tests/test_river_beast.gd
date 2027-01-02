extends TestCase
## The shadow in the river: seldom, short, and only where one can see it.


func test_it_swims_only_in_open_known_river() -> void:
	var eco := Level.load_level(2).eco
	var rng := RandomNumberGenerator.new()
	var eye := _over_the_river(eco)
	eco.sight = Sight.new(eco)
	check(RiverBeast.find_way(eco, eye, [], rng).is_empty(), "nothing swims where all is fog")
	eco.sight.lift_all()
	for n in 40:
		rng.seed = n
		var way := RiverBeast.find_way(eco, eye, [], rng)
		check(way.size() >= RiverBeast.STRETCH, "a stretch long enough")
		for i in way.size():
			check(eco.planet.is_open_river(way[i]), "open river")
			check(way.count(way[i]) == 1, "no tile twice")
			check(i == 0 or eco.planet.are_neighbours(way[i], way[i - 1]), "without gaps")
	var beside: Array[Plane] = [Plane(eye.normalized(), 0.0)]  # all that faces the eye is out of the picture
	check(RiverBeast.find_way(eco, eye, beside, rng).is_empty(), "nothing swims beside the picture")
	for t: int in eco.planet.river:
		eco.planet.frozen[t] = true
	check(RiverBeast.find_way(eco, eye, [], rng).is_empty(), "nothing swims under ice")


func test_it_comes_seldom_and_stays_short() -> void:
	var view := _view(2)
	view.eco.sight.lift_all()
	var eye := _over_the_river(view.eco)
	var beast := view.beast
	beast.show_state(RiverBeast.FIRST.x - 1.0, eye, [])
	check(not beast.is_out(), "not right at the start")
	beast.show_state(RiverBeast.FIRST.y, eye, [])
	check(beast.is_out(), "then it comes")
	beast.show_state(0.0, eye, [])
	var lasts := 0.0
	var most := 0.0
	while beast.is_out() and lasts < 60.0:
		beast.show_state(0.1, eye, [])
		lasts += 0.1
		most = maxf(most, beast.seen)
	check(lasts > 4.0 and lasts < 13.0, "it is gone soon (%.1f s)" % lasts)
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
