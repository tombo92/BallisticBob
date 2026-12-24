class_name Flora
extends Node3D
## Everything that grows and flies: mushroom woods, meadows, boulders, ice,
## butterflies and clouds. Where things stand comes from the tile number, so a
## planet always looks the same. A tile that gets used is cleared.

const SCALE := 0.1  ## Plants are modelled in tenths of the planet's radius
const CLOUDS := 9
## Terrain -> how many plants a tile gets, their kinds, smallest and largest
## size, and how far from the middle of the tile they may stand.
const GROWTH := [
	[
		[6, ["tuft", "tuft", "flower0", "tuft", "flower1", "tuft", "tuft", "flower2"], 0.75, 1.35, 0.78],
		[1, ["tuft", "bush", "flower1", "tuft", "bush", "flower0"], 0.9, 1.6, 0.8],
	],
	[
		[4, ["pine"], 0.65, 1.25, 0.8],
		[3, ["mushroom0", "mushroom1", "mushroom0", "mushroom2"], 0.42, 1.2, 0.72],
		[3, ["tuft", "tuft", "bush", "flower0"], 0.8, 1.2, 0.8],
	],
	[[2, ["boulder0", "boulder1", "boulder1", "crystal"], 0.7, 1.35, 0.5]],
	[[2, ["ice", "fir", "ice", "fir", "fir"], 0.7, 1.4, 0.6]],
	[[2, ["reed"], 0.8, 1.3, 0.8]],
]
const WINGS := [Color(1.0, 0.75, 0.35), Color(0.6, 0.8, 1.0), Color(1.0, 0.6, 0.75), Color(1.0, 0.98, 0.85)]
const NO_SHADOW := ["tuft", "flower0", "flower1", "flower2", "reed"]

var _eco: Economy
var _ground: PlanetGround
var _fields := {}  ## kind -> MultiMesh
var _standing := {}  ## tile -> Array of [kind, index, transform] while it is free
var _leaving: Array = []  ## [kind, index, transform, age] plants that shrink away
var _sky := Node3D.new()
var _extras: Array[Node3D] = []


func _init(eco: Economy, ground: PlanetGround) -> void:
	_eco = eco
	_ground = ground
	var spots := {}
	for t in eco.planet.tile_count():
		if eco.tile_use(t) == "":
			_plant(t, spots)
	for kind in spots:
		_fields[kind] = _field(kind, spots[kind])
	_add_butterflies()
	_add_clouds()


func _process(delta: float) -> void:
	_sky.rotate_y(delta * 0.012)
	for t in _standing.keys():
		if _eco.tile_use(t) != "":
			clear(t)
	for plant in _leaving.duplicate():
		plant[3] += delta * 2.5
		var xf: Transform3D = plant[2]
		xf.basis = xf.basis.scaled(Vector3.ONE * maxf(0.001, 1.0 - plant[3]))
		(_fields[plant[0]] as MultiMesh).set_instance_transform(plant[1], xf)
		if plant[3] >= 1.0:
			_leaving.erase(plant)


## Lets everything on `tile` shrink away.
func clear(tile: int) -> void:
	for plant in _standing.get(tile, []):
		_leaving.append([plant[0], plant[1], plant[2], 0.0])
	_standing.erase(tile)


## For slow phones: without the insects and clouds.
func plain() -> void:
	for node in _extras:
		node.visible = false


func _plant(t: int, spots: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = t * 7919 + _eco.planet.seed_value
	var up := _eco.planet.centers[t]
	var side := (Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).cross(up).normalized()
	_standing[t] = []
	for row in GROWTH[_eco.planet.terrain[t]]:
		var start := rng.randf() * TAU
		for i in row[0]:
			# Spread like the seeds of a sunflower, then shaken a little.
			var turn: float = start + i * 2.4 + rng.randf_range(-0.4, 0.4)
			var far: float = row[4] * SCALE * sqrt((i + 0.5) / row[0])
			var dir := (up + side.rotated(up, turn) * far).normalized()
			var kind: String = row[1][rng.randi() % row[1].size()]
			# The first one is the big one, the others its company.
			var share := rng.randf() * (1.0 if i == 0 else 0.55)
			var size: float = lerpf(row[2], row[3], share) * SCALE
			var xf := stand(dir, _ground.height_at(dir, t) - 0.001, side.rotated(up, rng.randf() * TAU), size)
			if not spots.has(kind):
				spots[kind] = []
			_standing[t].append([kind, spots[kind].size(), xf])
			spots[kind].append(xf)


## A frame at `dir`, `far` from the planet's middle, that looks towards `ahead`.
static func stand(dir: Vector3, far: float, ahead: Vector3, size: float) -> Transform3D:
	var right := dir.cross(ahead).normalized()
	return Transform3D(Basis(right * size, dir * size, right.cross(dir) * size), dir * far)


func _field(kind: String, places: Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true  # without it the shader reads black beside custom data
	mm.use_custom_data = true
	mm.mesh = Plants.mesh(kind)
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
		mm.set_instance_color(i, Color.WHITE)
		var still := kind.begins_with("boulder") or kind in ["ice", "crystal"]
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), fposmod(i * 0.414, 1.0), 0.0 if still else 1.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = Materials.shaded("plant")
	if kind in NO_SHADOW:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mm


func _add_butterflies() -> void:
	var places := []
	for t in _standing:
		if _eco.planet.terrain[t] == Planet.Terrain.MEADOW and t % 7 == 0:
			places.append(_eco.planet.centers[t])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Plants.mesh("butterfly")
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, stand(places[i], 1.0, tangent(places[i]), 0.0085))
		mm.set_instance_color(i, Color(WINGS[i % WINGS.size()], fposmod(i * 0.618, 1.0)))
	_extra(mm, "flutter", self)


func _add_clouds() -> void:
	add_child(_sky)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Plants.mesh("cloud")
	mm.instance_count = CLOUDS
	for i in CLOUDS:
		var high := 1.0 - 2.0 * (i + 0.5) / CLOUDS
		var a := i * 2.4
		var dir := Vector3(cos(a) * sqrt(1.0 - high * high), high, sin(a) * sqrt(1.0 - high * high))
		mm.set_instance_transform(i, stand(dir, 1.25, tangent(dir), 0.05 + 0.025 * (i % 3)))
	_extra(mm, "cloud", _sky)


func _extra(mm: MultiMesh, look: String, parent: Node3D) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = Materials.shaded(look)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	_extras.append(node)


static func tangent(up: Vector3) -> Vector3:
	return (Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).cross(up).normalized()
