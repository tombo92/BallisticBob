class_name Fog
extends MeshInstance3D
## The fog over the planet, see Sight: none inside the border, a veil over what
## somebody has seen (mist.gdshader), thicker the further away it is, and a sea of
## cloud over all that is unknown (fog.gdshader), out of which only the highest
## summits rise (peak.gdshader). It rolls away slowly.

const STEPS := 3  ## how finely each triangle of the ground is cut
const SIDE := 48  ## dots of the picture that says how thick it is, each way
const BLUR := 190.0  ## how sharply that picture tells one tile from the next
const LIFT := 0.035
const NEAR := 0.3  ## how thick it is right behind the border
const MORE := 0.05  ## and for each tile further out
const FAR := 0.5  ## at most, where somebody has been
const ROLL := 0.8  ## how fast it comes and goes, per second
const CLOUDS := 64  ## dots of the block of cloud each way, see tools/textures/clouds.py

static var steps := 12  ## through the clouds; fewer on a slow device, see Stage
static var _block: ImageTexture3D
static var _weighed := {}  ## frequency -> [_near, _share]

var _view: Globe
var _looks: Array[ShaderMaterial] = []  ## the veil, the clouds and the summits
var _goal := PackedFloat32Array()
var _near := PackedInt32Array()  ## seven tiles around each dot of the picture
var _share := PackedFloat32Array()  ## and how much each of them counts there
var _bytes := PackedByteArray()  ## two for each dot: how thick it was, and is
var _picture: ImageTexture
var _steps := 12
var _turned := 1.0  ## how much of the change is done


func _init(view: Globe) -> void:
	_view = view
	# Over tar and smoke, under the marks; the clouds over the veil.
	for look in [[preload("res://world/mist.gdshader"), 1], [preload("res://world/fog.gdshader"), 2]]:
		var material := ShaderMaterial.new()
		material.shader = look[0]
		material.render_priority = look[1]
		_looks.append(material)
	_looks.append(Materials.shaded("peak"))
	_looks[2].render_priority = 3
	_looks[0].next_pass = _looks[1]
	material_override = _looks[0]
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Thickness for every tile: `held` is inside the border, `open` is somebody
## else's land, and `sight` (null: all of it) is what is known.
static func thickness(planet: Planet, held: Dictionary, open: Dictionary, sight: Sight) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(planet.tile_count())
	out.fill(1.0)
	var ring := held.keys()
	var seen := held.duplicate()
	var far := 0
	while not ring.is_empty():
		var next := []
		for t: int in ring:
			if sight == null or sight.knows(t):
				out[t] = 0.0 if far == 0 or open.has(t) else minf(NEAR + MORE * (far - 1), FAR)
			for n in planet.neighbours[t]:
				if not seen.has(n):
					seen[n] = true
					next.append(n)
		ring = next
		far += 1
	return out


func cover(amounts: PackedFloat32Array) -> void:
	if amounts == _goal:
		return
	_goal = amounts.duplicate()
	var first := mesh == null
	if first:
		_build()
		visible = true
	for dot in SIDE * SIDE:
		_bytes[dot * 2] = roundi(lerpf(_bytes[dot * 2], _bytes[dot * 2 + 1], _eased()))
		var sum := 0.0
		for k in range(dot * 7, dot * 7 + 7):
			sum += amounts[_near[k]] * _share[k]
		_bytes[dot * 2 + 1] = roundi(sum * 255.0)
	_picture.update(Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RG8, _bytes))
	_turn(1.0 if first else 0.0)


func _process(delta: float) -> void:
	if _steps != steps:
		_steps = steps
		_looks[1].set_shader_parameter("steps", steps)
	if _turned < 1.0:
		_turn(minf(1.0, _turned + delta * ROLL))


func _turn(share: float) -> void:
	_turned = share
	_set_look("turned", _eased())


## How much of the change can be seen.
func _eased() -> float:
	return smoothstep(0.0, 1.0, _turned)


## The fog that can be seen in direction `dir`, 0..1, at the nearest dot.
func shown(dir: Vector3) -> float:
	var p := to_square(dir).round()
	var dot := int(p.y) * SIDE + int(p.x)
	return lerpf(_bytes[dot * 2], _bytes[dot * 2 + 1], _eased()) / 255.0


func _set_look(key: String, value: Variant) -> void:
	for look in _looks:
		look.set_shader_parameter(key, value)


func tint(mist: Color) -> void:
	_looks[1].set_shader_parameter("deep", mist.darkened(0.45).lerp(Color(0.22, 0.17, 0.42), 0.5))
	_set_look("pale", mist.lerp(Color(1.0, 0.97, 1.0), 0.8))


## The shadows in the clouds, see CloudFlyers; `seen` 0 takes them away.
func show_flyers(spots: PackedVector4Array, ways: PackedVector4Array, seen: float) -> void:
	_looks[1].set_shader_parameter("flyer", spots)
	_looks[1].set_shader_parameter("flyer_way", ways)
	_looks[1].set_shader_parameter("flyers_seen", seen)


