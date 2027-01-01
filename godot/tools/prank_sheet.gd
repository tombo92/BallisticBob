extends SceneTree
## Renders what bored Glimmers do (world/pranks.gd) in a level, for reviews:
## one PNG per moment, <out>_<prank>_<second>.png.
##   xvfb-run godot --path godot --resolution 900x600 --fixed-fps 60 -s tools/prank_sheet.gd \
##     -- out [level] [prank,prank] [ring] [distance]


func _init() -> void:
	process_frame.connect(_shoot, CONNECT_ONE_SHOT)


func _shoot() -> void:
	Stage.fixed = true
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "prank"
	var kinds: Array = Array(args[2].split(",")) if args.size() > 2 else Pranks.LASTS.keys()
	var lv := Level.load_level(int(args[1]) if args.size() > 1 else 2)
	if lv.eco.roads.is_empty():  # before the first one all still marvel at the ship
		DemoLevel.place_near(lv.eco, "house", lv.eco.capsule()["tile"])
	lv.eco.people.free = 24
	var view := PlanetView.new()
	view.show_level(lv)
	root.add_child(view)
	# No pictures while it waits: that needs --fixed-fps, and no GPU particles in the game.
	RenderingServer.render_loop_enabled = false
	for _i in 30:
		await process_frame
	for _i in 600:  # until all have sat down
		view.settlement.idlers.show_all(0.1, false, view.settlement.eye())
	view.paused = true
	view.auto_spin = false
	var idlers := view.settlement.idlers
	var spot := idlers.hangouts[int(args[3]) if args.size() > 3 else 0]
	view.zoom_to(float(args[4]) if args.size() > 4 else 1.35)
	view.look_at_tile(spot["tile"])
	var here: Array = spot["seats"].filter(func(name: String) -> bool: return name != "")
	for kind: String in kinds:
		if Pranks.STAR.has(kind):
			idlers.idlers[here[0]]["role"] = Pranks.STAR[kind]
			idlers.idlers[here[0]]["job"] = {"cleaner": "gardener"}.get(Pranks.STAR[kind], Pranks.STAR[kind])
		if kind in Pranks.LASTS:
			idlers.start(spot, kind, here)
		for shot in 8:
			view.paused = false
			for _i in 30:  # the clock of the ring, in small steps
				idlers.show_all(Pranks.LASTS.get(kind, 16.0) / 270.0, false, view.settlement.eye())
			view.paused = true
			for _i in 30:
				view.look_at_tile(spot["tile"])
				await process_frame
			RenderingServer.render_loop_enabled = true
			for _i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png("%s_%s_%d.png" % [out, kind, shot])
			RenderingServer.render_loop_enabled = false
	quit()
