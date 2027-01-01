class_name Warmth
extends RefCounted
## What stands on a frozen moon: the mushroom stove, the heat well, and the
## blocks of ice with Glimmers in them. Same frame as Houses.

const FIRE := Vector3(0.0, 0.24, 0.44)  ## in the mouth of the stove
const FLUE := Vector3(0.0, 1.5, -0.04)
const VENT := Vector3(0.0, 1.16, 0.0)  ## where the heat well steams
const COPPER := Color(0.86, 0.5, 0.3)
const ICE := Color(0.72, 0.9, 1.0)


## A round clay stove under a mushroom cap, with stalks stacked beside it.
static func stove(s: Sculpt) -> void:
	s.use(Paint.STONE_DARK).lathe(Vector3.ZERO, [Vector2(0.72, 0.0), Vector2(0.68, 0.1), Vector2(0.0, 0.1)], 18)
	s.use(Foundry.BRICK).lathe(Vector3.ZERO, [
		Vector2(0.52, 0.08), Vector2(0.55, 0.3), Vector2(0.48, 0.6), Vector2(0.32, 0.82), Vector2(0.0, 0.86)], 18)
	for h in [0.36, 0.66]:
		var r := 0.555 if h < 0.5 else 0.46
		s.use(Paint.METAL_DARK)
		s.lathe(Vector3.ZERO, [Vector2(r, h - 0.025), Vector2(r + 0.014, h), Vector2(r, h + 0.025)], 18)
	# The mouth, with an arch of stones round it.
	s.use(Paint.INK).ball(Vector3(0, 0.24, 0.46), Vector3(0.21, 0.2, 0.12), Vector3.ZERO, 12)
	for i in 7:
		var a := PI * i / 6.0
		s.use(Paint.STONE if i % 2 else Paint.STONE_DARK)
		s.box(Vector3(cos(a) * 0.25, 0.2 + sin(a) * 0.25, 0.53), Vector3(0.11, 0.1, 0.12), Vector3(0, 0, a), 0.03)
	s.use(Paint.STONE).box(Vector3(0, 0.07, 0.62), Vector3(0.56, 0.08, 0.26), Vector3.ZERO, 0.03)
	# The flue wears a red cap.
	s.use(Paint.STEM).rod(Vector3(0, 0.8, -0.04), Vector3(0, 1.3, -0.04), 0.17, 0.13, 12)
	s.use(Paint.RED).lathe(Vector3(0, 1.22, -0.04), [
		Vector2(0.0, 0.0), Vector2(0.42, -0.02), Vector2(0.44, 0.04), Vector2(0.34, 0.17), Vector2(0.14, 0.25),
		Vector2(0.1, 0.25), Vector2(0.09, 0.16), Vector2(0.0, 0.16)], 18)
	for i in 6:
		var a := i * TAU / 6.0 + 0.4
		s.use(Paint.STEM)
		s.ball(Vector3(cos(a) * 0.34, 1.35, -0.04 + sin(a) * 0.34), Vector3(0.05, 0.03, 0.05), Vector3.ZERO, 7)
	for i in 5:
		s.use(Paint.WOOD_PALE if i % 2 else Paint.WOOD)
		var at := Vector3(0.7, 0.06 + 0.09 * floorf(i / 3.0), -0.12 + 0.11 * (i % 3) + 0.05 * floorf(i / 3.0))
		s.rod(at + Vector3(-0.16, 0, 0), at + Vector3(0.2, 0, 0), 0.05, 0.045, 7)


