class_name Creatures
extends RefCounted
## Everybody who walks around, their eyes, tools and wares, as meshes for
## Crowd. One unit is a tenth of the planet's radius, faces look towards +z,
## feet stand at the origin.

const LAVA := Color(1.0, 0.33, 0.22)
const HIDE := Color(0.3, 0.72, 0.66)  ## of the skitterlings
const BLISTER := Color(1.0, 0.38, 0.78)  ## on the backs of the Rauscher

static var _meshes := {}


static func mesh(name: String) -> ArrayMesh:
	if _meshes.has(name):
		return _meshes[name]
	var s := Sculpt.new()
	s.plain = Grain.Kind.CLOTH
	match name:
		"skitter":
			_skitter(s)
		"skitter_leg":
			# Hip at the origin, the foot out to +x and on the ground 0.11 below.
			var knee := Vector3(0.09, 0.05, 0)
			s.use(HIDE.darkened(0.3)).rod(Vector3.ZERO, knee, 0.022, 0.018, 6)
			s.rod(knee, Vector3(0.12, -0.11, 0), 0.018, 0.008, 6)
		"suit":
			_suit(s)
		"suit_trim":
			_suit_trim(s)
		"face":
			_eyes(s, 0.042, 0.33, 0.103, Vector3(0.019, 0.03, 0.013))
		"arm":
			s.use(Paint.METAL).rod(Vector3.ZERO, Vector3(0, -0.12, 0), 0.037, 0.034, 8)
			s.ball(Vector3.ZERO, Vector3.ONE * 0.04, Vector3.ZERO, 8)
		"glove":
			s.use(Color.WHITE).ball(Vector3(0, -0.145, 0), Vector3.ONE * 0.04, Vector3.ZERO, 8)
		"boot":
			s.use(Paint.METAL_DARK).ball(Vector3(0, 0.03, 0.02), Vector3(0.05, 0.035, 0.066), Vector3.ZERO, 8)
		"native":
			_native(s)
		"native_trim":
			_native_trim(s)
		"gear":
			_gear(s)
		"paw":
			s.use(Paint.GLIMMER, 0.12).rod(Vector3.ZERO, Vector3(0, -0.13, 0), 0.03, 0.028, 8)
			s.ball(Vector3.ZERO, Vector3.ONE * 0.032, Vector3.ZERO, 8)
			s.ball(Vector3(0, -0.145, 0), Vector3.ONE * 0.036, Vector3.ZERO, 8)
		"foot":
			s.use(Paint.GLIMMER.darkened(0.12), 0.05).ball(Vector3(0, 0.025, 0.02), Vector3(0.043, 0.03, 0.062), Vector3.ZERO, 8)
		"bulb":
			s.use(Color(1.0, 0.88, 0.4), 1.0).ball(Vector3(0, 0.06, 0), Vector3(0.07, 0.078, 0.07), Vector3.ZERO, 12)
			s.use(Paint.METAL_DARK).rod(Vector3(0, -0.045, 0), Vector3(0, -0.005, 0), 0.03, 0.036, 8)
			for i in 6:
				var a := TAU * i / 6.0
				var out := Vector3(cos(a), sin(a), 0)
				s.use(Color(1.0, 0.88, 0.4), 1.0).rod(Vector3(0, 0.06, 0) + out * 0.1, Vector3(0, 0.06, 0) + out * 0.135,
						0.01, 0.006, 5)
		"hammer":
			s.use(Paint.WOOD_PALE).rod(Vector3(0, 0, 0), Vector3(0, 0.0, 0.2), 0.016)
			s.use(Paint.METAL_DARK).box(Vector3(0, 0, 0.2), Vector3(0.06, 0.13, 0.06), Vector3.ZERO, 0.015)
		"rauscher":
			_rauscher(s)
		"friend":
			s.coat = {Paint.RAUSCHER: Color(0.4, 0.74, 0.95), Paint.RAUSCHER_DARK: Color(0.24, 0.5, 0.8)}
			_rauscher(s)
			for i in 5:
				var out := Vector3(cos(i * TAU / 5.0), 0, sin(i * TAU / 5.0)) * 0.06
				s.use(Color.WHITE).ball(Vector3(0, 0.5, 0) + out, Vector3(0.045, 0.02, 0.045), Vector3.ZERO, 8)
			s.use(Paint.GOLD).ball(Vector3(0, 0.51, 0), Vector3.ONE * 0.035, Vector3.ZERO, 8)
			s.use(Paint.LEAF).rod(Vector3(0, 0.38, 0), Vector3(0, 0.5, 0), 0.014)
		"friend_eye":
			s.use(Color.WHITE, 0.4).ball(Vector3(0, 0.25, 0.185), Vector3(0.09, 0.09, 0.05), Vector3.ZERO, 12)
			s.use(Paint.INK).ball(Vector3(0, 0.245, 0.225), Vector3(0.045, 0.05, 0.015), Vector3.ZERO, 10)
			s.use(Color.WHITE, 1.0).ball(Vector3(-0.02, 0.275, 0.237), Vector3(0.016, 0.016, 0.008), Vector3.ZERO, 6)
		"tar_bubble":
			s.use(Paint.RAUSCHER, 0.3).ball(Vector3.ZERO, Vector3.ONE * 0.05, Vector3.ZERO, 8)
			s.use(Color(1.0, 0.75, 1.0), 0.8).ball(Vector3(-0.016, 0.02, 0.035), Vector3.ONE * 0.013, Vector3.ZERO, 6)
		"tar_puddle":
			_tar_puddle(s)
		"chief_crown":
			_crown(s)
		"rauscher_eye":
			s.use(Paint.EYE, 1.0).ball(Vector3(0, 0.25, 0.185), Vector3(0.085, 0.085, 0.05), Vector3.ZERO, 12)
			s.use(Color.WHITE, 1.0).ball(Vector3(-0.025, 0.28, 0.225), Vector3(0.02, 0.02, 0.012), Vector3.ZERO, 6)
			s.use(Paint.INK).ball(Vector3(0, 0.245, 0.228), Vector3(0.022, 0.045, 0.012), Vector3.ZERO, 8)
		"pod":
			_pod(s)
		"flame":
			s.use(Color(1.0, 0.55, 0.2), 1.0).rod(Vector3.ZERO, Vector3(0, -0.75, 0), 0.17, 0.005, 9)
			s.use(Color(1.0, 0.93, 0.65), 1.0).rod(Vector3(0, 0.02, 0), Vector3(0, -0.4, 0), 0.1, 0.005, 8)
		"log":
			# A young mushroom as it was felled, lying on its side.
			s.use(Paint.STEM).rod(Vector3(-0.11, 0.05, 0), Vector3(0.05, 0.05, 0), 0.028, 0.036, 8)
			s.use(Paint.CAPS[0]).ball(Vector3(0.08, 0.06, 0), Vector3(0.055, 0.085, 0.085), Vector3.ZERO, 10)
			s.use(Color(1.0, 0.96, 0.9)).ball(Vector3(0.12, 0.1, 0.02), Vector3.ONE * 0.018, Vector3.ZERO, 6)
			s.ball(Vector3(0.11, 0.07, -0.06), Vector3.ONE * 0.015, Vector3.ZERO, 6)
		"dried":
			# Two dried mushrooms tied up: wrinkled stalks, caps shrunk and dark.
			stalk(s, Vector3(-0.005, 0.045, -0.035), 0.22, 0.036)
			stalk(s, Vector3(0.015, 0.05, 0.04), 0.19, 0.032)
			s.use(Paint.WOOD_DARK).box(Vector3(-0.02, 0.05, 0), Vector3(0.022, 0.085, 0.16), Vector3.ZERO, 0.01)
		"plank":
			for i in 3:
				s.use(Paint.WOOD_PALE.darkened(0.08 * (i % 2)))
				s.box(Vector3(0.008 * (i % 2), 0.018 + i * 0.034, 0), Vector3(0.27, 0.03, 0.11), Vector3.ZERO, 0.008)
		"stone":
			s.use(Paint.STONE).stone(Vector3(0, 0.05, 0), Vector3(0.1, 0.075, 0.085), 4)
		"water":
			s.use(Paint.WOOD).lathe(Vector3.ZERO, [Vector2(0.0, 0.004), Vector2(0.075, 0.004), Vector2(0.098, 0.12),
					Vector2(0.084,
				0.12), Vector2(0.08, 0.1)], 12)
			for h in [0.03, 0.09]:
				s.use(Paint.METAL_DARK).lathe(Vector3.ZERO, [Vector2(0.081 + h * 0.18, h - 0.008), Vector2(0.084 + h * 0.18,
					h + 0.008)], 12)
			s.use(Color(0.25, 0.72, 0.95), 0.35).lathe(Vector3.ZERO, [Vector2(0.082, 0.102), Vector2(0.0, 0.108)], 12)
			for i in 6:
				var a := PI * i / 6.0
				var b := PI * (i + 1) / 6.0
				s.use(Paint.METAL_DARK).rod(Vector3(cos(a) * 0.092, 0.11 + sin(a) * 0.075, 0), Vector3(cos(b) * 0.092,
					0.11 + sin(b) * 0.075, 0), 0.007, 0.007, 4)
		"food":
			s.use(Paint.GOLD.darkened(0.25)).lathe(Vector3.ZERO, [Vector2(0.0, 0.004), Vector2(0.09, 0.004),
					Vector2(0.125, 0.075),
				Vector2(0.108, 0.075), Vector2(0.09, 0.05)], 12)
			for i in 7:
				var a := i * 2.4
				var out := Vector3(cos(a), 0, sin(a)) * (0.065 if i > 0 else 0.0)
				s.use([Paint.RED, Paint.GOLD, Paint.LEAF_PALE, Color(0.72, 0.38, 0.8)][i % 4])
				s.ball(out + Vector3(0, 0.09 + 0.02 * float(i == 0), 0), Vector3.ONE * 0.042, Vector3.ZERO, 7)
			s.use(Paint.LEAF).frond(Vector3(0.02, 0.12, 0), Vector3(0.09, 0.17, 0.03), 0.04)
			s.frond(Vector3(-0.02, 0.12, 0), Vector3(-0.07, 0.18, -0.03), 0.04)
		"ore", "metal", "uranium", "fuel":
			Foundry.ware(s, name)
		"flag":
			s.use(Paint.WOOD_DARK).rod(Vector3.ZERO, Vector3(0, 0.62, 0), 0.025, 0.018)
			s.use(Paint.GOLD).ball(Vector3(0, 0.64, 0), Vector3.ONE * 0.035, Vector3.ZERO, 8)
			s.use(Paint.STONE).stone(Vector3(0, 0.02, 0), Vector3(0.1, 0.06, 0.1), 2)
		"bolt":
			s.use(Color(0.8, 0.98, 1.0), 1.0).ball(Vector3.ZERO, Vector3(0.035, 0.035, 0.16), Vector3.ZERO, 8)
		"foe_tower":
			_foe_tower(s)
		"foe_thorn":
			_thorns(s, 6, 0.06, 0.3, 0.62, 0.08, -0.03)
			s.use(Paint.RAUSCHER_DARK).rod(Vector3.ZERO, Vector3(0.06, 0.45, 0), 0.11, 0.06, 7)
			s.rod(Vector3(0.06, 0.45, 0), Vector3(0.02, 0.95, 0.04), 0.06, 0.004, 7)
			_rubble(s, 3, 0.26, 0.1)
		"foe_rock":
			s.use(Paint.RAUSCHER.lerp(Paint.RAUSCHER_DARK, 0.4))
			s.rock(Vector3(0, 0.15, 0), Vector3(0.34, 0.55, 0.3), 4, 11).rock(Vector3(0.28, 0.05, 0.14),
				Vector3(0.2, 0.22, 0.18), 9)
			for i in 3:
				var out := Vector3(cos(i * 2.2), 0, sin(i * 2.2)) * 0.27
				s.use(LAVA, 0.75).rod(out, out * 1.5 + Vector3(0, 0.3 - 0.07 * i, 0), 0.045, 0.004, 5)
		"keep":
			_keep(s)
		"banner":
			_banner(s)
		"shell":
			_shell(s)
		"foe_ship":
			s.use(Paint.RAUSCHER).ball(Vector3.ZERO, Vector3(0.25, 0.2, 0.5), Vector3.ZERO, 12)
			s.use(Paint.EYE, 1.0).ball(Vector3(0, 0.08, 0.4), Vector3(0.1, 0.08, 0.1), Vector3.ZERO, 10)
			for side in [-1.0, 1.0]:
				s.use(Paint.RAUSCHER_DARK).rod(Vector3(side * 0.2, 0, 0), Vector3(side * 0.7, 0.1, -0.4), 0.08, 0.01, 5)
			s.use(Color(1.0, 0.4, 0.3), 1.0).rod(Vector3(0, 0, -0.4), Vector3(0, 0, -1.8), 0.14, 0.004, 9)
	_meshes[name] = s.done()
	return _meshes[name]


