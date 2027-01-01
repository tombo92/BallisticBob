extends TestCase
## The machines of level 1: they can be put together, the glimmers find out
## alone if nobody helps, and what was learned stays.

const TYPES := ["well", "sawmill", "quarry", "outpost"]


func _run(work: Workpiece, seconds: float) -> void:
	for i in int(seconds / 0.05):
		work._process(0.05)


func _make(type: String) -> Workpiece:
	var work := Workpieces.make(type)
	work.size = Vector2(1600, 740)
	_run(work, 0.1)
	return work


func test_every_machine_runs_in_the_end() -> void:
	for type: String in TYPES:
		var work := _make(type)
		check(not work.done and work.say() != "", "%s starts unsolved and says what to do" % type)
		_run(work, 4.0)
		check(not work.done, "%s does not solve itself" % type)
		var before := work.say()
		var steps := 0
		while work.hint() and steps < 20:
			steps += 1
		check(steps > 1 and steps < 10, "%s takes a few steps (%d)" % [type, steps])
		_run(work, 5.0)
		check(work.done and work.say() != before, "%s runs" % type)
		_run(work, 3.0)
		check(work.is_open(), "then the wall is gone")
		work.free()


## Drags every part from the tray with the finger.
func test_parts_are_dragged_into_place() -> void:
	for type: String in ["well", "sawmill", "quarry"]:
		var work := _make(type)
		var want := work.solution()
		for slot: int in want:
			for p in work.parts:
				if p["slot"] < 0 and p["kind"] == want[slot]:
					work.press(p["home"])
					check(is_same(work.held, p), "%s: the finger takes the part under it" % type)
					work.drag(work.slot_at(slot))
					work.release(work.slot_at(slot))
					check(p["slot"] == slot, "%s: it stays in place %d" % [type, slot])
					break
		_run(work, 5.0)
		check(work.done, "%s runs" % type)
		work.free()


func test_a_part_goes_back_and_two_change_places() -> void:
	var work := _make("quarry")
	var a := work.parts[0]
	var b := work.parts[1]
	work._put(a, 0)
	work._put(b, 1)
	work.press(work.place_of(a))
	work.release(work.slot_at(1))
	check(a["slot"] == 1 and b["slot"] == 0, "they change places")
	work.press(work.place_of(a))
	work.release(Vector2(100, 100))
	check(a["slot"] == -1, "dropped anywhere else it lies in the tray again")
	work.free()


func test_the_crane_needs_more_than_one_stone() -> void:
	var work := _make("quarry")
	var level := 0
	for a in range(-1, 4):
		for b in range(-1, 4):
			for c in range(-1, 4):
				var used := [a, b, c].filter(func(s: int) -> bool: return s >= 0)
				if used.any(func(s: int) -> bool: return used.count(s) > 1):
					continue
				for i in 3:
					work.parts[i]["slot"] = [a, b, c][i]
				if work.pull() == 0:
					level += 1
					check(used.size() > 1, "one stone alone never does it")
	check(level >= 1 and level <= 3, "few ways to balance it: %d" % level)
	work.free()


func test_the_short_way_to_the_beacon_is_not_enough() -> void:
	var work := _make("outpost")
	work.angles[0] = work.aim(0, work.LAMP, work.MIRRORS[3])
	work.angles[3] = work.aim(3, work.MIRRORS[0], work.BEACON)
	_run(work, 3.0)
	check(work.beacon and not work.done, "it burns, but the border is dark")
	# A finger beside the mirror turns it.
	var before: float = work.angles[1]
	work.press(work.MIRRORS[1] + Vector2(60, 0))
	work.drag(work.MIRRORS[1] + Vector2(0, 60))
	work.release(Vector2.ZERO)
	near(absf(angle_difference(before, work.angles[1])), PI / 2.0, 0.01, "a quarter turn")
	work.free()


func _village(researched: Array) -> Level:
	var lv := Level.load_level(1)
	lv.research = researched
	return lv


func _place(lv: Level, type: String) -> Dictionary:
	var tile := Tutorial.new(lv).suggest(type)
	check(lv.eco.build_with_road(type, tile) == "", "%s is placed" % type)
	return lv.eco.buildings[-1]


func test_the_glimmers_find_out_alone() -> void:
	var lv := _village([])
	var b := _place(lv, "well")
	check(SidePanel.is_riddle(lv.eco, b), "the machine is missing")
	for i in 1200:
		if b["progress"] >= Craft.HOLD:
			break
		lv.tick()
	near(b["progress"], Craft.HOLD, 0.001, "the house waits for it")
	lv.advance(Craft.TINKER / 2.0)
	near(b["progress"], Craft.HOLD, 0.001, "still")
	check(lv.eco.taught.is_empty() and SidePanel.seconds_left(lv.eco, b) > 0.0, "they try, and it will end")
	lv.advance(Craft.TINKER)
	check(b["state"] == Economy.State.ACTIVE, "then it stands")
	check(lv.eco.taught == ["well"] and not lv.eco.unknown.has("well"), "and they know how")


