extends SceneTree
## Renders a level after a scripted opening and saves a PNG, for reviews.
##   xvfb-run godot --path godot --resolution 1280x720 -s tools/shot_level.gd -- out.png <level> <seconds> [menu]


func _init() -> void:
	process_frame.connect(_shoot, CONNECT_ONE_SHOT)


func _shoot() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "shot.png"
	var number := int(args[1]) if args.size() > 1 else 2
	var seconds := float(args[2]) if args.size() > 2 else 60.0
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	if args.size() > 3 and args[3] == "menu":
		for _i in 30:
			await process_frame
	else:
		main.start_level(number)
		await process_frame
		var lv: Level = main.current_level
		var home: int = lv.eco.capsule()["tile"]
		if number == 2:
			DemoLevel.place_near(lv.eco, "outpost", home)
			DemoLevel.place_near(lv.eco, "wall", home)
		else:
			for type in ["woodcutter", "quarry", "sawmill"]:
				DemoLevel.place_near(lv.eco, type, home)
		lv.advance(seconds)
		main.ui._close_overlay()
		var view: PlanetView = main.view
		view.auto_spin = false
		view._zoom = 2.3
		if args.size() > 3 and args[3] == "landing":
			view.look_at_tile(lv.combat.landing_tile)
		var tap := lv.eco.flag_for("outpost", home)
		for t in lv.eco.planet.tiles_within(home, 3):
			if lv.eco.planet.is_buildable(t) and lv.eco.tile_use(t) == "":
				tap = t
				break
		if args.size() <= 3:
			main.ui._on_tile(tap)
		for _i in 40:
			await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
