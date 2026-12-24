extends TestCase
## The scenes load, build their meshes and follow the simulation.


func test_demo_view_shows_the_settlement() -> void:
	var view := PlanetView.new()
	tree.root.add_child(view)
	for _i in 30:
		await tree.process_frame
	check(view.eco != null, "the view owns a simulation")
	check(view._building_nodes.size() == view.eco.buildings.size(), "a mesh per building")
	check(view._carriers.size() == view.eco.roads.size(), "a carrier per road")
	check(view._flags_root.get_child_count() == view.eco.flags.size(), "a pole per flag")
	check(view.eco.time > 0.0, "the simulation runs while the scene is shown")
	view.queue_free()
	await tree.process_frame


func test_menu_starts_a_level_and_taps_open_the_build_menu() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.progress = Progress.open("user://test_view_progress.json")
	tree.root.add_child(main)
	await tree.process_frame
	check(main.view != null and main.current_level == null, "menu shows the demo planet")
	main.start_level(1)
	await tree.process_frame
	var lv: Level = main.current_level
	var ui: GameUI = main.ui
	check(lv != null and lv.number == 1, "level 1 runs")
	check(main.view.paused, "the intro holds the clock")
	ui.cards.close()
	check(not main.view.paused, "closing it starts the clock")
	ui.set_speed(1)
	check(main.view.speed_index == 1, "speed button works")
	var tile := _free_tile(lv, "sawmill")
	# A real tap: press and release at the tile's spot on screen.
	main.view.look_at_tile(tile)
	await tree.process_frame
	var pos: Vector2 = main.view.tile_screen_pos(tile)
	check(main.view.tile_at(pos) == tile, "picking finds the tile under the finger")
	ui.on_tile(tile)
	check(ui.panel.visible, "tapping a meadow opens the build menu")
	ui.panel.pick("sawmill")
	check(main.view.marks._ghost != null, "the ghost shows what would stand there")
	for _i in 40:
		await tree.process_frame
	pos = main.view.tile_screen_pos(tile)
	check(main.view.tile_at(pos) == tile, "picking still works while the planet has moved aside")
	ui.panel.build()
	check(lv.eco.building_at(tile).get("type", "") == "sawmill", "the build button places a sawmill")
	check(not ui.panel.visible and main.view.marks._ghost == null, "then the panel is gone")
	for _i in 20:
		await tree.process_frame
	check(lv.eco.time > 0.0, "the clock runs after the intro")
	main.start_level(2)
	await tree.process_frame
	main.ui.cards.close()
	main.current_level.advance(100.0)
	for _i in 20:
		await tree.process_frame
	check(main.view.marks._path.multimesh.instance_count > 0, "the attack path is shown")
	check(main.view._enemy_nodes.size() == main.current_level.combat.enemies.size(), "a mesh per Rauscher")
	main.queue_free()
	await tree.process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_view_progress.json"))


func _free_tile(lv: Level, type: String) -> int:
	for t in lv.eco.planet.tiles_within(lv.eco.capsule()["tile"], 4):
		if lv.eco.site_problem(type, t) == "":
			return t
	return -1


## Every panel and card at phone size: nothing may stick out of the screen.
func test_cards_and_panel_fit_a_phone() -> void:
	var host := SubViewport.new()
	host.size = Vector2i(741, 417)  # 667x375 points with the phone text scale
	tree.root.add_child(host)
	for n in Level.COUNT:
		var lv := Level.load_level(n + 1)
		var view := PlanetView.new()
		view.show_level(lv)
		host.add_child(view)
		var ui := GameUI.new(lv, view)
		host.add_child(ui)
		await _check_fits(ui.cards, "intro %d" % (n + 1))
		ui.cards.show_pause()
		await _check_fits(ui.cards, "pause %d" % (n + 1))
		ui.cards.show_stuck()
		await _check_fits(ui.cards, "stuck %d" % (n + 1))
		for result in ["won", "lost"]:
			lv.result = result
			ui.cards.show_result()
			await _check_fits(ui.cards, "%s %d" % [result, n + 1])
		lv.result = ""
		ui.cards.close()
		for type in lv.allowed:
			ui.on_tile(_free_tile(lv, "sawmill"))
			ui.panel.pick(type)
			await _check_fits(ui.panel, "build menu %d %s" % [n + 1, type])
		ui.on_tile(lv.eco.capsule()["tile"])
		lv.eco.damage(lv.eco.capsule_id, 5.0)
		await _check_fits(ui.panel, "building %d" % (n + 1))
		for node in [ui, view]:
			node.queue_free()
		await tree.process_frame
	host.queue_free()
	await tree.process_frame


func _check_fits(parent: Control, what: String) -> void:
	for _i in 4:
		await tree.process_frame
	var screen := parent.get_viewport_rect()
	for c in parent.find_children("*", "PanelContainer", true, false):
		if c.is_visible_in_tree():
			# Without the arrival animation's scale.
			var box := Rect2(c.global_position, c.size)
			check(box.size.y <= screen.size.y and box.size.x <= screen.size.x,
				"%s is %s, the screen %s" % [what, box.size, screen.size])


## Every icon at every level of detail. A polygon that crosses itself is
## silently not drawn, so the engine's error is what this looks for.
func test_every_icon_draws() -> void:
	for name in IconArt.NAMES:
		for side in [96.0, 40.0, 18.0]:
			var icon := Icon.new(name, side)
			icon.size = Vector2(side, side)
			tree.root.add_child(icon)
			await tree.process_frame
			icon.queue_free()
	for type in Economy.TYPES:
		check(type in IconArt.NAMES, "%s has an icon" % type)
	for n in Level.COUNT:
		for part in Level.load_level(n + 1).briefing:
			check(part["icon"] in IconArt.NAMES, "briefing icon %s exists" % part["icon"])


func test_only_a_press_on_the_planet_is_a_tap() -> void:
	var view := PlanetView.new()
	tree.root.add_child(view)
	await tree.process_frame
	var taps := []
	view.tile_tapped.connect(func(t: int) -> void: taps.append(t))
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = view.tile_screen_pos(view.eco.capsule()["tile"])
	view._unhandled_input(event)
	check(taps.is_empty(), "the release of a button that closed itself is no tap")
	event.pressed = true
	view._unhandled_input(event)
	event.pressed = false
	view._unhandled_input(event)
	check(taps == [view.eco.capsule()["tile"]], "press and release is one (%s)" % [taps])
	view.queue_free()
	await tree.process_frame
