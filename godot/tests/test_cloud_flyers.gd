extends TestCase
## The winged shadows in the clouds: seldom, short, and only over unknown land.


func test_they_fly_only_where_the_clouds_are_closed() -> void:
	for level in [1, 2, 5]:
		var view := _view(level)
		var eye := _over_the_clouds(view)
		var rng := RandomNumberGenerator.new()
		for n in 25:
			rng.seed = n
			var way := CloudFlyers.find_way(view, eye, [], rng)
			check(not way.is_empty(), "level %d has room for them" % level)
			if way.is_empty():
				continue
			var lasts: float = way["lasts"]
			check(lasts > CloudFlyers.LASTS.x - 0.01 and lasts < CloudFlyers.LASTS.y + 0.01, "%.1f s" % lasts)
			for i in 21:
				var at: Vector3 = way["from"].rotated(way["axis"], lasts * CloudFlyers.SPEED * i / 20.0)
				check(not view.knows(view.nearest_tile(at)), "level %d: nobody knows the land below" % level)
				check((eye - at).normalized().dot(at) > CloudFlyers.RIM - 0.01, "where one can see it")
		view.queue_free()


func test_they_stay_away_where_all_is_known_or_out_of_the_picture() -> void:
	var view := _view(2)
	var eye := _over_the_clouds(view)
	var rng := RandomNumberGenerator.new()
	var beside: Array[Plane] = [Plane(eye.normalized(), 0.0)]
	check(CloudFlyers.find_way(view, eye, beside, rng).is_empty(), "not beside the picture")
	for t in view.planet.tile_count():
		if Array(view.planet.neighbours[t]).any(view.knows):
			check(not CloudFlyers._is_closed(view, t), "not where the clouds fray")
	view.eco.sight.lift_all()
	check(CloudFlyers.find_way(view, eye, [], rng).is_empty(), "not without clouds")
	view.queue_free()


func test_they_come_seldom_and_stay_short() -> void:
	var view := _view(2)
	var eye := _over_the_clouds(view)
	var flyers := view.flyers
	flyers._rng.seed = 1
	flyers.show_state(0.0, eye, [])
	flyers._wait = 50.0
	flyers.show_state(49.0, eye, [])
	check(not flyers.is_out(), "not before their time")
	flyers.show_state(2.0, eye, [])
	check(flyers.is_out(), "then they come")
	var most := 0.0
	for _i in 100:
		flyers.show_state(0.1, eye, [])
		most = maxf(most, _in_the_clouds(view))
		if not flyers.is_out():
			break
	check(most > 0.9, "one could see them (%.2f)" % most)
	check(not flyers.is_out() and _in_the_clouds(view) == 0.0, "nothing is left of them")
	flyers.show_state(CloudFlyers.AGAIN.x - 1.0, eye, [])
	check(not flyers.is_out(), "they take their time")
	view.queue_free()


func test_the_clouds_are_told_where_they_are() -> void:
	var view := _view(2)
	var eye := _over_the_clouds(view)
	var flyers := view.flyers
	while not flyers.is_out():
		flyers._wait = 0.0
		flyers.show_state(0.1, eye, [])
	flyers._count = 2
	flyers.show_state(1.5, eye, [])
	var clouds := view.marks.fog._looks[1]
	var before: PackedVector4Array = clouds.get_shader_parameter("flyer")
	var heads: PackedVector4Array = clouds.get_shader_parameter("flyer_way")
	flyers.show_state(0.2, eye, [])
	var after: PackedVector4Array = clouds.get_shader_parameter("flyer")
	check(before[0].w > before[1].w and before[1].w > 0.0, "an old one and a young one")
	check(before[2].w == 0.0, "and no third")
	for i in 2:
		var from := Vector3(before[i].x, before[i].y, before[i].z)
		var to := Vector3(after[i].x, after[i].y, after[i].z)
		var head := Vector3(heads[i].x, heads[i].y, heads[i].z)
		near(from.length(), CloudFlyers.HIGH, 0.001, "at their height")
		check(not view.knows(view.nearest_tile(from)), "over unknown land")
		check((to - from).normalized().dot(head) > 0.9, "they fly the way they head")
	view.queue_free()


func test_they_wait_while_the_game_is_paused() -> void:
	var view := _view(2)
	view.flyers._wait = 50.0
	view.paused = true
	view._process(0.2)
	check(view.flyers._wait == 50.0, "no time passes in a pause")
	view.paused = false
	view._process(0.2)
	near(view.flyers._wait, 49.8, 0.001, "the view lets them live")
	view.queue_free()


func _view(number: int) -> PlanetView:
	var view := PlanetView.new()
	view.show_level(Level.load_level(number))
	tree.root.add_child(view)
	view.set_process(false)
	return view


func _in_the_clouds(view: PlanetView) -> float:
	return view.marks.fog._looks[1].get_shader_parameter("flyers_seen")


## On the far side from the ship, where nobody has been.
func _over_the_clouds(view: PlanetView) -> Vector3:
	return view.eco.sites.spot(view.eco.capsule()["tile"]) * -2.5
