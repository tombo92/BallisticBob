class_name Farmstead
extends RefCounted
## The two houses everybody lives on: the pump at the lake and the garden.
## The first things the glimmers build themselves, so mostly wood, stone,
## leaves and rope, with a few parts of Bob's ship. Same frame as Houses.


## A round tent of hides, a rack with the catch drying and spears by the door.
static func hunter(s: Sculpt) -> void:
	var tent := Vector3(-0.2, 0, -0.22)
	s.use(Color(0.74, 0.55, 0.36)).lathe(tent, [Vector2(0.56, 0.0), Vector2(0.5, 0.26), Vector2(0.24, 0.66),
			Vector2(0.0, 0.84)], 12)
	s.use(Color(0.55, 0.3, 0.45)).lathe(tent, [Vector2(0.53, 0.14), Vector2(0.51, 0.24), Vector2(0.0, 0.245)], 12)
	for i in 6:
		var a := TAU * i / 6.0 + 0.4
		s.use(Paint.WOOD_DARK).rod(tent + Vector3(cos(a) * 0.1, 0.72, sin(a) * 0.1),
				tent + Vector3(-cos(a) * 0.14, 1.04, -sin(a) * 0.14), 0.018, 0.014, 5)
	s.use(Paint.INK).box(tent + Vector3(0.02, 0.17, 0.5), Vector3(0.2, 0.32, 0.06), Vector3(-0.35, 0, 0), 0.04)
	for x in [0.28, 0.82]:
		s.use(Paint.WOOD).rod(Vector3(x, 0, 0.12), Vector3(x, 0.55, 0.12), 0.028, 0.022, 6)
	s.use(Paint.WOOD_PALE).rod(Vector3(0.25, 0.52, 0.12), Vector3(0.85, 0.52, 0.12), 0.018)
	for i in 3:
		s.use(Color(0.3, 0.72, 0.66)).ball(Vector3(0.38 + i * 0.17, 0.4, 0.12), Vector3(0.055, 0.1, 0.04),
				Vector3.ZERO, 8)
	for i in 3:
		var foot := Vector3(-0.68 + i * 0.09, 0, 0.42)
		var tip := foot + Vector3(0.06, 0.66, -0.14)
		s.use(Paint.WOOD_DARK).rod(foot, tip, 0.016, 0.014, 5)
		s.use(Paint.METAL).rod(tip, tip + Vector3(0.012, 0.13, -0.028), 0.038, 0.002, 6)
	for spot in [[Vector3(0.62, 0.02, 0.56), 0.11, 3], [Vector3(0.44, 0.02, 0.66), 0.08, 7]]:
		s.use(Paint.STONE).stone(spot[0], Vector3.ONE * spot[1], spot[2])
	s.use(Color(1.0, 0.55, 0.18), 1.0).rod(Vector3(0.53, 0.02, 0.6), Vector3(0.53, 0.19, 0.6), 0.06, 0.004, 6)


