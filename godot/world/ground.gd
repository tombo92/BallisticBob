class_name PlanetGround
extends MeshInstance3D
## The planet's surface: soft hills instead of flat tiles. Every triangle of
## the tile grid is split further, and each point mixes height and colour of
## the three tiles around it. The middle of a tile stays level, so whatever is
## built there stands straight.

const FINE := 5  ## splits per edge of a grid triangle
## Height over the unit sphere, and how rough it is, per Planet.Terrain.
const HEIGHT := [0.0, 0.007, 0.042, 0.014, -0.036, 0.05, 0.05, -0.036, 0.004]
const ROUGH := [0.004, 0.006, 0.02, 0.008, 0.002, 0.022, 0.03, 0.002, 0.006]
const PAINT := [
	[Color(0.38, 0.55, 0.23), Color(0.57, 0.68, 0.31)],
	[Color(0.24, 0.41, 0.22), Color(0.37, 0.49, 0.25)],
	[Color(0.52, 0.49, 0.48), Color(0.67, 0.63, 0.58)],
	[Color(0.5, 0.61, 0.74), Color(0.61, 0.68, 0.77)],
	[Color(0.66, 0.57, 0.38), Color(0.76, 0.67, 0.47)],
	[Color(0.36, 0.46, 0.36), Color(0.52, 0.68, 0.44)],
	[Color(0.45, 0.42, 0.42), Color(0.58, 0.54, 0.52)],
	[Color(0.66, 0.57, 0.38), Color(0.76, 0.67, 0.47)],
	[Color(0.5, 0.36, 0.22), Color(0.72, 0.5, 0.28)],
]
const EARTH := Color(0.62, 0.52, 0.34)
const SHORE := Color(0.86, 0.75, 0.52)
const POOL := Color(0.19, 0.3, 0.3)  ## the ground under a lake

static var _cache := {}  ## "frequency:terrain:paint:crash" -> mesh, for going back to a level

## Planet.Terrain -> its layer of Grain.GROUND; 4 is earth, which is what is left.
const LAYER := [0, 1, 2, 3, 4, 2, 2, 4, 4]

## A crash site: how much each ring of tiles round it is lifted. The floor is
## wide enough for the first houses, the third ring is the wall.
const CRASH := [-0.066, -0.06, -0.022, 0.046, 0.012]

var planet: Planet
var crash := -1  ## the tile a ship fell on, -1 for none
var _paint: Array
var _pool: Color
var _rings := {}  ## tile -> steps from the crash, only near it
var _lift := PackedFloat32Array()  ## tile -> what the crash did to it
var _around: Array[PackedInt32Array] = []  ## tile -> first index of each triangle at it


## `paint` holds a dark and a light colour per terrain, `pool` what glows in
## the lakes; the Rauscher's planet has its own.
func _init(p: Planet, paint: Array = PAINT, pool := POOL, crash_tile := -1) -> void:
	planet = p
	crash = crash_tile
	_dig()
	_paint = paint
	_pool = pool
	for t in p.tile_count():
		_around.append(PackedInt32Array())
	for i in p.triangles.size():
		_around[p.triangles[i]].append(i - i % 3)
	var key := "%d:%d:%s:%d" % [p.frequency, hash([p.terrain, p.fertile]), pool.to_html(), crash]
	if not _cache.has(key):
		_cache[key] = _build()
	mesh = _cache[key]
	material_override = Materials.shaded("ground")
	if pool == POOL:
		add_child(Lakes.new(self))
		add_child(Mountains.new(self))


## Distance of the surface from the planet's middle in direction `dir`;
## `tile` is the tile there. `whole` is the ground before the crash.
func height_at(dir: Vector3, tile: int, whole := false) -> float:
	var bed := bed_at(dir, tile, whole)
	return maxf(bed, Lakes.LEVEL + 0.001) if planet.frozen.has(tile) else bed


