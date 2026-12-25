class_name Plants
extends RefCounted
## What grows on the planet, as meshes for Flora. Same scale as Houses: one
## unit is a tenth of the planet's radius. Kept to few triangles, because
## hundreds of them stand around.

static var _meshes := {}


static func mesh(name: String) -> ArrayMesh:
	if _meshes.has(name):
		return _meshes[name]
	var s := Sculpt.new()
	match name:
		"mushroom0", "mushroom1", "mushroom2":
			_mushroom(s, Paint.CAPS[int(name.right(1))])
		"tuft":
			_grass(s, Color(0.5, 0.68, 0.24), 0.2, 3)
			s.use(Color(0.62, 0.72, 0.3)).card(Vector3(0.12, 0, 0.09), Vector3(0.08, 0, 0.05), Vector3(0, 0.14, 0),
				"blades", Vector3.UP)
			s.card(Vector3(-0.1, 0, 0.1), Vector3(0.05, 0, -0.08), Vector3(0, 0.16, 0), "blades", Vector3.UP)
		"meadow":
			# Tall grass gone to seed.
			_grass(s, Color(0.68, 0.7, 0.34), 0.3, 3)
			for i in 5:
				var tip := Vector3(cos(i * 2.4) * 0.1, 0.3 + 0.03 * (i % 3), sin(i * 2.4) * 0.1)
				s.use(Color(0.8, 0.72, 0.42)).leaf(tip * Vector3(0.5, 0.6, 0.5), tip, 0.008)
				s.leaf(tip - Vector3(0, 0.03, 0), tip + Vector3(0, 0.04, 0), 0.03)
		"fern":
			for i in 7:
				var out := Vector3(cos(i * 0.9), 0, sin(i * 0.9))
				s.use(Color(0.4, 0.6, 0.24).lightened(0.05 * (i % 3)))
				s.card(out * 0.02, out.rotated(Vector3.UP, PI / 2.0) * 0.09, out * 0.2 + Vector3(0,
					0.17 + 0.03 * (i % 2), 0), "fern", Vector3.UP)
		"flower0", "flower1", "flower2":
			_flower(s, [Color(1.0, 0.95, 0.85), Color(1.0, 0.62, 0.72), Color(0.72, 0.66, 1.0)][int(name.right(1))])
		"bush":
			_crown(s, Vector3(0, 0.12, 0), Vector3(0.19, 0.14, 0.18), Color(0.42, 0.58, 0.22), 15, 0.13)
			for i in 9:
				var out := Vector3(cos(i * 2.4), 0.25 + 0.12 * (i % 5), sin(i * 2.4)).normalized()
				s.use(Paint.RED).dot(Vector3(0, 0.12, 0) + out * Vector3(0.215, 0.175, 0.205), out, 0.018)
		"boulder0":
			s.use(Color(0.66, 0.61, 0.6)).rock(Vector3(0, 0.12, 0), Vector3(0.33, 0.34, 0.28), 3, 12)
			s.use(Color(0.58, 0.54, 0.55)).rock(Vector3(0.27, 0.05, 0.13), Vector3(0.17, 0.14, 0.15), 5)
			s.use(Color(0.7, 0.65, 0.62)).rock(Vector3(-0.22, 0.02, 0.2), Vector3(0.1, 0.08, 0.09), 8, 7)
		"boulder1":
			s.use(Color(0.7, 0.64, 0.61)).rock(Vector3(0, 0.2, 0), Vector3(0.25, 0.5, 0.23), 11, 12)
			s.use(Color(0.62, 0.57, 0.57)).rock(Vector3(-0.2, 0.1, 0.06), Vector3(0.18, 0.29, 0.17), 12, 10)
			s.use(Color(0.66, 0.61, 0.6)).rock(Vector3(0.19, 0.04, 0.16), Vector3(0.14, 0.14, 0.13), 13)
		"crystal":
			s.use(Color(0.55, 0.5, 0.58)).rock(Vector3(0, 0.03, 0), Vector3(0.2, 0.1, 0.18), 21)
			_shards(s, Color(0.72, 0.5, 1.0), 0.6)
		"glow_rock":
			s.use(Color(0.42, 0.46, 0.46)).rock(Vector3(0, 0.05, 0), Vector3(0.26, 0.2, 0.22), 23)
			s.use(Color(0.5, 0.54, 0.5)).rock(Vector3(0.17, 0.03, 0.08), Vector3(0.13, 0.13, 0.12), 9)
			_shards(s, Foundry.RAYS, 0.9)
		"ice":
			_shards(s, Color(0.68, 0.9, 1.0), 0.25)
			s.use(Color(0.8, 0.88, 0.96)).of(Grain.Kind.PLASTER, 0.4).ball(Vector3.ZERO, Vector3(0.26, 0.07, 0.22),
				Vector3.ZERO, 14)
		"fir":
			_fir(s, Color(0.36, 0.56, 0.5), 0.62, true)
		"pine":
			_fir(s, Color(0.3, 0.47, 0.22), 1.2, false)
		"oak":
			s.use(Color(0.5, 0.37, 0.27)).of(Grain.Kind.BARK)
			s.lathe(Vector3(0, -0.02, 0), [Vector2(0.1, 0.0), Vector2(0.055, 0.1), Vector2(0.045, 0.34), Vector2(0.03, 0.55)], 7)
			for i in 3:
				var out := Vector3(cos(i * 2.1 + 0.4), 0, sin(i * 2.1 + 0.4))
				s.rod(Vector3(0, 0.3 + 0.05 * i, 0), out * 0.2 + Vector3(0, 0.52 + 0.05 * i, 0), 0.026, 0.012, 5)
			_crown(s, Vector3(0, 0.72, 0), Vector3(0.3, 0.24, 0.3), Color(0.44, 0.6, 0.2), 26, 0.17)
			_crown(s, Vector3(0.2, 0.57, 0.1), Vector3(0.18, 0.13, 0.18), Color(0.38, 0.54, 0.19), 11, 0.15)
			_crown(s, Vector3(-0.2, 0.56, -0.05), Vector3(0.18, 0.14, 0.18), Color(0.48, 0.62, 0.23), 11, 0.15)
		"cane":
			for i in 6:
				var a := i * 2.4
				var foot := Vector3(cos(a), 0, sin(a)) * (0.03 + 0.012 * i)
				var tip := foot * 1.7 + Vector3(0, 0.3 + 0.06 * (i % 3), 0)
				s.use(Color(0.4, 0.6, 0.27).lightened(0.05 * i)).leaf(foot, tip, 0.045)
				if i % 2 == 0:
					s.use(Color(0.5, 0.62, 0.3)).rod(foot, tip * Vector3(0.9, 1.1, 0.9), 0.008, 0.006, 3)
					s.use(Color(0.42, 0.25, 0.13)).rod(tip * Vector3(0.9, 0.95, 0.9), tip * Vector3(0.9, 1.2, 0.9), 0.021, 0.018, 5)
		"pebble":
			s.use(Color(0.66, 0.62, 0.6)).stone(Vector3(0, 0.01, 0), Vector3(0.09, 0.05, 0.07), 3)
			s.use(Color(0.78, 0.72, 0.66)).stone(Vector3(0.1, 0.005, 0.05), Vector3(0.05, 0.035, 0.05), 5)
			s.use(Color(0.54, 0.52, 0.56)).stone(Vector3(-0.07, 0.005, 0.08), Vector3(0.045, 0.03, 0.04), 8)
		"lily":
			for pad in [[Vector3.ZERO, 0.12], [Vector3(0.2, 0, 0.07), 0.085], [Vector3(-0.1, 0, 0.19), 0.1]]:
				s.use(Color(0.3, 0.56, 0.25).lightened(pad[1])).rod(pad[0], pad[0] + Vector3(0, 0.012, 0), pad[1], pad[1] * 0.94, 9)
			for ring in [[7, 0.085, 0.035, Color(1.0, 0.72, 0.85)], [5, 0.055, 0.07, Color(1.0, 0.9, 0.95)]]:
				for i in ring[0]:
					var a: float = TAU * i / ring[0]
					var out := Vector3(cos(a) * ring[1], ring[2] + 0.02, sin(a) * ring[1])
					s.use(ring[3]).leaf(Vector3(0, 0.02, 0) + out * 0.2, out, 0.05, true)
			s.use(Paint.GOLD).ball(Vector3(0, 0.045, 0), Vector3(0.02, 0.025, 0.02), Vector3.ZERO, 5)
		"fish":
			s.use(Color(1.0, 0.56, 0.2)).ball(Vector3.ZERO, Vector3(0.3, 0.42, 0.9), Vector3.ZERO, 9)
			s.use(Color(1.0, 0.93, 0.82)).ball(Vector3(0, -0.12, 0.1), Vector3(0.24, 0.33, 0.7), Vector3.ZERO, 8)
			s.use(Color(1.0, 0.42, 0.16)).leaf(Vector3(0, 0, -0.7), Vector3(0, 0.55, -1.35), 0.35)
			s.leaf(Vector3(0, 0, -0.7), Vector3(0, -0.5, -1.35), 0.35)
			s.leaf(Vector3(0, 0.3, 0.1), Vector3(0, 0.75, -0.35), 0.5)
			for side in [-1.0, 1.0]:
				s.use(Paint.INK).ball(Vector3(side * 0.22, 0.12, 0.55), Vector3.ONE * 0.07, Vector3.ZERO, 5)
		"clod":
			s.use(Color(0.42, 0.29, 0.19)).stone(Vector3(0, 0.06, 0), Vector3(0.2, 0.18, 0.17), 4)
			s.use(Color(0.33, 0.22, 0.16)).stone(Vector3(0.17, 0.03, 0.08), Vector3(0.12, 0.1, 0.1), 9)
			s.use(Color(0.5, 0.36, 0.23)).stone(Vector3(-0.13, 0.03, 0.12), Vector3(0.1, 0.08, 0.09), 6)
		"scrap":
			var lean := Transform3D(Basis.from_euler(Vector3(-0.9, 0.4, 0.3)), Vector3(0, 0.1, 0))
			s.use(Paint.METAL.darkened(0.42)).plate([Vector2(-0.2, -0.16), Vector2(0.18, -0.2), Vector2(0.24, 0.08),
				Vector2(-0.05, 0.2)], 0.025, lean)
			s.use(Paint.RED.darkened(0.25)).plate([Vector2(-0.18, -0.13), Vector2(0.18, -0.17), Vector2(0.2, -0.08),
				Vector2(-0.16, -0.04)],
				0.032, lean)
			s.use(Paint.METAL_DARK).rod(Vector3(-0.22, 0.02, 0.14), Vector3(0.12, 0.09, 0.2), 0.022, 0.018, 6)
			s.use(Paint.INK).ball(Vector3(0.02, 0.0, 0.02), Vector3(0.26, 0.03, 0.22), Vector3.ZERO, 8)
		"pipe":
			s.use(Paint.METAL_DARK.darkened(0.2)).rod(Vector3(-0.2, 0.03, 0), Vector3(0.12, 0.13, 0.05), 0.045, 0.045, 9)
			s.use(Paint.INK).rod(Vector3(0.118, 0.129, 0.05), Vector3(0.126, 0.132, 0.051), 0.036, 0.036, 9)
			s.use(Paint.GOLD.darkened(0.2)).rod(Vector3(-0.06, 0.074, 0.02), Vector3(-0.02, 0.086, 0.028), 0.056, 0.056, 9)
			s.use(Color(0.42, 0.29, 0.19)).stone(Vector3(-0.18, 0.02, 0.02), Vector3(0.15, 0.1, 0.14), 8)
		"hatch":
			# Half buried: a round window frame and the blue of the nose.
			s.use(Paint.BLUE.darkened(0.2)).rod(Vector3(0, 0.08, 0), Vector3(0.02, 0.11, 0.03), 0.19, 0.19, 14)
			s.use(Paint.GOLD.darkened(0.15)).rod(Vector3(0.018, 0.11, 0.028), Vector3(0.028, 0.125, 0.04), 0.1, 0.1, 14)
			s.use(Paint.INK).rod(Vector3(0.026, 0.123, 0.038), Vector3(0.03, 0.129, 0.044), 0.075, 0.075, 14)
			s.use(Color(0.36, 0.25, 0.17)).stone(Vector3(-0.12, 0.03, -0.08), Vector3(0.2, 0.13, 0.18), 3)
		"ember":
			s.use(Color(0.2, 0.15, 0.16)).stone(Vector3(0, 0.04, 0), Vector3(0.17, 0.13, 0.15), 7)
			s.use(Color(1.0, 0.42, 0.12), 1.0).stone(Vector3(0.03, 0.05, 0.05), Vector3(0.09, 0.11, 0.09), 5)
			s.use(Color(0.16, 0.12, 0.13)).stone(Vector3(-0.12, 0.02, 0.09), Vector3(0.1, 0.08, 0.09), 3)
		"burnt":
			var bark := Color(0.17, 0.13, 0.14)
			s.use(bark).rod(Vector3(0, -0.03, 0), Vector3(0.06, 0.42, 0.02), 0.06, 0.035, 7)
			s.rod(Vector3(0.06, 0.4, 0.02), Vector3(0.05, 0.62, 0.05), 0.035, 0.004, 6)
			s.rod(Vector3(0.04, 0.25, 0.01), Vector3(0.22, 0.42, 0.05), 0.022, 0.005, 5)
			s.rod(Vector3(0.05, 0.33, 0.01), Vector3(-0.12, 0.5, -0.03), 0.02, 0.004, 5)
			s.use(Color(1.0, 0.4, 0.1), 0.9).ball(Vector3(0.05, 0.4, 0.045), Vector3(0.02, 0.04, 0.014), Vector3.ZERO, 6)
		"butterfly":
			for side in [-1.0, 1.0]:
				s.use(Color.WHITE).box(Vector3(side * 0.45, 0, 0.18), Vector3(0.7, 0.02, 0.6), Vector3(0, side * 0.5, 0), 0.0)
				s.box(Vector3(side * 0.35, 0, -0.35), Vector3(0.5, 0.02, 0.45), Vector3(0, -side * 0.4, 0), 0.0)
		"cloud":
			# Many soft puffs: a flat foot, heaps on top.
			for i in 26:
				var a := i * 2.4
				var far := sqrt((i + 0.5) / 26.0)
				var high := (1.0 - far) * 0.75 + 0.22 * fposmod(i * 0.618, 1.0)
				var size := 0.42 + 0.34 * (1.0 - far) + 0.16 * fposmod(i * 0.414, 1.0)
				s.use(Color.WHITE).ball(Vector3(cos(a) * far * 1.7, high, sin(a) * far * 0.85), Vector3(1.1, 0.85, 1.0) * size,
						Vector3.ZERO, 12)
	_meshes[name] = s.done()
	return _meshes[name]


