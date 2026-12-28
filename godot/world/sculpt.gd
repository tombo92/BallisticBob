class_name Sculpt
extends RefCounted
## Builds one mesh out of many painted primitives. A house of forty parts is
## a single draw call this way, which is what lets a phone show a busy
## settlement. Paint goes into the vertex colours; `glow` (0..1) into their
## alpha, where solid.gdshader reads it.

const LEAFY := 10  ## from here on UV2.x is a layer of Grain.GREEN

const COVER := {Grain.Kind.PLASTER: 0.4, Grain.Kind.CLOTH: 0.7}

static var _kinds := {}  ## colour -> Grain.Kind
static var _cache := {}  ## primitive key -> its arrays

var paint := Color.WHITE
var glow := 0.0
var kind := Grain.Kind.PLASTER  ## what the paint is on
var cover := 0.5  ## how much of that one sees
var coat := {}  ## colour -> what is painted instead, see Style.COATS
var way := ""  ## the way of the village that builds, see world/ways.gd
var shade := 0.0  ## how much darker it gets towards the ground, as in a corner
var plain := Grain.Kind.PLASTER  ## what paint is on that says nothing by itself
var _base := Transform3D.IDENTITY
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _made_of := PackedVector2Array()  ## kind and cover, goes into UV2


func done() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_TEX_UV2] = _made_of
	if _points.is_empty():
		return ArrayMesh.new()
	# Corners that are alike are worked out only once by the graphics chip.
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.index()
	return tool.commit()


func use(color: Color, shine := 0.0) -> Sculpt:
	paint = coat.get(color, color)
	glow = shine
	if not _kinds.has(color):
		_kinds[color] = Grain.kind_of(color)
	return of(_kinds[color] if _kinds[color] != Grain.Kind.PLASTER else plain)


## What everything from here on is made of, if the paint does not say it.
func of(what: Grain.Kind, much := -1.0) -> Sculpt:
	kind = what
	cover = much if much >= 0.0 else COVER.get(what, 1.0)
	return self


## Everything after this is placed inside `frame`.
func inside(frame: Transform3D) -> Sculpt:
	_base = frame
	return self


## Adds a shape. `grain` is the axis along which wood would grow in it, `girth`
## the radius of a round one: its picture is wrapped instead of laid on six sides.
func _put(arrays: Array, xf: Transform3D, grain := 0, girth := 0.0) -> Sculpt:
	var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var full := _base * xf
	var long := xf.basis.get_scale()
	var repeat: float = 1.0 / Grain.SIZE[kind]
	var own := fposmod(xf.origin.dot(Vector3(3.7, 5.3, 7.1)), 1.0)  # no two planks alike
	var shift := Vector2(own, own)
	var round_it := maxf(1.0, roundf(TAU * girth * repeat)) / repeat / TAU  # the picture meets itself again
	# Whole arrays at once where it goes: a village is a hundred thousand corners.
	var at := full * vs
	var turned := Transform3D(full.basis.inverse().transposed(), Vector3.ZERO) * ns
	var here := Transform3D(Basis.from_scale(long), Vector3.ZERO) * vs
	var first := _points.size()
	var count := ids.size()
	_points.resize(first + count)
	_normals.resize(first + count)
	_uvs.resize(first + count)
	var fill := PackedColorArray()
	fill.resize(count)
	fill.fill(Color(paint, 1.0 - glow))
	_colors.append_array(fill)
	var made_of := PackedVector2Array()
	made_of.resize(count)
	made_of.fill(Vector2(kind, cover))
	_made_of.append_array(made_of)
	var shaded := shade > 0.0 and glow == 0.0
	var axes := Vector2i.ZERO
	var turn := 0.0
	for n in count:
		var i := ids[n]
		if n % 3 == 0:
			if girth > 0.0:
				turn = atan2(vs[i].z, vs[i].x)
			else:
				axes = _laid((ns[i] + ns[ids[n + 1]] + ns[ids[n + 2]]).abs().max_axis_index(), grain)
		if girth > 0.0:
			_uvs[first + n] = _wrapped(here[i], vs[i], turn, round_it) * repeat + shift
		else:
			var spot := here[i]
			_uvs[first + n] = Vector2(spot[axes.x], spot[axes.y]) * repeat + shift
		if shaded:
			_colors[first + n] = paint.darkened(shade * (1.0 - smoothstep(0.0, 0.4, at[i].y)))
		_normals[first + n] = turned[i].normalized()
		_points[first + n] = at[i]
	return self


## Round a rod, without a jump in a face: planks run along it, rows of stones
## and tiles go round it.
func _wrapped(here: Vector3, raw: Vector3, turn: float, girth: float) -> Vector2:
	var a := turn + angle_difference(turn, atan2(raw.z, raw.x)) if absf(raw.x) + absf(raw.z) > 1e-5 else turn
	var round_it := a * girth
	return Vector2(here.y, round_it) if kind == Grain.Kind.WOOD else Vector2(round_it, here.y)


