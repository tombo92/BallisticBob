extends SceneTree
## Pictures of the opening film for reviews, at given seconds:
##   xvfb-run godot --path godot --resolution 844x390 -s tools/shot_film.gd -- out_ 1 6 9 13
## Writes out_1.png and so on. Runs the film in steps of a 30th of a second.


func _init() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	Stage.fixed = true
	var args := OS.get_cmdline_user_args()
	UiKit.fit(root)
	var view := PlanetView.new()
	view.auto_spin = false
	view.show_level(Level.load_level(1))
	root.add_child(view)
	var film := Opening.new(view)
	root.add_child(film)
	film.set_process(false)
	view.set_process(false)
	await process_frame
	for i in range(1, args.size()):
		while film.time < float(args[i]) - 0.01:
			film._show(1.0 / 30.0)
			view._process(1.0 / 30.0)
		for _k in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s%s.png" % [args[0], args[i]])
	quit()
