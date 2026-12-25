class_name Sculpt
extends RefCounted
## Builds one mesh out of many painted primitives. A house of forty parts is
## a single draw call this way, which is what lets a phone show a busy
## settlement. Paint goes into the vertex colours; `glow` (0..1) into their
## alpha, where solid.gdshader reads it.

static var _cache := {}  ## primitive key -> its arrays

var paint := Color.WHITE
var glow := 0.0
var coat := {}  ## colour -> what is painted instead, see Style.COATS
var way := ""  ## the way of the village that builds, see world/ways.gd
var shade := 0.0  ## how much darker it gets towards the ground, as in a corner
var _st := SurfaceTool.new()
var _base := Transform3D.IDENTITY


func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func done() -> ArrayMesh:
	return _st.commit()


func use(color: Color, shine := 0.0) -> Sculpt:
	paint = coat.get(color, color)
	glow = shine
	return self


## Everything after this is placed inside `frame`.
func inside(frame: Transform3D) -> Sculpt:
	_base = frame
	return self


func _put(arrays: Array, xf: Transform3D) -> Sculpt:
	var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var full := _base * xf
	var normals := full.basis.inverse().transposed()
	_st.set_color(Color(paint, 1.0 - glow))
	for i in ids:
		var at := full * vs[i]
		if shade > 0.0 and glow == 0.0:
			_st.set_color(paint.darkened(shade * (1.0 - smoothstep(0.0, 0.4, at.y))))
		_st.set_normal((normals * ns[i]).normalized())
		_st.add_vertex(at)
	return self


static func _at(at: Vector3, turn: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), at)


## A box with rounded edges, `at` its middle.
func box(at: Vector3, size: Vector3, turn := Vector3.ZERO, bevel := 0.12) -> Sculpt:
	var r := minf(bevel, minf(size.x, minf(size.y, size.z)) * 0.45)
	var key := "b%s%.3f" % [size, r]
	if not _cache.has(key):
		_cache[key] = _rounded_box(size / 2.0, r)
	return _put(_cache[key], _at(at, turn))


static func _rounded_box(half: Vector3, r: float) -> Array:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var ids := PackedInt32Array()
	for axis in 3:
		for side in [-1.0, 1.0]:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			var first := vs.size()
			for i in 4:
				for j in 4:
					var p := Vector3.ZERO
					p[axis] = half[axis] * side
					p[u] = [-half[u], -half[u] + r, half[u] - r, half[u]][i]
					p[v] = [-half[v], -half[v] + r, half[v] - r, half[v]][j]
					var core := p.clamp(-half + Vector3.ONE * r, half - Vector3.ONE * r)
					var n := (p - core).normalized()
					vs.append(core + n * r)
					ns.append(n)
			for i in 3:
				for j in 3:
					var a := first + i * 4 + j
					var quad := [a, a + 1, a + 4, a + 1, a + 5, a + 4]
					if side < 0.0:
						quad.reverse()
					ids.append_array(PackedInt32Array(quad))
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = vs
	out[Mesh.ARRAY_NORMAL] = ns
	out[Mesh.ARRAY_INDEX] = ids
	return out


## An ellipsoid.
func ball(at: Vector3, size: Vector3, turn := Vector3.ZERO, fine := 12) -> Sculpt:
	var key := "s%d" % fine
	if not _cache.has(key):
		var m := SphereMesh.new()
		m.radius = 1.0
		m.height = 2.0
		m.radial_segments = fine
		m.rings = maxi(3, fine / 2)
		_cache[key] = m.get_mesh_arrays()
	return _put(_cache[key], Transform3D(Basis.from_euler(turn) * Basis.from_scale(size), at))


## A rod or cone from `from` to `to`.
func rod(from: Vector3, to: Vector3, r0: float, r1 := -1.0, sides := 8) -> Sculpt:
	var top := r0 if r1 < 0.0 else r1
	var key := "c%.2f:%d" % [top / maxf(r0, 0.0001), sides]
	if not _cache.has(key):
		var m := CylinderMesh.new()
		m.bottom_radius = 1.0
		m.top_radius = top / maxf(r0, 0.0001)
		m.height = 1.0
		m.radial_segments = sides
		m.rings = 0
		_cache[key] = m.get_mesh_arrays()
	var up := to - from
	var y := up.normalized()
	var x := (Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD).cross(y).normalized()
	return _put(_cache[key], Transform3D(Basis(x * r0, up, x.cross(y) * r0), (from + to) / 2.0))


## A turned shape: `profile` lists (radius, height) from bottom to top.
func lathe(at: Vector3, profile: Array, sides := 14) -> Sculpt:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var ids := PackedInt32Array()
	for i in profile.size():
		var here: Vector2 = profile[i]
		var before: Vector2 = profile[maxi(i - 1, 0)]
		var after: Vector2 = profile[mini(i + 1, profile.size() - 1)]
		var along := after - before
		var out := Vector2(along.y, -along.x).normalized()
		for s in sides + 1:
			var a := TAU * s / sides
			vs.append(Vector3(cos(a) * here.x, here.y, sin(a) * here.x))
			ns.append(Vector3(cos(a) * out.x, out.y, sin(a) * out.x))
	for i in profile.size() - 1:
		for s in sides:
			var a := i * (sides + 1) + s
			var b := a + sides + 1
			ids.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vs
	arrays[Mesh.ARRAY_NORMAL] = ns
	arrays[Mesh.ARRAY_INDEX] = ids
	return _put(arrays, Transform3D(Basis.IDENTITY, at))


