extends SceneTree
## Renders a fight from close by, for reviews: one PNG per moment, <out>_<number>.png.
##   xvfb-run godot --path godot --resolution 900x600 --fixed-fps 30 -s tools/fight_sheet.gd \
##     -- out [what] [pictures] [frames between] [distance] [frames before]
## what: camp (a squad storms a camp), walls (Fizzers at a watch post), road (a
## squad meets Fizzers on its way), falls (and loses some), ink (Inkcaps guard the camp), foe (on the
## Fizzers' own planet)


func _init() -> void:
	process_frame.connect(_shoot, CONNECT_ONE_SHOT)


func _shoot() -> void:
	Stage.fixed = true
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "fight"
	var what: String = args[1] if args.size() > 1 else "camp"
	var far := float(args[4]) if args.size() > 4 else 1.35
	var lv := _level(what)
	lv.eco.sight.lift_all()
	var view := PlanetView.new()
	view.show_level(lv)
	root.add_child(view)
	await process_frame
	view.auto_spin = false
	view.flora.visible = false  # nothing in the way
	var tile: int = Callable(self, "_" + what).call(lv)
	var seen: Globe = view
	if what == "foe":
		seen = FoeView.new(view)
		root.add_child(seen)
		await process_frame
		view.visible = false
		view.active = false
		(seen as FoeView).arrive(0)
	RenderingServer.render_loop_enabled = false
	for _i in int(args[5]) if args.size() > 5 else 60:
		_look(seen, tile, far)
		await process_frame
	for shot in int(args[2]) if args.size() > 2 else 8:
		for _i in int(args[3]) if args.size() > 3 else 8:
			_look(seen, tile, far)
			await process_frame
		RenderingServer.render_loop_enabled = true
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s_%02d.png" % [out, shot])
		RenderingServer.render_loop_enabled = false
	quit()


func _level(what: String) -> Level:
	match what:
		"foe":
			return Level.load_level(3, [], "res://tests/fixtures/war.json")
		"ink":
			return Level.load_level(5)
		"walls":
			return Level.load_level(2)
	return Level.load_level(2, [], "res://tests/fixtures/skirmish.json")


func _look(view: Globe, tile: int, far: float) -> void:
	view.zoom_to(far)
	view.look_at_tile(tile)


func _camp(lv: Level) -> int:
	lv.combat.waves.clear()
	lv.army.pool["sword"] = 4
	lv.army.pool["archer"] = 2
	lv.army.send(0, {"sword": 4, "archer": 2})
	while not lv.army.squads[0]["fighting"]:
		lv.advance(0.1)
	return lv.army.camps[0]["tile"]


## The same against Inkcaps.
func _ink(lv: Level) -> int:
	lv.combat.waves.clear()
	lv.army.pool["sword"] = 5
	lv.army.send(0, {"sword": 5})
	for _i in 900:
		if lv.army.squads.is_empty() or lv.army.squads[0]["fighting"]:
			break
		lv.advance(0.1)
	return lv.army.camps[0]["tile"]


## They come over the land in front of a post with three warriors.
func _walls(lv: Level) -> int:
	var post := DemoLevel.place_near(lv.eco, "outpost", lv.eco.capsule()["tile"])
	lv.combat.waves.clear()
	for _i in 30:
		lv.advance(1.0)
	var home := lv.eco.planet.centers[lv.eco.capsule()["tile"]]
	var far := Array(lv.eco.planet.neighbours[lv.eco.buildings[post]["tile"]])
	far.sort_custom(func(a: int, b: int) -> bool:
		return lv.eco.planet.centers[a].dot(home) < lv.eco.planet.centers[b].dot(home))
	_foes(lv, far[0], 3)
	return far[0]


func _road(lv: Level) -> int:
	lv.combat.waves.clear()
	lv.army.pool["sword"] = 4
	lv.army.send(0, {"sword": 4})
	lv.advance(3.0)
	var path: PackedInt32Array = lv.army.squads[0]["path"]
	var tile := path[mini(int(lv.army.squads[0]["pos"]) + 1, path.size() - 1)]
	_foes(lv, tile, 1)
	return tile


## Three of them are about to fall.
func _falls(lv: Level) -> int:
	var tile := _road(lv)
	for u: Dictionary in lv.army.squads[0]["units"].slice(0, 3):
		u["hp"] = 0.5
	return tile


func _foes(lv: Level, tile: int, count: int) -> void:
	lv.combat._land(count, 1 if count > 1 else 0, {"spread": 1})
	for e in lv.combat.enemies:
		e.merge({"tile": tile, "phase": Combat.Phase.WALKING}, true)


func _foe(lv: Level) -> int:
	for type: String in ["cannon", "shipyard"]:
		DemoLevel.place_near(lv.eco, type, lv.eco.capsule()["tile"])
	lv.combat.waves.clear()
	lv.conquest.aim(0)
	lv.conquest.forts[0]["shield"] = 0.0
	for b in lv.eco.buildings:
		if b["type"] == "shipyard":
			b["ships"] = 2
	for _i in 120:
		if lv.conquest.land(0) == "":
			break
		lv.advance(1.0)
	for _i in 200:
		if lv.conquest.troops.any(func(t: Dictionary) -> bool: return t["fighting"]):
			break
		lv.advance(0.1)
	return lv.conquest.forts[0]["tile"]
