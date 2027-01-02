extends SceneTree
## Renders who comes out of a new mushroom house (world/newcomers.gd), for reviews:
## one PNG per moment, <out>_<seconds>.png.
##   xvfb-run godot --path godot --resolution 900x600 --fixed-fps 60 -s tools/newcomer_sheet.gd \
##     -- out [level] [free Glimmers] [second,second] [distance]


func _init() -> void:
	process_frame.connect(_shoot, CONNECT_ONE_SHOT)


func _shoot() -> void:
	Stage.fixed = true
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "newcomers"
	var lv := Level.load_level(int(args[1]) if args.size() > 1 else 2)
	var home: int = lv.eco.capsule()["tile"]
	for type in ["well", "woodcutter", "house"]:
		DemoLevel.place_near(lv.eco, type, home)
		lv.eco.buildings[-1]["state"] = Economy.State.ACTIVE
		lv.eco.buildings[-1]["skill"] = 1.0 if type != "house" else -1.0
	var house: Dictionary = lv.eco.buildings[-1]
	house["state"] = Economy.State.CONSTRUCTION
	lv.eco.people.free = int(args[2]) if args.size() > 2 else 3
	var view := PlanetView.new()
	view.show_level(lv)
	root.add_child(view)
	# No pictures while it waits, see tools/prank_sheet.gd.
	RenderingServer.render_loop_enabled = false
	for _i in 30:
		await process_frame
	view.auto_spin = false
	view.paused = true
	view.zoom_to(float(args[4]) if args.size() > 4 else 1.35)
	house["progress"] = 1.0
	house["state"] = Economy.State.ACTIVE
	var village := view.settlement
	var now := 0.0
	for moment in (args[3] if args.size() > 3 else "1,2.5,4,8,14").split(","):
		view.paused = false
		while now < float(moment):
			now += 0.05
			village.idlers.show_all(0.05, now < 0.1, village.eye())
		view.paused = true
		for _i in 30:
			view.look_at_tile(house["tile"])
			await process_frame
		RenderingServer.render_loop_enabled = true
		for _i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, moment])
		RenderingServer.render_loop_enabled = false
	quit()
