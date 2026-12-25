class_name Foundry
extends RefCounted
## The houses of metal and energy: ore mine, smelter, uranium mine, enricher
## and reactor, with their moving parts and what metal adds to a watch post.
## Stone, brick and iron, more and more of it the further the village gets.
## Same frame as Houses; world/industry.gd moves the parts.

const BRICK := Color(0.72, 0.4, 0.3)
const BRICK_DARK := Color(0.52, 0.27, 0.22)
const ORE := Color(0.74, 0.45, 0.3)
const HOT := Color(1.0, 0.56, 0.18)
const RAYS := Color(0.5, 1.0, 0.4)  ## uranium shines like this
const STEEL := Color(0.62, 0.7, 0.82)

const RAILS := 0.15  ## half the way between the two rails of the mine
const ROTORS := [Vector3(-0.46, 0.13, 0.42), Vector3(-0.02, 0.13, 0.52), Vector3(0.42, 0.13, 0.42)]
const CORE := Vector3(-0.3, 0.3, 0.22)  ## foot of the reactor's glowing rods
const TOWER := Vector3(0.4, 0.0, -0.36)  ## the cooling tower
const MOUTH := Vector3(-0.26, 0.3, 0.3)  ## of the furnace


## A timbered tunnel into the rock, rails, a winding tower over the shaft.
static func mine(s: Sculpt) -> void:
	s.use(Paint.STONE_DARK).stone(Vector3(0.0, 0.12, -0.5), Vector3(0.72, 0.78, 0.36), 3)
	s.use(Paint.STONE).stone(Vector3(-0.5, 0.08, -0.4), Vector3(0.4, 0.52, 0.34), 5)
	s.use(Paint.STONE.darkened(0.1)).stone(Vector3(0.56, 0.08, -0.42), Vector3(0.38, 0.44, 0.32), 8)
	s.use(Paint.LEAF).ball(Vector3(-0.5, 0.56, -0.42), Vector3(0.24, 0.06, 0.2), Vector3.ZERO, 8)
	# Veins of ore in the rock.
	for vein in [[Vector3(-0.42, 0.3, -0.1), 1], [Vector3(0.45, 0.28, -0.13), 4], [Vector3(-0.24, 0.62, -0.2), 7],
			[Vector3(0.3, 0.55, -0.24), 2], [Vector3(-0.66, 0.2, -0.12), 9]]:
		s.use(ORE, 0.12).stone(vein[0], Vector3(0.09, 0.07, 0.06), vein[1])
		s.use(Paint.GOLD, 0.35).ball(vein[0] + Vector3(0.05, 0.05, 0.05), Vector3.ONE * 0.022, Vector3.ZERO, 5)
	# The tunnel: dark inside, three frames of beams one behind the other.
	s.use(Paint.INK).box(Vector3(0, 0.24, -0.17), Vector3(0.42, 0.46, 0.16), Vector3.ZERO, 0.02)
	for k in 2:
		var z := -0.06 + k * 0.14
		for side in [-1.0, 1.0]:
			s.use(Paint.WOOD_DARK).rod(Vector3(side * 0.27, 0, z), Vector3(side * 0.23, 0.5, z), 0.05, 0.045, 7)
		s.use(Paint.WOOD).rod(Vector3(-0.36, 0.52, z), Vector3(0.36, 0.52, z), 0.055, 0.05, 8)
		s.use(Paint.WOOD_PALE).rod(Vector3(0.36, 0.52, z), Vector3(0.366, 0.52, z), 0.038, 0.038, 8)
	for i in 5:
		s.use(Paint.WOOD if i % 2 else Paint.WOOD_PALE)
		s.box(Vector3(-0.28 + i * 0.14, 0.585, 0.0), Vector3(0.13, 0.03, 0.34), Vector3(0.12, 0, 0), 0.008)
	Houses.lantern(s, Vector3(0.42, 0, 0.14))
	# Rails on sleepers down to the yard.
	for i in 7:
		s.use(Paint.WOOD_DARK).box(Vector3(0, 0.025, -0.02 + i * 0.13), Vector3(0.42, 0.03, 0.055), Vector3.ZERO, 0.01)
	for side in [-1.0, 1.0]:
		s.use(Paint.METAL_DARK).box(Vector3(side * RAILS, 0.052, 0.36), Vector3(0.026, 0.026, 0.9), Vector3.ZERO, 0.006)
	s.use(Paint.WOOD_DARK).box(Vector3(0, 0.1, 0.84), Vector3(0.44, 0.09, 0.06), Vector3.ZERO, 0.015)
	s.use(Paint.RED).box(Vector3(0, 0.1, 0.808), Vector3(0.12, 0.05, 0.02), Vector3.ZERO, 0.005)
	# The winding tower stands with its feet on the rock.
	var top := Vector3(0.0, 1.34, -0.42)
	for x in [-0.26, 0.26]:
		for z in [-0.2, 0.2]:
			s.use(Paint.WOOD_DARK)
			s.rod(Vector3(x * 1.25, 0.5, -0.42 + z), top + Vector3(x * 0.42, 0, z * 0.4), 0.034, 0.028, 6)
	for h in [0.78, 1.04]:
		var w := lerpf(0.31, 0.15, (h - 0.5) / 0.84)
		for z in [-0.16, 0.12]:
			s.use(Paint.WOOD).rod(Vector3(-w, h, -0.42 + z), Vector3(w, h + 0.05, -0.42 + z), 0.02, 0.02, 5)
	s.use(Paint.WOOD).box(top, Vector3(0.34, 0.05, 0.28), Vector3.ZERO, 0.012)
	Ways.roof(s, top + Vector3(0, 0.27, 0), Vector3(0.44, 0.17, 0.42), 2)
	for x in [-0.13, 0.13]:
		s.use(Paint.WOOD_DARK).rod(top + Vector3(x, 0, 0), top + Vector3(x, 0.29, 0), 0.022, 0.022, 5)
	# The shed for tools, a heap of ore.
	s.use(Paint.WOOD).box(Vector3(-0.66, 0.2, 0.3), Vector3(0.34, 0.4, 0.38), Vector3.ZERO, 0.03)
	for i in 4:
		s.use(Paint.WOOD_DARK)
		s.box(Vector3(-0.66 - 0.135 + i * 0.09, 0.2, 0.3), Vector3(0.014, 0.41, 0.39), Vector3.ZERO, 0.004)
	Ways.roof(s, Vector3(-0.66, 0.38, 0.3), Vector3(0.46, 0.18, 0.5), 3)
	Houses.window(s, Vector3(-0.66, 0.25, 0.5), 0.1)
	for i in 9:
		var a := i * 2.4
		var r := 0.045 * sqrt(i)
		s.use(ORE.darkened(0.12 * (i % 3)))
		s.stone(Vector3(0.62 + cos(a) * r, 0.05 + 0.07 * float(i < 3), 0.52 + sin(a) * r), Vector3(0.08, 0.07, 0.075), i)
	s.use(Paint.GOLD, 0.35).ball(Vector3(0.64, 0.19, 0.56), Vector3.ONE * 0.025, Vector3.ZERO, 5)
	Houses.barrel(s, Vector3(0.78, 0, 0.2), 0.9)