## A stone basin over the spring, copper pipes that carry the heat away.
static func heatwell(s: Sculpt) -> void:
	s.use(Paint.STONE_DARK).lathe(Vector3.ZERO, [Vector2(0.78, 0.0), Vector2(0.74, 0.1), Vector2(0.0, 0.1)], 20)
	s.use(Paint.STONE).lathe(Vector3.ZERO, [
		Vector2(0.5, 0.08), Vector2(0.48, 0.34), Vector2(0.52, 0.38), Vector2(0.4, 0.4), Vector2(0.38, 0.3),
		Vector2(0.0, 0.3)], 18)
	s.use(Color(0.35, 0.85, 0.85), 0.35).lathe(Vector3.ZERO, [Vector2(0.385, 0.34), Vector2(0.0, 0.34)], 18)
	for i in 4:
		var a := i * TAU / 4.0 + PI / 4.0
		var foot := Vector3(cos(a) * 0.46, 0.34, sin(a) * 0.46)
		s.use(Paint.WOOD_DARK).rod(foot, Vector3(cos(a) * 0.14, 1.1, sin(a) * 0.14), 0.045, 0.035, 7)
		# Out of the basin, down and away over the ground.
		var out := Vector3(cos(a + PI / 4.0), 0, sin(a + PI / 4.0))
		s.use(COPPER).rod(out * 0.42 + Vector3(0, 0.44, 0), out * 0.66 + Vector3(0, 0.4, 0), 0.055, 0.055, 9)
		s.rod(out * 0.66 + Vector3(0, 0.42, 0), out * 0.7 + Vector3(0, 0.06, 0), 0.055, 0.055, 9)
		s.rod(out * 0.68 + Vector3(0, 0.06, 0), out * 0.92 + Vector3(0, 0.03, 0), 0.055, 0.05, 9)
	s.use(COPPER).rod(Vector3(0, 0.3, 0), Vector3(0, 1.06, 0), 0.09, 0.09, 12)
	for h in [0.55, 0.8]:
		s.use(Paint.METAL_DARK).lathe(Vector3.ZERO, [Vector2(0.09, h - 0.03), Vector2(0.125, h), Vector2(0.09, h + 0.03)], 12)
	s.use(COPPER.darkened(0.15)).lathe(Vector3(0, 1.04, 0), [
		Vector2(0.09, 0.0), Vector2(0.22, 0.04), Vector2(0.2, 0.1), Vector2(0.07, 0.12), Vector2(0.0, 0.1)], 14)
	s.use(Paint.RED).lathe(Vector3(0.0, 0.68, 0.13), [Vector2(0.0, -0.02), Vector2(0.11, -0.01), Vector2(0.11, 0.01),
		Vector2(0.0, 0.02)], 10)


## A tower of the Fizzers that breathes cold: tar below, a crown of ice round an
## eye that never blinks.
static func cold_tower(s: Sculpt) -> void:
	s.use(Paint.RAUSCHER_DARK).lathe(Vector3.ZERO, [
		Vector2(0.56, -0.05), Vector2(0.44, 0.12), Vector2(0.31, 0.36), Vector2(0.25, 0.8), Vector2(0.24, 1.15),
		Vector2(0.34, 1.36), Vector2(0.0, 1.42)], 14)
	for i in 9:
		var a := i * TAU / 9.0
		var out := Vector3(cos(a), 0, sin(a))
		var high := 0.5 + 0.28 * ((i * 4) % 3)
		s.use(ICE if i % 2 else ICE.lightened(0.3), 0.22)
		s.rod(out * 0.46 + Vector3(0, -0.04, 0), out * 0.34 + Vector3(0, high, 0), 0.12, 0.004, 5)
		s.rod(out * 0.27 + Vector3(0, 1.28, 0), out * 0.5 + Vector3(0, 1.72 + 0.12 * (i % 2), 0), 0.07, 0.003, 5)
	s.use(Color(0.6, 0.92, 1.0), 0.9).ball(Vector3(0, 1.62, 0), Vector3(0.21, 0.24, 0.21), Vector3.ZERO, 14)
	for side in 3:
		var a := side * TAU / 3.0 + 0.5
		var out := Vector3(cos(a), 0, sin(a))
		s.use(Paint.INK).ball(out * 0.17 + Vector3(0, 1.63, 0), Vector3(0.05, 0.12, 0.05), Vector3.ZERO, 8)
		s.use(Color(0.5, 0.88, 1.0), 0.8)
		s.box(out * 0.27 + Vector3(0, 0.86, 0), Vector3(0.05, 0.24, 0.05), Vector3(0, -a, 0), 0.02)


## Jagged ice behind somebody and low shards before them, so that one sees who
## sits there.
static func block(s: Sculpt) -> void:
	for i in 8:
		var a := i * TAU / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		var back := 0.5 - 0.5 * out.z  # 1 behind, 0 in front
		var high := lerpf(0.13, 0.62, back) * (0.8 + 0.2 * ((i * 3) % 4) / 3.0)
		s.use(ICE if i % 2 else ICE.lightened(0.35), 0.16)
		s.stone(out * 0.36 + Vector3(0, high * 0.45, 0), Vector3(0.18, high, 0.16), i + 3)


static var _block: ArrayMesh
static var _tower: ArrayMesh


static func block_mesh() -> ArrayMesh:
	if _block == null:
		var s := Sculpt.new()
		block(s)
		_block = s.done()
	return _block


static func tower_mesh() -> ArrayMesh:
	if _tower == null:
		var s := Sculpt.new()
		cold_tower(s)
		_tower = s.done()
	return _tower
