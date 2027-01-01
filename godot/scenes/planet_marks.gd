class_name PlanetMarks
extends Node3D
## Marks on the planet that help the player decide: the chosen tile, where to
## build next, the tiles a watch post reaches, the landing site, the way the
## next wave will take, the building about to be placed, and a ripple under
## every tap. A child of the planet, so it turns with it.

const RIPPLE_TIME := 0.45
const LIFT := 0.009  ## over the ground, so grass does not swallow the light

var view: Globe

var _chosen: MeshInstance3D
var _start: MeshInstance3D
var _warning: MeshInstance3D
var _hint := Node3D.new()
var _arrow: MeshInstance3D
var chosen_size := 1.0  ## a fort needs a wider ring than a house
var _tiles := {}  ## mark -> the tile it lies on, -1 while hidden
var _area: MultiMeshInstance3D
var _path: MultiMeshInstance3D
var _path_tiles := PackedInt32Array()
var _ghost: Node3D
var _ghost_type := ""
var _chosen_at := Vector3.ZERO  ## where on its tile the chosen spot is, ZERO: where its house stands
var _fog: Fog
var _tar: Veil
var _dusk: Veil
var _border_tiles := {}
var _sight_seen := -1  ## Sight.changes when the fog was last laid
var _ripples: Array[Dictionary] = []  ## {node, age, tile}
var _plane := PlaneMesh.new()
var _clock := 0.0


func _init(globe: Globe) -> void:
	view = globe
	_plane.size = Vector2.ONE
	_chosen = _ring(self, Palette.SELECT, 0.17, {"filled": 0.22})
	_start = _ring(self, Palette.ROAD_MARK, 0.17, {"dashes": 6.0, "filled": 0.2})
	_warning = _ring(self, Palette.EYE, 0.46, {"dashes": 12.0, "inner": 0.84, "filled": 0.22})
	_make_hint()
	for mark in [_chosen, _start, _warning, _hint]:
		_tiles[mark] = -1
		mark.visible = false
	_area = _dots(_plane, _glow(Palette.CRYSTAL, {"inner": 0.86, "filled": 0.45, "strength": 0.6}))
	var dot := SphereMesh.new()
	dot.radius = 0.009
	dot.height = 0.018
	dot.radial_segments = 8
	dot.rings = 4
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Palette.EYE
	_path = _dots(dot, red)
	_fog = Fog.new(view)
	_fog.material_override = ShaderMaterial.new()
	_fog.material_override.shader = preload("res://world/fog.gdshader")
	_fog.material_override.render_priority = 1  # over tar and smoke, under the marks
	add_child(_fog)
	_tar = _veil("tar", 0.012, 0)
	_dusk = _veil("inkland", 0.02, 0)


func _process(delta: float) -> void:
	_clock += delta
	_lay(_chosen, chosen_size + sin(_clock * 5.0) * 0.05, 0.0)
	_lay(_start, 1.0, 0.0)
	_lay(_warning, 1.0 + sin(_clock * 6.0) * 0.06, 0.0)
	_lay(_hint, 1.0, _clock * 0.8)
	_arrow.position.y = 0.2 + absf(sin(_clock * 3.2)) * 0.04
	_update_path()
	_update_ripples(delta)
	if _ghost != null:
		_ghost.get_child(0).scale = Vector3.ONE * (1.0 + sin(_clock * 4.0) * 0.02)


## The ring round a chosen fort: wide and thin.
func widen(size: float) -> void:
	chosen_size = size
	var look := _chosen.material_override as ShaderMaterial
	look.set_shader_parameter("inner", 0.9)
	look.set_shader_parameter("filled", 0.08)


## The four marks that lie on one tile each; -1 hides them.
func choose(tile: int, at := Vector3.ZERO) -> void:
	_tiles[_chosen] = tile
	_chosen_at = at


func hint(tile: int) -> void:
	_tiles[_hint] = tile


func warn(tile: int) -> void:
	_tiles[_warning] = tile


func start_road(tile: int) -> void:
	_tiles[_start] = tile


## True while the player is asked to look at `tile`.
## With `room` also while the chosen spot is that close.
func is_marked(tile: int, room := 0.0) -> bool:
	if _tiles[_chosen] != -1 and _chosen_at != Vector3.ZERO and view.planet.centers[tile].distance_to(_chosen_at) < room:
		return true
	return tile in [_tiles[_chosen], _tiles[_hint], _tiles[_start]]


func _lay(mark: Node3D, size: float, spin: float) -> void:
	var tile: int = _tiles[mark]
	mark.visible = tile != -1
	if mark.visible:
		mark.transform = view.on_tile(tile, size, spin, _chosen_at if mark == _chosen else Vector3.ZERO)
		mark.position *= 1.0 + LIFT