## A furnace of brick with a tall chimney, a shed with an anvil, moulds.
static func smelter(s: Sculpt) -> void:
	var kiln := Vector3(-0.26, 0, -0.14)
	s.use(Paint.STONE_DARK).lathe(kiln, [Vector2(0.56, 0.0), Vector2(0.52, 0.1), Vector2(0.0, 0.1)], 16)
	s.use(BRICK).lathe(kiln, [
		Vector2(0.47, 0.08), Vector2(0.48, 0.3), Vector2(0.42, 0.58), Vector2(0.27, 0.8), Vector2(0.2, 0.9),
		Vector2(0.17, 1.42), Vector2(0.2, 1.46)], 18)
	for row in 7:
		# Single bricks stand out here and there, rows shifted against each other.
		var h := 0.17 + row * 0.095
		var r := 0.485 if row < 3 else lerpf(0.47, 0.32, (row - 3) / 4.0)
		for i in 9:
			if (i * 7 + row * 3) % 4 == 0:
				continue
			var a := TAU * (i + 0.5 * (row % 2)) / 9.0
			if cos(a - PI / 2.0) > 0.86 and row < 4:
				continue
			s.use(BRICK_DARK if (i + row) % 3 else BRICK.lightened(0.12))
			s.box(kiln + Vector3(cos(a) * r, h, sin(a) * r), Vector3(0.03, 0.055, 0.14), Vector3(0, -a, 0), 0.008)
	for h in [0.34, 0.62, 1.02, 1.32]:
		var r: float = {0.34: 0.485, 0.62: 0.41, 1.02: 0.2, 1.32: 0.185}[h]
		s.use(Paint.METAL_DARK).lathe(kiln, [Vector2(r, h - 0.02), Vector2(r + 0.012, h), Vector2(r, h + 0.02)], 18)
	s.use(Paint.STONE_DARK).lathe(kiln, [Vector2(0.18, 1.43), Vector2(0.24, 1.47), Vector2(0.23, 1.53),
		Vector2(0.14, 1.53), Vector2(0.13, 1.4)], 14)
	s.use(HOT, 0.7).lathe(kiln, [Vector2(0.135, 1.47), Vector2(0.0, 1.47)], 12)
	# The mouth: an arch of stones round the fire.
	for i in 7:
		var a := PI * i / 6.0
		s.use(Paint.STONE if i % 2 else Paint.STONE_DARK)
		s.box(MOUTH + Vector3(cos(a) * 0.19, sin(a) * 0.19 - 0.03, 0.03), Vector3(0.09, 0.1, 0.14), Vector3(0, 0, a), 0.018)
	s.use(HOT, 1.0).ball(MOUTH + Vector3(0, -0.02, 0.02), Vector3(0.14, 0.15, 0.05), Vector3.ZERO, 12)
	s.use(Color(1.0, 0.9, 0.5), 1.0).ball(MOUTH + Vector3(0, -0.05, 0.05), Vector3(0.08, 0.08, 0.03), Vector3.ZERO, 10)
	# The metal runs out into a row of moulds.
	s.use(Paint.STONE_DARK).box(Vector3(-0.26, 0.09, 0.56), Vector3(0.16, 0.12, 0.34), Vector3.ZERO, 0.02)
	s.use(HOT, 1.0).box(Vector3(-0.26, 0.152, 0.55), Vector3(0.06, 0.012, 0.36), Vector3.ZERO, 0.003)
	s.use(Paint.STONE_DARK).box(Vector3(-0.14, 0.05, 0.8), Vector3(0.68, 0.1, 0.2), Vector3.ZERO, 0.02)
	for i in 4:
		s.use(HOT.lerp(STEEL, i / 3.0), 1.0 - 0.3 * i)
		s.box(Vector3(-0.38 + i * 0.16, 0.102, 0.8), Vector3(0.11, 0.02, 0.14), Vector3.ZERO, 0.006)
	# The shed: posts, a roof, tools on the wall, an anvil.
	for x in [0.3, 0.82]:
		for z in [-0.42, 0.22]:
			s.use(Paint.WOOD_DARK).rod(Vector3(x, 0, z), Vector3(x, 0.6, z), 0.036, 0.032, 6)
	s.use(Paint.PLASTER).box(Vector3(0.56, 0.3, -0.42), Vector3(0.52, 0.56, 0.05), Vector3.ZERO, 0.015)
	Ways.roof(s, Vector3(0.56, 0.58, -0.1), Vector3(0.7, 0.3, 0.84), 4)
	for i in 3:
		s.use(Paint.WOOD_PALE)
		s.rod(Vector3(0.42 + i * 0.13, 0.22, -0.38), Vector3(0.42 + i * 0.13, 0.44, -0.38), 0.011, 0.011, 5)
		s.use(Paint.METAL).box(Vector3(0.42 + i * 0.13, 0.45, -0.37), Vector3(0.07, 0.04, 0.03), Vector3.ZERO, 0.008)
	s.use(Paint.LOG).rod(Vector3(0.52, 0, 0.16), Vector3(0.52, 0.16, 0.16), 0.1, 0.09, 10)
	s.use(Paint.METAL_DARK).box(Vector3(0.52, 0.2, 0.16), Vector3(0.22, 0.09, 0.1), Vector3.ZERO, 0.02)
	s.rod(Vector3(0.62, 0.21, 0.16), Vector3(0.73, 0.23, 0.16), 0.04, 0.008, 8)
	# Finished ingots, coal.
	for i in 6:
		s.use(STEEL.lightened(0.1 * (i % 3)), 0.08)
		var spot: Vector2 = [Vector2(0, 0), Vector2(2, 0), Vector2(4, 0), Vector2(1, 1), Vector2(3, 1), Vector2(2, 2)][i]
		s.box(Vector3(0.62 + 0.065 * spot.x, 0.035 + 0.06 * spot.y, 0.62), Vector3(0.11, 0.055, 0.2), Vector3.ZERO, 0.014)
	for i in 7:
		s.use(Paint.INK.lightened(0.08 * (i % 2)))
		s.stone(Vector3(-0.8 + 0.09 * (i % 3), 0.04 + 0.06 * float(i > 4), 0.36 + 0.1 * (i / 3)), Vector3.ONE * 0.06, i)


