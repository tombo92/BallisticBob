class_name Crowd
extends Node3D
## Draws many moving copies of a few meshes, one MultiMesh per kind. Whoever
## has something to show calls put() every frame between begin() and finish();
## what is not put any more is gone. So nobody has to create, find and free
## nodes for carriers, wares, sparks or enemies.

const BAR_BACK := Color(0.1, 0.1, 0.18)
const ROOM := 32  ## copies a kind has room for at first; it doubles when full

var reach := 3.0  ## how far from the middle anything may be; set before add_kind()
var _kinds := {}  ## kind -> {mm, node, list, tints}
var _to_dress := {}  ## kind -> what makes its mesh, see dress_later()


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
	mm.custom_aabb = AABB(Vector3.ONE * -reach, Vector3.ONE * reach * 2.0)
	add_child(node)
	_kinds[kind] = {"mm": mm, "node": node, "list": [], "tints": []}


## Another mesh for a kind that is already there.
func dress(kind: String, mesh: Mesh) -> void:
	_to_dress.erase(kind)
	_kinds[kind]["mm"].mesh = mesh


## The mesh that `make` returns, built when the kind is first shown, or else in
## one of the next pictures, one kind in each. A whole village at once would
## stop the picture for a second on a phone.
func dress_later(kind: String, make: Callable) -> void:
	_to_dress[kind] = make


## Glows and bars, which other kinds do not need: see halo() and bar().
func add_signs() -> void:
	var light := Materials.shaded("halo")
	light.render_priority = 3  # over the tar and the mist, or they paint the lights out
	add_kind("halo", QuadMesh.new(), light, true, false)
	add_kind("bar", QuadMesh.new(), Materials.plain_paint(), true, false)


## A soft light, a little towards the camera at `eye`, or the wall behind it
## would cut the glow in half.
func halo(at: Vector3, color: Color, size: float, strength: float, eye: Vector3) -> void:
	var out := (eye - at).normalized() * size * 0.4
	put("halo", Transform3D(Basis.from_scale(Vector3.ONE * size * 1.6), at + out), Color(color, strength))


## A bar filled to `share`, facing a camera with the axes `screen`.
func bar(at: Vector3, share: float, wide: float, screen: Basis, color: Color) -> void:
	var lift := screen.z * 0.02
	put("bar", Transform3D(Basis(screen.x * wide * 1.08, screen.y * 0.0125, screen.z), at + lift), BAR_BACK)
	var fill := Basis(screen.x * wide * maxf(share, 0.02), screen.y * 0.0075, screen.z)
	put("bar", Transform3D(fill, at + lift * 1.1 - screen.x * wide * (1.0 - share) / 2.0), color)


## The strength that is left to a fighter, nothing while he is unhurt.
func health(at: Vector3, share: float, screen: Basis, color: Color, wide := 0.05) -> void:
	if share < 0.995:
		bar(at, clampf(share, 0.0, 1.0), wide, screen, color)


func begin() -> void:
	for kind in _kinds:
		_kinds[kind]["list"].clear()
		_kinds[kind]["tints"].clear()


func put(kind: String, at: Transform3D, tint := Color.WHITE) -> void:
	if _to_dress.has(kind):
		dress(kind, _to_dress[kind].call())
	_kinds[kind]["list"].append(at)
	_kinds[kind]["tints"].append(tint)


## True once every kind has its mesh.
func is_dressed() -> bool:
	return _to_dress.is_empty()


## Builds the mesh of the next kind that waits for one.
func dress_next() -> void:
	if not _to_dress.is_empty():
		var next: String = _to_dress.keys()[0]
		dress(next, _to_dress[next].call())


func finish() -> void:
	dress_next()
	for kind in _kinds:
		var k: Dictionary = _kinds[kind]
		var mm: MultiMesh = k["mm"]
		var list: Array = k["list"]
		(k["node"] as Node3D).visible = not list.is_empty()
		if list.is_empty():
			mm.visible_instance_count = 0
			continue
		if list.size() > mm.instance_count:
			mm.instance_count = nearest_po2(list.size())
		mm.visible_instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
			if mm.use_colors:
				mm.set_instance_color(i, k["tints"][i])


func count(kind: String) -> int:
	return _kinds[kind]["list"].size()