static func _eyes(s: Sculpt, apart: float, high: float, front: float, size: Vector3) -> void:
	for side in [-1.0, 1.0]:
		var at := Vector3(side * apart, high, front)
		s.use(Paint.INK).ball(at, size, Vector3(0, side * 0.35, 0), 10)
		s.use(Color.WHITE, 0.9).ball(at + Vector3(-size.x * 0.3, size.y * 0.4, size.z * 0.85),
			size * 0.36, Vector3.ZERO, 6)


## A glimmer as Bob first met them: the same round head, a sprout on top, a
## skirt of leaves.
static func _native(s: Sculpt) -> void:
	s.use(Paint.GLIMMER, 0.12).lathe(Vector3.ZERO, [
		Vector2(0.0, 0.03), Vector2(0.08, 0.035), Vector2(0.105, 0.09), Vector2(0.092, 0.17), Vector2(0.05, 0.24)], 12)
	s.use(Paint.GLIMMER.lightened(0.45), 0.12).ball(Vector3(0, 0.14, 0.052), Vector3(0.062, 0.07, 0.05), Vector3.ZERO, 10)
	s.use(Paint.GLIMMER, 0.2).ball(Vector3(0, 0.32, 0), Vector3(0.122, 0.115, 0.115), Vector3.ZERO, 16)
	for side in [-1.0, 1.0]:
		s.use(Paint.GLIMMER.darkened(0.08), 0.12).ball(Vector3(side * 0.118, 0.35, -0.01), Vector3(0.03, 0.045, 0.02),
			Vector3(0, 0, -side * 0.5), 8)
		s.use(Color(1.0, 0.55, 0.4), 0.1).ball(Vector3(side * 0.075, 0.295, 0.092), Vector3(0.018, 0.011, 0.008),
			Vector3(0, side * 0.6, 0), 6)
	s.use(Paint.INK).ball(Vector3(0, 0.287, 0.112), Vector3(0.016, 0.011, 0.006), Vector3.ZERO, 6)
	s.use(Paint.LEAF).rod(Vector3(0, 0.42, 0), Vector3(0.012, 0.49, 0), 0.01, 0.007, 5)
	s.use(Paint.LEAF_PALE).frond(Vector3(0.012, 0.485, 0), Vector3(0.1, 0.54, 0.02), 0.06)
	s.use(Paint.LEAF).frond(Vector3(0.012, 0.485, 0), Vector3(-0.075, 0.535, 0.01), 0.055)
	for i in 11:
		var a := TAU * i / 11.0
		var out := Vector3(cos(a), 0, sin(a))
		s.use(Paint.LEAF.lerp(Paint.LEAF_PALE, 0.5 * (i % 3)))
		s.frond(out * 0.095 + Vector3(0, 0.13, 0), out * 0.15 + Vector3(0, 0.035 + 0.01 * (i % 2), 0), 0.075)