## Direction that a dot of the picture stands for; the whole sphere unfolded as
## an octahedron.
static func from_square(x: int, y: int) -> Vector3:
	var p := Vector2(x, y) / (SIDE - 1.0) * 2.0 - Vector2.ONE
	var z := 1.0 - absf(p.x) - absf(p.y)
	if z < 0.0:
		p = Vector2((1.0 - absf(p.y)) * (-1.0 if p.x < 0.0 else 1.0), (1.0 - absf(p.x)) * (-1.0 if p.y < 0.0 else 1.0))
	return Vector3(p.x, p.y, z).normalized()


## The other way, as amount_at() in fog.gdshaderinc does it.
static func to_square(dir: Vector3) -> Vector2:
	var d := dir / (absf(dir.x) + absf(dir.y) + absf(dir.z))
	var p := Vector2(d.x, d.y)
	if d.z < 0.0:
		p = Vector2((1.0 - absf(d.y)) * (-1.0 if d.x < 0.0 else 1.0), (1.0 - absf(d.x)) * (-1.0 if d.y < 0.0 else 1.0))
	return (p + Vector2.ONE) * 0.5 * (SIDE - 1.0)


## The block of cloud, the same for all planets.
static func block() -> ImageTexture3D:
	if _block == null:
		var sheet := Image.new()
		sheet.load_png_from_buffer(FileAccess.get_file_as_bytes("res://world/grain/clouds.png"))
		sheet.convert(Image.FORMAT_R8)
		var slices: Array[Image] = []
		@warning_ignore("integer_division")
		var row := sheet.get_width() / CLOUDS
		for k in CLOUDS:
			@warning_ignore("integer_division")
			slices.append(sheet.get_region(Rect2i(k % row * CLOUDS, k / row * CLOUDS, CLOUDS, CLOUDS)))
		_block = ImageTexture3D.new()
		_block.create(Image.FORMAT_R8, CLOUDS, CLOUDS, CLOUDS, false, slices)
	return _block


func _build() -> void:
	var planet := _view.planet
	_bytes.resize(SIDE * SIDE * 2)
	if not _weighed.has(planet.frequency):
		for y in SIDE:
			for x in SIDE:
				_weigh(from_square(x, y))
		_weighed[planet.frequency] = [_near, _share]
	_near = _weighed[planet.frequency][0]
	_share = _weighed[planet.frequency][1]
	_picture = ImageTexture.create_from_image(Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RG8, _bytes))
	_set_look("thickness", _picture)
	_set_look("clouds", block())
	_raise_summits()
	var points := PackedVector3Array()
	var order := PackedInt32Array()
	for first in range(0, planet.triangles.size(), 3):
		var ids := [planet.triangles[first], planet.triangles[first + 1], planet.triangles[first + 2]]
		var a := planet.centers[ids[0]]
		if (planet.centers[ids[1]] - a).cross(planet.centers[ids[2]] - a).dot(a) > 0.0:
			ids.reverse()  # clockwise from outside is the front
		_cut(ids, points, order)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = made
	custom_aabb = AABB(Vector3.ONE * -1.4, Vector3.ONE * 2.8)


## The same mountains once more, see peak.gdshader.
func _raise_summits() -> void:
	for child in _view.ground.get_children():
		if child is Mountains:
			var summits := MeshInstance3D.new()
			summits.mesh = (child as Mountains).mesh
			summits.material_override = _looks[2]
			summits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(summits)


## The tile below `dir` and those around it, the closer the more.
func _weigh(dir: Vector3) -> void:
	var tile := _view.nearest_tile(dir)
	var tiles := [tile] + Array(_view.planet.neighbours[tile])
	while tiles.size() < 7:
		tiles.append(tile)  # twelve tiles have only five neighbours
	var shares := tiles.map(func(t: int) -> float: return exp((_view.planet.centers[t].dot(dir) - 1.0) * BLUR))
	var all: float = shares.reduce(func(sum: float, one: float) -> float: return sum + one)
	for k in 7:
		_near.append(tiles[k])
		_share.append(shares[k] / all)


func _cut(ids: Array, points: PackedVector3Array, order: PackedInt32Array) -> void:
	var at := {}  # Vector2i(steps to the second, to the third corner) -> number of the point
	for i in STEPS + 1:
		for j in STEPS + 1 - i:
			at[Vector2i(i, j)] = points.size()
			var share := Vector3(STEPS - i - j, i, j) / STEPS
			var dir := Vector3.ZERO
			var near := 0
			for k in 3:
				dir += _view.planet.centers[ids[k]] * share[k]
				if share[k] > share[near]:
					near = k
			dir = dir.normalized()
			points.append(dir * (_view.ground.height_at(dir, ids[near]) + LIFT))
	for i in STEPS:
		for j in STEPS - i:
			order.append_array([at[Vector2i(i, j)], at[Vector2i(i + 1, j)], at[Vector2i(i, j + 1)]])
			if i + j < STEPS - 1:
				order.append_array([at[Vector2i(i + 1, j)], at[Vector2i(i + 1, j + 1)], at[Vector2i(i, j + 1)]])
