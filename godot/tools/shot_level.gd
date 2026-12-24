extends SceneTree
## Renders a level after a scripted opening and saves a PNG, for reviews.
##   xvfb-run godot --path godot --resolution 1280x720 -s tools/shot_level.gd \
##     -- out.png <level> <seconds> [what] [frames]
## what: build (default), building, landing, play, close, site, won, pause, intro, menu


func _init() -> void:
	process_frame.connect(_shoot, CONNECT_ONE_SHOT)


func _shoot() -> void:
	Stage.fixed = true
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "shot.png"
	var number := int(args[1]) if args.size() > 1 else 2
	var seconds := float(args[2]) if args.size() > 2 else 60.0
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.progress = Progress.new()  # an empty save of its own, not the player's
	main.progress.path = "user://shot_progress.json"
	root.add_child(main)
	await process_frame
	var what: String = args[3] if args.size() > 3 else "build"
	if what != "menu":
		main.start_level(number)
		await process_frame
		if what != "intro":
			_play(main, number, seconds, what)
	for _i in int(args[4]) if args.size() > 4 else 100:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()


func _play(main: Node, number: int, seconds: float, what: String) -> void:
	var lv: Level = main.current_level
	var home: int = lv.eco.capsule()["tile"]
	for type in ["outpost", "wall"] if number == 2 else ["woodcutter", "quarry", "sawmill"]:
		DemoLevel.place_near(lv.eco, type, home)
	lv.advance(seconds)
	main.ui.cards.close()
	var view: PlanetView = main.view
	match what:
		"landing":
			view.look_at_tile(lv.combat.landing_tile)
		"building":
			main.ui.on_tile(lv.eco.buildings[-1]["tile"])
		"close":
			view.zoom_to(1.65)
			view.look_at_tile(home)
		"site":
			for t in lv.eco.planet.tiles_within(home, 3):
				if lv.eco.build_with_road("outpost", t) == "":
					lv.advance(14.0)
					view.zoom_to(1.8)
					view.look_at_tile(t)
					break
		"won":
			lv.result = "won"
		"pause":
			main.ui._pause()
		"build":
			for t in lv.eco.planet.tiles_within(home, 3):
				if lv.eco.planet.is_buildable(t) and lv.eco.tile_use(t) == "":
					main.ui.on_tile(t)
					break
