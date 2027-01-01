extends SceneTree
## The glimmers in a row, for reviews: as Bob meets them, with a job, in the
## suit from the front and from behind, cheering, and a guard of each age.
##   xvfb-run godot --path godot --resolution 1800x500 -s tools/folk_sheet.gd -- out.png

const ROW := [
	["carrier", true, false, 0.3], ["woodcutter", true, true, -0.2], ["builder", false, false, 0.2],
	["miner", false, false, 2.75], ["villager1", false, false, 0.1],
]


func _init() -> void:
	process_frame.connect(_shoot, CONNECT_ONE_SHOT)


func _shoot() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.msaa_3d = Viewport.MSAA_4X
	var world := Node3D.new()
	root.add_child(world)
	_light(world)
	var crowd := Crowd.new()
	crowd.reach = 6.0
	world.add_child(crowd)
	var folk := Folk.new(crowd)
	folk.clock = 1.0
	Materials.shaded("contour").set_shader_parameter("most", 0.006)
	crowd.begin()
	for i in ROW.size():
		var who: Array = ROW[i]
		folk.native = who[1]
		folk.skilled = who[2]
		var cheers := i == ROW.size() - 1
		var step := 0.0 if cheers else 0.6 + i * 2.0
		var left := -2.7 if cheers else -0.5 * sin(step)
		var right := -2.7 if cheers else 0.5 * sin(step)
		folk.put(_place(i, who[3]), who[0], 0.0, left, right, step)
	folk.native = false
	for age in range(1, 5):
		folk.age = age
		folk.put(_place(ROW.size() + age - 1, -0.15), ["guard", "soldier", "hopper", "guard"][age - 1], 0.0, -0.75, -0.55)
	crowd.finish()
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()


func _place(i: int, turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), Vector3((i - 4) * 0.42, 0, 0))


func _light(world: Node3D) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.56, 0.42)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Palette.AMBIENT
	env.environment.ambient_light_energy = 0.55
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -38, 0)
	sun.light_color = Palette.SUN
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.05
	cam.position = Vector3(0, 2.0, 4.0)
	world.add_child(cam)
	cam.look_at(Vector3(0, 0.27, 0))