## A low hut under a broad cap, logs on a rack with young mushrooms on them, a
## bed of dark earth and the barrow that goes out to the woods.
static func grower(s: Sculpt) -> void:
	var hut := Vector3(-0.36, 0, -0.28)
	s.use(Paint.STEM).lathe(hut, [Vector2(0.4, 0.0), Vector2(0.35, 0.2), Vector2(0.36, 0.5), Vector2(0.0, 0.54)], 14)
	s.use(Color(0.55, 0.36, 0.72)).lathe(hut + Vector3(0, 0.46, 0), [Vector2(0.3, -0.03), Vector2(0.66, -0.02),
			Vector2(0.6, 0.14), Vector2(0.42, 0.3), Vector2(0.18, 0.39), Vector2(0.0, 0.41)], 18)
	for i in 7:
		var a := i * 2.4
		var far := 0.2 + 0.05 * i
		s.use(Color(0.97, 0.9, 1.0), 0.15).ball(hut + Vector3(cos(a) * far, 0.84 - far * far * 0.72, sin(a) * far),
				Vector3(0.07, 0.035, 0.07), Vector3.ZERO, 8)
	Houses.door(s, hut + Vector3(0.1, 0, 0.36), 0.32)
	Houses.window(s, hut + Vector3(-0.2, 0.34, 0.28), 0.1)
	Houses.lantern(s, hut + Vector3(0.38, 0, 0.42))
	# Logs on a rack: what sprouts on them goes out to the bed.
	for x in [0.3, 0.86]:
		s.use(Paint.WOOD_DARK).rod(Vector3(x, 0, -0.5), Vector3(x, 0.5, -0.36), 0.03, 0.025, 6)
		s.rod(Vector3(x, 0, -0.14), Vector3(x, 0.5, -0.3), 0.03, 0.025, 6)
	for i in 3:
		var log_at := Vector3(0.22, 0.16 + 0.17 * i, -0.13 - 0.07 * i)
		s.use(Paint.WOOD).rod(log_at, log_at + Vector3(0.72, 0, 0), 0.06, 0.055, 9)
		for k in 4:
			_sprout(s, log_at + Vector3(0.1 + 0.17 * k, 0.04, 0.03), 0.09 + 0.02 * ((i + k) % 3), (i * 2 + k) % 3)
	# The bed: dark earth in a frame, small ones in front and bigger ones behind.
	s.use(Paint.WOOD).box(Vector3(0.44, 0.045, 0.4), Vector3(0.92, 0.09, 0.56), Vector3.ZERO, 0.02)
	s.use(Color(0.3, 0.21, 0.15)).box(Vector3(0.44, 0.075, 0.4), Vector3(0.82, 0.06, 0.46), Vector3.ZERO, 0.02)
	for row in 3:
		for k in 5:
			_sprout(s, Vector3(0.12 + k * 0.16, 0.1, 0.25 + row * 0.15), 0.2 - row * 0.055, (k + row) % 3)
	# The barrow with its earth, and a can.
	var barrow := Vector3(-0.5, 0.17, 0.56)
	s.use(Paint.WOOD_PALE).box(barrow, Vector3(0.24, 0.12, 0.32), Vector3.ZERO, 0.03)
	s.use(Color(0.3, 0.21, 0.15)).ball(barrow + Vector3(0, 0.06, 0), Vector3(0.1, 0.06, 0.14), Vector3.ZERO, 9)
	s.use(Paint.METAL_DARK).rod(barrow + Vector3(-0.03, -0.09, 0.22), barrow + Vector3(0.03, -0.09, 0.22), 0.08, 0.08, 10)
	for side in [-0.1, 0.1]:
		s.use(Paint.WOOD_DARK).rod(barrow + Vector3(side, -0.02, 0.2), barrow + Vector3(side * 1.3, 0.03, -0.36),
				0.018, 0.016, 5)
	s.use(Paint.BLUE).rod(Vector3(-0.78, 0, 0.3), Vector3(-0.78, 0.15, 0.3), 0.07, 0.06, 9)
	s.rod(Vector3(-0.74, 0.05, 0.33), Vector3(-0.64, 0.17, 0.4), 0.014, 0.02, 5)


static func _sprout(s: Sculpt, at: Vector3, high: float, shade: int) -> void:
	s.use(Paint.STEM).rod(at, at + Vector3(0, high * 0.7, 0), high * 0.16, high * 0.12, 6)
	s.use(Paint.CAPS[shade % Paint.CAPS.size()]).lathe(at + Vector3(0, high * 0.6, 0), [Vector2(high * 0.2, 0.0),
			Vector2(high * 0.46, 0.02), Vector2(high * 0.3, high * 0.3), Vector2(0.0, high * 0.42)], 9)


