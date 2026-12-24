class_name Crowd
extends Node3D
## Draws many moving copies of a few meshes, one MultiMesh per kind. Whoever
## has something to show calls put() every frame between begin() and finish();
## what is not put any more is gone. So nobody has to create, find and free
## nodes for carriers, wares, sparks or enemies.

const ROOM := 32  ## copies a kind has room for at first; it doubles when full

var _kinds := {}  ## kind -> {mm, list, tints}


func add_kind(kind: String, mesh: Mesh, material: Material, tinted := false, shadow := true) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = tinted
	mm.mesh = mesh
	mm.instance_count = ROOM
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Everything moves all the time, so the box around the planet never changes.
	node.custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	add_child(node)
	_kinds[kind] = {"mm": mm, "list": [], "tints": []}


func begin() -> void:
	for kind in _kinds:
		_kinds[kind]["list"].clear()
		_kinds[kind]["tints"].clear()


func put(kind: String, at: Transform3D, tint := Color.WHITE) -> void:
	_kinds[kind]["list"].append(at)
	_kinds[kind]["tints"].append(tint)


func finish() -> void:
	for kind in _kinds:
		var k: Dictionary = _kinds[kind]
		var mm: MultiMesh = k["mm"]
		var list: Array = k["list"]
		if list.size() > mm.instance_count:
			mm.instance_count = nearest_po2(list.size())
		mm.visible_instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
			if mm.use_colors:
				mm.set_instance_color(i, k["tints"][i])


func count(kind: String) -> int:
	return _kinds[kind]["list"].size()
