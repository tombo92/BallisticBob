class_name Ways
extends RefCounted
## How a way of game/ideas.gd builds: the same house, made by other people.
## Craft likes double roofs with dormers, awnings and hoists; the guard flat
## stone tops with battlements, spikes and iron; the star folk glass vaults,
## domes, rings and crystals. Houses asks here for its roofs, turrets and tops
## and hands over the finished body for what comes on top (see finish()).
## Colours alone are in world/style.gd.


## A roof over a rectangular house, its ridge along x: `at` is the middle of
## the eaves, `size` the width, height and depth of a plain gable roof.
static func roof(s: Sculpt, at: Vector3, size: Vector3, rows: int) -> void:
	match s.way:
		"craft":
			_double_roof(s, at, size, rows)
		"guard":
			_battlement(s, at, size)
		"star":
			_vault(s, at, size)
		_:
			s.use(Paint.ROOF).roof(at, size, Paint.ROOF_DARK, rows)


static func _double_roof(s: Sculpt, at: Vector3, size: Vector3, rows: int) -> void:
	s.use(Paint.ROOF).roof(at - Vector3(0, 0.03, 0), size * Vector3(1.14, 0.62, 1.06), Paint.ROOF_DARK, 2)
	s.use(Paint.ROOF).roof(at + Vector3(0, size.y * 0.24, 0), size * Vector3(0.76, 1.12, 0.98), Paint.ROOF_DARK, rows)
	for side in [-1.0, 1.0]:
		# Dormers with a lit window look out of both slopes.
		var out := at + Vector3(size.x * 0.12, size.y * 0.6, side * size.z * 0.36)
		s.use(Paint.PLASTER).box(out, Vector3(size.x * 0.22, size.y * 0.46, size.z * 0.26), Vector3.ZERO, 0.01)
		s.use(Paint.WINDOW, 0.8).box(out + Vector3(0, 0, side * size.z * 0.132),
			Vector3(size.x * 0.12, size.y * 0.26, 0.012), Vector3.ZERO, 0.004)
		s.use(Paint.ROOF_DARK).box(out + Vector3(0, size.y * 0.27, side * 0.02),
			Vector3(size.x * 0.3, 0.035, size.z * 0.34), Vector3(side * 0.25, 0, 0), 0.01)
		s.use(Paint.GOLD).ball(at + Vector3(side * size.x * 0.39, size.y * 1.42, 0), Vector3.ONE * 0.05, Vector3.ZERO, 7)


static func _battlement(s: Sculpt, at: Vector3, size: Vector3) -> void:
	var high := size.y * 0.55
	var top := at + Vector3(0, high, 0)
	# Beams carry an upper floor that sticks out over the walls.
	for k in 5:
		var z := lerpf(-0.42, 0.42, k / 4.0) * size.z
		s.use(Paint.WOOD_DARK).box(at + Vector3(0, 0.0, z), Vector3(size.x * 1.04, 0.05, 0.05), Vector3.ZERO, 0.01)
	s.use(Paint.STONE).box(at + Vector3(0, high / 2.0 + 0.02, 0), Vector3(size.x, high, size.z), Vector3.ZERO, 0.03)
	s.use(Paint.STONE_DARK).box(top, Vector3(size.x * 1.05, 0.05, size.z * 1.05), Vector3.ZERO, 0.015)
	s.use(Paint.ROOF_DARK).box(top + Vector3(0, 0.025, 0), Vector3(size.x * 0.86, 0.02, size.z * 0.86),
		Vector3.ZERO, 0.004)
	for side in [-1.0, 1.0]:
		for k in 4:
			var along := lerpf(-0.45, 0.45, k / 3.0)
			s.use(Paint.STONE.darkened(0.07 * (k % 2)))
			s.box(top + Vector3(side * size.x * 0.48, 0.08, along * size.z), Vector3(0.08, 0.14, size.z * 0.17),
				Vector3.ZERO, 0.02)
			s.box(top + Vector3(along * size.x, 0.08, side * size.z * 0.48), Vector3(size.x * 0.17, 0.14, 0.08),
				Vector3.ZERO, 0.02)
		# Arrow slits, and a shield over the door.
		for k in [-0.28, 0.28]:
			s.use(Paint.INK).box(at + Vector3(k * size.x, high * 0.55, side * size.z * 0.5), Vector3(0.03, high * 0.5,
				0.012), Vector3.ZERO, 0.003)
	shield(s, Transform3D(Basis.IDENTITY, at + Vector3(0, high * 0.5, size.z * 0.515)), minf(0.12, high * 0.5))


