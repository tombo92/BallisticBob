class_name Materials
extends RefCounted
## The few shared materials of the world. One material per look keeps the
## number of state changes low.

static var _made := {}


static func shaded(name: String) -> ShaderMaterial:
	if not _made.has(name):
		var m := ShaderMaterial.new()
		m.shader = load("res://world/%s.gdshader" % name)
		_made[name] = m
	return _made[name]


## The part of `mesh` as a node; glowing and matt paint share one material.
static func solid(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = shaded("solid")
	return mi
