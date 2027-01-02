extends TestCase
## Glimmers without work sit about and have ideas, see world/idlers.gd.


func _village() -> PlanetView:
	var lv := skirmish()
	lv.combat.waves.clear()
	lv.eco.people.free = 6
	lv.eco.people.staff({"carrier": 2, "builder": 2, "cleaner": 1})
	var view := PlanetView.new()
	view.show_level(lv)
	tree.root.add_child(view)
	return view


func _pass(view: PlanetView, seconds: float) -> void:
	for _i in roundi(seconds / 0.1):
		view.settlement.show_state(0.1, 0.0, view.settlement.eye(), Basis.IDENTITY)


func _roles(idlers: Idlers) -> Dictionary:
	var out := {}
	for name: String in idlers.idlers:
		var role: String = idlers.idlers[name]["role"]
		out[role] = out.get(role, 0) + int(not idlers.idlers[name]["leaving"])
	return out


func test_every_prank_starts_and_ends_in_the_seat() -> void:
	for kind: String in Pranks.LASTS:
		for n in range(Pranks.LEAST[kind], 7):
			var seats := range(n).map(func(i: int) -> float: return Idlers._angle(i))
			for i in n:
				var seat := Pranks.seat(seats[i], Idlers.WIDE)
				for s: float in [0.0, Pranks.LASTS[kind]]:
					var now := Pranks.act(kind, s, i, seats, Idlers.WIDE, 3.0)
					check((now["at"] as Vector3).distance_to(seat["at"]) < 0.02, "%s, %d of %d at %.0f" % [kind, i, n, s])
					check((now["tilt"] as Transform3D).is_equal_approx(Transform3D.IDENTITY) or s == 0.0,
							"%s, %d of %d stands at the end" % [kind, i, n])


func test_nobody_jumps_or_leaves_the_meadow() -> void:
	for kind: String in Pranks.LASTS:
		for n in range(Pranks.LEAST[kind], 7):
			var seats := range(n).map(func(i: int) -> float: return Idlers._angle(i))
			for i in n:
				var before: Vector3 = Pranks.act(kind, 0.0, i, seats, Idlers.WIDE, 0.0)["at"]
				var s := 0.0
				while s < Pranks.LASTS[kind]:
					s += 0.05
					var at: Vector3 = Pranks.act(kind, s, i, seats, Idlers.WIDE, s)["at"]
					check(at.distance_to(before) < 0.4, "%s: %d of %d jumps at %.2f" % [kind, i, n, s])
					check(Vector2(at.x, at.z).length() < 1.9, "%s: %d of %d runs off at %.2f" % [kind, i, n, s])
					before = at


func test_idle_builders_cleaners_and_free_glimmers_sit_about() -> void:
	var view := _village()
	await tree.process_frame
	_pass(view, 1.0)
	var idlers := view.settlement.idlers
	var eco := view.eco
	var roles := _roles(idlers)
	check(roles.get("builder", 0) == 2 and roles.get("cleaner", 0) == 1, "two builders and the cleaner (%s)" % roles)
	check(roles["villager"] == 6 - Idlers.walkers(eco), "and who is not out for a walk (%s)" % roles)
	check(idlers.hangouts.all(func(spot: Dictionary) -> bool: return eco.tile_use(spot["tile"]) == ""), "on free land")
	# Work: they get up, and nobody is shown twice.
	eco.people.free = 1
	_pass(view, 30.0)
	check(_roles(idlers)["villager"] == 1, "the others went to work (%s)" % _roles(idlers))
	eco.people.free = 6
	_pass(view, 40.0)
	check(idlers.idlers.values().all(func(who: Dictionary) -> bool: return who["path"].is_empty()), "all have arrived")
	view.queue_free()
	await tree.process_frame


func test_a_ring_has_ideas_and_moves_when_its_meadow_is_needed() -> void:
	var view := _village()
	await tree.process_frame
	var idlers := view.settlement.idlers
	var hash_before := view.eco.state_hash()
	var seen := {}
	for _i in 300:
		_pass(view, 1.0)
		for spot in idlers.hangouts:
			if not spot["prank"].is_empty():
				seen[spot["prank"]["kind"]] = true
	check(seen.size() >= 4, "something else each time (%s)" % [seen.keys()])
	check(view.eco.state_hash() == hash_before, "the simulation knows nothing about it")
	var tile: int = idlers.hangouts[0]["tile"]
	var people := idlers.idlers.size()
	view.eco._occupied[tile] = "road"
	idlers._layout = []
	_pass(view, 40.0)
	check(not idlers.hangouts.any(func(spot: Dictionary) -> bool: return spot["tile"] == tile), "they found another")
	check(idlers.idlers.size() == people, "nobody got lost")
	view.queue_free()
	await tree.process_frame


