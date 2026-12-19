extends SceneTree
## Renders the prototype after a few simulated minutes and saves a PNG.
##   xvfb-run godot --path godot --resolution 1280x720 -s tools/screenshot.gd -- out.png [seconds]

func _init() -> void:
	process_frame.connect(_shoot, CONNECT_ONE_SHOT)


func _shoot() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "shot.png"
	var seconds := float(args[1]) if args.size() > 1 else 40.0
	var view: Node3D = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(view)
	await process_frame
	view.eco.advance(seconds)
	view._zoom = 2.2
	for _i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