## A drill under a steel tower on a rock full of green light.
static func pit(s: Sculpt) -> void:
	s.use(Paint.STONE_DARK).stone(Vector3(-0.05, 0.05, -0.32), Vector3(0.6, 0.34, 0.46), 3)
	s.use(Paint.STONE).stone(Vector3(0.52, 0.04, -0.42), Vector3(0.32, 0.36, 0.28), 6)
	for k in [[Vector3(-0.46, 0.18, -0.26), 0.34, -0.5], [Vector3(0.34, 0.24, -0.5), 0.3, 0.35],
			[Vector3(0.62, 0.22, -0.3), 0.22, 0.6], [Vector3(-0.3, 0.2, -0.6), 0.26, -0.2]]:
		var tip: Vector3 = k[0] + Vector3(k[2] * k[1], k[1], 0.08)
		s.use(RAYS, 0.8).rod(k[0], k[0].lerp(tip, 0.7), k[1] * 0.2, k[1] * 0.24, 6)
		s.rod(k[0].lerp(tip, 0.7), tip, k[1] * 0.24, 0.004, 6)
	# The shaft with its ring, and the tower over it.
	var shaft := Vector3(-0.05, 0, 0.02)
	s.use(Paint.METAL).lathe(shaft, [Vector2(0.27, 0.0), Vector2(0.27, 0.12), Vector2(0.2, 0.14), Vector2(0.19, 0.05)], 16)
	s.use(RAYS, 0.9).lathe(shaft, [Vector2(0.195, 0.07), Vector2(0.0, 0.05)], 14)
	for i in 12:
		var a := TAU * i / 12.0
		s.use(Paint.GOLD if i % 2 else Paint.INK)
		s.box(shaft + Vector3(cos(a) * 0.272, 0.06, sin(a) * 0.272), Vector3(0.012, 0.07, 0.13), Vector3(0, -a, 0), 0.003)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var foot := shaft + Vector3(x * 0.36, 0, z * 0.36)
			var head := shaft + Vector3(x * 0.1, 1.42, z * 0.1)
			s.use(STEEL).rod(foot, head, 0.032, 0.024, 6)
			s.use(Paint.STONE_DARK).box(foot + Vector3(0, 0.03, 0), Vector3(0.13, 0.07, 0.13), Vector3.ZERO, 0.02)
	for k in 4:
		var low := 0.24 + k * 0.29
		var r0 := lerpf(0.36, 0.1, low / 1.42)
		var r1 := lerpf(0.36, 0.1, (low + 0.27) / 1.42)
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI / 2.0)
			s.use(Paint.METAL_DARK)
			s.rod(shaft + turn * Vector3(-r0, low, r0), shaft + turn * Vector3(r1, low + 0.27, r1), 0.013, 0.013, 4)
			s.rod(shaft + turn * Vector3(-r0, low, r0), shaft + turn * Vector3(r0, low, r0), 0.015, 0.015, 4)
	s.use(Paint.RED).box(shaft + Vector3(0, 1.46, 0), Vector3(0.28, 0.1, 0.28), Vector3.ZERO, 0.025)
	s.use(Paint.WINDOW, 1.0).ball(shaft + Vector3(0, 1.56, 0), Vector3.ONE * 0.05, Vector3.ZERO, 8)
	# The hut where they put on their suits; drums with rings of light.
	s.use(Paint.STONE).box(Vector3(-0.62, 0.05, 0.42), Vector3(0.46, 0.1, 0.46), Vector3.ZERO, 0.02)
	s.use(Paint.PLASTER).box(Vector3(-0.62, 0.26, 0.42), Vector3(0.4, 0.36, 0.4), Vector3.ZERO, 0.03)
	Ways.roof(s, Vector3(-0.62, 0.42, 0.42), Vector3(0.54, 0.22, 0.56), 3)
	Houses.door(s, Vector3(-0.62, 0.08, 0.62), 0.27)
	for at: Vector3 in [Vector3(0.56, 0, 0.4), Vector3(0.74, 0, 0.26), Vector3(0.72, 0, 0.52)]:
		drum(s, at)
	_warning(s, Vector3(0.36, 0, 0.72), 0.0)


