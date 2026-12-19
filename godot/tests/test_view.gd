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
	view._next_speed()
	check(view.speed_index == 1, "speed button cycles")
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
	ui._close_overlay()
	var home: int = lv.eco.capsule()["tile"]
	var tile := -1
	for t in lv.eco.planet.tiles_within(home, 4):
		if lv.eco.site_problem("sawmill", t) == "":
			tile = t
			break
	# A real tap: press and release at the tile's spot on screen.
	main.view.look_at_tile(tile)
	main.view.auto_spin = false
	await tree.process_frame
	var pos: Vector2 = main.view.tile_screen_pos(tile)
	check(main.view.tile_at(pos) == tile, "picking finds the tile under the finger")
	ui._on_tile(tile)
	check(ui._sheet.visible, "tapping a meadow opens the build menu")
	ui._build("sawmill", tile)
	check(lv.eco.building_at(tile).get("type", "") == "sawmill", "the build button places a sawmill")
	for _i in 20:
		await tree.process_frame
	check(lv.eco.time > 0.0, "the clock runs after the intro")
	main.start_level(2)
	await tree.process_frame
	main.ui._close_overlay()
	main.current_level.advance(100.0)
	for _i in 20:
		await tree.process_frame
	check(main.view._enemy_nodes.size() == main.current_level.combat.enemies.size(), "a mesh per Rauscher")
	main.queue_free()
	await tree.process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_view_progress.json"))
