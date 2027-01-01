class_name Fog
extends MeshInstance3D
## The fog over the planet, see Sight and fog.gdshader: none inside the border,
## a veil over what somebody has seen, thicker the further away it is, and a
## sea of cloud over all that is unknown. It rolls away slowly.

const STEPS := 3  ## how finely each triangle of the ground is cut
const WIDE := 64  ## tiles in a row of the picture, as in the shader
const LIFT := 0.035
const NEAR := 0.3  ## how thick it is right behind the border
const MORE := 0.05  ## and for each tile further out
const FAR := 0.5  ## at most, where somebody has been
const ROLL := 1.1  ## how fast it comes and goes, per second

var _view: Globe
var _now := PackedFloat32Array()  ## tile -> how thick it is, 0..1
var _goal := PackedFloat32Array()
var _image: Image
var _picture: ImageTexture


func _init(view: Globe) -> void:
	_view = view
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
	_goal = amounts
	if mesh == null:
		_build()
		_now = amounts.duplicate()
		_paint()
		visible = true


func _process(delta: float) -> void:
	if _now == _goal:
		return
	for t in _now.size():
		_now[t] = move_toward(_now[t], _goal[t], delta * ROLL)
	_paint()


func _paint() -> void:
	for t in _now.size():
		@warning_ignore("integer_division")
		_image.set_pixel(t % WIDE, t / WIDE, Color(_now[t], 0, 0))
	_picture.update(_image)


func tint(mist: Color) -> void:
	var look := material_override as ShaderMaterial
	look.set_shader_parameter("deep", mist.darkened(0.62).lerp(Color(0.13, 0.12, 0.27), 0.5))
	look.set_shader_parameter("pale", mist.lerp(Color(0.66, 0.63, 0.86), 0.55))


func _build() -> void:
	var planet := _view.planet
	@warning_ignore("integer_division")
	_image = Image.create_empty(WIDE, (planet.tile_count() - 1) / WIDE + 1, false, Image.FORMAT_R8)
	_picture = ImageTexture.create_from_image(_image)
	(material_override as ShaderMaterial).set_shader_parameter("thickness", _picture)
	var points := PackedVector3Array()
	var shares := PackedColorArray()
	var tiles := PackedFloat32Array()
	var order := PackedInt32Array()
	for first in range(0, planet.triangles.size(), 3):
		var ids := [planet.triangles[first], planet.triangles[first + 1], planet.triangles[first + 2]]
		var a := planet.centers[ids[0]]
		if (planet.centers[ids[1]] - a).cross(planet.centers[ids[2]] - a).dot(a) > 0.0:
			ids.reverse()  # clockwise from outside is the front
		_cut(ids, points, shares, tiles, order)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = shares
	arrays[Mesh.ARRAY_CUSTOM0] = tiles
	arrays[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh = made
	custom_aabb = AABB(Vector3.ONE * -1.4, Vector3.ONE * 2.8)


func _cut(ids: Array, points: PackedVector3Array, shares: PackedColorArray, tiles: PackedFloat32Array,
		order: PackedInt32Array) -> void:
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
			shares.append(Color(share.x, share.y, share.z))
			tiles.append_array([ids[0], ids[1], ids[2]])
	for i in STEPS:
		for j in STEPS - i:
			order.append_array([at[Vector2i(i, j)], at[Vector2i(i + 1, j)], at[Vector2i(i, j + 1)]])
			if i + j < STEPS - 1:
				order.append_array([at[Vector2i(i + 1, j)], at[Vector2i(i + 1, j + 1)], at[Vector2i(i, j + 1)]])