## Three glass cylinders in front of a hall of steel.
static func enricher(s: Sculpt) -> void:
	s.use(Paint.STONE).box(Vector3(0, 0.05, -0.02), Vector3(1.4, 0.1, 1.24), Vector3.ZERO, 0.03)
	for x in 6:
		for z in 2:
			s.use(Paint.STONE_DARK.lerp(Paint.STONE, 0.3 + 0.3 * ((x + z) % 2)))
			s.box(Vector3(-0.55 + x * 0.22, 0.102, 0.3 + z * 0.22), Vector3(0.2, 0.012, 0.2), Vector3.ZERO, 0.004)
	var hall := Vector3(0, 0.1, -0.34)
	s.use(Paint.PLASTER).box(hall + Vector3(0, 0.24, 0), Vector3(1.16, 0.5, 0.5), Vector3.ZERO, 0.04)
	for x in [-0.56, -0.2, 0.2, 0.56]:
		s.use(STEEL).box(hall + Vector3(x, 0.25, 0.25), Vector3(0.06, 0.52, 0.05), Vector3.ZERO, 0.012)
	Ways.roof(s, hall + Vector3(0, 0.48, 0), Vector3(1.28, 0.34, 0.68), 4)
	Houses.door(s, hall + Vector3(0, 0, 0.26), 0.32)
	for x in [-0.38, 0.38]:
		Houses.window(s, hall + Vector3(x, 0.3, 0.26), 0.13)
	# Feet and pipes of the cylinders; the rotors in them move.
	for at: Vector3 in ROTORS:
		s.use(Paint.METAL_DARK).lathe(at - Vector3(0, 0.03, 0), [Vector2(0.18, 0.0), Vector2(0.17, 0.07), Vector2(0.13, 0.09),
			Vector2(0.0, 0.09)], 14)
		s.use(RAYS, 0.7).lathe(at, [Vector2(0.176, 0.0), Vector2(0.182, 0.015), Vector2(0.176, 0.03)], 14)
		var over := at + Vector3(0, 0.78, 0)
		s.use(Paint.METAL).rod(over, over + Vector3(0, 0.09, 0), 0.05, 0.05, 8)
		s.rod(over + Vector3(0, 0.07, 0), Vector3(at.x, over.y + 0.07, -0.16), 0.03, 0.03, 8)
		s.ball(over + Vector3(0, 0.08, 0), Vector3.ONE * 0.052, Vector3.ZERO, 8)
		for i in 3:
			var a := TAU * i / 3.0 + 0.5
			var out := Vector3(cos(a), 0, sin(a)) * 0.185
			s.use(STEEL).rod(at + out, at + out * 0.95 + Vector3(0, 0.74, 0), 0.014, 0.014, 5)
		s.use(STEEL).lathe(at + Vector3(0, 0.72, 0), [Vector2(0.18, 0.0), Vector2(0.19, 0.03), Vector2(0.12, 0.08),
			Vector2(0.0, 0.08)], 14)
	drum(s, Vector3(0.8, 0.0, 0.0))
	drum(s, Vector3(0.78, 0.0, 0.2))
	_warning(s, Vector3(-0.76, 0, 0.66), 0.35)