## What they put on as soon as they have learned a job: goggles made from
## the wreck's glass and a belt with tools.
static func _gear(s: Sculpt) -> void:
	for side in [-1.0, 1.0]:
		s.use(Paint.GOLD).rod(Vector3(side * 0.045, 0.39, 0.075), Vector3(side * 0.047, 0.397, 0.112), 0.038, 0.036, 10)
		s.use(Color(0.45, 0.88, 1.0), 0.45).ball(Vector3(side * 0.047, 0.397, 0.112), Vector3(0.028, 0.028, 0.012),
			Vector3.ZERO, 8)
	s.use(Paint.WOOD_DARK).lathe(Vector3.ZERO, [Vector2(0.12, 0.36), Vector2(0.126, 0.374), Vector2(0.119, 0.388)], 14)
	s.lathe(Vector3.ZERO, [Vector2(0.106, 0.118), Vector2(0.114, 0.13), Vector2(0.106, 0.145)], 12)
	s.use(Paint.GOLD).box(Vector3(0, 0.131, 0.112), Vector3(0.036, 0.03, 0.012), Vector3.ZERO, 0.004)
	s.use(Paint.WOOD).box(Vector3(0.098, 0.11, 0.05), Vector3(0.035, 0.05, 0.045), Vector3.ZERO, 0.01)
	s.use(Paint.METAL).rod(Vector3(0.1, 0.12, 0.05), Vector3(0.105, 0.175, 0.052), 0.008, 0.008, 5)


