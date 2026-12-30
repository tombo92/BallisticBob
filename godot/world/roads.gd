class_name Roads
extends Node3D
## The paths between the flags: soft curves through the places of their tiles. Whoever
## walks asks at() for the same curve, so feet stay on the path.

const WIDTH := 0.029  ## half of it, in planet radii
const STEPS := 7  ## pieces per tile
const LAY_SPEED := 6.0  ## tiles per second when a new road rolls out

const DECK := 1.004  ## how high a bridge carries the way
var _ground: PlanetGround
var _sites: Sites
var _fresh: Array[Dictionary] = []  ## {node, laid, length}


func _init(ground: PlanetGround, sites: Sites) -> void:
	_ground = ground
	_sites = sites


func _process(delta: float) -> void:
	for road in _fresh.duplicate():
		if not is_instance_valid(road["node"]):
			_fresh.erase(road)  # its house is gone already
			continue
		road["laid"] += delta * LAY_SPEED
		var node: MeshInstance3D = road["node"]
		if road["laid"] >= road["length"]:
			node.material_override = Materials.shaded(Materials.ROADS[node.get_meta("level")])
			_fresh.erase(road)
		else:
			(node.material_override as ShaderMaterial).set_shader_parameter("laid", road["laid"])


## The road has been walked into another kind.
func dress(node: MeshInstance3D, level: int) -> void:
	if node.get_meta("level") == level:
		return
	node.set_meta("level", level)
	if not _fresh.any(func(r: Dictionary) -> bool: return r["node"] == node):
		node.material_override = Materials.shaded(Materials.ROADS[level])


## Direction (unit vector) at `pos`, a float index into the tile path.
func at(path: PackedInt32Array, pos: float) -> Vector3:
	var last := path.size() - 1
	var i := clampi(floori(pos), 0, maxi(last - 1, 0))
	var a := _sites.spot(path[i])
	var b := _sites.spot(path[mini(i + 1, last)])
	var before := _sites.spot(path[i - 1]) if i > 0 else a * 2.0 - b
	var after := _sites.spot(path[i + 2]) if i + 2 <= last else b * 2.0 - a
	return a.cubic_interpolate(b, before, after, clampf(pos - i, 0.0, 1.0)).normalized()


## The point on the ground there.
func on_ground(path: PackedInt32Array, pos: float) -> Vector3:
	var dir := at(path, pos)
	return dir * _over(dir, path[clampi(roundi(pos), 0, path.size() - 1)])


## The height to walk at: on the ground, or on the planks of a bridge.
func _over(dir: Vector3, tile: int) -> float:
	var high := _ground.height_at(dir, tile)
	return maxf(high, DECK) if _ground.planet.terrain[tile] == Planet.Terrain.FORD else high


func add(path: PackedInt32Array, roll_out: bool, from := 0.0, to := -1.0, level := 1) -> MeshInstance3D:
	var end := path.size() - 1.0 if to < 0.0 else to
	var count := maxi(2, roundi((end - from) * STEPS))
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var ids := PackedInt32Array()
	for i in count + 1:
		var pos := lerpf(from, end, float(i) / count)
		var here := at(path, pos)
		var ahead := at(path, minf(pos + 0.05, path.size() - 1.0)) - at(path, maxf(pos - 0.05, 0.0))
		var side := ahead.cross(here).normalized()
		var tile := path[clampi(roundi(pos), 0, path.size() - 1)]
		for k in 3:
			var dir := (here + side * WIDTH * (k - 1)).normalized()
			points.append(dir * (_over(dir, tile) + 0.0045))
			normals.append(dir)
			uvs.append(Vector2(k - 1, pos - from))
		if i > 0:
			for k in 2:
				var a := i * 3 + k
				ids.append_array(PackedInt32Array([a - 3, a, a - 2, a - 2, a, a + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = ids
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("level", level)
	node.material_override = Materials.shaded(Materials.ROADS[level])
	if roll_out:
		node.material_override = node.material_override.duplicate()
		(node.material_override as ShaderMaterial).set_shader_parameter("laid", 0.0)
		_fresh.append({"node": node, "laid": 0.0, "length": end - from})
	add_child(node)
	return node