## The cooling tower, and the core in its basin under a steel cage.
static func reactor(s: Sculpt) -> void:
	s.use(Paint.STONE).lathe(Vector3.ZERO, [Vector2(0.92, 0.0), Vector2(0.88, 0.08), Vector2(0.0, 0.08)], 24)
	for i in 20:
		var a := TAU * i / 20.0
		s.use(Paint.GOLD if i % 2 else Paint.INK)
		s.box(Vector3(cos(a) * 0.875, 0.085, sin(a) * 0.875), Vector3(0.07, 0.012, 0.25), Vector3(0, -a, 0), 0.003)
	# The tower: narrow in the middle, steam comes out on top.
	var skin := []
	for i in 11:
		var k := i / 10.0
		skin.append(Vector2(0.27 + 0.2 * pow(absf(k - 0.68) / 0.68, 1.7), 0.12 + k * 1.42))
	skin.append(Vector2(0.27, 1.54))
	skin.append(Vector2(0.25, 1.3))
	s.use(Paint.PLASTER).lathe(TOWER, skin, 22)
	for h in [0.32, 1.38]:
		var r := 0.27 + 0.2 * pow(absf((h - 0.12) / 1.42 - 0.68) / 0.68, 1.7)
		s.use(Paint.RED)
		s.lathe(TOWER, [Vector2(r + 0.004, h - 0.045), Vector2(r + 0.012, h), Vector2(r + 0.004, h + 0.045)], 22)
	for i in 9:
		var a := TAU * i / 9.0
		var out := Vector3(cos(a), 0, sin(a))
		s.use(STEEL)
		s.rod(TOWER + out * 0.52 + Vector3(0, 0.06, 0), TOWER + out * 0.45 + Vector3(0, 0.16, 0), 0.024, 0.024, 5)
		for k in 5:
			var h := 0.3 + k * 0.22
			var r := 0.275 + 0.2 * pow(absf((h - 0.12) / 1.42 - 0.68) / 0.68, 1.7)
			s.use(Paint.STONE)
			s.box(TOWER + out * r + Vector3(0, h, 0), Vector3(0.012, 0.1, 0.012), Vector3(0, -a, 0), 0.003)
	# The basin of the core.
	var basin := Vector3(CORE.x, 0, CORE.z)
	s.use(Paint.METAL).lathe(basin, [Vector2(0.4, 0.06), Vector2(0.4, 0.26), Vector2(0.36, 0.3), Vector2(0.3, 0.3),
		Vector2(0.3, 0.2)], 20)
	s.use(Paint.CRYSTAL, 0.8).lathe(basin, [Vector2(0.305, 0.24), Vector2(0.0, 0.24)], 18)
	s.use(Paint.BLUE).lathe(basin, [Vector2(0.404, 0.13), Vector2(0.41, 0.16), Vector2(0.404, 0.19)], 20)
	for i in 14:
		var a := TAU * i / 14.0
		s.use(Paint.METAL_DARK)
		s.ball(basin + Vector3(cos(a) * 0.33, 0.305, sin(a) * 0.33), Vector3.ONE * 0.018, Vector3.ZERO, 6)
	for i in 5:
		# Ribs that meet over the core.
		var a := TAU * i / 5.0 + 0.3
		var out := Vector3(cos(a), 0, sin(a))
		var last := basin + out * 0.36 + Vector3(0, 0.28, 0)
		for k in 5:
			var b := (k + 1) / 5.0 * PI / 2.0
			var next := basin + out * 0.36 * cos(b) + Vector3(0, 0.28 + 0.62 * sin(b), 0)
			s.use(STEEL).rod(last, next, 0.026, 0.025, 6)
			last = next
	s.use(Paint.GOLD).ball(basin + Vector3(0, 0.92, 0), Vector3(0.075, 0.05, 0.075), Vector3.ZERO, 10)
	Houses._antenna(s, basin + Vector3(0, 0.92, 0), 0.34)
	# Pipes between the two, a control room, poles that carry the power away.
	for k in 2:
		var h := 0.17 + k * 0.13
		var from := basin + Vector3(0.36, h, -0.1 - k * 0.08)
		s.use(Paint.METAL if k else Paint.RED).rod(from, TOWER + Vector3(-0.36, h, 0.14 - k * 0.08), 0.042, 0.042, 9)
	s.use(Paint.PLASTER).box(Vector3(-0.56, 0.25, -0.42), Vector3(0.4, 0.36, 0.36), Vector3.ZERO, 0.03)
	Ways.roof(s, Vector3(-0.56, 0.42, -0.42), Vector3(0.52, 0.2, 0.5), 3)
	Houses.window(s, Vector3(-0.56, 0.28, -0.23), 0.15)
	for x in [0.5, 0.76]:
		var foot := Vector3(x, 0.06, 0.42 - (x - 0.5) * 0.6)
		s.use(Paint.WOOD_DARK).rod(foot, foot + Vector3(0, 0.74, 0), 0.026, 0.02, 6)
		s.rod(foot + Vector3(-0.1, 0.64, 0.03), foot + Vector3(0.1, 0.64, -0.03), 0.015, 0.015, 5)
		for side in [-1.0, 1.0]:
			s.use(Paint.CRYSTAL, 0.8).ball(foot + Vector3(side * 0.09, 0.68, side * -0.027), Vector3(0.022, 0.035, 0.022),
				Vector3.ZERO, 7)
	_warning(s, Vector3(0.24, 0.06, 0.78), 0.1)