## White here is painted in the colour of the job: beads and a feather.
static func _native_trim(s: Sculpt) -> void:
	for i in 10:
		var a := TAU * i / 10.0
		s.use(Color.WHITE).ball(Vector3(cos(a) * 0.075, 0.212, sin(a) * 0.075), Vector3.ONE * 0.017, Vector3.ZERO, 6)
	s.lathe(Vector3.ZERO, [Vector2(0.112, 0.375), Vector2(0.118, 0.385), Vector2(0.11, 0.398)], 14)
	s.frond(Vector3(-0.1, 0.38, -0.03), Vector3(-0.17, 0.52, -0.06), 0.05)


## A glimmer in its suit; the helmet round the face belongs to the trim.
static func _suit(s: Sculpt) -> void:
	s.use(Paint.METAL).lathe(Vector3.ZERO, [
		Vector2(0.0, 0.035), Vector2(0.09, 0.035), Vector2(0.135, 0.09), Vector2(0.122, 0.19), Vector2(0.08, 0.24)], 12)
	s.lathe(Vector3.ZERO, [Vector2(0.1, 0.21), Vector2(0.125, 0.24), Vector2(0.12, 0.262)], 12)
	s.use(Paint.CRYSTAL, 1.0).ball(Vector3(0.0, 0.17, 0.12), Vector3(0.022, 0.022, 0.012), Vector3.ZERO, 6)
	s.use(Paint.GLIMMER, 0.22).ball(Vector3(0, 0.32, 0), Vector3(0.115, 0.11, 0.112), Vector3.ZERO, 14)
	for side in [-1.0, 1.0]:
		s.use(Color(1.0, 0.55, 0.42), 0.1).ball(Vector3(side * 0.076, 0.29, 0.085), Vector3(0.018, 0.011, 0.01),
			Vector3(0, side * 0.7, 0), 6)


