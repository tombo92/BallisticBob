class_name PlanetMarks
extends Node3D
## Marks on the planet that help the player decide: the tiles a watch post
## reaches, the way the next wave will take, the building about to be placed,
## and a ripple under every tap. A child of the planet, so it turns with it.

const RIPPLE_TIME := 0.4

var view: PlanetView

var _area: MultiMeshInstance3D
var _path: MultiMeshInstance3D
var _path_tiles := PackedInt32Array()
var _ghost: Node3D
var _ghost_key := ""
var _ripples: Array[Dictionary] = []  ## {node, age, tile}
var _ring := TorusMesh.new()
var _clock := 0.0


func _init(planet_view: PlanetView) -> void:
	view = planet_view
	_ring.inner_radius = 0.05
	_ring.outer_radius = 0.062
	_ring.rings = 24
	_ring.ring_segments = 6
	var disc := CylinderMesh.new()
	disc.top_radius = 0.034
	disc.bottom_radius = 0.034
	disc.height = 0.002
	_area = _dots(disc, Palette.CRYSTAL, 0.4)
	var dot := SphereMesh.new()
	dot.radius = 0.009
	dot.height = 0.018
	dot.radial_segments = 8
	dot.rings = 4
	_path = _dots(dot, Palette.EYE, 1.0)


func _process(delta: float) -> void:
	_clock += delta
	_update_path()
	_update_ripples(delta)
	if _ghost != null:
		_ghost.get_child(0).scale = Vector3.ONE * (1.0 + sin(_clock * 4.0) * 0.03)


static func _glow(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	return m


## A MultiMesh for marks on tiles; empty until somebody fills it.
func _dots(mesh: Mesh, color: Color, alpha: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _glow(Color(color, alpha))
	add_child(node)
	return node


## Tints the tiles a watch post reaches (empty hides them).
func mark_area(tiles: PackedInt32Array) -> void:
	var mm := _area.multimesh
	mm.instance_count = tiles.size()
	for i in tiles.size():
		var xf := view.on_surface(view.eco.planet.centers[tiles[i]], 1.0, 0.0)
		xf.origin *= 1.004
		mm.set_instance_transform(i, xf)


## Shows the way of the next wave as dots that run along it (empty hides it).
func show_path(tiles: PackedInt32Array) -> void:
	if tiles == _path_tiles:
		return
	_path_tiles = tiles
	_path.multimesh.instance_count = maxi(0, tiles.size() - 1) * 2


## Shows `type` on `tile` as it would stand there ("" hides it).
func show_ghost(type: String, tile: int) -> void:
	var key := "%s:%d" % [type, tile] if type != "" else ""
	if key == _ghost_key:
		return
	_ghost_key = key
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	if type == "":
		return
	_ghost = Node3D.new()
	_ghost.transform = view.on_surface(view.eco.planet.centers[tile], 1.0, tile * 0.7)
	var body := view.building_body(type)
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var m: StandardMaterial3D = mi.material_override.duplicate()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = 0.6
		mi.material_override = m
	_ghost.add_child(body)
	add_child(_ghost)


## A ring that runs outwards: the answer to every tap on the planet.
func ripple(tile: int) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _ring
	node.material_override = _glow(Palette.SELECT)
	node.transform = view.on_surface(view.eco.planet.centers[tile], 0.4, 0.0)
	add_child(node)
	_ripples.append({"node": node, "age": 0.0, "tile": tile})


func _update_ripples(delta: float) -> void:
	for p in _ripples.duplicate():
		p["age"] += delta
		var k: float = p["age"] / RIPPLE_TIME
		var node: MeshInstance3D = p["node"]
		if k >= 1.0:
			node.queue_free()
			_ripples.erase(p)
			continue
		var out := 1.0 - (1.0 - k) * (1.0 - k)
		node.transform = view.on_surface(view.eco.planet.centers[p["tile"]], 0.4 + out * 0.9, 0.0)
		node.position *= 1.008
		(node.material_override as StandardMaterial3D).albedo_color.a = 1.0 - k


func _update_path() -> void:
	var mm := _path.multimesh
	for i in mm.instance_count:
		var at := fposmod(i * 0.5 + _clock * 0.7, _path_tiles.size() - 1.0)
		var xf := view.along(_path_tiles, at, 0.02)
		# Dots grow at the start and shrink at the end, so none pops in or out.
		var ends := clampf(minf(at, _path_tiles.size() - 1.0 - at) * 2.0, 0.05, 1.0)
		xf.basis = xf.basis.scaled(Vector3.ONE * ends)
		mm.set_instance_transform(i, xf)
