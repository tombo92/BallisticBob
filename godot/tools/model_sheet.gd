extends SceneTree
## Contact sheet of every building and creature, for reviews.
##   xvfb-run godot --path godot --resolution 1500x1000 -s tools/model_sheet.gd -- out.png


func _init() -> void:
	process_frame.connect(_shoot, CONNECT_ONE_SHOT)


func _shoot() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.62, 0.42)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Palette.AMBIENT
	env.environment.ambient_light_energy = 0.55
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -38, 0)
	sun.light_color = Palette.SUN
	sun.shadow_enabled = true
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 5.4
	cam.position = Vector3(0, 6, 9)
	world.add_child(cam)
	cam.look_at(Vector3(0, 0.1, 0))
	var i := 0
	for type in ["capsule", "woodcutter", "sawmill", "quarry", "outpost", "wall"]:
		var at := Vector3(-3.1 + (i % 4) * 2.05, 0, -2.0 + (i / 4) * 2.5)
		_show(world, Houses.body(type), at, 1.0)
		for p in Houses.parts(type):
			_show(world, Houses.part_mesh(p["name"]), at + p["at"], 1.0)
		i += 1
	_show(world, Houses.part_mesh("scaffold"), Vector3(1.0, 0, 0.5), 1.0)
	_show(world, Houses.part_mesh("rubble"), Vector3(3.05, 0, 0.5), 1.0)
	var x := -3.6
	for group in [["glimmer", "glimmer_eyes"], ["glimmer", "glimmer_eyes", "helmet"], ["bob", "bob_eyes"],
			["rauscher", "rauscher_eye"], ["pod", "flame"], ["flag"], ["log"], ["plank"], ["stone"]]:
		for name in group:
			_show(world, Creatures.mesh(name), Vector3(x, 0, 2.6), 1.9 if x < 0.2 else 1.6)
		x += 0.95
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()


func _show(world: Node3D, mesh: Mesh, at: Vector3, size: float) -> void:
	var node := Materials.solid(mesh)
	node.position = at
	node.scale = Vector3.ONE * size
	world.add_child(node)