## A pump house with a water wheel, a tank from the ship on stilts, a trough.
static func well(s: Sculpt) -> void:
	s.use(Paint.STONE).lathe(Vector3(-0.32, 0, -0.32), [Vector2(0.46, 0.0), Vector2(0.42, 0.14), Vector2(0.0, 0.14)], 12)
	for i in 12:
		var a := TAU * i / 12.0
		s.use(Paint.STONE_DARK.lerp(Paint.STONE, 0.5 * (i % 2)))
		s.box(Vector3(-0.32 + cos(a) * 0.43, 0.09, -0.32 + sin(a) * 0.43), Vector3(0.1, 0.13, 0.2), Vector3(0, -a, 0), 0.025)
	s.use(Paint.WOOD).lathe(Vector3(-0.32, 0.12, -0.32), [Vector2(0.33, 0.0), Vector2(0.31, 0.5)], 10)
	for i in 10:
		var a := TAU * i / 10.0
		var foot := Vector3(-0.32 + cos(a) * 0.325, 0.12, -0.32 + sin(a) * 0.325)
		s.use(Paint.WOOD_DARK).rod(foot, foot + Vector3(0, 0.52, 0), 0.026, 0.024, 5)
	Ways.roof(s, Vector3(-0.32, 0.6, -0.32), Vector3(0.94, 0.42, 0.98), 4)
	Houses.door(s, Vector3(-0.3, 0.12, 0.02), 0.34)
	Houses.window(s, Vector3(-0.56, 0.42, -0.02), 0.1)
	# The tank: a piece of the ship's hull with a glass front.
	var tank := Vector3(0.2, 0.62, -0.42)
	for x in [-0.17, 0.17]:
		for z in [-0.17, 0.17]:
			s.use(Paint.WOOD_DARK).rod(Vector3(tank.x + x * 1.25, 0, tank.z + z * 1.25), tank + Vector3(x, 0, z), 0.034, 0.03, 6)
	for side in [-1.0, 1.0]:
		s.use(Paint.WOOD).rod(tank + Vector3(-0.2, -0.45, side * 0.2), tank + Vector3(0.18, -0.06, side * 0.18), 0.02,
				0.02, 5)
	s.use(Paint.WOOD_DARK).box(tank, Vector3(0.52, 0.06, 0.52), Vector3.ZERO, 0.02)
	s.use(Paint.METAL).lathe(tank, [Vector2(0.24, 0.03), Vector2(0.25, 0.1), Vector2(0.25, 0.46), Vector2(0.2,
			0.54), Vector2(0.0,
		0.58)], 16)
	for h in [0.12, 0.44]:
		s.use(Paint.BLUE).lathe(tank, [Vector2(0.256, h - 0.025), Vector2(0.262, h), Vector2(0.256, h + 0.025)], 16)
	s.use(Color(0.3, 0.78, 1.0), 0.6).box(tank + Vector3(0, 0.27, 0.235), Vector3(0.1, 0.24, 0.05), Vector3.ZERO, 0.02)
	s.inside(Transform3D(Basis.IDENTITY, tank + Vector3(0, 0.0, 0)))
	s.use(Paint.METAL_DARK).beads(0.5, 0.215, 12, 0.012)
	s.inside(Transform3D.IDENTITY)
	# The pump itself with its spout over the trough.
	s.use(Paint.METAL_DARK).rod(Vector3(-0.1, 0, 0.42), Vector3(-0.1, 0.12, 0.42), 0.12, 0.1, 10)
	s.use(Paint.RED).rod(Vector3(-0.1, 0.1, 0.42), Vector3(-0.1, 0.62, 0.42), 0.075, 0.065, 10)
	s.use(Paint.GOLD).ball(Vector3(-0.1, 0.65, 0.42), Vector3(0.085, 0.06, 0.085), Vector3.ZERO, 10)
	s.use(Paint.RED).rod(Vector3(-0.08, 0.46, 0.44), Vector3(0.2, 0.46, 0.56), 0.042, 0.038, 8)
	s.rod(Vector3(0.2, 0.47, 0.56), Vector3(0.22, 0.36, 0.565), 0.038, 0.042, 8)
	s.use(Color(0.5, 0.88, 1.0), 0.55).rod(Vector3(0.22, 0.37, 0.565), Vector3(0.23, 0.18, 0.57), 0.024, 0.032, 7)
	var trough := Vector3(0.36, 0.11, 0.6)
	s.use(Paint.WOOD).box(trough, Vector3(0.56, 0.2, 0.26), Vector3.ZERO, 0.03)
	s.use(Paint.WOOD_DARK)
	for x in [-0.2, 0.2]:
		s.box(trough + Vector3(x, 0, 0), Vector3(0.04, 0.215, 0.275), Vector3.ZERO, 0.01)
	s.use(Color(0.25, 0.75, 0.95), 0.4).box(trough + Vector3(0, 0.095, 0), Vector3(0.48, 0.02, 0.19), Vector3.ZERO, 0.004)
	# Pipe from the lake to the tank, stones and cane at the foot.
	s.use(Paint.METAL_DARK).rod(tank + Vector3(0.05, 0.05, -0.24), Vector3(0.28, 0.06, -0.86), 0.04, 0.04, 8)
	s.use(Paint.GOLD).rod(Vector3(0.27, 0.2, -0.78), Vector3(0.262, 0.27, -0.75), 0.055, 0.055, 8)
	for spot in [[Vector3(0.84, 0.02, 0.2), 0.12, 4], [Vector3(0.78, 0.02, 0.36), 0.08, 9], [Vector3(-0.8, 0.02,
			-0.5), 0.13, 2]]:
		s.use(Paint.STONE).stone(spot[0], Vector3.ONE * spot[1], spot[2])
	for x in [0.52, 0.72]:
		s.use(Paint.WOOD_DARK).rod(Vector3(x, 0, -0.34), Vector3(x, 0.4, -0.34), 0.035, 0.03, 6)
	for i in 2:
		s.inside(Transform3D(Basis.from_scale(Vector3.ONE * 1.3), Vector3(0.66 - i * 0.2, 0.0, 0.88)))
		s.use(Paint.WOOD).lathe(Vector3.ZERO, [Vector2(0.06, 0.0), Vector2(0.08, 0.1), Vector2(0.066, 0.1),
				Vector2(0.0, 0.08)], 10)
		s.use(Color(0.25, 0.75, 0.95), 0.4).lathe(Vector3.ZERO, [Vector2(0.068, 0.085), Vector2(0.0, 0.088)], 10)
	s.inside(Transform3D.IDENTITY)