func test_fizzers_find_only_mushrooms() -> void:
	var view := _village()
	await tree.process_frame
	_pass(view, 1.0)
	for who: Dictionary in view.settlement.idlers.idlers.values():
		view.settlement.idlers._sit("x", who, 5.0, true, view.settlement.eye())
		check(who["at"].y < -0.25, "ducked")
	view.queue_free()
	await tree.process_frame


## A house that is done, a step away from the ship.
func _house(view: PlanetView) -> Dictionary:
	DemoLevel.place_near(view.eco, "house", view.eco.capsule()["tile"])
	var b: Dictionary = view.eco.buildings[-1]
	b["state"] = Economy.State.ACTIVE
	return b


func _at_house(idlers: Idlers, house: Dictionary) -> Array:
	return idlers.idlers.values().filter(func(who: Dictionary) -> bool:
		return not who["leaving"] and who["hangout"].get("porch", -1) == house["id"])


func test_free_glimmers_come_out_of_a_new_house_and_are_bored_there() -> void:
	var view := _village()
	await tree.process_frame
	_pass(view, 1.0)
	var idlers := view.settlement.idlers
	var people: int = _roles(idlers)["villager"]
	var house := _house(view)
	var hash_before := view.eco.state_hash()
	_pass(view, 0.5)
	var new := _at_house(idlers, house)
	check(new.size() == 3, "three come out (%d)" % new.size())
	var door := idlers.newcomers.door(house)
	check(new.all(func(who: Dictionary) -> bool: return who["path"][0].distance_to(door) < 0.001), "of the door")
	_pass(view, 12.0)
	check(new.all(func(who: Dictionary) -> bool: return who["path"].is_empty()), "and stay beside the house")
	_pass(view, 30.0)
	check(_roles(idlers)["villager"] == people, "nobody is counted twice (%s)" % _roles(idlers))
	check(idlers.idlers.size() == idlers.idlers.values().filter(func(who: Dictionary) -> bool:
		return not who["leaving"]).size(), "who got the house has gone in")
	_pass(view, 100.0)
	check(_at_house(idlers, house).is_empty(), "later they look for company")
	check(_roles(idlers)["villager"] == people, "on the meadow (%s)" % _roles(idlers))
	check(view.eco.state_hash() == hash_before, "the simulation knows nothing about it")
	view.queue_free()
	await tree.process_frame


func test_without_free_glimmers_the_new_ones_go_to_work() -> void:
	var view := _village()
	view.eco.people.free = 0
	DemoLevel.place_near(view.eco, "well", view.eco.capsule()["tile"])
	var well: Dictionary = view.eco.buildings[-1]
	well["state"] = Economy.State.ACTIVE
	well["skill"] = 1.0
	await tree.process_frame
	_pass(view, 1.0)
	var idlers := view.settlement.idlers
	var house := _house(view)
	_pass(view, 6.0)
	check(_at_house(idlers, house).size() == 3, "first a stretch")
	var gone_to := {}
	for _i in 100:
		_pass(view, 0.1)
		for who: Dictionary in idlers.idlers.values():
			gone_to[who["goal"]] = true
	check(_at_house(idlers, house).is_empty(), "then they are off")
	gone_to.erase(-1)
	check(gone_to.size() == 3 and gone_to.keys().all(func(id: int) -> bool:
		return People.JOBS.has(view.eco.buildings[id]["type"])), "each to a job (%s)" % [gone_to])
	_pass(view, 40.0)
	check(_roles(idlers).get("villager", 0) == 0, "and have arrived (%s)" % _roles(idlers))
	view.queue_free()
	await tree.process_frame