static func _vault(s: Sculpt, at: Vector3, size: Vector3) -> void:
	var foot := at - Vector3(0, 0.02, 0)
	s.use(Paint.METAL).box(foot, Vector3(size.x * 1.02, 0.07, size.z * 1.02), Vector3.ZERO, 0.02)
	s.use(Paint.ROOF, 0.12).plate(_arch(size.x * 0.47, size.y * 1.02), size.z * 0.9, Transform3D(Basis.IDENTITY, foot))
	for k in 4:
		var z := lerpf(-0.45, 0.45, k / 3.0) * size.z
		s.use(Paint.METAL).plate(_arch(size.x * 0.5, size.y * 1.09), 0.045, Transform3D(Basis.IDENTITY,
			foot + Vector3(0, 0, z)))
	# A round window of glass in the front, a glowing seam along the ridge.
	var front := foot + Vector3(0, size.y * 0.46, size.z * 0.475)
	s.use(Paint.METAL_DARK).rod(front, front + Vector3(0, 0, 0.012), size.y * 0.33, size.y * 0.33, 16)
	s.use(Paint.CRYSTAL, 0.7).rod(front, front + Vector3(0, 0, 0.02), size.y * 0.26, size.y * 0.26, 16)
	s.use(Paint.CRYSTAL, 0.9).box(foot + Vector3(0, size.y * 1.09, 0), Vector3(0.035, 0.03, size.z * 0.92),
		Vector3.ZERO, 0.01)


static func _arch(wide: float, high: float) -> Array:
	var line := []
	for i in 13:
		var a := PI * i / 12.0
		line.append(Vector2(cos(a) * wide, sin(a) * high))
	return line


## What a round turret wears: `at` is the middle of its upper edge.
static func turret_top(s: Sculpt, at: Vector3, r: float) -> void:
	match s.way:
		"craft":
			# An onion roof over an open belfry.
			for i in 4:
				var out := Vector3(cos(TAU * i / 4.0 + 0.4), 0, sin(TAU * i / 4.0 + 0.4)) * r * 0.8
				s.use(Paint.WOOD_DARK).rod(at + out, at + out + Vector3(0, 0.2, 0), 0.025, 0.025, 5)
			s.use(Paint.GOLD, 0.2).lathe(at + Vector3(0, 0.05, 0), [
				Vector2(0.5, 0.0) * r, Vector2(0.44, 0.2) * r, Vector2(0.24, 0.55) * r, Vector2(0.0, 0.6) * r], 10)
			s.use(Paint.ROOF).lathe(at + Vector3(0, 0.19, 0), [
				Vector2(1.25, 0.0) * r, Vector2(1.42, 0.45) * r, Vector2(1.15, 1.0) * r, Vector2(0.5, 1.5) * r,
				Vector2(0.16, 2.0) * r, Vector2(0.0, 2.5) * r], 14)
			s.use(Paint.GOLD).ball(at + Vector3(0, 0.19 + r * 2.5, 0), Vector3.ONE * 0.035, Vector3.ZERO, 6)
		"guard":
			crown(s, at - Vector3(0, 0.06, 0), r, 6)
			s.use(Paint.WOOD_DARK).rod(at, at + Vector3(0, 0.5, 0), 0.02, 0.016, 5)
			s.use(Paint.RED).plate([Vector2(0, 0.0), Vector2(0.24, 0.07), Vector2(0, 0.15)], 0.014,
				Transform3D(Basis.IDENTITY, at + Vector3(0.01, 0.33, 0)))
		"star":
			# An observatory: a dome with a slit and a telescope in it.
			s.use(Paint.METAL).lathe(at, [Vector2(1.2, -0.1) * r, Vector2(1.2, 0.12) * r, Vector2(1.05, 0.2) * r], 14)
			s.use(Paint.ROOF, 0.1).lathe(at, [
				Vector2(1.08, 0.15) * r, Vector2(1.02, 0.6) * r, Vector2(0.65, 1.08) * r, Vector2(0.0, 1.25) * r], 16)
			var look := Vector3(0.35, 0.65, 0.68).normalized()
			var eye := at + Vector3(0, 0.4 * r, 0)
			s.use(Paint.METAL).rod(eye, eye + look * r * 1.9, 0.055, 0.075, 10)
			s.use(Paint.CRYSTAL, 0.9).rod(eye + look * r * 1.9, eye + look * r * 1.95, 0.06, 0.06, 10)