## A drum of uranium, striped and with a glowing lid.
static func drum(s: Sculpt, at: Vector3) -> void:
	s.use(Paint.GOLD).lathe(at, [Vector2(0.085, 0.0), Vector2(0.09, 0.01), Vector2(0.09, 0.19), Vector2(0.08, 0.2)], 12)
	s.use(Paint.INK).lathe(at, [Vector2(0.092, 0.07), Vector2(0.095, 0.1), Vector2(0.092, 0.13)], 12)
	s.use(RAYS, 0.9).lathe(at, [Vector2(0.078, 0.2), Vector2(0.05, 0.215), Vector2(0.0, 0.215)], 12)


## A yellow sign with the three blades.
static func _warning(s: Sculpt, at: Vector3, turn: float) -> void:
	s.use(Paint.WOOD_DARK).rod(at, at + Vector3(0, 0.3, 0), 0.018, 0.018, 5)
	s.inside(Transform3D(Basis(Vector3.UP, turn), at + Vector3(0, 0.36, 0.02)))
	s.use(Paint.GOLD, 0.25).rod(Vector3.ZERO, Vector3(0, 0, 0.02), 0.12, 0.12, 14)
	s.use(Paint.INK).rod(Vector3(0, 0, 0.02), Vector3(0, 0, 0.028), 0.02, 0.02, 8)
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2.0
		var fan := [Vector2.from_angle(a) * 0.035, Vector2.from_angle(a - 0.5) * 0.095, Vector2.from_angle(a) * 0.1,
			Vector2.from_angle(a + 0.5) * 0.095]
		s.plate(fan, 0.012, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.022)))
	s.inside(Transform3D.IDENTITY)


