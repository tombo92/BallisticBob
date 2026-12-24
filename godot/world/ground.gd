class_name PlanetGround
extends MeshInstance3D
## The planet's surface: soft hills instead of flat tiles. Every triangle of
## the tile grid is split further, and each point mixes height and colour of
## the three tiles around it. The middle of a tile stays level, so whatever is
## built there stands straight.

const FINE := 5  ## splits per edge of a grid triangle
## Height over the unit sphere, and how rough it is, per Planet.Terrain.
const HEIGHT := [0.0, 0.007, 0.042, 0.014, -0.034]
const ROUGH := [0.004, 0.006, 0.02, 0.008, 0.002]
const PAINT := [
	[Color(0.38, 0.55, 0.23), Color(0.57, 0.68, 0.31)],
	[Color(0.24, 0.41, 0.22), Color(0.37, 0.49, 0.25)],
	[Color(0.52, 0.49, 0.48), Color(0.67, 0.63, 0.58)],
	[Color(0.74, 0.86, 0.96), Color(0.93, 0.97, 1.0)],
	[Color(0.35, 0.29, 0.42), Color(0.42, 0.34, 0.46)],
]
const EARTH := Color(0.62, 0.52, 0.34)
const SHORE := Color(0.72, 0.62, 0.42)
const POOL := Color(0.3, 0.86, 0.95)

static var _cache := {}  ## "frequency:seed:paint" -> mesh, for going back to a level

var planet: Planet
var _paint: Array
var _pool: Color
var _around: Array[PackedInt32Array] = []  ## tile -> first index of each triangle at it


## `paint` holds a dark and a light colour per terrain, `pool` what glows in
## the craters; the Rauscher's planet has its own.
func _init(p: Planet, paint: Array = PAINT, pool := POOL) -> void:
	planet = p
	_paint = paint
	_pool = pool
	for t in p.tile_count():
		_around.append(PackedInt32Array())
	for i in p.triangles.size():
		_around[p.triangles[i]].append(i - i % 3)
	var key := "%d:%d:%s" % [p.frequency, p.seed_value, pool.to_html()]
	if not _cache.has(key):
		_cache[key] = _build()
	mesh = _cache[key]
	material_override = Materials.shaded("ground")


## Distance of the surface from the planet's middle in direction `dir`;
## `tile` is the tile there.
func height_at(dir: Vector3, tile: int) -> float:
	for first in _around[tile]:
		var a := planet.centers[planet.triangles[first]]
		var b := planet.centers[planet.triangles[first + 1]]
		var c := planet.centers[planet.triangles[first + 2]]
		var w := Vector3(b.cross(c).dot(dir), c.cross(a).dot(dir), a.cross(b).dot(dir))
		w /= w.x + w.y + w.z
		if minf(w.x, minf(w.y, w.z)) > -0.001:
			return 1.0 + _height(dir, _weights(dir, w.clamp(Vector3.ZERO, Vector3.ONE), first), first)
	return 1.0 + HEIGHT[planet.terrain[tile]]


## Who owns the point: the three tiles' shares, sharpened, with ragged edges.
func _weights(dir: Vector3, share: Vector3, first: int) -> Vector3:
	var kinds := planet.terrain
	var kind := kinds[planet.triangles[first]]
	var same := kind == kinds[planet.triangles[first + 1]] \
			and kind == kinds[planet.triangles[first + 2]]
	var w := Vector3.ZERO
	for k in 3:
		# Between tiles of one kind nobody sees the edge, which saves time.
		var ragged := 1.0
		if not same:
			var own_seed := float(planet.triangles[first + k] % 17) * 3.1
			ragged += 0.55 * noise(dir * 9.0 + Vector3.ONE * own_seed)
		w[k] = pow(share[k] * ragged, 3.0)
	return w / (w.x + w.y + w.z)


func _height(dir: Vector3, w: Vector3, first: int) -> float:
	var h := 0.0
	var rough := 0.0
	for k in 3:
		var kind := planet.terrain[planet.triangles[first + k]]
		h += HEIGHT[kind] * w[k]
		rough += ROUGH[kind] * w[k]
	# Quiet in the middle of a tile, where houses stand.
	var top := maxf(w.x, maxf(w.y, w.z))
	return h + rough * (noise(dir * 7.0) + noise(dir * 15.0) * 0.6 - 0.8) * (1.25 - top)


