class_name Materials
extends RefCounted
## The few shared materials of the world. One material per look keeps the
## number of state changes low.

const CONTOURED := ["solid"]  ## looks that get a dark line round their shapes

## Look -> the one it is, but without the line: on the planet in the sky nobody
## sees it, and it doubles what is drawn there.
const LIKE := {"trail": "road", "cobbles": "road", "paving": "road", "distant": "solid"}

## Lie on the ground: drawn before all else that is see-through, or a cloud
## passing the camera would cut them out.
const FLAT := ["road", "trail", "cobbles", "paving", "water"]

## Look -> the pictures on it, see world/grain.gd.
const GRAINED := {
	"solid": Grain.BUILT, "peak": Grain.BUILT,
	"distant": Grain.BUILT, "plant": Grain.BUILT, "cloud": Grain.BUILT, "leafy": Grain.BUILT,
	"ground": Grain.GROUND, "road": Grain.GROUND, "trail": Grain.GROUND, "cobbles": Grain.GROUND,
	"paving": Grain.GROUND, "yard": Grain.GROUND,
}

const ROADS := ["trail", "road", "cobbles", "paving"]  ## one shader, by level (sim/roadworks.gd)

static var _made := {}


static func shaded(name: String) -> ShaderMaterial:
	if not _made.has(name):
		var m := ShaderMaterial.new()
		m.shader = load("res://world/%s.gdshader" % LIKE.get(name, name))
		if name in CONTOURED:
			m.next_pass = shaded("contour")
		if name in GRAINED:
			var names: Array = GRAINED[name]
			m.set_shader_parameter("grain", Grain.layers(names))
			m.set_shader_parameter("bumps", Grain.layers(names, true))
			m.set_shader_parameter("mean", Grain.means(names))
		if name in ROADS:
			m.set_shader_parameter("kind", ROADS.find(name))
		if name == "leafy":
			m.set_shader_parameter("green", Grain.layers(Grain.GREEN))
		m.render_priority = -1 if name in FLAT else 0
		_made[name] = m
	return _made[name]


## The dark lines cost a second pass over every figure and house: slow phones
## go without (Stage).
static func draw_contours(on: bool) -> void:
	for name in CONTOURED:
		shaded(name).next_pass = shaded("contour") if on else null


## So do the bumps of all surfaces: they double what is read per pixel.
static func draw_bumps(on: bool) -> void:
	for name in GRAINED:
		shaded(name).set_shader_parameter("bumpy", on)


## Nothing but the colour of each copy, for bars.
static func plain_paint() -> StandardMaterial3D:
	if not _made.has("plain"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		_made["plain"] = m
	return _made["plain"]


## The part of `mesh` as a node; glowing and matt paint share one material.
static func solid(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = shaded("solid")
	return mi