## Crossed blades of grass, `high` units tall.
static func _grass(s: Sculpt, green: Color, high: float, count: int) -> void:
	for i in count:
		var side := Vector3(cos(PI * i / count), 0, sin(PI * i / count))
		s.use(green.lightened(0.06 * i))
		s.card(side.cross(Vector3.UP) * 0.02, side * high * 0.62, Vector3(0, high, 0), "blades", Vector3.UP)


## Bunches of leaves all over a ball; the lower ones lie in the dark.
static func _crown(s: Sculpt, at: Vector3, size: Vector3, green: Color, count: int, bunch: float) -> void:
	s.use(green.darkened(0.35)).ball(at, size * 0.8, Vector3.ZERO, 7)
	for i in count:
		var y := 1.0 - 1.75 * (i + 0.5) / count
		var a := i * 2.4
		var out := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var side := Flora.tangent(out).rotated(out, i * 1.7)
		var up := side.cross(out)
		s.use(green.darkened(0.32 * (0.5 - 0.5 * y)).lightened(0.05 * (i % 3)))
		s.card(at + out * size * 0.92 - up * bunch, side * bunch, up * bunch * 2.0 + out * bunch * 0.35, "leaves", out)


## A conifer of `high` units: whorls of branches that hang lower the older they are.
static func _fir(s: Sculpt, green: Color, high: float, snow: bool) -> void:
	s.use(Color(0.42, 0.31, 0.24)).of(Grain.Kind.BARK)
	s.rod(Vector3(0, -0.03, 0), Vector3(0, high * 0.9, 0), high * 0.04, 0.006, 6)
	s.use(green.darkened(0.3)).lathe(Vector3(0, high * 0.18, 0), [Vector2(high * 0.09, 0.0), Vector2(0.0, high * 0.7)], 7)
	var whorls := 9 if not snow else 7
	for i in whorls:
		var k := float(i) / whorls
		var count := 7 if k < 0.6 else 5
		var long := high * (0.35 - 0.25 * k)
		for n in count:
			var out := Vector3(cos(TAU * (n + 0.5 * (i % 2)) / count), 0, sin(TAU * (n + 0.5 * (i % 2)) / count))
			var up := out * long + Vector3(0, long * lerpf(-0.55, 0.3, k), 0)
			var side := out.rotated(Vector3.UP, PI / 2.0) * long * 0.6
			s.use(green.lightened(0.16 * k + 0.05 * (n % 2)))
			if snow and n % 2 == 0:
				s.use(Color(0.92, 0.97, 1.0))
			s.card(Vector3(0, high * (0.2 + 0.7 * k), 0), side, up, "fir", (out + Vector3.UP * 0.8).normalized())
	s.use(green.lightened(0.2)).card(Vector3(0, high * 0.84, 0), Vector3(high * 0.06, 0, 0), Vector3(0,
		high * 0.2, 0), "fir", Vector3.UP)
	s.card(Vector3(0, high * 0.84, 0), Vector3(0, 0, high * 0.06), Vector3(0, high * 0.2, 0), "fir", Vector3.UP)