func _color(dir: Vector3, w: Vector3, first: int, h: float) -> Color:
	var col := Color(0, 0, 0, 0)
	var crater := 0.0
	var patch := smoothstep(0.25, 0.75, noise(dir * 5.0 + Vector3.ONE * 7.0) * 0.7 + noise(dir * 19.0) * 0.3)
	for k in 3:
		var kind := planet.terrain[planet.triangles[first + k]]
		col += (_paint[kind][0] as Color).lerp(_paint[kind][1], patch) * w[k]
		if kind == Planet.Terrain.CRATER:
			crater += w[k]
	# Bare patches in the green, as if herds had passed.
	var own := _pool == POOL
	var bare := noise(dir * 8.0 + Vector3.ONE * 31.0) * 0.65 + noise(dir * 24.0) * 0.35
	bare = smoothstep(0.6, 0.74, bare) if own else 0.0
	col = col.lerp(EARTH, 0.6 * bare * (1.0 - clampf(absf(h) * 40.0, 0.0, 1.0)))
	var shore := smoothstep(0.12, 0.45, crater) * (1.0 - smoothstep(0.45, 0.8, crater))
	col = col.lerp(SHORE if own else _paint[4][0], 0.8 * shore)
	var wet := smoothstep(-0.026, -0.0315, h)
	col = col.lerp(_pool, wet)
	col.a = 1.0 - wet * 0.8
	return col


func _build() -> ArrayMesh:
	var index := {}
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var ids := PackedInt32Array()
	for first in range(0, planet.triangles.size(), 3):
		var corner: Array[Vector3] = []
		for k in 3:
			corner.append(planet.centers[planet.triangles[first + k]])
		var rows := []
		for i in FINE + 1:
			var row := PackedInt32Array()
			for j in FINE + 1 - i:
				var share := Vector3(FINE - i - j, i, j) / FINE
				var dir := (corner[0] * share.x + corner[1] * share.y + corner[2] * share.z).normalized()
				var key := Vector3i((dir * 20000.0).round())
				if not index.has(key):
					index[key] = points.size()
					var w := _weights(dir, share, first)
					var h := _height(dir, w, first)
					points.append(dir * (1.0 + h))
					colors.append(_color(dir, w, first, h))
				row.append(index[key])
			rows.append(row)
		for i in FINE:
			for j in FINE - i:
				_face(ids, points, rows[i][j], rows[i + 1][j], rows[i][j + 1])
				if j + 1 < FINE - i:
					_face(ids, points, rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = _normals(points, ids)
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = ids
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## Adds a triangle with its front (clockwise) towards the sky.
static func _face(ids: PackedInt32Array, points: PackedVector3Array, a: int, b: int, c: int) -> void:
	var outward := (points[b] - points[a]).cross(points[c] - points[a]).dot(points[a]) > 0.0
	ids.append_array(PackedInt32Array([a, c, b] if outward else [a, b, c]))


static func _normals(points: PackedVector3Array, ids: PackedInt32Array) -> PackedVector3Array:
	var sums := PackedVector3Array()
	sums.resize(points.size())
	for i in range(0, ids.size(), 3):
		var a := points[ids[i]]
		var n := (points[ids[i + 2]] - a).cross(points[ids[i + 1]] - a)
		for k in 3:
			sums[ids[i + k]] += n
	for i in sums.size():
		sums[i] = sums[i].normalized()
	return sums


## Smooth noise, 0..1 (the slim engine has no noise module).
static func noise(p: Vector3) -> float:
	var i := p.floor()
	var f := p - i
	f = f * f * (Vector3.ONE * 3.0 - 2.0 * f)
	var x := int(i.x)
	var y := int(i.y)
	var z := int(i.z)
	var low := lerpf(lerpf(_dice(x, y, z), _dice(x + 1, y, z), f.x),
		lerpf(_dice(x, y + 1, z), _dice(x + 1, y + 1, z), f.x), f.y)
	var high := lerpf(lerpf(_dice(x, y, z + 1), _dice(x + 1, y, z + 1), f.x),
		lerpf(_dice(x, y + 1, z + 1), _dice(x + 1, y + 1, z + 1), f.x), f.y)
	return lerpf(low, high, f.z)


static func _dice(x: int, y: int, z: int) -> float:
	var n := (x * 374761393 + y * 668265263 + z * 1440662683) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0
