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
			for i in 8:
				var a := i * 2.4
				var out := Vector3(cos(a), 0, sin(a)) * (0.5 + 0.12 * i)
				s.use(Paint.LEAF.lerp(Paint.LEAF_PALE, (i % 5) / 4.0))
				s.leaf(out * 0.07, out * 0.15 + Vector3(0, 0.13 + 0.035 * (i % 3), 0), 0.055)
		"flower0", "flower1", "flower2":
			_flower(s, [Color(1.0, 0.95, 0.85), Color(1.0, 0.62, 0.72), Color(0.72, 0.66, 1.0)][int(name.right(1))])
		"bush":
			for ball in [[Vector3(0, 0.11, 0), 0.15], [Vector3(0.13, 0.08, 0.04), 0.1], [Vector3(-0.11, 0.07, 0.07), 0.1]]:
				s.use(Paint.LEAF.lerp(Paint.LEAF_PALE, 0.35 + ball[0].x * 2.0))
				s.ball(ball[0], Vector3(1.0, 0.85, 1.0) * ball[1], Vector3.ZERO, 7)
			for i in 4:
				var a := i * 1.9
				var out := Vector3(cos(a), 0.75, sin(a)).normalized()
				s.use(Paint.RED).dot(Vector3(0, 0.11, 0) + out * 0.155, out, 0.024)
		"boulder0":
			s.use(Color(0.63, 0.58, 0.6)).stone(Vector3(0, 0.14, 0), Vector3(0.3, 0.36, 0.26), 3)
			s.use(Color(0.55, 0.5, 0.55)).stone(Vector3(0.24, 0.06, 0.12), Vector3(0.16, 0.14, 0.14), 5)
			s.use(Paint.LEAF).ball(Vector3(-0.02, 0.38, 0.0), Vector3(0.14, 0.05, 0.12), Vector3.ZERO, 6)
		"boulder1":
			s.use(Color(0.7, 0.63, 0.61)).stone(Vector3(0, 0.22, 0), Vector3(0.24, 0.5, 0.22), 11)
			s.use(Color(0.6, 0.55, 0.57)).stone(Vector3(-0.2, 0.1, 0.06), Vector3(0.17, 0.26, 0.16), 12)
			s.use(Color(0.65, 0.6, 0.6)).stone(Vector3(0.18, 0.05, 0.16), Vector3(0.13, 0.12, 0.12), 13)
		"crystal":
			s.use(Color(0.55, 0.5, 0.58)).stone(Vector3(0, 0.03, 0), Vector3(0.2, 0.1, 0.18), 21)
			_shards(s, Color(0.72, 0.5, 1.0), 0.6)
		"glow_rock":
			s.use(Color(0.42, 0.46, 0.46)).stone(Vector3(0, 0.05, 0), Vector3(0.26, 0.2, 0.22), 23)
			s.use(Color(0.5, 0.54, 0.5)).stone(Vector3(0.17, 0.03, 0.08), Vector3(0.13, 0.13, 0.12), 9)
			_shards(s, Foundry.RAYS, 0.9)
		"ice":
			_shards(s, Color(0.68, 0.9, 1.0), 0.25)
			s.use(Color.WHITE).ball(Vector3(0, 0.0, 0), Vector3(0.26, 0.07, 0.22), Vector3.ZERO, 8)
		"fir":
			_fir(s, Color(0.33, 0.52, 0.5), 0.55, true)
		"pine":
			_fir(s, Color(0.2, 0.38, 0.2), 1.15, false)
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
			for ball in [[Vector3.ZERO, 1.0], [Vector3(0.95, -0.12, 0.1), 0.72], [Vector3(-0.95, -0.1, 0.0), 0.75],
					[Vector3(0.4, 0.35, -0.1), 0.72], [Vector3(-1.6, -0.2, 0.1), 0.45], [Vector3(1.65, -0.22, 0.0), 0.42]]:
				s.use(Color.WHITE).ball(ball[0], Vector3(1.0, 0.72, 0.9) * ball[1], Vector3.ZERO, 14)
	_meshes[name] = s.done()
	return _meshes[name]


## A conifer of `high` units; its skirts get lighter towards the top.
static func _fir(s: Sculpt, green: Color, high: float, snow: bool) -> void:
	s.use(Paint.WOOD_DARK).rod(Vector3.ZERO, Vector3(0, high * 0.3, 0), 0.045, 0.03, 5)
	var skirts := 3 if snow else 4
	for i in skirts:
		var k := float(i) / skirts
		var foot := Vector3(0.02 * (i % 2), high * (0.18 + 0.7 * k), 0)
		var wide := high * (0.3 - 0.2 * k)
		s.use(green.lightened(0.16 * k))
		s.lathe(foot, [Vector2(wide * 0.3, high * 0.03), Vector2(wide, 0.0), Vector2(0.0, high * 0.38)], 7)
		if snow:
			s.use(Color.WHITE).lathe(foot, [Vector2(wide * 0.62, high * 0.155), Vector2(0.0, high * 0.4)], 7)


static func _mushroom(s: Sculpt, cap: Color) -> void:
	s.use(Paint.STEM).lathe(Vector3.ZERO, [Vector2(0.075, 0.0), Vector2(0.05, 0.12), Vector2(0.055, 0.32)], 6)
	s.use(Paint.STEM.darkened(0.12)).lathe(Vector3(0, 0.27, 0), [Vector2(0.03, 0.03), Vector2(0.2, 0.0)], 9)
	s.use(cap).lathe(Vector3(0, 0.27, 0), [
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
			s.use(petal).leaf(stem + out, stem, 0.062, true)
		s.use(Paint.GOLD).dot(stem + Vector3(0, 0.018, 0), Vector3.UP, 0.022)


static func _shards(s: Sculpt, color: Color, glow: float) -> void:
	for i in 4:
		var a := i * 1.7
		var foot := Vector3(cos(a), 0, sin(a)) * 0.07
		var tip := foot * 3.0 + Vector3(0, [0.42, 0.28, 0.22, 0.32][i], 0)
		s.use(color.lightened(0.15 * (i % 3)), glow).rod(foot, foot.lerp(tip, 0.72), 0.045, 0.05, 5)
		s.rod(foot.lerp(tip, 0.72), tip, 0.05, 0.002, 5)
