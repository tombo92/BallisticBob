extends TestCase
## The researchers' hut: wares are practice, and with enough of it a
## masterpiece opens the next age for the whole village.

const KEYS := ["gears:2", "seesaw:3", "pipes:3"]
const FIRST := ["well", "sawmill", "quarry", "outpost"]


func _run(work: Workpiece, seconds: float) -> void:
	for i in int(seconds / 0.05):
		work._process(0.05)


func _make(key: String) -> Masterpiece:
	var work: Masterpiece = Workpieces.make(key)
	work.size = Vector2(1600, 740)
	_run(work, 0.1)
	return work


func test_every_age_has_its_masterpiece() -> void:
	check(Puzzles.AGES.values() == KEYS, "the keys in old saves stay")
	for key in KEYS:
		var work := _make(key)
		_run(work, 5.0)
		check(not work.done, "%s does not solve itself" % key)
		var steps := 0
		while work.hint() and steps < 20:
			steps += 1
		check(steps > 4 and steps < 12, "%s takes a few steps (%d)" % [key, steps])
		_run(work, 6.0)
		check(work.done and work.say() == Lang.t(work.entry["done"]), "%s runs" % key)
		work.free()


func test_the_parts_lie_in_the_tray_and_can_be_dragged() -> void:
	for key in KEYS:
		var work := _make(key)
		for p in work.parts:
			var tray := Workpiece.TRAY.grow_individual(-30, 0, -25, 0)
			check(tray.has_point(p["home"]), "%s: in the tray" % key)
		for slot: int in work.right:
			for p in work.parts:
				if p["slot"] < 0 and p["kind"] == work.right[slot]:
					work.press(p["home"])
					check(is_same(work.held, p), "%s: the finger takes the part under it" % key)
					work.release(work.slot_at(slot))
					check(p["slot"] == slot, "%s: it stays in place %d" % [key, slot])
					break
		while work.hint():
			pass  # the mirrors
		_run(work, 6.0)
		check(work.done, "%s runs" % key)
		work.free()


func test_a_pipe_is_no_gear() -> void:
	var work := _make("gears:2")
	work.press(work.parts[0]["home"])
	work.release(work.pegs[0])
	check(work.parts[0]["slot"] == -1, "a pipe does not fit on a peg")
	work.press(work.parts[-1]["home"])
	work.release(work.slot_at(2))
	check(work.parts[-1]["slot"] == -1, "nor a gear into the wall")
	work.free()


## Every way to put the gears on the pegs, with the pipes laid right.
func test_gears_have_few_answers_and_a_wrong_way_round() -> void:
	for key in KEYS:
		var work := _make(key)
		while work.hint():
			pass
		_run(work, 1.5)
		var gears := work.parts.filter(func(p: Dictionary) -> bool: return p["kind"] is float)
		var right := {}
		var back := 0
		for code in int(pow(work.pegs.size() + 1, gears.size())):
			var left := code
			var used := []
			for p: Dictionary in gears:
				var peg := left % (work.pegs.size() + 1) - 1
				left = floori(left / float(work.pegs.size() + 1))
				p["slot"] = -1 if peg < 0 else Masterpiece.PEGS + peg
				if peg >= 0:
					used.append(peg)
			if used.any(func(s: int) -> bool: return used.count(s) > 1):
				continue
			work.tick(0.0)
			if work.runs():
				right[str(used)] = true
			elif not work.stuck and work.say() == Lang.t(work.entry["back"]):
				back += 1
		check(right.size() > 0 and right.size() <= 6, "%s: few ways to do it (%d)" % [key, right.size()])
		check(back > 0, "%s: a shorter way turns backwards" % key)
		work.free()


func test_the_short_way_of_the_light_is_blocked() -> void:
	var work := _make("pipes:3")
	var normal: Vector2 = (work.goal - work.mirrors[0]).normalized() - (work.mirrors[0] - work.lamp).normalized()
	work.angles[0] = fposmod(normal.angle() + PI / 2.0, PI)
	check(not work.shine(), "the rock is in the way")
	work.free()


func _village(number: int, researched: Array) -> Level:
	var lv := Level.load_level(number)
	lv.research = researched
	return lv


