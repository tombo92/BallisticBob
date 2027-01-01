extends TestCase
## The puzzles: every task of the bank can be solved by the rules the game
## itself applies, and buildings wait for their puzzle.


func _bank() -> Dictionary:
	return (load(Puzzles.BANK) as JSON).data


## Lets the time pass that water, saws and drones need.
func _run(p: Puzzle, seconds: float) -> void:
	for i in int(seconds * 20.0):
		p.time += 0.05
		p.tick(0.05)


func _each(id: String, solve: Callable) -> void:
	var tasks: Array = _bank()[id]
	check(tasks.size() >= 20, "%s: enough tasks (%d)" % [id, tasks.size()])
	for n in tasks.size():
		var p := Puzzles.make(id, n)
		check(not p.is_won(), "%s %d: not solved from the start" % [id, n])
		solve.call(p)
		check(p.is_won(), "%s %d: the solution wins" % [id, n])
		p.free()


func test_there_is_a_bank_for_every_puzzle() -> void:
	check(Puzzles.ALL.size() == 13, "thirteen puzzles")
	for entry in Puzzles.ALL:
		check(_bank().has(entry["id"]), "tasks for %s" % entry["id"])
		check(FileAccess.file_exists(Brush.ART % entry["icon"]), "picture for %s" % entry["id"])


func test_pipes() -> void:
	_each("pipes", func(p: Puzzle) -> void:
		while p.hint():
			pass
		_run(p, 4.0))


func test_gears() -> void:
	_each("gears", func(p: Puzzle) -> void:
		for i in 12:
			p.hint()
		_run(p, 4.0))


func test_felling() -> void:
	_each("trees", func(p: Puzzle) -> void:
		for i in 3:
			if p.hint():
				p.strike(p._tip[0], p._tip[1])
				_run(p, 4.0))


func test_seesaw() -> void:
	_each("seesaw", func(p: Puzzle) -> void:
		for i in 6:
			p.hint()
		_run(p, 2.0))


func test_flowers() -> void:
	_each("garden", func(p: Puzzle) -> void:
		for i in 4:
			if p.hint():
				p.breed(p._tip["i"], p._tip["j"])
				p.pick(p._kids.find(p._tip["kid"])))


func test_cannon() -> void:
	_each("cannon", func(p: Puzzle) -> void:
		for i in p._targets.size():
			var shot: Array = p._solution[i]
			var path: Array = p.flight(p._rocks, shot[0], shot[1])
			check(p.hits(path, p._targets[i]), "crystal %d can be hit" % i)
			p._lit[i] = p.hits(path, p._targets[i]))


func test_light() -> void:
	_each("light", func(p: Puzzle) -> void:
		for i in 8:
			p.hint())


func test_echo_sounder() -> void:
	_each("sonar", func(p: Puzzle) -> void:
		for i in 3:
			p.hint())


func test_molecules() -> void:
	_each("molecule", func(p: Puzzle) -> void:
		for i in 40:
			p.hint())


func test_centrifuge() -> void:
	_each("rotor", func(p: Puzzle) -> void:
		for i in 12:
			p.hint()
		p.go()
		_run(p, 3.0))


func test_lamps() -> void:
	_each("circuit", func(p: Puzzle) -> void:
		for i in 20:
			p.hint())


func test_drone() -> void:
	_each("drone", func(p: Puzzle) -> void:
		for i in 20:
			p.hint()
		p.go()
		_run(p, 12.0))


func test_reactor() -> void:
	_each("reactor", func(p: Puzzle) -> void:
		for i in 20:
			p.hint())


func test_every_building_of_a_level_can_be_researched() -> void:
	for n in Level.COUNT:
		var lv := Level.load_level(n + 1)
		for type: String in lv.allowed:
			var entry := Puzzles.for_type(type)
			if type in Puzzles.FREE:
				check(entry.is_empty() and not type in Puzzles.locked(lv, []), "%s needs none" % type)
				continue
			check(not entry.is_empty(), "a puzzle for %s" % type)
			check(type in lv.start or int(entry.get("level", 99)) <= n + 1, "%s is open in level %d" % [type, n + 1])