## The parts in the colour of the job.
static func _suit_trim(s: Sculpt) -> void:
	s.use(Color.WHITE).lathe(Vector3.ZERO, [Vector2(0.138, 0.095), Vector2(0.134, 0.135)], 12)
	s.ball(Vector3(0, 0.325, -0.035), Vector3(0.135, 0.13, 0.115), Vector3.ZERO, 14)
	for i in 10:
		var a := PI * (i / 10.0 * 1.3 - 0.15)
		var b := PI * ((i + 1) / 10.0 * 1.3 - 0.15)
		s.rod(Vector3(cos(a) * 0.132, 0.32 + sin(a) * 0.13, 0.03), Vector3(cos(b) * 0.132, 0.32 + sin(b) * 0.13, 0.03),
			0.017, 0.017, 5)
	s.box(Vector3(0, 0.15, -0.135), Vector3(0.15, 0.17, 0.075), Vector3.ZERO, 0.025)
	s.rod(Vector3(0.08, 0.43, -0.03), Vector3(0.1, 0.52, -0.03), 0.008, 0.008, 4)
	s.use(Color.WHITE, 0.8).ball(Vector3(0.1, 0.53, -0.03), Vector3.ONE * 0.021, Vector3.ZERO, 6)


static func _foe_tower(s: Sculpt) -> void:
	s.use(Paint.RAUSCHER_DARK).lathe(Vector3.ZERO, [
		Vector2(0.52, -0.05), Vector2(0.42, 0.1), Vector2(0.3, 0.34), Vector2(0.24, 0.7), Vector2(0.23, 1.08),
		Vector2(0.36, 1.32), Vector2(0.37, 1.4), Vector2(0.26, 1.48), Vector2(0.15, 1.75), Vector2(0.0, 2.15)], 12)
	_ribs(s, 6, 0.27, 1.3, 0.05)
	for side in 3:
		var a := side * 2.1
		var out := Vector3(cos(a), 0, sin(a))
		s.use(Paint.RAUSCHER).ball(out * 0.23 + Vector3(0, 1.12, 0), Vector3(0.15, 0.17, 0.15), Vector3.ZERO, 10)
		s.use(Paint.EYE, 1.0).ball(out * 0.3 + Vector3(0, 1.12, 0), Vector3.ONE * 0.1, Vector3.ZERO, 10)
		s.use(Paint.INK).ball(out * 0.385 + Vector3(0, 1.12, 0), Vector3(0.025, 0.06, 0.025), Vector3.ZERO, 6)
		var gap := Vector3(cos(a + 1.05), 0, sin(a + 1.05))
		s.use(LAVA, 0.9).box(gap * 0.25 + Vector3(0, 0.72, 0), Vector3(0.05, 0.2, 0.05), Vector3(0, -a - 1.05, 0), 0.02)
	_thorns(s, 9, 0.36, 0.42, 0.55, 0.075)
	_thorns(s, 8, 0.34, 0.17, 0.3, 0.045, 1.36)
	_rubble(s, 7, 0.55, 0.11)


## Ribs like roots that climb a tower, with lava between them.
static func _ribs(s: Sculpt, count: int, wide: float, high: float, thick: float) -> void:
	for i in count:
		var out := Vector3(cos(TAU * i / count), 0, sin(TAU * i / count))
		s.use(Paint.RAUSCHER)
		s.rod(out * wide * 2.1 - Vector3(0, 0.05, 0), out * wide * 1.25 + Vector3(0, high * 0.28, 0), thick * 1.4, thick, 6)
		s.rod(out * wide * 1.25 + Vector3(0, high * 0.28, 0), out * wide * 0.88 + Vector3(0, high * 0.8, 0),
			thick, thick * 0.8, 6)
		s.rod(out * wide * 0.88 + Vector3(0, high * 0.8, 0), out * wide * 1.4 + Vector3(0, high * 1.05, 0),
			thick * 0.8, thick * 0.6, 6)