static func _mushroom(s: Sculpt, cap: Color) -> void:
	s.use(Paint.STEM).lathe(Vector3.ZERO, [Vector2(0.075, 0.0), Vector2(0.05, 0.12), Vector2(0.055, 0.32)], 6)
	s.use(Paint.STEM.darkened(0.12)).lathe(Vector3(0, 0.27, 0), [Vector2(0.03, 0.03), Vector2(0.2, 0.0)], 9)
	s.use(cap).of(Grain.Kind.PLASTER, 0.7).lathe(Vector3(0, 0.27, 0), [
		Vector2(0.2, 0.0), Vector2(0.215, 0.04), Vector2(0.16, 0.15), Vector2(0.075, 0.2), Vector2(0.0, 0.21)], 9)
	s.use(Color(1.0, 0.96, 0.9))
	for spot in [[0.3, 0.13, 0.17, 0.04], [2.3, 0.16, 0.135, 0.035], [4.2, 0.13, 0.17, 0.045], [5.3, 0.19, 0.09, 0.028]]:
		var out := Vector3(cos(spot[0]), 0, sin(spot[0]))
		var tilt: Vector3 = (out * spot[1] * 1.1 + Vector3(0, 0.13, 0)).normalized()
		s.dot(out * spot[1] + Vector3(0, 0.27 + spot[2], 0) + tilt * 0.012, tilt, spot[3] * 1.05)