## The same below the ice of a frozen lake.
func bed_at(dir: Vector3, tile: int, whole := false) -> float:
	for first in _around[tile]:
		var a := planet.centers[planet.triangles[first]]
		var b := planet.centers[planet.triangles[first + 1]]
		var c := planet.centers[planet.triangles[first + 2]]
		var w := Vector3(b.cross(c).dot(dir), c.cross(a).dot(dir), a.cross(b).dot(dir))
		w /= w.x + w.y + w.z
		if minf(w.x, minf(w.y, w.z)) > -0.001:
			w = _weights(dir, w.clamp(Vector3.ZERO, Vector3.ONE), first)
			return 1.0 + _height(dir, w, first) + (0.0 if whole else _dug(dir, w, first))
	return 1.0 + HEIGHT[planet.terrain[tile]] + (0.0 if whole else _lift[tile])


## How many steps `tile` is from the crash, 99 if it is out of reach.
func ring_of(tile: int) -> int:
	return _rings.get(tile, 99)


func _dig() -> void:
	_lift.resize(planet.tile_count())
	if crash < 0:
		return
	for ring in range(CRASH.size() - 1, -1, -1):
		for t in planet.tiles_within(crash, ring):
			_rings[t] = ring
			# A lake at the wall keeps its level.
			_lift[t] = CRASH[ring] if planet.terrain[t] != Planet.Terrain.LAKE else 0.0


func _dug(dir: Vector3, w: Vector3, first: int) -> float:
	var lift := 0.0
	for k in 3:
		lift += _lift[planet.triangles[first + k]] * w[k]
	if lift == 0.0:
		return 0.0
	# The wall is torn, higher here and lower there.
	return lift * (1.0 + (noise(dir * 11.0 + Vector3.ONE * 3.0) - 0.5) * smoothstep(0.0, 0.04, lift) * 0.9)


## Burnt ground: 1 on the floor of the crater, rays of ash over its wall.
func _scorch(dir: Vector3) -> float:
	if crash < 0:
		return 0.0
	var up := planet.centers[crash]
	var a := up.angle_to(dir)
	var side := (dir - up * dir.dot(up)).normalized()
	var ray := smoothstep(0.42, 0.75, noise(side * 5.5 + up * 9.0))
	return clampf(1.0 - smoothstep(0.3 + 0.2 * ray, 0.46 + 0.42 * ray, a), 0.0, 1.0)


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


func _color(dir: Vector3, w: Vector3, first: int, h: float, cover: PackedFloat32Array) -> Color:
	var kinds := [0.0, 0.0, 0.0, 0.0, 0.0]
	var col := Color(0, 0, 0, 0)
	var crater := 0.0
	var patch := smoothstep(0.25, 0.75, noise(dir * 5.0 + Vector3.ONE * 7.0) * 0.7 + noise(dir * 19.0) * 0.3)
	for k in 3:
		var kind := planet.terrain[planet.triangles[first + k]]
		col += (_paint[kind][0] as Color).lerp(_paint[kind][1], patch) * w[k]
		kinds[LAYER[kind]] += w[k]
		if kind == Planet.Terrain.LAKE or kind == Planet.Terrain.FORD:
			crater += w[k]
	# Bare patches in the green, as if herds had passed.
	# A valley floor is a deeper, richer green.
	var valley := 0.0
	for k in 3:
		valley += float(planet.fertile.has(planet.triangles[first + k])) * w[k]
	col = col.lerp(Color(0.24, 0.6, 0.2), valley * 0.45)
	var own := _pool == POOL
	var bare := noise(dir * 8.0 + Vector3.ONE * 31.0) * 0.65 + noise(dir * 24.0) * 0.35
	bare = smoothstep(0.6, 0.74, bare) if own else 0.0
	col = col.lerp(EARTH, 0.6 * bare * (1.0 - clampf(absf(h) * 40.0, 0.0, 1.0)))
	var left := 1.0 - 0.85 * bare
	if own:
		left *= 1.0 - smoothstep(0.03, 0.16, crater + 0.1 * (noise(dir * 33.0) - 0.5))
	for i in 4:
		cover.append(kinds[i] * left)
	if own:
		# Sand that gets darker the deeper it lies; Lakes draws the water.
		var ragged := crater + 0.1 * (noise(dir * 33.0) - 0.5)
		col = col.lerp(SHORE, 0.95 * smoothstep(0.03, 0.16, ragged))
		col = col.darkened(0.24 * smoothstep(-0.005, -0.0105, h) * float(crater > 0.05))
		col = col.lerp(_pool, 0.8 * smoothstep(-0.013, -0.034, h))
		col.a = 1.0
		return col
	var shore := smoothstep(0.12, 0.45, crater) * (1.0 - smoothstep(0.45, 0.8, crater))
	col = col.lerp(_paint[4][0], 0.8 * shore)
	var wet := smoothstep(-0.026, -0.0315, h)
	col = col.lerp(_pool, wet)
	col.a = 1.0 - wet * 0.8
	return col