## A ring of merlons that sticks out over a round wall of radius `r`.
static func crown(s: Sculpt, at: Vector3, r: float, teeth: int) -> void:
	s.use(Paint.STONE_DARK).lathe(at, [
		Vector2(r * 0.95, -0.08), Vector2(r * 1.3, 0.04), Vector2(r * 1.3, 0.12), Vector2(0.0, 0.12)], 14)
	for i in teeth:
		var a := TAU * (i + 0.5) / teeth
		s.use(Paint.STONE)
		s.box(at + Vector3(cos(a) * r * 1.18, 0.19, sin(a) * r * 1.18), Vector3(0.075, 0.16, r * 3.6 / teeth),
			Vector3(0, -a, 0), 0.02)


static func shield(s: Sculpt, place: Transform3D, size: float) -> void:
	var line := [Vector2(-0.8, 0.9), Vector2(0.8, 0.9), Vector2(0.8, 0.0), Vector2(0.45, -0.65), Vector2(0.0, -1.0),
		Vector2(-0.45, -0.65), Vector2(-0.8, 0.0)]
	s.use(Paint.GOLD).plate(line.map(func(p: Vector2) -> Vector2: return p * size), 0.02, place)
	s.use(Paint.RED).plate(line.map(func(p: Vector2) -> Vector2: return p * size * 0.8), 0.034, place)


## Sharpened stakes that lean outwards, on an arc round the house.
static func _stakes(s: Sculpt, r: float, from: float, to: float, count: int) -> void:
	for i in count:
		var a := lerpf(from, to, i / (count - 1.0))
		var out := Vector3(sin(a), 0, cos(a))
		s.use(Paint.WOOD_DARK if i % 2 else Paint.WOOD)
		s.rod(out * r, out * (r + 0.09) + Vector3(0, 0.26, 0), 0.04, 0.034, 6)
		s.rod(out * (r + 0.09) + Vector3(0, 0.26, 0), out * (r + 0.13) + Vector3(0, 0.36, 0), 0.034, 0.003, 6)


## A shining ring round the axis through `at`.
static func _halo(s: Sculpt, at: Vector3, r: float, thick := 0.03) -> void:
	s.use(Paint.CRYSTAL, 0.8).lathe(at, [
		Vector2(r, -thick), Vector2(r + thick, 0.0), Vector2(r, thick), Vector2(r - thick, 0.0), Vector2(r, -thick)], 28)


## Striped cloth over a round top: every second strip in the colour of the roof.
static func _tent(s: Sculpt, at: Vector3, r: float, high: float) -> void:
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		s.use(Paint.ROOF if i % 2 else Color.WHITE)
		s.leaf(at + Vector3(cos((a + b) / 2.0), 0, sin((a + b) / 2.0)) * r, at + Vector3(0, high, 0), r * 0.27)
	s.use(Paint.ROOF).lathe(at, [Vector2(r * 0.96, 0.0), Vector2(r * 0.5, high * 0.48), Vector2(0.0, high)], 12)