## A ring of bent thorns that lean `far` outwards and rise by `high`.
static func _thorns(s: Sculpt, count: int, wide: float, far: float, high: float, thick: float, at := 0.05) -> void:
	for i in count:
		var a := TAU * (i + 0.3) / count
		var out := Vector3(cos(a), 0, sin(a))
		var long := 0.75 + 0.35 * fposmod(i * 0.618, 1.0)
		var foot := out * wide + Vector3(0, at, 0)
		var knee := foot + (out * far * 0.7 + Vector3(0, high * 0.35, 0)) * long
		s.use(Paint.RAUSCHER_DARK.lightened(0.08 * (i % 2))).rod(foot, knee, thick, thick * 0.65, 6)
		s.rod(knee, knee + (out * far * 0.25 + Vector3(0, high * 0.75, 0)) * long, thick * 0.65, 0.004, 6)


## Broken rock and embers round the foot.
static func _rubble(s: Sculpt, count: int, wide: float, size: float) -> void:
	for i in count:
		var a := i * 2.4
		var at := Vector3(cos(a), 0, sin(a)) * wide * (0.9 + 0.3 * fposmod(i * 0.618, 1.0))
		var big := size * (0.6 + 0.7 * fposmod(i * 0.414, 1.0))
		s.use(Paint.RAUSCHER.lerp(Paint.RAUSCHER_DARK, 0.5)).rock(at, Vector3(big, big * 0.8, big), i + 3, 7)
		if i % 3 == 0:
			s.use(LAVA, 0.9).ball(at * 1.12, Vector3(0.05, 0.03, 0.05), Vector3.ZERO, 6)


## The Rauscher's keep: a crown of thorns round one huge eye.
static func _keep(s: Sculpt) -> void:
	s.use(Paint.RAUSCHER_DARK).lathe(Vector3.ZERO, [
		Vector2(1.05, -0.05), Vector2(0.92, 0.18), Vector2(0.78, 0.4), Vector2(0.62, 0.85), Vector2(0.62, 1.02),
		Vector2(0.76, 1.3), Vector2(0.77, 1.4), Vector2(0.58, 1.5), Vector2(0.44, 1.8), Vector2(0.26, 2.05),
		Vector2(0.0, 2.55)], 16)
	_ribs(s, 9, 0.7, 1.35, 0.09)
	# The eye with its lids, and what glows behind the slits.
	s.use(Paint.RAUSCHER).ball(Vector3(0, 1.15, 0.56), Vector3(0.36, 0.38, 0.18), Vector3.ZERO, 16)
	s.use(Paint.EYE, 1.0).ball(Vector3(0, 1.15, 0.63), Vector3(0.28, 0.28, 0.16), Vector3.ZERO, 16)
	s.use(Paint.INK).ball(Vector3(0, 1.15, 0.77), Vector3(0.07, 0.2, 0.05), Vector3.ZERO, 10)
	s.use(Paint.RAUSCHER_DARK).box(Vector3(0, 1.45, 0.68), Vector3(0.62, 0.13, 0.2), Vector3(0.35, 0, 0.1), 0.05)
	for i in 9:
		var out := Vector3(cos(i * 0.7 + 0.35), 0, sin(i * 0.7 + 0.35))
		if out.z > 0.8:
			continue
		s.use(LAVA, 0.9).box(out * 0.66 + Vector3(0, 0.95, 0), Vector3(0.07, 0.22, 0.07), Vector3(0, -i * 0.7, 0), 0.02)
		s.use(LAVA, 0.9).box(out * 0.86 + Vector3(0, 0.32, 0), Vector3(0.07, 0.13, 0.07), Vector3(0, -i * 0.7, 0), 0.02)
	_thorns(s, 11, 0.85, 0.45, 0.95, 0.13)
	_thorns(s, 12, 0.7, 0.24, 0.45, 0.07, 1.38)
	_rubble(s, 11, 1.15, 0.17)


## Bob's flag on a captured fort.
static func _banner(s: Sculpt) -> void:
	s.use(Paint.WOOD).rod(Vector3.ZERO, Vector3(0, 1.0, 0), 0.03)
	s.use(Paint.GOLD).ball(Vector3(0, 1.02, 0), Vector3.ONE * 0.05, Vector3.ZERO, 8)
	s.use(Color(0.2, 0.55, 1.0), 0.25).box(Vector3(0.27, 0.82, 0), Vector3(0.5, 0.32, 0.03), Vector3(0, 0, 0.06), 0.012)
	s.use(Paint.GOLD, 0.2).ball(Vector3(0.27, 0.82, 0.0), Vector3(0.09, 0.09, 0.03), Vector3.ZERO, 10)