## A flat-sided stone with `sides` corners, a little irregular by `seed_value`.
func stone(at: Vector3, size: Vector3, seed_value: int) -> Sculpt:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 6
	m.rings = 3
	var a := m.get_mesh_arrays()
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var flat := PackedVector3Array()
	var ns := PackedVector3Array()
	var order := PackedInt32Array()
	for i in range(0, ids.size(), 3):
		var tri := []
		for k in 3:
			var p := vs[ids[i + k]]
			var q := Vector3i((p * 100.0).round())
			var bump := fposmod(sin(float(q.x * 12 + q.y * 78 + q.z * 37 + seed_value * 91)) * 4375.5, 1.0)
			tri.append(p * (0.78 + 0.4 * bump) * size)
		var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0])
		if n.length_squared() < 1e-12:
			continue
		for k in 3:
			order.append(flat.size())
			flat.append(tri[k])
			ns.append(n.normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = flat
	arrays[Mesh.ARRAY_NORMAL] = ns
	arrays[Mesh.ARRAY_INDEX] = order
	return _put(arrays, Transform3D(Basis.IDENTITY, at))


## A leaf or petal: one thin triangle from `from` to `to`, seen from both sides.
func leaf(from: Vector3, to: Vector3, wide: float, flat := false) -> Sculpt:
	var along := (to - from).normalized()
	var side := along.cross(Vector3.UP if flat or absf(along.y) < 0.8 else Vector3.BACK).normalized() * wide / 2.0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	# Lit from above on both sides, or half of the grass would be black.
	var up := (Vector3.UP * 2.0 + side.cross(along)).normalized()
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([from - side, from + side, to])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([up, up, up])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 1])
	return _put(arrays, Transform3D.IDENTITY)


## A leaf on something with a dark outline: too thin to have one itself.
func frond(from: Vector3, to: Vector3, wide: float) -> Sculpt:
	var before := glow
	glow = maxf(glow, 0.25)
	leaf(from, to, wide)
	glow = before
	return self


## A flat round spot lying on a surface that faces `out`.
func dot(at: Vector3, out: Vector3, radius: float) -> Sculpt:
	var side := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var ids := PackedInt32Array()
	for i in 6:
		points.append(side.rotated(out, TAU * i / 6.0) * radius)
		normals.append(out)
		if i > 1:
			ids.append_array(PackedInt32Array([0, i, i - 1]))
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = ids
	return _put(arrays, Transform3D(Basis.IDENTITY, at))


## A gable roof standing on `at`: ridge along x, with rows of shingles.
func roof(at: Vector3, size: Vector3, dark: Color, rows := 4) -> Sculpt:
	dark = coat.get(dark, dark)
	var light := paint
	var slope := atan2(size.y, size.z / 2.0)
	var length := Vector2(size.y, size.z / 2.0).length()
	for side in [-1.0, 1.0]:
		for i in rows:
			paint = light if i % 2 == 0 else light.lerp(dark, 0.45)
			var k := (i + 0.5) / rows
			var mid := Vector3(0, size.y * k, side * size.z / 2.0 * (1.0 - k))
			var lift := Vector3(0, cos(slope), side * sin(slope)) * 0.03 * (rows - i)
			box(at + mid + lift, Vector3(size.x, 0.09, length / rows * 1.25), Vector3(side * slope, 0, 0), 0.04)
	paint = dark
	rod(at + Vector3(-size.x / 2.0, size.y + 0.05, 0), at + Vector3(size.x / 2.0, size.y + 0.05, 0), 0.08)
	paint = light
	return self


## A flat plate: a convex outline in the xy plane of `turn`, `thick` along z.
func plate(outline: Array, thick: float, frame := Transform3D.IDENTITY) -> Sculpt:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var ids := PackedInt32Array()
	var count := outline.size()
	var area := 0.0
	for i in count:
		area += (outline[i] as Vector2).cross(outline[(i + 1) % count])
	for side in [1.0, -1.0]:
		var first := vs.size()
		for p: Vector2 in outline:
			vs.append(Vector3(p.x, p.y, side * thick / 2.0))
			ns.append(Vector3(0, 0, side))
		for i in range(1, count - 1):
			var tri := [first, first + i + 1, first + i]
			if (side > 0.0) != (area > 0.0):
				tri = [first, first + i, first + i + 1]
			ids.append_array(PackedInt32Array(tri))
	for i in count:
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % count]
		var out := Vector2(b.y - a.y, a.x - b.x).normalized() * signf(area)
		var first := vs.size()
		for p in [a, b]:
			for side in [1.0, -1.0]:
				vs.append(Vector3(p.x, p.y, side * thick / 2.0))
				ns.append(Vector3(out.x, out.y, 0))
		var quad := [first, first + 2, first + 1, first + 1, first + 2, first + 3]
		if area < 0.0:
			quad.reverse()
		ids.append_array(PackedInt32Array(quad))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vs
	arrays[Mesh.ARRAY_NORMAL] = ns
	arrays[Mesh.ARRAY_INDEX] = ids
	return _put(arrays, frame)


## A ring of `count` small balls round the y axis: rivets, lamps.
func beads(high: float, radius: float, count: int, size: float) -> Sculpt:
	for i in count:
		var a := TAU * i / count
		ball(Vector3(cos(a) * radius, high, sin(a) * radius), Vector3.ONE * size, Vector3.ZERO, 6)
	return self