## The top of a watch post, over its platform at 1.12.
static func lookout(s: Sculpt) -> void:
	match s.way:
		"craft":
			# A wide sun roof with a wavy edge and lanterns below it.
			s.use(Paint.ROOF).lathe(Vector3.ZERO, [
				Vector2(0.62, 1.38), Vector2(0.64, 1.42), Vector2(0.36, 1.54), Vector2(0.22, 1.7), Vector2(0.1, 1.76)], 14)
			for i in 14:
				var a := TAU * i / 14.0
				s.use(Paint.PLASTER if i % 2 else Paint.ROOF_DARK)
				s.ball(Vector3(cos(a) * 0.6, 1.375, sin(a) * 0.6), Vector3(0.075, 0.06, 0.075), Vector3.ZERO, 7)
			for i in 4:
				var a := TAU * (i + 0.5) / 4.0
				s.use(Paint.WINDOW, 1.0).ball(Vector3(cos(a) * 0.5, 1.28, sin(a) * 0.5), Vector3(0.04, 0.055, 0.04),
					Vector3.ZERO, 7)
			# Stairs wind round the tower.
			for i in 13:
				var a := 0.9 + i * 0.36
				var r := 0.43 - i * 0.004
				s.use(Paint.WOOD_PALE if i % 2 else Paint.WOOD)
				s.box(Vector3(sin(a) * r, 0.1 + i * 0.074, cos(a) * r), Vector3(0.1, 0.035, 0.2), Vector3(0, a + PI / 2.0,
					0), 0.01)
		"guard":
			crown(s, Vector3(0, 1.08, 0), 0.4, 8)
			s.use(Paint.ROOF).lathe(Vector3.ZERO, [
				Vector2(0.34, 1.42), Vector2(0.36, 1.45), Vector2(0.16, 1.72), Vector2(0.1, 1.76)], 8)
			_stakes(s, 0.62, 0.75, TAU - 0.75, 13)
			for side in [-1.0, 1.0]:
				s.use(Paint.STONE).box(Vector3(side * 0.36, 0.3, 0.02), Vector3(0.16, 0.6, 0.2), Vector3(0, 0, side * 0.16), 0.03)
		"star":
			s.use(Paint.METAL).lathe(Vector3.ZERO, [Vector2(0.4, 1.4), Vector2(0.44, 1.44), Vector2(0.38, 1.48)], 18)
			s.use(Paint.ROOF, 0.15).lathe(Vector3.ZERO, [
				Vector2(0.38, 1.46), Vector2(0.34, 1.6), Vector2(0.22, 1.72), Vector2(0.1, 1.77)], 18)
			_halo(s, Vector3(0, 1.5, 0), 0.6, 0.028)
			_halo(s, Vector3(0, 0.55, 0), 0.5, 0.022)
			for i in 3:
				var out := Vector3(cos(TAU * i / 3.0 + 0.5), 0, sin(TAU * i / 3.0 + 0.5))
				s.use(Paint.METAL).rod(out * 0.38 + Vector3(0, 1.45, 0), out * 0.6 + Vector3(0, 1.5, 0), 0.016, 0.016, 5)
				s.use(Paint.METAL).rod(out * 0.32 + Vector3(0, 0.55, 0), out * 0.5 + Vector3(0, 0.55, 0), 0.016, 0.016, 5)
		_:
			s.use(Paint.ROOF).lathe(Vector3.ZERO, [
				Vector2(0.44, 1.42), Vector2(0.48, 1.45), Vector2(0.3, 1.6), Vector2(0.14, 1.74), Vector2(0.1, 1.76)], 14)


