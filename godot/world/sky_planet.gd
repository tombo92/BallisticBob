class_name SkyPlanet
extends Node3D
## Another planet hanging in the sky. It keeps its place in the player's view
## while the own planet turns. FoePlanet and HomePlanet dress it.

var _ball := Node3D.new()
var _place: Vector3


## `place` is where it hangs, seen from the camera.
func _init(place: Vector3) -> void:
	_place = place
	add_child(_ball)


func follow(camera: Camera3D, delta: float) -> void:
	_ball.rotate_y(delta * 0.03)
	position = camera.transform * _place
	position.x += camera.h_offset * 0.8


## Many still copies of one mesh in one draw call.
func _field(mesh: Mesh, places: Array, look := "distant") -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = look == "leafy"
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
		mm.set_instance_color(i, Color.WHITE)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = Materials.shaded(look)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ball.add_child(node)
	return mm
