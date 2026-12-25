class_name Furrow
extends MeshInstance3D
## The trench a crash leaves: a ribbon on the ground along a great circle that
## opens as the wreck slides and grows over later (Opening).

const STEPS := 40
const WIDE := 0.075

var _look := ShaderMaterial.new()


## From `start` to `stop`, both unit vectors on the planet.
func _init(view: PlanetView, start: Vector3, stop: Vector3) -> void:
	var side := start.cross(stop).normalized()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var ids := PackedInt32Array()
	for i in STEPS + 1:
		var k := float(i) / STEPS
		var here := start.slerp(stop, k)
		for j in 5:
			var x := j / 2.0 - 1.0
			var dir := (here + side * WIDE * x).normalized()
			# The rims are thrown up, the middle is as deep as the ground allows.
			var high := 0.004 + 0.007 * smoothstep(0.2, 0.55, absf(x)) * (1.0 - smoothstep(0.7, 1.0, absf(x)))
			points.append(dir * (view.ground.height_at(dir, view.nearest_tile(dir)) + high))
			normals.append((dir + side * x * 0.5).normalized())
			uvs.append(Vector2(j / 4.0, k))
		if i > 0:
			for j in 4:
				var a := i * 5 + j
				ids.append_array(PackedInt32Array([a - 5, a - 4, a, a - 4, a + 1, a]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = ids
	var ribbon := ArrayMesh.new()
	ribbon.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = ribbon
	_look.shader = preload("res://world/scar.gdshader")
	material_override = _look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func open(share: float) -> void:
	_look.set_shader_parameter("open", share * 1.03)


## Grass grows over it while the first houses are built.
func heal(seconds: float) -> void:
	open(1.0)
	var grow := create_tween()
	grow.tween_interval(seconds * 0.6)
	grow.tween_method(func(k: float) -> void: _look.set_shader_parameter("strength", k), 1.0, 0.0, seconds * 0.4)
	grow.tween_callback(queue_free)