func test_help_finishes_it_at_once_and_it_stays() -> void:
	var lv := _village([])
	var b := _place(lv, "well")
	for i in 1200:
		if b["progress"] >= Craft.HOLD:
			break
		lv.tick()
	lv.research = ["well"]
	lv.advance(10.0)
	check(b["state"] == Economy.State.ACTIVE and lv.eco.taught.is_empty(), "the house is finished")
	check(Workpieces.unknown(Level.load_level(2), ["well", "sawmill", "quarry", "outpost"]).is_empty(),
			"level 2 asks for none of it again")
	check(not Workpieces.unknown(Level.load_level(2), []).has("well"), "what stands from the start is known")


func test_bob_points_at_the_site_until_it_is_solved() -> void:
	var lv := _village([])
	var guide := FirstGuide.new(lv)
	for id: String in FirstGuide.OPENING:
		guide.read(id)
	var b := _place(lv, "well")
	var st := guide.step()
	check(st["id"] == "work_well" and st["tile"] == b["tile"], "he asks for help: %s" % st["id"])
	lv.research = ["well"]
	check(guide.step()["id"] == "watch", "then he goes on")


func test_without_research_nothing_waits() -> void:
	check(Level.load_level(1).eco.unknown.is_empty(), "the demo and the test players just build")


func _main(name: String) -> Node:
	var main: Node = preload("res://scenes/main.tscn").instantiate()
	main.progress = Progress.new()
	main.progress.path = "user://%s.json" % name
	main.starts_with_film = false
	tree.root.add_child(main)
	await tree.process_frame
	return main


func test_a_tap_on_the_site_dives_down_and_comes_back() -> void:
	var main := await _main("test_work_flow")
	main.start_level(1)
	await tree.process_frame
	var ui: GameUI = main.ui
	ui.cards.close()
	var lv: Level = main.current_level
	var b := _place(lv, "well")
	await tree.process_frame
	ui.on_tile(b["tile"])
	await tree.process_frame
	var screen: WorkScreen = main.work
	check(screen != null and not ui.visible and main.view.paused, "the site opens, the clock waits")
	check(main.view.film_camera != null, "the camera dives")
	screen.close()
	for i in 400:
		await tree.process_frame
		if main.work == null:
			break
	check(main.work == null and ui.visible and main.view.film_camera == null, "and comes back")
	check(ui.panel.visible, "to the panel of the site")
	ui.panel.close()
	ui.on_tile(b["tile"])
	await tree.process_frame
	screen = main.work
	while screen.work.hint():
		pass
	for i in 60:
		screen.work._process(0.1)
	check(screen.work.done and "well" in main.progress.researched, "solved and kept")
	check(not lv.eco.unknown.has("well") and not main.view.paused, "the house goes on")
	await tree.process_frame
	screen.close(true)
	for i in 400:
		await tree.process_frame
		if main.map != null:
			break
	check(main.map != null and "well" in main.map.map.known, "the map shows it")
	main.map.close()
	await tree.process_frame
	check(main.map == null and ui.can_process(), "back in the village")
	main.queue_free()
	DirAccess.remove_absolute("user://test_work_flow.json")
	await tree.process_frame


func test_the_map_in_the_menu() -> void:
	var main := await _main("test_work_map")
	main.progress.researched = ["well"]
	main.open_map()
	await tree.process_frame
	var screen: MapScreen = main.map
	for type: String in KnowledgeMap.NODES:
		screen.show_type(type)
		await tree.process_frame
	check(screen.map.is_next("sawmill") and not screen.map.is_next("smelter"), "what can be learned next")
	screen.map.press(KnowledgeMap._at("well"))
	check(screen.map.chosen == "well", "a tap chooses")
	screen.play.emit("well")
	await tree.process_frame
	check(main.work != null, "a machine can be built again")
	main.work.close()
	await tree.process_frame
	check(main.work == null and main.map != null, "and the map is there again")
	screen.puzzle.emit("trees")
	await tree.process_frame
	check(main.workshop != null, "so can the puzzles")
	main.workshop.close()
	await tree.process_frame
	check(main.workshop == null and main.map != null, "back on the map")
	main.queue_free()
	DirAccess.remove_absolute("user://test_work_map.json")
	await tree.process_frame