## A stone from a cannon, glowing hot.
static func _shell(s: Sculpt) -> void:
	s.use(Color(0.62, 0.46, 0.42), 0.15).stone(Vector3(0, -0.16, 0), Vector3.ONE * 0.36, 3)


## A knot of noise: spikes, one eye, too many teeth.
## A small grazer of the woods: six legs, two eyes on stalks, a lit tail.
static func _skitter(s: Sculpt) -> void:
	var hide := HIDE
	s.use(hide).ball(Vector3(0, 0.13, 0), Vector3(0.12, 0.09, 0.16), Vector3.ZERO, 12)
	for i in 3:
		s.use(Color(0.72, 0.42, 0.9)).ball(Vector3(0, 0.21 - i * 0.012, 0.06 - i * 0.07), Vector3.ONE * 0.03,
				Vector3.ZERO, 8)
	for side in [-1.0, 1.0]:
		var eye := Vector3(side * 0.06, 0.27, 0.17)
		s.use(hide).rod(Vector3(side * 0.035, 0.17, 0.12), eye, 0.016, 0.012, 6)
		s.use(Color(1.0, 0.92, 0.5), 0.9).ball(eye, Vector3.ONE * 0.033, Vector3.ZERO, 8)
		s.use(Paint.INK).ball(eye + Vector3(0, 0, 0.028), Vector3.ONE * 0.013, Vector3.ZERO, 6)
	s.use(hide.darkened(0.2)).rod(Vector3(0, 0.14, -0.14), Vector3(0, 0.24, -0.26), 0.026, 0.01, 6)
	s.use(Color(0.5, 1.0, 0.85), 1.0).ball(Vector3(0, 0.25, -0.27), Vector3.ONE * 0.03, Vector3.ZERO, 8)


## A lump of bubbling tar with one big eye and too many teeth: soft, glossy and
## dripping. TarFoe makes it wobble and boil.
static func _rauscher(s: Sculpt) -> void:
	var tar: Color = Paint.RAUSCHER
	var skin: Color = Paint.RAUSCHER_DARK
	# A broad foot that has sagged, the belly and a lolling tip.
	s.use(tar, 0.18).lathe(Vector3.ZERO, [
		Vector2(0.0, 0.0), Vector2(0.24, 0.015), Vector2(0.215, 0.07), Vector2(0.19, 0.16), Vector2(0.195, 0.24),
		Vector2(0.165, 0.33), Vector2(0.095, 0.39), Vector2(0.0, 0.405)], 16)
	s.use(tar, 0.05).ball(Vector3(-0.035, 0.405, -0.02), Vector3(0.07, 0.06, 0.065), Vector3.ZERO, 10)
	s.ball(Vector3(-0.07, 0.46, -0.035), Vector3(0.036, 0.042, 0.034), Vector3.ZERO, 8)
	for i in 9:
		var a := i * 2.4 + 0.5
		var at := Vector3(cos(a) * 0.19, 0.07 + 0.033 * (i % 6), sin(a) * 0.19)
		if at.z > 0.08 and at.y > 0.08:
			continue  # the face stays free
		s.use(skin if i % 3 == 0 else tar, 0.15).ball(at, Vector3.ONE * (0.045 + 0.012 * (i % 3)), Vector3.ZERO, 10)
	# Blisters that glow, so the back shows against the tar it stands on.
	for i in 5:
		var a := PI + (i - 2) * 0.62
		var at := Vector3(sin(a + PI) * 0.175, 0.13 + 0.055 * (i % 3), cos(a) * 0.185)
		s.use(BLISTER, 0.85).ball(at, Vector3.ONE * (0.026 + 0.008 * (i % 2)), Vector3.ZERO, 8)
	s.use(BLISTER, 0.85).ball(Vector3(-0.07, 0.5, -0.035), Vector3.ONE * 0.022, Vector3.ZERO, 8)
	# Stubby arms that drip.
	for side in [-1.0, 1.0]:
		var hand := Vector3(side * 0.27, 0.12, 0.07)
		s.use(tar, 0.05).rod(Vector3(side * 0.16, 0.21, 0.02), hand, 0.05, 0.035, 8)
		s.ball(hand, Vector3.ONE * 0.048, Vector3.ZERO, 10)
		s.use(skin, 0.2).ball(hand + Vector3(0, -0.06, 0), Vector3(0.016, 0.028, 0.016), Vector3.ZERO, 6)
	# Wet light on top.
	s.use(Color(0.95, 0.75, 1.0), 0.7)
	s.ball(Vector3(-0.1, 0.34, 0.08), Vector3(0.028, 0.02, 0.012), Vector3(-0.5, -0.7, 0), 8)
	s.ball(Vector3(-0.135, 0.3, 0.09), Vector3.ONE * 0.01, Vector3.ZERO, 6)
	s.use(skin, 0.1).ball(Vector3(0, 0.25, 0.165), Vector3(0.115, 0.11, 0.05), Vector3.ZERO, 14)
	s.use(tar).box(Vector3(0, 0.345, 0.185), Vector3(0.21, 0.045, 0.07), Vector3(0.3, 0, 0.12), 0.02)
	s.use(Paint.INK).ball(Vector3(0, 0.115, 0.175), Vector3(0.095, 0.042, 0.035), Vector3.ZERO, 10)
	for i in 4:
		var x := -0.055 + i * 0.037
		s.use(Paint.STEM).rod(Vector3(x, 0.145, 0.205), Vector3(x, 0.1, 0.212), 0.015, 0.002, 5)


