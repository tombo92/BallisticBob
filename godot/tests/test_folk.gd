extends TestCase
## The mushroom folk in parts, see world/glimmer.gd.


func test_every_part_has_a_shape_and_stays_light() -> void:
	var corners := 0
	for name: String in Glimmer.KINDS:
		var mesh := Glimmer.mesh(name)
		check(mesh.get_surface_count() == 1, "%s has a shape" % name)
		if name in ["suit", "suit_trim", "face"]:
			corners += mesh.surface_get_array_index_len(0)
		elif name in ["arm", "glove", "boot"]:
			corners += mesh.surface_get_array_index_len(0) * 2
	check(corners < 6400, "a figure is cheap enough to draw a hundred (%d)" % corners)


func test_soles_touch_the_ground() -> void:
	for name: String in ["foot", "boot"]:
		var low := Glimmer.HIP.y + Glimmer.mesh(name).get_aabb().position.y
		check(absf(low) < 0.01, "%s stands on the ground (%.3f)" % [name, low])


func test_raised_hands_pass_the_brim() -> void:
	var brim := Glimmer.mesh("suit").get_aabb().end.x
	for side: float in [-1.0, 1.0]:
		var hand := Folk._arm(Transform3D.IDENTITY, side, -2.7) * Vector3(0, -Glimmer.ARM, 0)
		check(absf(hand.x) > brim, "the hand is beside the cap (%.3f)" % hand.x)


func test_warriors_wear_something_new_in_each_age() -> void:
	var seen := {}
	for age in range(1, 5):
		seen[Garde.mesh("garde%d" % age).surface_get_array_index_len(0)] = true
	check(seen.size() >= 3, "the armour grows with the village")
