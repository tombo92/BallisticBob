class_name WarmUp
extends Node3D
## Shows every look of the world once, before the player sees anything. The
## browser prepares a look when it is first drawn, and that takes long enough to
## see: the first smoke, the first shot or the first flag would stop the picture.
## All of it lies in the middle of the planet, so nobody sees it.

const PICTURES := 3
const CROWDED := ["solid", "plant", "leafy", "yard", "halo", "puff", "shield", "glass", "jet", "wave", "streak"]
const SINGLE := ["solid", "road", "ghost", "beam", "ring", "rising", "fire", "fog", "mist", "peak"]

static var done := false  ## once is enough for all planets

var _left := PICTURES


func _ready() -> void:
	done = true
	for name: String in CROWDED:
		_show(Materials.shaded(name), true)
	for name: String in SINGLE:
		_show(Materials.shaded(name), false)
	_show(Materials.plain_paint(), true)


func _process(_delta: float) -> void:
	_left -= 1
	if _left <= 0:
		queue_free()


func _show(material: Material, crowded: bool) -> void:
	var node: GeometryInstance3D
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * 0.01
	if crowded:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = speck
		mm.instance_count = 1
		node = MultiMeshInstance3D.new()
		(node as MultiMeshInstance3D).multimesh = mm
	else:
		node = MeshInstance3D.new()
		(node as MeshInstance3D).mesh = speck
	node.material_override = material
	# As big as the planet, or it would be left out while the camera looks past.
	node.custom_aabb = AABB(Vector3.ONE * -1.0, Vector3.ONE * 2.0)
	add_child(node)
