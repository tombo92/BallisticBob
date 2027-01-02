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
		"jetty":
			_jetty(s)
		"crystal":
			s.use(Color(0.55, 0.5, 0.58)).rock(Vector3(0, 0.03, 0), Vector3(0.2, 0.1, 0.18), 21)
			_shards(s, Color(0.72, 0.5, 1.0), 0.6)
		"glow_rock":
			s.use(Color(0.42, 0.46, 0.46)).rock(Vector3(0, 0.05, 0), Vector3(0.26, 0.2, 0.22), 23)
			s.use(Color(0.5, 0.54, 0.5)).rock(Vector3(0.17, 0.03, 0.08), Vector3(0.13, 0.13, 0.12), 9)
			_shards(s, Foundry.RAYS, 0.9)
		"ore_rock":
			s.use(Color(0.5, 0.42, 0.4)).rock(Vector3(0, 0.12, 0), Vector3(0.28, 0.36, 0.25), 19, 12)
			s.use(Color(0.56, 0.47, 0.44)).rock(Vector3(0.2, 0.04, 0.12), Vector3(0.15, 0.15, 0.14), 7)
			for i in 7:
				var out := Vector3(cos(i * 2.4), 0.25 + 0.16 * (i % 4), sin(i * 2.4)).normalized()
				s.use(Foundry.ORE, 0.25).stone(Vector3(0, 0.12, 0) + out * Vector3(0.25, 0.32, 0.22), Vector3(0.07, 0.06, 0.06), i)
				s.use(Paint.GOLD, 0.4).ball(Vector3(0, 0.13, 0) + out * Vector3(0.29, 0.36, 0.26), Vector3.ONE * 0.02,
					Vector3.ZERO, 5)
		"ice":
			_shards(s, Color(0.68, 0.9, 1.0), 0.25)
			s.use(Color(0.8, 0.88, 0.96)).of(Grain.Kind.PLASTER, 0.4).ball(Vector3.ZERO, Vector3(0.26, 0.07, 0.22),
				Vector3.ZERO, 14)
		"giant0":
			_giant(s, Color(0.78, 0.33, 0.2), 0.95, 0.34)
		"giant1":
			_giant(s, Color(0.86, 0.55, 0.22), 0.72, 0.42)
		"giant2":
			_giant(s, Color(0.55, 0.36, 0.62), 1.15, 0.27)
		"frost":
			_giant(s, Color(0.66, 0.84, 0.96), 0.66, 0.26)
			s.use(Color(0.95, 0.98, 1.0)).ball(Vector3(0, 0.66, 0), Vector3(0.17, 0.05, 0.17), Vector3.ZERO, 10)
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
			# The charred stalk of a giant mushroom.
			var bark := Color(0.17, 0.13, 0.14)
			s.use(bark).rod(Vector3(0, -0.03, 0), Vector3(0.05, 0.36, 0.02), 0.085, 0.06, 8)
			s.use(bark.lightened(0.06)).lathe(Vector3(0.05, 0.34, 0.02), [Vector2(0.12, 0.0), Vector2(0.09, 0.07),
				Vector2(0.02, 0.09)], 8)
			s.use(Color(1.0, 0.4, 0.1), 0.9).ball(Vector3(0.09, 0.39, 0.06), Vector3(0.02, 0.04, 0.014), Vector3.ZERO, 6)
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


## A giant mushroom of `high` units, the wood of this world: its stalk dries to
## something a saw can cut.
static func _giant(s: Sculpt, cap: Color, high: float, wide: float) -> void:
	var neck := high * 0.72
	s.use(Paint.STEM.darkened(0.18)).of(Grain.Kind.BARK)
	s.lathe(Vector3(0, -0.03, 0), [Vector2(wide * 0.36, 0.0), Vector2(wide * 0.2, high * 0.14),
		Vector2(wide * 0.17, high * 0.5), Vector2(wide * 0.2, neck)], 8)
	s.use(Paint.STEM.darkened(0.05)).lathe(Vector3(0, neck - 0.05, 0), [Vector2(wide * 0.2, 0.03),
		Vector2(wide, 0.0)], 12)
	s.use(cap).of(Grain.Kind.PLASTER, 0.7).lathe(Vector3(0, neck - 0.05, 0), [Vector2(wide, 0.0),
		Vector2(wide * 1.06, high * 0.05), Vector2(wide * 0.8, high * 0.2), Vector2(wide * 0.38, high * 0.28),
		Vector2(0.0, high * 0.3)], 12)
	s.use(Color(1.0, 0.94, 0.86))
	for spot in [[0.4, 0.72, 0.17], [2.1, 0.5, 0.25], [3.6, 0.76, 0.16], [5.0, 0.45, 0.26]]:
		var out := Vector3(cos(spot[0]), 0, sin(spot[0]))
		var up: Vector3 = (out * spot[1] + Vector3(0, 0.55, 0)).normalized()
		s.dot(out * wide * spot[1] + Vector3(0, neck - 0.05 + high * spot[2], 0) + up * 0.015, up, wide * 0.13)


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


## A landing stage running out along +z, with a boat tied to it.
static func _jetty(s: Sculpt) -> void:
	for i in 9:
		s.use(Paint.WOOD if i % 3 else Paint.WOOD_PALE)
		s.box(Vector3(0.01 * (i % 2), 0.11, 0.05 + i * 0.12), Vector3(0.42, 0.035, 0.11), Vector3.ZERO, 0.01)
	for z in [0.08, 0.56, 1.06]:
		for x in [-0.22, 0.22]:
			s.use(Paint.WOOD_DARK).rod(Vector3(x, -0.2, z), Vector3(x, 0.19, z), 0.034, 0.03, 7)
	Houses.lantern(s, Vector3(-0.22, 0.14, 1.06))
	Houses.crate(s, Vector3(0.11, 0.13, 0.22), 0.13, 0.4)
	Houses.barrel(s, Vector3(-0.11, 0.13, 0.4), 0.85)
	var boat := Vector3(0.46, 0.04, 0.82)
	s.use(Paint.WOOD_DARK).ball(boat, Vector3(0.16, 0.085, 0.38), Vector3.ZERO, 12)
	s.use(Paint.WOOD_PALE).ball(boat + Vector3(0, 0.045, 0), Vector3(0.12, 0.05, 0.31), Vector3.ZERO, 12)
	s.use(Paint.WOOD_DARK).box(boat + Vector3(0, 0.1, 0), Vector3(0.23, 0.02, 0.07), Vector3.ZERO, 0.006)
	s.use(Paint.WOOD).rod(boat + Vector3(0, 0.1, -0.1), boat + Vector3(0, 0.55, -0.1), 0.017)
	s.use(Paint.PLASTER).box(boat + Vector3(0, 0.36, -0.09), Vector3(0.012, 0.28, 0.2), Vector3(0, 0.5, 0), 0.004)
	s.use(Paint.STONE).rod(Vector3(0.22, 0.17, 0.56), boat + Vector3(-0.1, 0.07, -0.1), 0.007, 0.007, 4)
