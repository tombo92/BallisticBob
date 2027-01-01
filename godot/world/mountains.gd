class_name Mountains
extends MeshInstance3D
## The peaks that stand on PEAK tiles: jagged summits with their shoulders,
## and a saddle to every neighbouring peak, so that a row of tiles reads as
## one range. The level's theme says what they are made of.

const SIDES := 11
const BANDS := [0.0, 0.3, 0.58, 0.74, 1.0]  ## heights of the rings, as shares
const WIDTHS := [1.0, 0.66, 0.34, 0.19, 0.0]
## Colour of each band from the foot up.
const LOOKS := {
	"alpine": [Color(0.34, 0.31, 0.3), Color(0.48, 0.45, 0.45), Color(0.6, 0.57, 0.56), Color(1.0, 1.0, 1.0)],
	"crystal": [Color(0.24, 0.19, 0.36), Color(0.34, 0.27, 0.52), Color(0.46, 0.38, 0.68), Color(0.6, 0.95, 1.0)],
	"ink": [Color(0.15, 0.18, 0.22), Color(0.24, 0.3, 0.33), Color(0.36, 0.45, 0.45), Color(0.62, 0.8, 0.7)],
	"ice": [Color(0.4, 0.46, 0.58), Color(0.6, 0.7, 0.84), Color(0.8, 0.89, 0.98), Color(1.0, 1.0, 1.0)],
}


func _init(ground: PlanetGround) -> void:
	var planet := ground.planet
	var s := Sculpt.new()
	var look: Array = LOOKS.get(planet.theme, LOOKS["alpine"])
	for t in planet.tile_count():
		if planet.terrain[t] != Planet.Terrain.PEAK:
			continue
		var up := planet.centers[t]
		var side := Flora.tangent(up)
		var high := 0.16 + 0.11 * PlanetGround.noise(up * 9.0)
		_peak(s, ground, t, up, 0.105, high, look, t)
		for i in 3:
			var turn := i * TAU / 3.0 + t
			var dir := (up + side.rotated(up, turn) * 0.065).normalized()
			_peak(s, ground, t, dir, 0.062, high * (0.42 + 0.12 * i), look, t * 7 + i)
		for n in planet.neighbours[t]:
			if n > t and planet.terrain[n] == Planet.Terrain.PEAK:
				_peak(s, ground, t, (up + planet.centers[n]).normalized(), 0.09, high * 0.62, look, t + n)
	mesh = s.done()
	material_override = Materials.shaded("solid")


static func _peak(s: Sculpt, ground: PlanetGround, tile: int, dir: Vector3, wide: float, high: float,
		look: Array, own: int) -> void:
	var side := Flora.tangent(dir)
	var front := side.cross(dir).normalized()
	var foot := dir * (ground.height_at(dir, tile) - 0.012)
	var rings := []
	for k in BANDS.size():
		var ring := PackedVector3Array()
		for i in SIDES:
			var a := TAU * i / SIDES + own
			# Ridges and gullies: every corner sticks out its own way.
			var jag := 0.68 + 0.64 * PlanetGround.noise(Vector3(i * 1.7, own * 0.31, k * 0.9))
			var lift := (PlanetGround.noise(Vector3(own * 0.7, i * 2.3, k * 1.9)) - 0.5) * 0.16 * high
			var out: Vector3 = (side * cos(a) + front * sin(a)) * wide * WIDTHS[k] * jag
			ring.append(foot + out + dir * (BANDS[k] * high + (lift if k > 0 and k < BANDS.size() - 1 else 0.0)))
		rings.append(ring)
	for k in BANDS.size() - 1:
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var ids := PackedInt32Array()
		for i in SIDES:
			var j := (i + 1) % SIDES
			for tri in [[rings[k][i], rings[k + 1][i], rings[k][j]], [rings[k][j], rings[k + 1][i], rings[k + 1][j]]]:
				var normal: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0])
				if normal.length_squared() < 1e-14:
					continue
				var middle: Vector3 = (tri[0] + tri[1] + tri[2]) / 3.0
				var axis := foot + dir * (middle - foot).dot(dir)
				var out := 1.0 if normal.dot(middle - axis) > 0.0 else -1.0
				# Clockwise from outside is the front.
				var order: Array = tri if out < 0.0 else [tri[0], tri[2], tri[1]]
				for p: Vector3 in order:
					ids.append(points.size())
					points.append(p)
					normals.append(normal.normalized() * out)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_INDEX] = ids
		var glow := 0.55 if k == BANDS.size() - 2 and look == LOOKS["crystal"] else 0.0
		s.use(look[k], glow).of(Grain.Kind.ROCK, 0.6 if k < 3 else 0.2)
		s._put(arrays, Transform3D.IDENTITY)