static func _flower(s: Sculpt, petal: Color) -> void:
	for stem in [Vector3(0, 0.15, 0), Vector3(0.12, 0.11, 0.05), Vector3(-0.07, 0.12, 0.1)]:
		var foot := Vector3(stem.x, 0, stem.z) * 0.6
		s.use(Paint.LEAF).leaf(foot, stem, 0.03)
		s.leaf(foot, foot + Vector3(0.05, 0.06, 0.02), 0.035)
		for i in 5:
			var a := TAU * i / 5.0
			var out := Vector3(cos(a) * 0.055, 0.012, sin(a) * 0.055)
			s.use(petal).of(Grain.Kind.PLASTER, 0.3).leaf(stem + out, stem, 0.062, true)
		s.use(Paint.GOLD).dot(stem + Vector3(0, 0.018, 0), Vector3.UP, 0.022)


static func _shards(s: Sculpt, color: Color, glow: float) -> void:
	for i in 9:
		var big := i < 4
		var a := i * 1.7 if big else i * 2.4 + 0.5
		var foot := Vector3(cos(a), 0, sin(a)) * (0.07 if big else 0.15)
		var tip := foot * (3.0 if big else 1.9)
		tip.y = [0.42, 0.28, 0.22, 0.32, 0.13, 0.17, 0.1, 0.15, 0.12][i]
		var thick := 0.045 if big else 0.024
		# Dark and dull at the foot, clear and bright at the tip.
		s.use(color.darkened(0.42), glow * 0.45).rod(foot, foot.lerp(tip, 0.3), thick, thick * 1.08, 6)
		s.use(color.lightened(0.12 * (i % 3)), glow).rod(foot.lerp(tip, 0.3), foot.lerp(tip, 0.74), thick * 1.08,
			thick * 1.1, 6)
		s.use(color.lightened(0.45), glow).rod(foot.lerp(tip, 0.74), tip, thick * 1.1, 0.002, 6)
