class_name Lakes
extends MeshInstance3D
## The water of the own planet: one smooth surface over all lakes. Each point
## knows how deep the ground lies below it, so the shader can draw shallows,
## foam along the shore and the dark middle without reading the depth buffer
## (which phones do not like).

const LEVEL := 0.9885  ## how far the water stands from the planet's middle
const FINE := 10  ## splits per edge of a grid triangle, waves need more than the ground
const DEEP := 0.026  ## what counts as fully deep


func _init(ground: PlanetGround) -> void:
	mesh = _build(ground)
	material_override = Materials.shaded("water")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _build(ground: PlanetGround) -> ArrayMesh:
	var planet := ground.planet
	var points := PackedVector3Array()
	var marks := PackedVector2Array()  # depth, share of the distance to the middle of the lake
	var ids := PackedInt32Array()
	var index := {}
	for first in range(0, planet.triangles.size(), 3):
		var wet := 0
		for k in 3:
			var kind := planet.terrain[planet.triangles[first + k]]
			wet += int(kind == Planet.Terrain.LAKE or kind == Planet.Terrain.FORD)
		if wet == 0:
			continue
		var a := planet.centers[planet.triangles[first]]
		var b := planet.centers[planet.triangles[first + 1]]
		var c := planet.centers[planet.triangles[first + 2]]
		var rows := []
		for i in FINE + 1:
			var row := PackedInt32Array()
			for j in FINE + 1 - i:
				var dir := (a * (FINE - i - j) + b * i + c * j).normalized()
				var key := Vector3i((dir * 20000.0).round())
				if not index.has(key):
					index[key] = points.size()
					points.append(dir * LEVEL)
					var depth := LEVEL - ground.height_at(dir, planet.triangles[first])
					marks.append(Vector2(depth / DEEP, 0.0))
				row.append(index[key])
			rows.append(row)
		for i in FINE:
			for j in FINE - i:
				_face(ids, points, marks, [rows[i][j], rows[i + 1][j], rows[i][j + 1]])
				if j + 1 < FINE - i:
					_face(ids, points, marks, [rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]])
	var out := ArrayMesh.new()
	if ids.is_empty():
		return out
	var normals := PackedVector3Array()
	for p in points:
		normals.append(p.normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = marks
	arrays[Mesh.ARRAY_INDEX] = ids
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## Water that lies well under the ground is never seen and left out.
static func _face(ids: PackedInt32Array, points: PackedVector3Array, marks: PackedVector2Array, tri: Array) -> void:
	if maxf(marks[tri[0]].x, maxf(marks[tri[1]].x, marks[tri[2]].x)) > -0.1:
		PlanetGround._face(ids, points, tri[0], tri[1], tri[2])