## The mushroom over the woodcutter's trunk, its foot at `at`.
static func cap(s: Sculpt, at: Vector3) -> void:
	match s.way:
		"craft":
			# Two caps, one over the other, and a balcony with flowers between them.
			s.use(Paint.CAPS[0]).lathe(at, [
				Vector2(0.72, 0.64), Vector2(0.8, 0.7), Vector2(0.74, 0.82), Vector2(0.46, 0.96), Vector2(0.3, 0.98)], 20)
			s.use(Paint.STEM).lathe(at, [Vector2(0.3, 0.9), Vector2(0.27, 1.16)], 14)
			s.use(Paint.CAPS[0]).lathe(at, [
				Vector2(0.44, 1.1), Vector2(0.49, 1.15), Vector2(0.42, 1.28), Vector2(0.22, 1.42), Vector2(0.0, 1.45)], 18)
			s.use(Paint.WINDOW, 0.8).ball(at + Vector3(0.05, 1.04, 0.27), Vector3(0.07, 0.07, 0.03), Vector3.ZERO, 9)
			_spots(s, at, 1.0, 0.72, 0.3, 0.5)
			_spots(s, at, 1.45, 0.45, 0.2, 0.35)
		"guard":
			# Iron bands and spikes make a helmet of it.
			s.use(Paint.CAPS[0]).lathe(at, [
				Vector2(0.66, 0.66), Vector2(0.7, 0.72), Vector2(0.66, 0.9), Vector2(0.48, 1.08), Vector2(0.24, 1.18),
				Vector2(0.0, 1.21)], 20)
			s.use(Paint.METAL_DARK).lathe(at, [Vector2(0.7, 0.66), Vector2(0.76, 0.7), Vector2(0.74, 0.78),
				Vector2(0.68, 0.8)], 20)
			for i in 10:
				var a := TAU * i / 10.0
				var out := Vector3(cos(a), 0, sin(a))
				s.use(Paint.METAL).rod(at + out * 0.7 + Vector3(0, 0.74, 0), at + out * 0.9 + Vector3(0, 0.8, 0), 0.045, 0.003, 6)
			for i in 4:
				var out := Vector3(cos(PI * i / 2.0 + 0.4), 0, sin(PI * i / 2.0 + 0.4))
				s.use(Paint.METAL_DARK).rod(at + out * 0.68 + Vector3(0, 0.88, 0), at + out * 0.5 + Vector3(0, 1.08, 0),
					0.03, 0.03, 5)
				s.rod(at + out * 0.5 + Vector3(0, 1.08, 0), at + Vector3(0, 1.22, 0), 0.03, 0.03, 5)
			s.use(Paint.METAL).rod(at + Vector3(0, 1.2, 0), at + Vector3(0, 1.5, 0), 0.07, 0.004, 8)
		"star":
			# A cap of glass that glows from inside.
			s.use(Paint.METAL).lathe(at, [Vector2(0.62, 0.64), Vector2(0.74, 0.68), Vector2(0.74, 0.74), Vector2(0.66,
				0.78)], 22)
			s.use(Paint.CAPS[0], 0.25).lathe(at, [
				Vector2(0.68, 0.74), Vector2(0.66, 0.92), Vector2(0.5, 1.12), Vector2(0.26, 1.24), Vector2(0.0, 1.28)], 22)
			for i in 8:
				var a := TAU * i / 8.0
				var h := 0.86 + 0.16 * (i % 2)
				var r := 0.665 - 0.1 * (i % 2)
				s.use(Paint.CRYSTAL, 1.0).ball(at + Vector3(cos(a) * r, h, sin(a) * r), Vector3.ONE * 0.06, Vector3.ZERO, 8)
			_halo(s, at + Vector3(0, 0.71, 0), 0.86, 0.022)
		_:
			s.use(Paint.CAPS[0]).lathe(at, [
				Vector2(0.68, 0.66), Vector2(0.74, 0.72), Vector2(0.7, 0.86), Vector2(0.55, 1.04), Vector2(0.3, 1.17),
				Vector2(0.0, 1.21)], 20)
			for spot in [[0.3, 0.3], [1.5, 0.5], [2.6, 0.3], [3.7, 0.55], [4.9, 0.35], [5.6, 0.62], [0.9, 0.75]]:
				var a: float = spot[0]
				var k: float = spot[1]
				var on := Vector3(cos(a) * 0.72 * k, 1.21 - k * k * 0.42, sin(a) * 0.72 * k)
				s.use(Paint.STEM).ball(at + on, Vector3(0.1, 0.05, 0.1), Vector3(sin(a) * k, 0, -cos(a) * k), 8)


static func _spots(s: Sculpt, at: Vector3, high: float, r: float, drop: float, share: float) -> void:
	for i in 6:
		var a := i * 1.13 + high
		var k := 0.55 + share * 0.5 * (i % 2)
		s.use(Paint.STEM).ball(at + Vector3(cos(a) * r * k, high - k * k * drop, sin(a) * r * k),
			Vector3(0.08, 0.04, 0.08), Vector3(sin(a) * k, 0, -cos(a) * k), 8)


