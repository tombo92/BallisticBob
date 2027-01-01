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