func test_guests_of_a_feast_come_out_of_the_house_and_walk_to_their_job() -> void:
	var view := _village()
	view.eco.people.free = 0
	var house := _house(view)
	await tree.process_frame
	_pass(view, 1.0)
	var idlers := view.settlement.idlers
	check(idlers.idlers.values().all(func(who: Dictionary) -> bool: return who["role"] != "villager"), "an old house")
	check(view.eco.people.welcome(3) == 3, "three guests")
	_pass(view, 10.0)
	check(_at_house(idlers, house).size() == 3, "all at the house (%d)" % _at_house(idlers, house).size())
	# One of them gets a job.
	DemoLevel.place_near(view.eco, "well", view.eco.capsule()["tile"])
	var well: Dictionary = view.eco.buildings[-1]
	well["state"] = Economy.State.ACTIVE
	_pass(view, 0.5)
	view.eco.people.free = 2
	well["skill"] = 0.0
	check(idlers.newcomers.awaits(well), "the pump waits from the first moment")
	_pass(view, 2.0)
	check(_at_house(idlers, house).size() == 2, "one has got up")
	check(idlers.newcomers.awaits(well), "and is on the way")
	check(_workers(view, well) == 0, "so nobody is at the pump yet")
	_pass(view, 30.0)
	check(_workers(view, well) == 1, "now somebody is")
	check(not idlers.newcomers.awaits(well), "there")
	# And a job that is taken before anybody has been seen.
	well["skill"] = -1.0
	_pass(view, 0.5)
	well["skill"] = 0.0
	_pass(view, 3.0)
	check(idlers.idlers.values().any(func(who: Dictionary) -> bool: return who["goal"] == well["id"]), "from the house")
	_pass(view, 30.0)
	check(not idlers.newcomers.awaits(well) and _at_house(idlers, house).size() == 2, "the others are still bored")
	view.queue_free()
	await tree.process_frame


func test_who_loses_the_house_moves_to_a_meadow() -> void:
	var view := _village()
	await tree.process_frame
	_pass(view, 1.0)
	var idlers := view.settlement.idlers
	var people: int = _roles(idlers)["villager"]
	var house := _house(view)
	_pass(view, 1.2)  # one is out, the others are still inside
	house["state"] = Economy.State.DESTROYED
	_pass(view, 60.0)
	check(_at_house(idlers, house).is_empty() and idlers.newcomers.porches.is_empty(), "nobody is left there")
	check(_roles(idlers)["villager"] == people, "and nobody got lost (%s)" % _roles(idlers))
	view.queue_free()
	await tree.process_frame


## How many are drawn at work in `b`.
func _workers(view: PlanetView, b: Dictionary) -> int:
	var village := view.settlement
	var look := village.look_of(b)
	village.crowd.begin()
	village._parts(b, look, look["home"])
	return village.crowd.count("suit")


func test_a_feast_just_before_the_house_is_done() -> void:
	for gap: float in [0.0, 1.2, 2.0]:
		var view := _village()
		view.eco.people.free = 0
		_house(view)
		await tree.process_frame
		_pass(view, 1.0)
		var idlers := view.settlement.idlers
		view.eco.people.welcome(3)
		_pass(view, gap)
		_house(view)
		_pass(view, 4.0)
		check(_roles(idlers)["villager"] >= 3, "the guests are there (%.1f)" % gap)
		check(idlers.idlers.values().all(func(who: Dictionary) -> bool:
			return who["until"] == 0.0 or who["hangout"].has("porch")), "no crowd on the meadow (%.1f)" % gap)
		for spot: Dictionary in idlers.newcomers.porches.values():
			check(spot.get("seats", []).all(func(name: String) -> bool:
				return name == "" or idlers.idlers.has(name)), "no seat is lost")
		view.queue_free()
		await tree.process_frame


func test_nobody_jumps_when_sent_elsewhere_on_the_way() -> void:
	for after: float in [2.0, 5.0]:
		var view := _village()
		view.eco.people.free = 0
		await tree.process_frame
		_pass(view, 1.0)
		var idlers := view.settlement.idlers
		view.eco.people.free = 4
		_pass(view, after)
		_house(view)
		var before := {}
		for _i in 120:
			_pass(view, 0.1)
			for name: String in idlers.idlers:
				var who: Dictionary = idlers.idlers[name]
				if who["here"] == Vector3.INF:
					continue
				if before.has(name) and is_same(before[name][0], who):
					check((before[name][1] as Vector3).distance_to(who["here"]) < 0.06, "%s jumps" % name)
				before[name] = [who, who["here"]]
		view.queue_free()
		await tree.process_frame
