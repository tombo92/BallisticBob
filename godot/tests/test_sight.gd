extends TestCase
## What lies in the fog, patrols that go and look, and the map.


func _level(number := 2) -> Level:
	return Level.load_level(number)


func _far(lv: Level) -> int:
	var home := lv.eco.planet.centers[lv.eco.capsule()["tile"]]
	var best := -1
	for t in lv.eco.planet.tile_count():
		if not lv.eco.sight.knows(t) and lv.eco.planet.is_walkable(t) \
				and (best == -1 or lv.eco.planet.centers[t].dot(home) < lv.eco.planet.centers[best].dot(home)):
			best = t
	return best


func _until_home(lv: Level) -> bool:
	for _i in 300:
		lv.advance(1.0)
		if lv.eco.patrols.out.is_empty():
			return true
	return false


func test_only_land_near_the_border_is_known() -> void:
	for n in 5:
		var lv := _level(n + 1)
		for t: int in lv.eco.border.tiles():
			check(lv.eco.sight.knows(t), "level %d: own land is clear" % (n + 1))
		check(lv.eco.sight.share() < 0.4, "level %d: most of the planet is unknown" % (n + 1))


func test_a_watch_post_lifts_the_fog() -> void:
	var lv := _level()
	var before := lv.eco.sight.share()
	Level._finish_now(lv.eco, DemoLevel.place_near(lv.eco, "outpost", lv.eco.sight.rim_towards(lv.army.camps[0]["tile"])))
	lv.advance(60.0)
	check(lv.eco.sight.share() > before, "a manned post shows more land")


func test_a_patrol_finds_a_camp_and_comes_home() -> void:
	var lv := _level(4)
	var camp: int = lv.army.camps[0]["tile"]
	lv.army.pool["sword"] = 3
	check(not lv.eco.sight.knows(camp), "nobody knows the camp")
	check(lv.army.send(0, {"sword": 3}) == "not found", "no squad goes to a camp nobody has found")
	check(Objective._camps(lv, null)["kind"] == "scout", "the next step is to look for it")
	var men := lv.eco.garrison.home.size()
	check(lv.eco.patrols.send(lv.eco.sight.rim_towards(camp)) == "", "a patrol goes")
	check(lv.eco.garrison.home.size() == men - 1, "one guard goes")
	check(_until_home(lv), "it comes home")
	check(lv.eco.patrols.lost == 0 and lv.eco.garrison.home.size() == men, "and everybody is there again")
	check(lv.eco.sight.knows(camp), "the camp is known")
	check(lv.army.send(0, {"sword": 3}) == "", "now a squad can go")


func test_two_patrols_at_most_and_only_with_men() -> void:
	var lv := _level()
	check(lv.eco.patrols.send(_far(lv)) == "" and lv.eco.patrols.send(_far(lv)) == "", "two go")
	check(lv.eco.patrols.send(_far(lv)) == "patrols out", "not a third")
	lv.eco.patrols.recall(lv.eco.patrols.out[0]["id"])
	check(lv.eco.patrols.out[0]["home"], "it can be called back")
	var empty := _level()
	empty.eco.garrison.home.clear()
	check(empty.eco.patrols.send(_far(empty)) == "no scouts", "nobody to send")


func test_a_kept_run_keeps_the_map_and_the_patrols() -> void:
	var lv := _level()
	lv.eco.patrols.send(_far(lv))
	lv.advance(8.0)
	var kept := Snapshot.take(lv)
	var other := _level()
	check(Snapshot.restore(other, kept), "it is taken up again")
	check(other.eco.sight.state_hash() == lv.eco.sight.state_hash(), "the same land is known")
	check(other.eco.patrols.out.size() == 1, "the patrol is still out")
	lv.advance(20.0)
	other.advance(20.0)
	check(other.eco.sight.state_hash() == lv.eco.sight.state_hash(), "and both go on alike")


func test_raiders_out_of_the_fog_do_not_give_their_camp_away() -> void:
	var lv := _level()
	var post := DemoLevel.place_near(lv.eco, "outpost", lv.eco.capsule()["tile"])
	Level._finish_now(lv.eco, post)
	var camp: int = lv.army.camps[1]["tile"]
	lv.combat.enemies.append({"id": 1, "tile": camp, "raid": 1, "from": camp, "goal": post})
	check(Raids.alarm_tile(lv.combat) == lv.eco.buildings[post]["tile"], "the alarm shows the post they want")
	lv.eco.sight.look(camp, 1)
	check(Raids.alarm_tile(lv.combat) == camp, "a known camp is shown")


func test_the_fog_gets_thicker_further_out() -> void:
	var lv := _level()
	var held := lv.eco.border.tiles()
	var thick := Fog.thickness(lv.eco.planet, held, {}, lv.eco.sight)
	for t in lv.eco.planet.tile_count():
		if held.has(t):
			check(thick[t] == 0.0, "none at home")
		elif lv.eco.sight.knows(t):
			check(thick[t] > 0.0 and thick[t] <= Fog.FAR, "a veil where somebody has been")
		else:
			check(thick[t] == 1.0, "nothing to be seen in the unknown")


