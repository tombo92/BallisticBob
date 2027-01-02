class_name Veil
extends MeshInstance3D
## A layer that lies over some tiles of the ground and fades out towards the
## others: the mist beyond the border, the tar the Fizzers leave behind.

const STEPS := 3  ## how finely each triangle of the ground is cut

var _view: Globe
var _over := {}
var _lift := 0.0
var _frozen := 0  ## frozen lakes when it was laid: it lies on their ice


func _init(view: Globe, material: Material, lift: float) -> void:
	_view = view
	_lift = lift
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Lies over `tiles` (tile -> true) from now on.
func cover(tiles: Dictionary) -> void:
	var frozen := _view.planet.frozen.size()
	if tiles.hash() == _over.hash() and tiles.size() == _over.size() and frozen == _frozen:
		return
	_frozen = frozen
	_over = tiles.duplicate()
	var planet := _view.planet
	var points := PackedVector3Array()
	var fade := PackedColorArray()
	for first in range(0, planet.triangles.size(), 3):
		var ids := [planet.triangles[first], planet.triangles[first + 1], planet.triangles[first + 2]]
		if ids.any(func(t: int) -> bool: return _over.has(t)):
			_cut(ids, points, fade)
	if points.is_empty():
		mesh = null
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = fade
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = made


func _cut(ids: Array, points: PackedVector3Array, fade: PackedColorArray) -> void:
	for i in STEPS:
		for j in STEPS - i:
			for corner: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1)]:
				_point(ids, corner, points, fade)
			if i + j < STEPS - 1:
				for corner: Vector2i in [Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
					_point(ids, corner, points, fade)


## The point `at` steps from the first corner of the triangle towards the others.
## Its colour: how much of it is lake or river (r) and how much is covered (a).
func _point(ids: Array, at: Vector2i, points: PackedVector3Array, fade: PackedColorArray) -> void:
	var share := Vector3(STEPS - at.x - at.y, at.x, at.y) / float(STEPS)
	var dir := Vector3.ZERO
	var amount := 0.0
	var wet := 0.0
	var near := 0
	for k in 3:
		dir += _view.planet.centers[ids[k]] * share[k]
		amount += share[k] * float(_over.has(ids[k]))
		wet += share[k] * float(_view.planet.terrain[ids[k]] in [Planet.Terrain.LAKE, Planet.Terrain.FORD])
		if share[k] > share[near]:
			near = k
	dir = dir.normalized()
	points.append(dir * (_view.ground.height_at(dir, ids[near]) + _lift))
	fade.append(Color(wet, 1, 1, amount))
