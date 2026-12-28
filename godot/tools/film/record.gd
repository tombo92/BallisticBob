extends SceneTree
## Films the opening for make.sh: only the pictures, no words, bars or buttons.
## Up to a little after Opening.REST, where the game takes over.


func _init() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	seed(7)
	Stage.fixed = true
	var view := PlanetView.new()
	view.auto_spin = false
	view.show_level(Level.load_level(1))
	root.add_child(view)
	view.zoom_to(Globe.ZOOM_START)
	var film := Opening.new(view)
	root.add_child(film)
	film.only_pictures()
	while film.time < Opening.REST + 0.3:
		await process_frame
	quit()