func _make_hint() -> void:
	_ring(_hint, Palette.HINT, 0.19, {"dashes": 5.0, "filled": 0.4})
	var column := CylinderMesh.new()
	column.top_radius = 0.075
	column.bottom_radius = 0.055
	column.height = 0.42
	column.cap_top = false
	column.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.mesh = column
	beam.position.y = 0.21
	beam.material_override = ShaderMaterial.new()
	beam.material_override.shader = preload("res://world/beam.gdshader")
	_hint.add_child(beam)
	var s := Sculpt.new().use(Palette.HINT, 0.75)
	s.rod(Vector3(0, 0.0, 0), Vector3(0, 0.045, 0), 0.0005, 0.028, 6)
	s.rod(Vector3(0, 0.04, 0), Vector3(0, 0.08, 0), 0.012, 0.012, 6)
	_arrow = Materials.solid(s.done())
	_hint.add_child(_arrow)
	add_child(_hint)


static func _glow(color: Color, values := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/ring.gdshader")
	m.render_priority = 2  # seen through the fog
	m.set_shader_parameter("tint", color)
	for key in values:
		m.set_shader_parameter(key, values[key])
	return m


func _ring(parent: Node3D, color: Color, wide: float, values := {}) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = PlaneMesh.new()
	(node.mesh as PlaneMesh).size = Vector2.ONE * wide
	node.material_override = _glow(color, values)
	parent.add_child(node)
	return node


## A MultiMesh for marks on tiles; empty until somebody fills it.
func _dots(mesh: Mesh, material: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Tints the tiles a watch post reaches (empty hides them).
func mark_area(tiles: PackedInt32Array) -> void:
	var mm := _area.multimesh
	mm.instance_count = tiles.size()
	for i in tiles.size():
		var xf := view.on_tile(tiles[i], 0.145, 0.0)
		xf.origin *= 1.0 + LIFT
		mm.set_instance_transform(i, xf)


## Fog lies over everything that is not in `held` (tile -> true), thick where
## `sight` knows nothing, and dusk over the land of the Inkcaps.
func show_border(held: Dictionary, theirs := {}, sight: Sight = null) -> void:
	var seen := sight.changes if sight != null else 0
	if is_same(held, _border_tiles) and seen == _sight_seen:
		return
	_border_tiles = held
	_sight_seen = seen
	_dusk.cover(theirs)
	_fog.cover(Fog.thickness(view.planet, held, theirs, sight))


## The colour of the unknown, after that of the sky behind it.
func tint_fog(mist: Color) -> void:
	_fog.tint(mist)


## The Fizzers' tar lies on `tiles` (tile -> true).
func show_tar(tiles: Dictionary) -> void:
	_tar.cover(tiles)


func _veil(look: String, lift: float, order: int) -> Veil:
	var material := Materials.shaded(look)
	material.render_priority = order
	var veil := Veil.new(view, material, lift)
	add_child(veil)
	return veil


## The part of a way that somebody can see: what comes out of the fog, to its end.
static func out_of_fog(way: PackedInt32Array, sight: Sight) -> PackedInt32Array:
	var from := way.size()
	while from > 0 and (sight == null or sight.knows(way[from - 1])):
		from -= 1
	return way.slice(from)


## Shows the way of the next wave as dots that run along it (empty hides it).
func show_path(tiles: PackedInt32Array) -> void:
	if tiles == _path_tiles:
		return
	_path_tiles = tiles
	_path.multimesh.instance_count = maxi(0, tiles.size() - 1) * 2


## Shows `type` as it would stand at `at` ("" hides it).
func show_ghost(type: String, at := Transform3D.IDENTITY) -> void:
	if type != _ghost_type:
		_ghost_type = type
		if _ghost != null:
			_ghost.queue_free()
			_ghost = null
		if type != "":
			_make_ghost(type)
	if _ghost != null:
		_ghost.transform = at


func _make_ghost(type: String) -> void:
	_ghost = Node3D.new()
	var home := view as PlanetView
	var body := Node3D.new()
	var pieces := [[Houses.body(type, home.settlement.style), Vector3.ZERO]]
	for part in Houses.parts(type):
		pieces.append([Houses.part_mesh(part["name"]), part["at"]])
	for piece in pieces:
		var mi := MeshInstance3D.new()
		mi.mesh = piece[0]
		mi.position = piece[1]
		mi.material_override = Materials.shaded("ghost")
		body.add_child(mi)
	_ghost.add_child(body)
	add_child(_ghost)


## A ring that runs outwards: the answer to every tap on the planet.
func ripple(tile: int) -> void:
	var node := _ring(self, Palette.SELECT, 0.24, {"inner": 0.8})
	node.transform = view.on_tile(tile, 0.3, 0.0)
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
		node.transform = view.on_tile(p["tile"], 0.3 + out * 0.8, 0.0)
		node.position *= 1.0 + LIFT
		(node.material_override as ShaderMaterial).set_shader_parameter("strength", 1.0 - k)


func _update_path() -> void:
	var mm := _path.multimesh
	for i in mm.instance_count:
		var at := fposmod(i * 0.5 + _clock * 0.7, _path_tiles.size() - 1.0)
		var place := (view as PlanetView).roads.on_ground(_path_tiles, at) * 1.02
		# Dots grow at the start and shrink at the end, so none pops in or out.
		var ends := clampf(minf(at, _path_tiles.size() - 1.0 - at) * 2.0, 0.05, 1.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * ends), place))
