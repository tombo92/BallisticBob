extends SceneTree
## Renders what the animals of the woods do all day (world/herd.gd), for reviews:
## a few pictures in a row per kind and occupation, <out>_<kind>_<does>_<nn>.png.
##   xvfb-run godot --path godot --resolution 900x600 --fixed-fps 60 -s tools/herd_sheet.gd \
##     -- out [level] [distance] [pictures] [frames between two] [only this, like stilter_drink]
## Distance 0 looks from close by instead, from the side where the fewest mushrooms stand.

const PATIENCE := 60 * 240  ## frames it waits for an animal to do something


func _init() -> void:
	process_frame.connect(_shoot, CONNECT_ONE_SHOT)


func _shoot() -> void:
	Stage.fixed = true
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "herd"
	var lv := Level.load_level(int(args[1]) if args.size() > 1 else 1)
	if lv.eco.sight != null:
		lv.eco.sight.lift_all()
	var view := PlanetView.new()
	view.show_level(lv)
	root.add_child(view)
	# No pictures while it waits: that needs --fixed-fps, and no GPU particles in the game.
	RenderingServer.render_loop_enabled = false
	for _i in 30:
		await process_frame
	view.paused = true
	view.auto_spin = false
	var far := float(args[2]) if args.size() > 2 else 1.35
	view.zoom_to(maxf(far, 1.35))
	var near := Camera3D.new()
	near.near = 0.005
	near.fov = 45.0
	view.add_child(near)
	if far == 0.0:
		view.film_with(near)
	var clock := 0.0
	for kind: String in Land.Game:
		for does: String in Herd.Does:
			var name := "%s_%s" % [kind.to_lower(), does.to_lower()]
			if args.size() > 5 and args[5] != name:
				continue
			var tile := -1
			for _i in PATIENCE:
				clock += 1.0 / 60.0
				tile = _find(view, Land.Game[kind], Herd.Does[does], clock)
				if tile != -1:
					break
			if tile == -1:
				print("nobody does ", name)
				continue
			view.settlement._clock = clock  # it goes on from here in the picture
			near.transform = view.in_world(_beside(view, tile))
			for i in int(args[3]) if args.size() > 3 else 3:
				for _k in int(args[4]) if args.size() > 4 else 20:
					if far > 0.0:
						view.look_at_tile(view.nearest_tile(view.settlement.herd.mind(tile, 0.0, Vector3.UP)["at"]))
					await process_frame
				RenderingServer.render_loop_enabled = true
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png("%s_%s_%02d.png" % [out, name, i])
				RenderingServer.render_loop_enabled = false
			clock = maxf(clock, view.settlement.clock())
	quit()


## An animal of `kind` that has just begun with `does`, after a step of the herd to `clock`.
func _find(view: PlanetView, kind: int, does: int, clock: float) -> int:
	var found := -1
	for t in view.planet.tile_count():
		if Land.has_game(view.eco, t) and Land.kind_of(t) == kind:
			var m := view.settlement.herd.mind(t, clock, Vector3.UP * 9.0)
			if m["does"] == does and absf(m["mouth"] - m["low"]) < 0.03 or does == Herd.Does.WALK and m["pace"] > 0.9:
				found = t
	return found


func _beside(view: PlanetView, tile: int) -> Transform3D:
	var m := view.settlement.herd.mind(tile, 0.0, Vector3.UP)
	var at := view.settlement.home_at(m["at"], m["face"])
	var aim := at * Vector3(0, 0.45, 0.2)
	var best := Transform3D.IDENTITY
	var least := INF
	for i in 12:
		var from := at * (Basis(Vector3.UP, TAU * i / 12.0) * Vector3(0, 1.1, 2.6))
		var cost := 0.0
		for plant: Array in m["near"]:
			var foot: Vector3 = plant[2].origin
			var gap := Geometry3D.get_closest_point_to_segment(foot, aim, from).distance_to(foot)
			cost += maxf(0.0, 0.07 - gap) * (1.0 if Flora.bends(plant[0]) else 2.0)
		cost += 0.01 * absf(cos(TAU * i / 12.0))  # rather from the side
		if cost < least:
			least = cost
			best = Transform3D(Basis.IDENTITY, from).looking_at(aim, at.basis.y.normalized())
	return best