## A hut of leaves, beds in rows, a scarecrow with a helmet.
static func farm(s: Sculpt) -> void:
	var hut := Vector3(-0.56, 0, -0.42)
	s.use(Paint.WOOD_PALE).lathe(hut, [Vector2(0.34, 0.0), Vector2(0.32, 0.4)], 12)
	for i in 12:
		var a := TAU * i / 12.0
		var foot := hut + Vector3(cos(a) * 0.335, 0, sin(a) * 0.335)
		s.use(Paint.WOOD if i % 2 else Paint.WOOD_DARK).rod(foot, foot + Vector3(0, 0.44, 0), 0.03, 0.026, 5)
	# Four skirts of straw, the ends hang loose.
	for ring in 4:
		var wide := 0.53 - ring * 0.12
		var foot := hut + Vector3(0, 0.36 + ring * 0.14, 0)
		s.use(Color(0.83, 0.68, 0.36).darkened(0.05 * (ring % 2))).of(Grain.Kind.STRAW)
		s.lathe(foot, [Vector2(wide - 0.05, -0.01), Vector2(wide, 0.0), Vector2(wide - 0.03, 0.06),
			Vector2(wide * 0.42, 0.25)], 16)
		for i in 22 - ring * 4:
			var a := TAU * i / (22.0 - ring * 4)
			var out := Vector3(cos(a), 0, sin(a))
			var tip := foot + out * (wide + 0.01) - Vector3(0, 0.045 + 0.02 * (i % 3), 0)
			s.rod(foot + out * (wide - 0.05) + Vector3(0, 0.03, 0), tip, 0.03, 0.008, 4)
	s.use(Paint.WOOD_DARK).lathe(hut + Vector3(0, 0.93, 0), [Vector2(0.11, 0.0), Vector2(0.08, 0.05),
		Vector2(0.0, 0.06)], 9)
	s.use(Paint.WOOD_DARK).rod(hut + Vector3(0, 0.9, 0), hut + Vector3(0.02, 1.12, 0), 0.025, 0.012, 5)
	s.use(Paint.RED).frond(hut + Vector3(0.02, 1.08, 0), hut + Vector3(0.22, 1.04, 0.05), 0.12)
	Houses.door(s, hut + Vector3(0.12, 0, 0.32), 0.3)
	Houses.lantern(s, hut + Vector3(0.38, 0, 0.36))
	# Four beds of dark earth, edged with wood; a channel brings the water.
	for i in 4:
		var z := 0.02 + i * 0.19
		s.use(Color(0.36, 0.25, 0.17)).box(Vector3(0.16, 0.035, z), Vector3(1.12, 0.07, 0.14), Vector3.ZERO, 0.03)
		for k in 5:
			s.use(Color(0.28, 0.19, 0.13)).ball(Vector3(-0.3 + k * 0.23, 0.065, z), Vector3(0.09, 0.02, 0.05), Vector3.ZERO, 7)
	s.use(Paint.WOOD).box(Vector3(0.79, 0.05, 0.3), Vector3(0.09, 0.08, 0.86), Vector3.ZERO, 0.015)
	s.use(Color(0.25, 0.75, 0.95), 0.45).box(Vector3(0.79, 0.088, 0.3), Vector3(0.05, 0.016, 0.82), Vector3.ZERO, 0.004)
	Houses.barrel(s, Vector3(0.82, 0, -0.24), 1.15)
	s.use(Color(0.25, 0.75, 0.95), 0.4).lathe(Vector3(0.82, 0.215, -0.24), [Vector2(0.075, 0.0), Vector2(0.0, 0.004)], 9)
	Houses.fence(s, [Vector3(-0.5, 0, 0.98), Vector3(-0.92, 0, 0.7), Vector3(-0.95, 0, 0.1)])
	Houses.fence(s, [Vector3(0.95, 0, 0.75), Vector3(0.95, 0, -0.42), Vector3(0.3, 0, -0.62)])
	# The scarecrow wears what was left of Bob's spare suit.
	var crow := Vector3(0.5, 0, 0.4)  # out in the beds, clear of every roof
	s.use(Paint.WOOD_DARK).rod(crow, crow + Vector3(0, 0.62, 0), 0.025, 0.022, 5)
	s.rod(crow + Vector3(-0.26, 0.44, 0), crow + Vector3(0.26, 0.46, 0), 0.02, 0.02, 5)
	s.use(Paint.BLUE).rod(crow + Vector3(0, 0.24, 0), crow + Vector3(0, 0.5, 0), 0.13, 0.07, 8)
	for side in [-1.0, 1.0]:
		s.use(Paint.BLUE).rod(crow + Vector3(side * 0.05, 0.45, 0), crow + Vector3(side * 0.22, 0.45, 0), 0.045, 0.055, 7)
		s.use(Paint.GOLD).frond(crow + Vector3(side * 0.22, 0.46, 0), crow + Vector3(side * 0.33, 0.42, 0.02), 0.07)
	s.use(Paint.STEM).ball(crow + Vector3(0, 0.62, 0), Vector3(0.1, 0.1, 0.095), Vector3.ZERO, 10)
	s.use(Paint.METAL).lathe(crow + Vector3(0, 0.62, 0), [Vector2(0.125, 0.0), Vector2(0.12, 0.07), Vector2(0.07,
			0.12), Vector2(0.0,
		0.135)], 12)
	for side in [-1.0, 1.0]:
		s.use(Paint.INK).ball(crow + Vector3(side * 0.035, 0.6, 0.09), Vector3(0.014, 0.02, 0.01), Vector3.ZERO, 6)
	s.use(Paint.GOLD.darkened(0.25)).lathe(Vector3(-0.34, 0, 0.86), [Vector2(0.1, 0.0), Vector2(0.14, 0.1),
			Vector2(0.12, 0.1),
		Vector2(0.0, 0.06)], 10)
	for i in 5:
		s.use([Paint.RED, Paint.GOLD, Color(0.72, 0.38, 0.8)][i % 3])
		s.ball(Vector3(-0.34 + cos(i * 2.4) * 0.06, 0.1, 0.86 + sin(i * 2.4) * 0.06), Vector3.ONE * 0.05, Vector3.ZERO, 7)