## The last touches that belong to one type of building.
static func finish(s: Sculpt, type: String) -> void:
	match s.way:
		"craft":
			_finish_craft(s, type)
		"guard":
			_finish_guard(s, type)
		"star":
			_finish_star(s, type)


static func _finish_craft(s: Sculpt, type: String) -> void:
	match type:
		"capsule":
			_tent(s, Vector3(0, 1.14, 0), 0.74, 0.3)
		"wreck":
			for i in 7:
				var a := 1.9 + i * 0.42
				s.use([Color(1.0, 0.5, 0.6), Paint.GOLD, Color.WHITE][i % 3])
				s.ball(Vector3(sin(a) * 1.05, 0.05, cos(a) * 1.05), Vector3(0.09, 0.07, 0.09), Vector3.ZERO, 7)
				s.use(Paint.LEAF).ball(Vector3(sin(a) * 0.98, 0.02, cos(a) * 0.98), Vector3(0.12, 0.06, 0.12), Vector3.ZERO, 7)
		"cannon":
			for i in 10:
				var a := TAU * i / 10.0
				s.use([Color(1.0, 0.5, 0.6), Paint.GOLD, Color.WHITE][i % 3])
				s.ball(Vector3(cos(a) * 0.66, 0.06, sin(a) * 0.66), Vector3(0.07, 0.06, 0.07), Vector3.ZERO, 6)
			s.use(Paint.WOOD).lathe(Vector3.ZERO, [Vector2(0.6, 0.14), Vector2(0.65, 0.18), Vector2(0.6, 0.22)], 16)
		"wall":
			# Planks and flower boxes hide the stones.
			for i in 9:
				var x := -0.4 + i * 0.1
				s.use(Paint.WOOD_PALE if i % 2 else Paint.WOOD)
				for side in [-1.0, 1.0]:
					s.box(Vector3(x, 0.34, side * 0.19), Vector3(0.09, 0.5 + 0.05 * (i % 2), 0.03), Vector3.ZERO, 0.01)
			s.use(Paint.WOOD_DARK).box(Vector3(0, 0.64, 0), Vector3(0.72, 0.07, 0.36), Vector3.ZERO, 0.02)
			for i in 7:
				s.use([Paint.GOLD, Color(1.0, 0.5, 0.6), Paint.LEAF_PALE][i % 3])
				s.ball(Vector3(-0.3 + i * 0.1, 0.71, 0.08 * (1 if i % 2 else -1)), Vector3.ONE * 0.06, Vector3.ZERO, 6)
		"shipyard", "quarry":
			_hoist(s, Vector3(0.0, 0.62, -0.28) if type == "shipyard" else Vector3(-0.42, 0.72, 0.36))


## A beam over the gable with a rope and a sack of goods.
static func _hoist(s: Sculpt, at: Vector3) -> void:
	s.use(Paint.WOOD_DARK).rod(at, at + Vector3(0, 0.03, 0.3), 0.028, 0.024, 5)
	s.use(Paint.WOOD_PALE).rod(at + Vector3(0, 0.02, 0.27), at + Vector3(0, -0.2, 0.27), 0.01, 0.01, 4)
	s.use(Paint.PLASTER).ball(at + Vector3(0, -0.27, 0.27), Vector3(0.075, 0.09, 0.075), Vector3.ZERO, 8)