static func part(s: Sculpt, name: String) -> void:
	match name:
		"cart":
			s.use(Paint.METAL_DARK).box(Vector3(0, 0.17, 0), Vector3(0.27, 0.15, 0.3), Vector3.ZERO, 0.03)
			s.use(STEEL).box(Vector3(0, 0.24, 0), Vector3(0.31, 0.03, 0.34), Vector3.ZERO, 0.01)
			for i in 6:
				s.use(ORE.darkened(0.12 * (i % 3)), 0.06)
				s.stone(Vector3(-0.07 + 0.07 * (i % 3), 0.265, -0.06 + 0.11 * (i / 3)), Vector3(0.06, 0.05, 0.06), i)
			for x in [-RAILS, RAILS]:
				for z in [-0.09, 0.09]:
					s.use(Paint.INK).rod(Vector3(x - 0.015, 0.095, z), Vector3(x + 0.015, 0.095, z), 0.045, 0.045, 10)
		"winder":
			# Turns round the x axis.
			for x in [-0.025, 0.025]:
				for i in 12:
					var a := TAU * i / 12.0
					var b := TAU * (i + 1) / 12.0
					s.use(Paint.RED)
					s.rod(Vector3(x, sin(a) * 0.13, cos(a) * 0.13), Vector3(x, sin(b) * 0.13, cos(b) * 0.13), 0.014, 0.014, 5)
			for i in 4:
				var a := PI * i / 4.0
				var out := Vector3(0, sin(a), cos(a)) * 0.13
				s.use(Paint.METAL_DARK).rod(-out, out, 0.01, 0.01, 4)
			s.use(Paint.METAL_DARK).rod(Vector3(-0.15, 0, 0), Vector3(0.15, 0, 0), 0.018, 0.018, 7)
		"bellows":
			# Swells along y; the nozzle looks at the furnace.
			for i in 4:
				s.use(Paint.WOOD_DARK if i % 2 else Color(0.58, 0.34, 0.24))
				s.lathe(Vector3(0, i * 0.055, 0), [Vector2(0.13, 0.0), Vector2(0.165, 0.028), Vector2(0.13, 0.055)], 12)
			s.use(Paint.WOOD)
			s.lathe(Vector3(0, 0.22, 0), [Vector2(0.15, 0.0), Vector2(0.15, 0.03), Vector2(0.0, 0.03)], 12)
			s.use(Paint.METAL_DARK).rod(Vector3(0.12, 0.05, 0), Vector3(0.3, 0.08, 0.0), 0.04, 0.028, 8)
		"drill":
			for i in 14:
				var a := i * 0.9
				s.use(STEEL if i % 2 else Paint.METAL)
				s.box(Vector3(cos(a) * 0.05, 0.05 + i * 0.05, sin(a) * 0.05), Vector3(0.13, 0.03, 0.06), Vector3(0, -a, 0.3), 0.008)
			s.use(Paint.METAL_DARK).rod(Vector3(0, 0.0, 0), Vector3(0, 0.95, 0), 0.045, 0.045, 8)
			s.rod(Vector3(0, 0.06, 0), Vector3(0, -0.14, 0), 0.085, 0.004, 8)
			s.use(Paint.GOLD)
			s.lathe(Vector3(0, 0.82, 0), [Vector2(0.11, 0.0), Vector2(0.12, 0.05), Vector2(0.09, 0.1)], 10)
		"rotor":
			s.use(RAYS, 0.75).lathe(Vector3(0, 0.07, 0), [Vector2(0.1, 0.0), Vector2(0.125, 0.06), Vector2(0.125, 0.58),
				Vector2(0.1, 0.64)], 14)
			for i in 3:
				var a := TAU * i / 3.0
				var out := Vector3(cos(a), 0, sin(a)) * 0.125
				s.use(Color.WHITE, 0.7)
				s.rod(out + Vector3(0, 0.1, 0), out.rotated(Vector3.UP, 1.1) + Vector3(0, 0.68, 0), 0.02, 0.02, 5)
		"core":
			for i in 7:
				var out := Vector3(cos(i * TAU / 6.0), 0, sin(i * TAU / 6.0)) * (0.15 if i < 6 else 0.0)
				var high := 0.3 if i < 6 else 0.4
				s.use(RAYS, 1.0).rod(out, out + Vector3(0, high, 0), 0.034, 0.034, 8)
				s.use(Paint.METAL).rod(out + Vector3(0, high, 0), out + Vector3(0, high + 0.05, 0), 0.042, 0.036, 8)
		"mail":
			# Steel plates round a watch post, riveted.
			for i in 7:
				var a := TAU * i / 7.0 + PI / 2.0 + PI / 7.0
				var out := Vector3(cos(a), 0, sin(a))
				s.use(STEEL.darkened(0.08 * (i % 2)), 0.05)
				s.box(out * 0.4 + Vector3(0, 0.56, 0), Vector3(0.05, 0.62, 0.32), Vector3(0, -a, 0.09), 0.02)
				for h in [0.32, 0.8]:
					s.use(Paint.GOLD)
					s.ball(out * (0.465 - h * 0.05) + Vector3(0, h, 0), Vector3.ONE * 0.026, Vector3.ZERO, 6)
			s.use(Paint.METAL_DARK)
			s.lathe(Vector3.ZERO, [Vector2(0.42, 0.88), Vector2(0.45, 0.91), Vector2(0.41, 0.94)], 16)
			for i in 9:
				var a := TAU * i / 9.0
				var out := Vector3(cos(a), 0, sin(a))
				s.use(STEEL).box(out * 0.5 + Vector3(0, 1.22, 0), Vector3(0.04, 0.22, 0.24), Vector3(0, -a, 0), 0.015)
		"twin":
			# Two barrels on a swivel; they look along +z.
			s.use(Paint.METAL_DARK)
			s.lathe(Vector3.ZERO, [Vector2(0.13, -0.05), Vector2(0.15, 0.0), Vector2(0.1, 0.09), Vector2(0.0, 0.1)], 12)
			for side in [-1.0, 1.0]:
				s.use(STEEL, 0.05)
				s.rod(Vector3(side * 0.1, 0.04, -0.12), Vector3(side * 0.1, 0.07, 0.5), 0.062, 0.05, 10)
				s.use(Paint.GOLD)
				s.rod(Vector3(side * 0.1, 0.055, 0.18), Vector3(side * 0.1, 0.057, 0.23), 0.068, 0.066, 10)
				s.use(Paint.CRYSTAL, 1.0)
				s.ball(Vector3(side * 0.1, 0.07, 0.5), Vector3(0.04, 0.04, 0.02), Vector3.ZERO, 8)
		"armour":
			# What a heavy Rauscher wears: a helmet with a slit, spikes, a belt.
			s.use(STEEL.darkened(0.25)).lathe(Vector3(0, 0.22, -0.01), [
				Vector2(0.235, 0.1), Vector2(0.24, 0.13), Vector2(0.2, 0.19), Vector2(0.11, 0.245), Vector2(0.0, 0.26)], 14)
			s.use(Paint.METAL_DARK)
			s.lathe(Vector3(0, 0.22, 0), [Vector2(0.225, -0.13), Vector2(0.245, -0.1), Vector2(0.225, -0.07)], 14)
			for side in [-1.0, 1.0]:
				s.use(STEEL.darkened(0.12))
				s.box(Vector3(side * 0.215, 0.24, 0.06), Vector3(0.05, 0.22, 0.2), Vector3(0, side * 0.3, 0), 0.02)
				s.use(Paint.STEM).rod(Vector3(side * 0.17, 0.4, 0), Vector3(side * 0.33, 0.56, 0.05), 0.055, 0.005, 7)
			s.use(Paint.STEM).rod(Vector3(0, 0.46, 0.02), Vector3(0, 0.64, 0.05), 0.05, 0.004, 7)
			for i in 5:
				var a := PI * (i + 0.5) / 5.0
				s.use(Paint.GOLD)
				s.ball(Vector3(cos(a) * 0.236, 0.345, sin(a) * 0.236 - 0.01), Vector3.ONE * 0.02, Vector3.ZERO, 6)