## Which two axes the picture follows on that side of a box: planks along
## `grain`, rows level.
func _laid(side: int, grain: int) -> Vector2i:
	if kind != Grain.Kind.WOOD:
		if side == 1:
			return Vector2i(grain, 2 - grain) if grain != 1 else Vector2i(0, 2)
		return Vector2i(2 - side, 1)
	if side == grain:
		return Vector2i((grain + 1) % 3, (grain + 2) % 3)
	return Vector2i(grain, 3 - grain - side)


static func _at(at: Vector3, turn: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), at)


## A box with rounded edges, `at` its middle.
func box(at: Vector3, size: Vector3, turn := Vector3.ZERO, bevel := 0.12) -> Sculpt:
	var r := minf(bevel, minf(size.x, minf(size.y, size.z)) * 0.45)
	var key := "b%s%.3f" % [size, r]
	if not _cache.has(key):
		_cache[key] = _rounded_box(size / 2.0, r)
	return _put(_cache[key], _at(at, turn), _grain_of(size))


## Wood grows along the longest side, stones and tiles lie level.
func _grain_of(size: Vector3) -> int:
	if kind == Grain.Kind.WOOD or kind == Grain.Kind.BARK:
		return size.max_axis_index()
	return 0 if size.x >= size.z else 2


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
	return _put(_cache[key], Transform3D(Basis(x * r0, up, x.cross(y) * r0), (from + to) / 2.0), 1, maxf(r0, top))


## A turned shape: `profile` lists (radius, height) from bottom to top.
func lathe(at: Vector3, profile: Array, sides := 14) -> Sculpt:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var ids := PackedInt32Array()
	var wide := 0.001
	for i in profile.size():
		var here: Vector2 = profile[i]
		wide = maxf(wide, here.x)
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
	return _put(arrays, Transform3D(Basis.IDENTITY, at), 1, wide)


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


## A picture of Grain.GREEN with holes in it, standing on `at`: `up` is how high
## and `side` half as wide as it is. It is lit as part of a crown that bulges
## towards `out`, not like a sheet of paper.
func card(at: Vector3, side: Vector3, up: Vector3, picture: String, out: Vector3) -> Sculpt:
	var made_of := Vector2(LEAFY + Grain.GREEN.find(picture), 1.0)
	var swell := side.normalized() * 0.5
	for corner in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
		_made_of.append(made_of)
		_colors.append(Color(paint * lerpf(1.0 - shade, 1.0, corner.y), 1.0 - glow))
		_uvs.append(Vector2(corner.x * 0.5 + 0.5, 1.0 - corner.y))
		_normals.append((out + swell * corner.x + up.normalized() * (corner.y - 0.4) * 0.6).normalized())
		_points.append(_base * (at + side * corner.x + up * corner.y))
	return self


## A weathered rock: a ball cut by planes and worn by noise, flat on its foot.
func rock(at: Vector3, size: Vector3, seed_value: int, fine := 9) -> Sculpt:
	var cuts := []
	for i in 11:
		var a := i * 2.4 + seed_value
		var y := 1.0 - 2.0 * fposmod(sin(i * 12.99 + seed_value * 7.23) * 437.5, 1.0) * 0.8
		var r := sqrt(maxf(0.0, 1.0 - y * y))
		cuts.append([Vector3(cos(a) * r, y, sin(a) * r), 0.62 + 0.3 * fposmod(sin(i * 78.2 + seed_value) * 437.5, 1.0)])
	var points := []
	var rows := maxi(4, fine * 2 / 3)
	for row in rows + 1:
		var line := []
		var lean := PI * row / rows
		for k in fine + 1:
			var a := TAU * (k % fine) / fine + 0.3 * (row % 2)
			var d := Vector3(sin(lean) * cos(a), cos(lean), sin(lean) * sin(a))
			var far := 1.0
			for cut in cuts:
				var ahead: float = d.dot(cut[0])
				if ahead > 0.05:
					far = minf(far, cut[1] / ahead)
			far *= 0.93 + 0.14 * PlanetGround.noise(d * 3.1 + Vector3.ONE * seed_value)
			line.append(d * far)
		points.append(line)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var ids := PackedInt32Array()
	for row in rows:
		for k in fine:
			for tri in [[points[row][k], points[row + 1][k], points[row][k + 1]],
					[points[row][k + 1], points[row + 1][k], points[row + 1][k + 1]]]:
				var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0])
				if n.length_squared() < 1e-10:
					continue
				n = n.normalized()
				for p: Vector3 in tri:
					ids.append(vs.size())
					vs.append(p)
					ns.append((n * 1.4 + p.normalized() * 0.6).normalized())  # edges, but worn ones
	arrays[Mesh.ARRAY_VERTEX] = vs
	arrays[Mesh.ARRAY_NORMAL] = ns
	arrays[Mesh.ARRAY_INDEX] = ids
	return of(Grain.Kind.ROCK)._put(arrays, Transform3D(Basis.from_scale(size), at))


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