func test_the_picture_of_the_fog_covers_the_whole_planet() -> void:
	var lv := _level()
	var view := PlanetView.new()
	view.show_level(lv)
	tree.root.add_child(view)
	await tree.process_frame
	var fog := Fog.new(view)
	var thick := Fog.thickness(lv.eco.planet, lv.eco.border.tiles(), {}, lv.eco.sight)
	fog.cover(thick)
	check(fog._turned == 1.0, "the first fog is there at once")
	for t in thick.size():
		var dir := lv.eco.planet.centers[t]
		var p := Fog.to_square(dir)
		check(Fog.from_square(roundi(p.x), roundi(p.y)).angle_to(dir) < 0.08, "tile %d is where it belongs" % t)
		var alone := not Array(lv.eco.planet.neighbours[t]).any(func(n: int) -> bool: return thick[n] != thick[t])
		if alone:
			check(absf(fog.shown(dir) - thick[t]) < 0.01, "tile %d is as thick as it should be" % t)
	# The fog lifts, and in the middle of that it changes once more.
	var clear := PackedFloat32Array()
	clear.resize(thick.size())
	var far := lv.eco.planet.centers[_far(lv)]
	fog.cover(clear)
	check(fog.shown(far) > 0.99, "it does not vanish at once")
	fog._process(1.0)
	var before := fog.shown(far)
	check(before > 0.02 and before < 0.5, "it rolls away (%.2f)" % before)
	clear[0] = 0.5
	fog.cover(clear)
	check(absf(fog.shown(far) - before) < 0.01, "and does not jump back")
	fog._process(10.0)
	check(fog.shown(far) < 0.01, "until it is gone")
	fog.free()
	view.queue_free()
	await tree.process_frame


func test_summits_are_drawn_once_more_above_the_clouds() -> void:
	var lv := _level(3)
	var view := PlanetView.new()
	view.show_level(lv)
	tree.root.add_child(view)
	await tree.process_frame
	var fog := Fog.new(view)
	fog.cover(Fog.thickness(lv.eco.planet, lv.eco.border.tiles(), {}, lv.eco.sight))
	check(fog.get_child_count() == 1, "there are summits")
	var summits := fog.get_child(0) as MeshInstance3D
	check(summits.mesh.get_surface_count() > 0, "with something to draw")
	check(summits.material_override.render_priority > fog.material_override.next_pass.render_priority, "over the clouds")
	fog.free()
	view.queue_free()
	await tree.process_frame


func test_dots_of_the_way_begin_where_the_fog_ends() -> void:
	var lv := _level()
	var way := lv.eco.planet.way(_far(lv), lv.eco.capsule()["tile"])
	var seen := PlanetMarks.out_of_fog(way, lv.eco.sight)
	check(seen.size() > 0 and seen.size() < way.size(), "only a part")
	check(Array(seen).all(lv.eco.sight.knows), "the part that is known")
	check(PlanetMarks.out_of_fog(way, null) == way, "all of it without fog")


func test_fog_panel_and_map() -> void:
	var lv := _level()
	var host := SubViewport.new()
	host.size = Vector2i(1280, 720)
	tree.root.add_child(host)
	var view := PlanetView.new()
	view.show_level(lv)
	host.add_child(view)
	var ui := GameUI.new(lv, view)
	host.add_child(ui)
	ui._told_chapter = 99
	await tree.process_frame
	ui.cards.close()
	var camp: int = lv.army.camps[1]["tile"]
	ui.on_tile(camp)
	check(not ui.camp_panel.visible, "a hidden camp does not answer")
	check(ui.unit_panel.visible and ui.unit_panel.unit["kind"] == "fog", "the fog does")
	ui.unit_panel._send_patrol()
	check(lv.eco.patrols.out.size() == 1 and not ui.unit_panel.visible, "a patrol goes from here")
	ui.unit_panel.open({"kind": "patrol", "id": lv.eco.patrols.out[0]["id"]})
	ui.unit_panel._recall()
	check(lv.eco.patrols.out[0]["home"], "and comes back")
	ui._toggle_crew()
	ui._toggle_map()
	check(ui._map.visible and not ui._crew.visible, "one list at a time")
	await tree.process_frame
	await tree.process_frame
	var map: PlanetMap = ui._map._map
	for t in lv.eco.planet.tile_count():
		var up := lv.eco.planet.centers[t]
		if map.direction(map.flat(up)).distance_to(up) > 0.01 and up.dot(map._frame.z) > PlanetMap.LAST:
			check(false, "the map is right at tile %d" % t)
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = map.place(lv.eco.planet.centers[camp])
	map._gui_input(tap)
	check(ui.unit_panel.unit.get("id", -1) == camp, "a tap on the map asks about that place")
	lv.eco.sight.lift_all()
	await tree.process_frame
	check(not ui.unit_panel.visible, "once the fog has gone so has the question")
	ui.on_tile(camp)
	check(ui.camp_panel.visible, "a known camp answers")
	host.queue_free()
	await tree.process_frame
