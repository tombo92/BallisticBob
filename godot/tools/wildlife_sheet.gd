extends SceneTree
## Renders a hunt for every kind of animal (world/wildlife.gd), for reviews:
## one PNG per moment, <out>_<kind>_<share of the hunt>.png.
##   xvfb-run godot --path godot --resolution 900x600 --fixed-fps 60 -s tools/wildlife_sheet.gd \
##     -- out [level] [distance]

const MOMENTS := [0.2, 0.5, 0.67, 0.72, 0.85]


func _init() -> void:
	process_frame.connect(_shoot, CONNECT_ONE_SHOT)


func _shoot() -> void:
	Stage.fixed = true
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "wildlife"
	var lv := Level.load_level(int(args[1]) if args.size() > 1 else 2)
	var eco := lv.eco
	DemoLevel.place_near(eco, "hunter", eco.capsule()["tile"])
	for w in eco.capsule()["stock"]:
		eco.capsule()["stock"][w] = 60
	for _i in 200:
		eco.advance(0.5)
	var lodge: Dictionary = eco.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "hunter")[0]
	var view := PlanetView.new()
	view.show_level(lv)
	root.add_child(view)
	# No pictures while it waits: that needs --fixed-fps, and no GPU particles in the game.
	RenderingServer.render_loop_enabled = false
	for _i in 30:
		await process_frame
	view.paused = true
	view.auto_spin = false
	view.zoom_to(float(args[2]) if args.size() > 2 else 1.35)
	eco.hunted.clear()
	for kind: String in Land.Game:
		var near: Array = Array(eco.planet.tiles_within(lodge["tile"], 6)).filter(func(t: int) -> bool:
			return Land.has_game(eco, t) and Land.kind_of(t) == Land.Game[kind])
		if near.is_empty():
			print("no %s near the lodge" % kind)
			continue
		lodge["prey"] = near[0]
		for share: float in MOMENTS:
			lodge["timer"] = share * Economy.TYPES["hunter"]["cycle"]
			for _i in 30:
				view.look_at_tile(near[0])
				await process_frame
			RenderingServer.render_loop_enabled = true
			for _i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png("%s_%s_%d.png" % [out, kind.to_lower(), share * 100])
			RenderingServer.render_loop_enabled = false
	quit()