func test_a_building_waits_for_its_puzzle() -> void:
	var lv := Level.load_level(1)
	lv.locked = Puzzles.locked(lv, [])
	check(lv.order_problem("well") == "needs research", "the pump is locked")
	lv.locked = Puzzles.locked(lv, ["well"])
	check(lv.order_problem("well") == "", "and free after its puzzle")
	var second := Level.load_level(2)
	check(not "woodcutter" in Puzzles.locked(second, []), "what stands already is known")
	check("outpost" in Puzzles.locked(second, []), "the watch post is new")


func test_research_is_saved_and_the_drone_builds_faster() -> void:
	var path := "user://test_research.json"
	DirAccess.remove_absolute(path)
	var progress := Progress.open(path)
	progress.researched.append("drone")
	progress.save()
	var again := Progress.open(path)
	check(again.researched == ["drone"], "kept: %s" % [again.researched])
	var lv := Level.load_level(1, again.perks())
	near(lv.eco.build_speed, Puzzles.BUILD_BONUS, 0.001, "faster builders")
	DirAccess.remove_absolute(path)


func test_a_hint_costs_planks_and_never_the_level() -> void:
	var lv := Level.load_level(1)
	var screen := PuzzleScreen.new(1, [], lv)
	screen.only("pipes")
	tree.root.add_child(screen)
	await tree.process_frame
	var stock: Dictionary = lv.eco.capsule()["stock"]
	var before: int = stock[Economy.Ware.PLANK]
	screen.take_hint()
	check(stock[Economy.Ware.PLANK] == before - 1, "one plank for a hint")
	stock[Economy.Ware.PLANK] = 0
	screen.take_hint()
	check(stock[Economy.Ware.PLANK] == 0, "no planks, no hint")
	screen.queue_free()
	await tree.process_frame


func test_every_puzzle_draws_in_the_workshop() -> void:
	var researched := []
	var screen := PuzzleScreen.new(Level.COUNT, researched)
	tree.root.add_child(screen)
	await tree.process_frame
	for entry in Puzzles.ALL:
		screen.play(entry["id"])
		await tree.process_frame
		await tree.process_frame
		check(screen.puzzle != null and screen.puzzle.status() != "", "%s runs" % entry["id"])
		screen.puzzle.press(Vector2(100, 100))
		screen.puzzle.drag(Vector2(300, 200))
		await tree.process_frame
		screen.puzzle.release(Vector2(300, 200))
		await tree.process_frame
	screen.show_list()
	await tree.process_frame
	screen.queue_free()
	await tree.process_frame


func test_the_build_menu_leads_to_the_puzzle_and_back() -> void:
	var main: Node = preload("res://scenes/main.tscn").instantiate()
	main.progress = Progress.new()
	main.progress.path = "user://test_research_flow.json"
	main.starts_with_film = false
	tree.root.add_child(main)
	await tree.process_frame
	main.start_level(1)
	await tree.process_frame
	var ui: GameUI = main.ui
	ui.cards.close()
	var lv: Level = main.current_level
	ui.on_tile(lv.eco.buildings[lv.eco.capsule_id]["tile"] + 3)
	ui.on_tile(_free_tile(lv))
	ui.panel.pick("well")
	await tree.process_frame
	var build: Button = ui.panel.part("build")
	check(build.text == "Solve puzzle" and not build.disabled, "the pump asks for its puzzle")
	build.pressed.emit()
	await tree.process_frame
	var screen: PuzzleScreen = main.workshop
	check(screen != null and screen.info["id"] == "pipes" and not main.view.can_process(),
			"the pipes open, the level waits")
	while screen.puzzle.hint():
		pass
	for i in 200:
		await tree.process_frame
		if screen.puzzle.done:
			break
	check(screen.puzzle.done, "solved")
	check("well" in main.progress.researched and not "well" in lv.locked, "the pump is researched")
	screen.close()
	await tree.process_frame
	check(main.workshop == null and main.view.can_process(), "back in the level")
	main.queue_free()
	DirAccess.remove_absolute("user://test_research_flow.json")
	await tree.process_frame


## A meadow where a house finds room.
func _free_tile(lv: Level) -> int:
	for t in lv.eco.planet.tile_count():
		if lv.eco.site_problem("sawmill", t) == "":
			return t
	return -1