func _build() -> ArrayMesh:
	var index := {}
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var cover := PackedFloat32Array()  # four per point, see ground.gdshader
	var marks := PackedVector2Array()  # what the crash did: lift, burnt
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
					var mark := Vector2(_dug(dir, w, first), _scorch(dir))
					points.append(dir * (1.0 + h + mark.x))
					colors.append(_color(dir, w, first, h, cover))
					marks.append(mark)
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
	arrays[Mesh.ARRAY_CUSTOM0] = cover
	if crash >= 0:
		arrays[Mesh.ARRAY_TEX_UV2] = marks
	arrays[Mesh.ARRAY_INDEX] = ids
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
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


## Smooth noise, 0..1 (the slim engine has no noise module). Written out in one
## piece: building a planet asks for it some hundred thousand times, and calls
## are what GDScript is slow at.
static func noise(p: Vector3) -> float:
	var x := floori(p.x)
	var y := floori(p.y)
	var z := floori(p.z)
	var fx := p.x - x
	var fy := p.y - y
	var fz := p.z - z
	fx *= fx * (3.0 - 2.0 * fx)
	fy *= fy * (3.0 - 2.0 * fy)
	fz *= fz * (3.0 - 2.0 * fz)
	# The dice of the eight corners.
	var a := (x * 374761393 + y * 668265263 + z * 1440662683) & 0x7fffffff
	var b := (a + 374761393) & 0x7fffffff
	var c := (a + 668265263) & 0x7fffffff
	var d := (b + 668265263) & 0x7fffffff
	var e := (a + 1440662683) & 0x7fffffff
	var f := (b + 1440662683) & 0x7fffffff
	var g := (c + 1440662683) & 0x7fffffff
	var h := (d + 1440662683) & 0x7fffffff
	a = ((a ^ (a >> 13)) * 1274126177) & 0x7fffffff
	b = ((b ^ (b >> 13)) * 1274126177) & 0x7fffffff
	c = ((c ^ (c >> 13)) * 1274126177) & 0x7fffffff
	d = ((d ^ (d >> 13)) * 1274126177) & 0x7fffffff
	e = ((e ^ (e >> 13)) * 1274126177) & 0x7fffffff
	f = ((f ^ (f >> 13)) * 1274126177) & 0x7fffffff
	g = ((g ^ (g >> 13)) * 1274126177) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	var near := (((a ^ (a >> 16)) & 0xffff) * (1.0 - fx) + ((b ^ (b >> 16)) & 0xffff) * fx) * (1.0 - fy) \
			+ (((c ^ (c >> 16)) & 0xffff) * (1.0 - fx) + ((d ^ (d >> 16)) & 0xffff) * fx) * fy
	var far := (((e ^ (e >> 16)) & 0xffff) * (1.0 - fx) + ((f ^ (f >> 16)) & 0xffff) * fx) * (1.0 - fy) \
			+ (((g ^ (g >> 16)) & 0xffff) * (1.0 - fx) + ((h ^ (h >> 16)) & 0xffff) * fx) * fy
	return (near * (1.0 - fz) + far * fz) / 65535.0
