class_name Materials
extends RefCounted
## The few shared materials of the world. One material per look keeps the
## number of state changes low.

const CONTOURED := ["solid"]  ## looks that get a dark line round their shapes

## Lie on the ground: drawn before all else that is see-through, or a cloud
## passing the camera would cut them out.
const FLAT := ["road", "water"]

static var _made := {}


static func shaded(name: String) -> ShaderMaterial:
	if not _made.has(name):
		var m := ShaderMaterial.new()
		m.shader = load("res://world/%s.gdshader" % name)
		if name in CONTOURED:
			m.next_pass = shaded("contour")
		m.render_priority = -1 if name in FLAT else 0
		_made[name] = m
	return _made[name]


## The dark lines cost a second pass over every figure and house: slow phones
## go without (Stage).
static func draw_contours(on: bool) -> void:
	for name in CONTOURED:
		shaded(name).next_pass = shaded("contour") if on else null


## The part of `mesh` as a node; glowing and matt paint share one material.
static func solid(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = shaded("solid")
	return mi