static func _tar_puddle(s: Sculpt) -> void:
	s.use(Paint.RAUSCHER_DARK.darkened(0.25), 0.05).ball(Vector3.ZERO, Vector3(0.29, 0.016, 0.27), Vector3.ZERO, 14)
	for i in 5:
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a)) * (0.27 + 0.04 * (i % 2))
		s.ball(out, Vector3(0.07, 0.014, 0.065), Vector3.ZERO, 8)


## What only the chieftain of a camp wears.
static func _crown(s: Sculpt) -> void:
	s.use(Paint.GOLD, 0.25).lathe(Vector3.ZERO, [Vector2(0.115, 0.375), Vector2(0.125, 0.41), Vector2(0.11, 0.42)], 14)
	for i in 7:
		var a := TAU * i / 7.0 + PI / 2.0
		var out := Vector3(cos(a), 0, sin(a))
		var tip := out * 0.165 + Vector3(0, 0.54, 0)
		s.use(Paint.GOLD, 0.25).rod(out * 0.118 + Vector3(0, 0.405, 0), tip, 0.028, 0.004, 6)
		s.use(Color(1.0, 0.35, 0.45), 0.9).ball(tip, Vector3.ONE * 0.017, Vector3.ZERO, 6)


static func _pod(s: Sculpt) -> void:
	s.use(Paint.RAUSCHER).lathe(Vector3.ZERO, [
		Vector2(0.0, 0.0), Vector2(0.16, 0.04), Vector2(0.27, 0.22), Vector2(0.3, 0.45), Vector2(0.22, 0.72),
		Vector2(0.08, 0.9), Vector2(0.0, 0.93)], 12)
	for i in 4:
		var a := TAU * i / 4.0
		var out := Vector3(cos(a), 0, sin(a))
		s.use(Paint.RAUSCHER_DARK).rod(out * 0.24 + Vector3(0, 0.3, 0), out * 0.46 + Vector3(0, -0.06, 0), 0.06, 0.012, 6)
		var eye := out.rotated(Vector3.UP, PI / 4.0) * 0.28 + Vector3(0, 0.5, 0)
		s.use(Paint.EYE, 0.95).ball(eye, Vector3.ONE * 0.055, Vector3.ZERO, 8)


## One dried mushroom lying along x: a bent, ringed, straw-pale stalk with its
## shrunken cap at one end.
static func stalk(s: Sculpt, at: Vector3, long: float, thick: float) -> void:
	var pale := Color(0.87, 0.74, 0.52)
	var last := at + Vector3(-long / 2.0, 0, 0)
	for i in 4:
		var next := at + Vector3(-long / 2.0 + long * (i + 1) / 4.0, sin(PI * (i + 1) / 4.0) * thick * 0.35, 0)
		var wide := thick * (1.0 if i % 2 == 0 else 0.78)
		s.use(pale.darkened(0.1 * (i % 2))).rod(last, next, wide, thick * (0.78 if i % 2 == 0 else 1.0), 8)
		last = next
	s.use(Color(0.55, 0.24, 0.17)).ball(last + Vector3(thick * 0.55, 0, 0),
			Vector3(thick * 0.9, thick * 1.55, thick * 1.55), Vector3.ZERO, 9)
	s.use(pale).ball(last + Vector3(thick * 1.35, thick * 0.5, thick * 0.4), Vector3.ONE * thick * 0.28, Vector3.ZERO, 5)