func _hut(lv: Level) -> Dictionary:
	var id := DemoLevel.place_near(lv.eco, "lab", lv.eco.capsule()["tile"])
	check(id != -1 and "lab" in lv.allowed, "the hut can be built")
	Level._finish_now(lv.eco, id)
	lv.eco.buildings[id]["skill"] = -1.0
	return lv.eco.buildings[id]


func _maker(lv: Level) -> Dictionary:
	var id := DemoLevel.place_near(lv.eco, "woodcutter", lv.eco.capsule()["tile"])
	Level._finish_now(lv.eco, id)
	return lv.eco.buildings[id]


func test_wares_are_practice() -> void:
	var lv := _village(1, FIRST)
	var hut := _hut(lv)
	var maker := _maker(lv)
	check(lv.eco.next_age == 2 and not Practice.calls(lv.eco, hut), "nothing to do yet")
	maker["produced"] = Practice.NEED[2] - 1
	check(not Practice.is_enough(lv.eco), "one is missing")
	maker["produced"] += 1
	check(Practice.calls(lv.eco, hut) and SidePanel.is_riddle(lv.eco, hut), "the masterpiece can begin")
	check(Practice.work_at(lv.eco, hut) == "gears:2", "that of the craft age")
	maker["state"] = Economy.State.DESTROYED
	check(Practice.is_enough(lv.eco), "what was practised is not forgotten")
	lv.research = FIRST + ["gears:2"]
	check(not Practice.calls(lv.eco, hut), "done")
	check(Puzzles.stage_lock({"type": "well"}, lv.research) == "", "every house may grow")


func test_an_age_comes_where_it_is_of_use() -> void:
	check(_village(1, ["gears:2"]).eco.next_age == 0, "no ore in level 1")
	check(_village(2, ["gears:2"]).eco.next_age == 3, "level 2 has a smelter")
	check(_village(2, ["gears:2", "seesaw:3"]).eco.next_age == 0, "but no reactor")
	check(_village(3, ["gears:2", "seesaw:3"]).eco.next_age == 4, "level 3 does")
	check(_village(3, KEYS).eco.next_age == 0, "an old save with all of them has nothing left to do")
	check(Level.load_level(2).eco.next_age == 0, "without research nobody asks")
	for n in range(1, Level.COUNT + 1):
		check("lab" in Level.load_level(n).allowed, "level %d has the hut" % n)


func test_a_locked_house_leads_to_the_hut() -> void:
	var main: Node = preload("res://scenes/main.tscn").instantiate()
	main.progress = Progress.new()
	main.progress.path = "user://test_hut.json"
	main.progress.researched = FIRST.duplicate()
	main.starts_with_film = false
	tree.root.add_child(main)
	await tree.process_frame
	main.start_level(1)
	await tree.process_frame
	var ui: GameUI = main.ui
	ui.cards.close()
	var lv: Level = main.current_level
	var maker := _maker(lv)
	check("Researchers' Hut" in GrowSigns.age_text(lv.eco), "build one")
	ui.panel.open(maker["tile"])
	ui.panel._on_upgrade(maker)
	check(main.work == null and not Upgrades.is_ordered(maker), "not yet")
	var hut := _hut(lv)
	maker["produced"] = 5
	check("5" in GrowSigns.age_text(lv.eco), "it says how much is missing")
	ui.on_tile(hut["tile"])
	await tree.process_frame
	check(main.work == null and ui.panel.visible and "5" in ui.panel._state.text, "the panel shows the practice")
	maker["produced"] = Practice.NEED[2]
	ui.panel.open(maker["tile"])
	ui.panel._on_upgrade(maker)
	await tree.process_frame
	check(main.work != null and main.work.work is Masterpiece, "one tap leads to the masterpiece")
	while main.work.work.hint():
		pass
	for i in 120:
		main.work.work._process(0.1)
	check("gears:2" in main.progress.researched and lv.eco.next_age == 0, "the age is open and kept")
	main.work.close(true)
	for i in 400:
		await tree.process_frame
		if main.map != null:
			break
	check(main.map != null and "gears:2" in main.map.map.known, "the map shows it")
	main.map.map.press(KnowledgeMap.medal_at(3))
	check(main.map.map.chosen == "seesaw:3", "and the ages to come")
	main.queue_free()
	DirAccess.remove_absolute("user://test_hut.json")
	await tree.process_frame