static func part(s: Sculpt, name: String) -> void:
	match name:
		"wheel":
			# Turns round the x axis.
			for x in [-0.07, 0.07]:
				for i in 12:
					var a := TAU * i / 12.0
					var b := TAU * (i + 1) / 12.0
					s.use(Paint.WOOD).rod(Vector3(x, sin(a), cos(a)) * Vector3(1, 0.31, 0.31),
						Vector3(x, sin(b), cos(b)) * Vector3(1, 0.31, 0.31), 0.022, 0.022, 5)
				for i in 6:
					var a := TAU * i / 6.0
					s.use(Paint.WOOD_DARK).rod(Vector3(x, 0, 0), Vector3(x, sin(a) * 0.31, cos(a) * 0.31), 0.016, 0.016, 4)
			for i in 12:
				var a := TAU * i / 12.0
				s.use(Paint.WOOD_PALE).box(Vector3(0, sin(a) * 0.33, cos(a) * 0.33), Vector3(0.17, 0.09, 0.018),
					Vector3(-a, 0, 0), 0.004)
			s.use(Paint.METAL_DARK).rod(Vector3(-0.14, 0, 0), Vector3(0.14, 0, 0), 0.035, 0.035, 8)
		"lever":
			s.use(Paint.METAL_DARK).rod(Vector3(0.28, 0.02, 0), Vector3(-0.12, 0.05, 0), 0.022, 0.02, 6)
			s.use(Paint.WOOD_PALE).rod(Vector3(-0.1, 0.05, 0), Vector3(-0.24, 0.05, 0), 0.032, 0.03, 7)
		"crop":
			for row in 4:
				for k in 7:
					var at := Vector3(-0.48 + k * 0.16, 0.0, -0.28 + row * 0.19)
					match row:
						0:  # tall and yellow
							for i in 3:
								var lean := Vector3(cos(i * 2.1 + k), 0, sin(i * 2.1 + k)) * 0.03
								s.use(Paint.GOLD.lerp(Paint.LEAF_PALE, 0.35)).frond(at, at + lean + Vector3(0, 0.3, 0), 0.03)
								s.use(Paint.GOLD).ball(at + lean + Vector3(0, 0.28, 0), Vector3(0.018, 0.05, 0.018), Vector3.ZERO, 5)
						1:  # red fruit on green bushes
							s.use(Paint.LEAF).ball(at + Vector3(0, 0.08, 0), Vector3(0.062, 0.08, 0.055), Vector3.ZERO, 7)
							for i in 3:
								s.use(Paint.RED).ball(at + Vector3(cos(i * 2.1) * 0.05, 0.08 + 0.03 * i, sin(i * 2.1) * 0.05),
									Vector3.ONE * 0.026, Vector3.ZERO, 6)
						2:  # round heads of leaves
							for i in 5:
								var out := Vector3(cos(i * 1.26), 0, sin(i * 1.26))
								s.use(Paint.LEAF_PALE.lerp(Paint.LEAF, 0.4 * (i % 2)))
								s.frond(at + out * 0.01, at + out * 0.085 + Vector3(0, 0.07, 0), 0.075)
							s.use(Paint.LEAF_PALE.lightened(0.2)).ball(at + Vector3(0, 0.04, 0), Vector3.ONE * 0.045, Vector3.ZERO, 7)
						3:  # purple glow berries, the glimmers' own
							s.use(Paint.LEAF).rod(at, at + Vector3(0.01, 0.15, 0), 0.01, 0.007, 4)
							s.frond(at + Vector3(0, 0.05, 0), at + Vector3(0.06, 0.11, 0.03), 0.045)
							s.frond(at + Vector3(0, 0.07, 0), at + Vector3(-0.06, 0.12, -0.02), 0.045)
							s.use(Color(0.78, 0.45, 1.0), 0.45).ball(at + Vector3(0.01, 0.165, 0), Vector3.ONE * 0.03, Vector3.ZERO, 7)