## The wares of these houses, see Creatures.
static func ware(s: Sculpt, name: String) -> void:
	match name:
		"ore":
			s.use(Paint.STONE_DARK).stone(Vector3(0, 0.045, 0), Vector3(0.1, 0.07, 0.08), 4)
			for i in 4:
				var a := i * 1.7 + 0.4
				s.use(ORE if i % 2 else Paint.GOLD, 0.25)
				s.ball(Vector3(cos(a) * 0.065, 0.07 + 0.012 * i, sin(a) * 0.055), Vector3.ONE * 0.027, Vector3.ZERO, 6)
		"metal":
			for i in 3:
				var at := Vector3([-0.065, 0.065, 0.0][i], 0.025 + 0.048 * float(i == 2), 0)
				s.use(STEEL.lightened(0.12 * i), 0.12).box(at, Vector3(0.115, 0.045, 0.2), Vector3.ZERO, 0.014)
		"uranium":
			s.use(Paint.WOOD).box(Vector3(0, 0.035, 0), Vector3(0.2, 0.06, 0.16), Vector3.ZERO, 0.012)
			for i in 4:
				var foot := Vector3(-0.05 + 0.034 * i, 0.05, 0.03 * (i % 2 * 2 - 1))
				s.use(RAYS, 0.85).rod(foot, foot + Vector3(-0.03 + 0.02 * i, 0.1 + 0.02 * (i % 2), 0), 0.03, 0.004, 5)
		"fuel":
			for i in 3:
				var at := Vector3([-0.05, 0.05, 0.0][i], 0.035 + 0.06 * float(i == 2), 0)
				s.use(RAYS, 1.0).rod(at - Vector3(0, 0, 0.09), at + Vector3(0, 0, 0.09), 0.03, 0.03, 8)
				for side in [-1.0, 1.0]:
					s.use(Paint.METAL).rod(at + Vector3(0, 0, side * 0.085), at + Vector3(0, 0, side * 0.125), 0.038, 0.034, 8)
