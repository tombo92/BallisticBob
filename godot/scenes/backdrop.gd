class_name Backdrop
extends Node3D
## What lies behind the planet: a night sky with a glow in the level's own
## colour, stars in two depths and two far moons, dark on dark. It hangs
## still while the planet turns and never competes with it.

const NEAR_STARS := 90
const FAR_STARS := 260

var _far := Node3D.new()  ## moves with the camera's sideways shift, so it seems far away


func _init(level_number: int) -> void:
	var look: Array = Palette.SKIES[level_number % Palette.SKIES.size()]
	add_child(_far)
	var sky := _shaded("res://scenes/sky.gdshader", {"glow": look[0]})
	_far.add_child(_ball(40.0, Vector3.ZERO, sky))
	var moon := _shaded("res://scenes/moon.gdshader", {"body": look[1], "lit": (look[0] as Color).lightened(0.3)})
	# In the menu the big moon stays clear of the level list.
	var big := Vector3(-7.6, -2.9, -13.0) if level_number > 0 else Vector3(-1.2, 5.6, -13.0)
	_far.add_child(_ball(2.6, big, moon))
	_far.add_child(_ball(0.8, Vector3(5.9, 3.7, -12.0), moon))
	_far.add_child(_stars(FAR_STARS, 26.0, 0.022, Color(0.62, 0.7, 0.95), 7))
	add_child(_stars(NEAR_STARS, 14.0, 0.02, Color(1.0, 0.98, 0.9), 11))


func camera_moved(camera: Camera3D) -> void:
	_far.position.x = camera.h_offset * 0.8


static func _shaded(path: String, values: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for key in values:
		m.set_shader_parameter(key, values[key])
	return m


static func _ball(radius: float, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.material = material
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	return mi


static func _stars(count: int, distance: float, size: float, color: Color, seed_value: int) -> MultiMeshInstance3D:
	var star := SphereMesh.new()
	star.radius = size
	star.height = size * 2.0
	star.radial_segments = 6
	star.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	star.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = star
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		# Only in front of the camera: it never turns away from the planet.
		var at := Vector3(rng.randf_range(-1.1, 1.1), rng.randf_range(-0.55, 0.55), -1.0).normalized() * distance
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.5, 1.6)), at))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	return node
