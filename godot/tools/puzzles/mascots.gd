extends SceneTree
## Renders the glimmers that watch the puzzles (Brush.mascot) from the models
## of the game: assets/puzzles/<job>.png and <job>_up.png, cheering.
##   xvfb-run godot --path godot -s tools/puzzles/mascots.gd

const JOBS := ["builder", "chemist", "gardener", "guard", "gunner", "mason", "miner", "pumper", "sawyer", "smith",
	"woodcutter"]
const SCALE := 0.37  ## of the finished pictures, the same for all


func _init() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(720, 720)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.TRANSPARENT
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Palette.AMBIENT
	env.environment.ambient_light_energy = 0.5
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -38, 0)
	sun.light_color = Palette.SUN
	sun.light_energy = 0.8
	view.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.72
	view.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.4, 4.0), Vector3(0, 0.25, 0))
	var crowd := Crowd.new()
	view.add_child(crowd)
	var folk := Folk.new(crowd)
	folk.clock = 1.0
	Materials.shaded("contour").set_shader_parameter("most", 0.005)
	for job: String in JOBS:
		for up: bool in [false, true]:
			crowd.begin()
			var arm := -2.7 if up else Folk.HANG
			folk.put(Transform3D(Basis(Vector3.UP, 0.25), Vector3.ZERO), job, 0.0, arm, arm)
			crowd.finish()
			for _i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			_save(view.get_texture().get_image(), "res://assets/puzzles/%s%s.png" % [job, "_up" if up else ""])
	quit()


func _save(image: Image, path: String) -> void:
	var used := image.get_used_rect()
	# Same middle and scale whether the arms are up or not.
	var half := maxi(absi(used.position.x - 360), absi(used.end.x - 360))
	var cut := image.get_region(Rect2i(360 - half, used.position.y, half * 2, used.size.y))
	cut.resize(roundi(half * 2 * SCALE), roundi(used.size.y * SCALE), Image.INTERPOLATE_LANCZOS)
	cut.save_png(ProjectSettings.globalize_path(path))