static func _finish_guard(s: Sculpt, type: String) -> void:
	match type:
		"capsule":
			# Armour round the belly and a palisade that leaves the ramp open.
			for i in 7:
				var a := 0.62 + i * (TAU - 1.24) / 6.0
				var out := Vector3(sin(a), 0, cos(a))
				s.use(Paint.METAL_DARK).box(out * 0.47 + Vector3(0, 0.8, 0), Vector3(0.36, 0.34, 0.05), Vector3(0, a, 0), 0.03)
				s.use(Paint.GOLD).ball(out * 0.505 + Vector3(0, 0.9, 0), Vector3.ONE * 0.025, Vector3.ZERO, 6)
			_stakes(s, 0.98, 0.75, TAU - 0.75, 22)
		"wreck":
			_stakes(s, 1.12, 0.6, TAU - 0.6, 26)
		"sawmill", "quarry":
			_stakes(s, 0.86, 2.2, 4.1, 9)
		"cannon":
			for i in 5:
				var a := PI + (i - 2) * 0.5
				s.use(Paint.STONE_DARK).box(Vector3(sin(a) * 0.62, 0.24, cos(a) * 0.62), Vector3(0.28, 0.46, 0.1),
					Vector3(0, a, 0), 0.03)
				s.use(Paint.STONE).box(Vector3(sin(a) * 0.62, 0.52, cos(a) * 0.62), Vector3(0.14, 0.14, 0.11), Vector3(0,
					a, 0), 0.025)
		"wall":
			for side in [-1.0, 1.0]:
				for i in 5:
					var foot := Vector3(-0.4 + i * 0.2, 0.16, side * 0.17)
					s.use(Paint.WOOD_DARK).rod(foot, foot + Vector3(0, 0.12, side * 0.2), 0.035, 0.03, 5)
					s.use(Paint.METAL).rod(foot + Vector3(0, 0.12, side * 0.2), foot + Vector3(0, 0.17, side * 0.3), 0.034, 0.003, 5)
				crown(s, Vector3(side * 0.45, 0.62, 0), 0.22, 5)
			s.use(Paint.METAL_DARK).box(Vector3(0, 0.3, 0), Vector3(0.68, 0.06, 0.4), Vector3.ZERO, 0.015)
		"shipyard":
			for i in 7:
				var x := -0.36 + (i % 4) * 0.24 + 0.12 * (i / 4)
				s.use(Paint.PLASTER.darkened(0.2)).ball(Vector3(x, 0.06 + 0.1 * (i / 4), 0.62), Vector3(0.14, 0.07, 0.09),
					Vector3.ZERO, 8)


static func _finish_star(s: Sculpt, type: String) -> void:
	match type:
		"capsule":
			_halo(s, Vector3(0, 1.0, 0), 0.8, 0.035)
			for i in 6:
				var a := TAU * i / 6.0 + 0.52
				var out := Vector3(cos(a), 0, sin(a))
				s.use(Paint.METAL).rod(out * 0.5 + Vector3(0, 0.98, 0), out * 0.8 + Vector3(0, 1.0, 0), 0.02, 0.02, 5)
				s.use(Paint.CRYSTAL, 1.0).ball(out * 0.8 + Vector3(0, 1.0, 0), Vector3.ONE * 0.06, Vector3.ZERO, 8)
		"wreck":
			for i in 6:
				var a := 1.7 + i * 0.6
				Style.crystal(s, Vector3(sin(a) * 1.06, 0, cos(a) * 1.0), 0.26 + 0.12 * (i % 2))
		"cannon":
			_halo(s, Vector3(0, 0.24, 0), 0.66, 0.035)
			for i in 3:
				var a := PI + (i - 1) * 0.8
				Style.crystal(s, Vector3(sin(a) * 0.72, 0, cos(a) * 0.72), 0.36)
		"wall":
			# A screen of light stands between the two towers.
			s.use(Paint.CRYSTAL, 0.75).box(Vector3(0, 0.76, 0), Vector3(0.66, 0.26, 0.03), Vector3.ZERO, 0.01)
			s.use(Paint.METAL).box(Vector3(0, 0.62, 0), Vector3(0.7, 0.05, 0.3), Vector3.ZERO, 0.015)
			s.box(Vector3(0, 0.91, 0), Vector3(0.74, 0.04, 0.07), Vector3.ZERO, 0.012)
		"shipyard":
			for side in [-1.0, 1.0]:
				_halo(s, Vector3(side * 0.42, 0.13, 0.12), 0.4, 0.025)
		"quarry":
			Style.crystal(s, Vector3(0.62, 0.3, -0.42), 0.4)
			Style.crystal(s, Vector3(-0.1, 0.42, -0.5), 0.5)
