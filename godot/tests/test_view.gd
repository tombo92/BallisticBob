extends TestCase
## The prototype scene loads, builds its meshes and follows the simulation.


func test_scene_runs_and_shows_the_settlement() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var view: Node3D = scene.instantiate()
	tree.root.add_child(view)
	for _i in 30:
		await tree.process_frame
	check(view.eco != null, "the view owns a simulation")
	check(view._building_nodes.size() == view.eco.buildings.size(), "a mesh per building")
	check(view._carriers.size() == view.eco.roads.size(), "a carrier per road")
	check(view._flags_root.get_child_count() == view.eco.flags.size(), "a pole per flag")
	check(view.eco.time > 0.0, "the simulation runs while the scene is shown")
	view._next_speed()
	check(view.speed_index == 1, "speed button cycles")
	view.queue_free()
	await tree.process_frame
