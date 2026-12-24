class_name Creatures
extends RefCounted
## Everybody who walks around, their eyes, tools and wares, as meshes for
## Crowd. One unit is a tenth of the planet's radius, faces look towards +z,
## feet stand at the origin.

static var _meshes := {}


static func mesh(name: String) -> ArrayMesh:
	if _meshes.has(name):
		return _meshes[name]
	var s := Sculpt.new()
	match name:
		"glimmer":
			_glimmer(s, Paint.GLIMMER)
		"glimmer_eyes":
			_eyes(s, 0.052, 0.17, 0.108, Vector3(0.022, 0.036, 0.016))
		"helmet":
			s.use(Color(1.0, 0.5, 0.2)).lathe(Vector3(0, 0.245, -0.005), [
				Vector2(0.15, 0.0), Vector2(0.12, 0.02), Vector2(0.105, 0.07), Vector2(0.06, 0.11), Vector2(0.0, 0.12)], 12)
		"hammer":
			s.use(Paint.WOOD_PALE).rod(Vector3(0, 0, 0), Vector3(0, 0.0, 0.2), 0.016)
			s.use(Paint.METAL_DARK).box(Vector3(0, 0, 0.2), Vector3(0.06, 0.13, 0.06), Vector3.ZERO, 0.015)
		"bob":
			_bob(s)
		"bob_eyes":
			_eyes(s, 0.1, 0.36, 0.245, Vector3(0.034, 0.062, 0.02))
		"rauscher":
			_rauscher(s)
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
			s.use(Paint.LOG).rod(Vector3(-0.13, 0.05, 0), Vector3(0.13, 0.05, 0), 0.05, 0.05, 9)
			s.use(Paint.WOOD_PALE).rod(Vector3(0.13, 0.05, 0), Vector3(0.136, 0.05, 0), 0.038, 0.038, 9)
			s.rod(Vector3(-0.13, 0.05, 0), Vector3(-0.136, 0.05, 0), 0.038, 0.038, 9)
		"plank":
			for i in 3:
				s.use(Paint.WOOD_PALE.darkened(0.08 * (i % 2)))
				s.box(Vector3(0.008 * (i % 2), 0.018 + i * 0.034, 0), Vector3(0.27, 0.03, 0.11), Vector3.ZERO, 0.008)
		"stone":
			s.use(Paint.STONE).stone(Vector3(0, 0.05, 0), Vector3(0.1, 0.075, 0.085), 4)
		"flag":
			s.use(Paint.WOOD_DARK).rod(Vector3.ZERO, Vector3(0, 0.62, 0), 0.025, 0.018)
			s.use(Paint.GOLD).ball(Vector3(0, 0.64, 0), Vector3.ONE * 0.035, Vector3.ZERO, 8)
			s.use(Paint.STONE).stone(Vector3(0, 0.02, 0), Vector3(0.1, 0.06, 0.1), 2)
		"hat":
			s.use(Color.WHITE).lathe(Vector3(0, 0.235, -0.01), [
				Vector2(0.125, 0.0), Vector2(0.115, 0.03), Vector2(0.06, 0.13), Vector2(0.0, 0.24)], 9)
		"cloth":
			s.use(Paint.RED).box(Vector3(0.12, 0, 0), Vector3(0.22, 0.17, 0.016), Vector3.ZERO, 0.007)
			s.use(Paint.GOLD).ball(Vector3(0.11, 0, 0.0), Vector3(0.035, 0.035, 0.014), Vector3.ZERO, 8)
		"bolt":
			s.use(Color(0.8, 0.98, 1.0), 1.0).ball(Vector3.ZERO, Vector3(0.035, 0.035, 0.16), Vector3.ZERO, 8)
	_meshes[name] = s.done()
	return _meshes[name]


static func _eyes(s: Sculpt, apart: float, high: float, front: float, size: Vector3) -> void:
	for side in [-1.0, 1.0]:
		var at := Vector3(side * apart, high, front)
		s.use(Paint.INK).ball(at, size, Vector3(0, side * 0.35, 0), 10)
		s.use(Color.WHITE, 0.9).ball(at + Vector3(-size.x * 0.3, size.y * 0.4, size.z * 0.85),
			size * 0.36, Vector3.ZERO, 6)


## Bob's people: small drops of light with a sprout on the head.
static func _glimmer(s: Sculpt, skin: Color) -> void:
	for side in [-1.0, 1.0]:
		s.use(skin.darkened(0.28)).ball(Vector3(side * 0.05, 0.015, 0.02), Vector3(0.035, 0.02, 0.05), Vector3.ZERO, 7)
		s.use(skin, 0.15).ball(Vector3(side * 0.125, 0.12, 0.02), Vector3(0.026, 0.05, 0.026), Vector3(0, 0, side * 0.5), 7)
	s.use(skin, 0.22).lathe(Vector3.ZERO, [
		Vector2(0.0, 0.015), Vector2(0.075, 0.02), Vector2(0.122, 0.07), Vector2(0.128, 0.13), Vector2(0.115, 0.19),
		Vector2(0.08, 0.245), Vector2(0.03, 0.275), Vector2(0.0, 0.28)], 14)
	s.use(Paint.GLIMMER_PALE, 0.3).ball(Vector3(0, 0.09, 0.075), Vector3(0.075, 0.065, 0.05), Vector3.ZERO, 10)
	for side in [-1.0, 1.0]:
		s.use(Color(1.0, 0.55, 0.42), 0.1).ball(Vector3(side * 0.085, 0.135, 0.088), Vector3(0.02, 0.013, 0.012),
			Vector3(0, side * 0.6, 0), 6)
	s.use(Paint.LEAF).rod(Vector3(0, 0.27, 0), Vector3(0, 0.33, -0.01), 0.01)
	s.use(Paint.LEAF_PALE).ball(Vector3(0.035, 0.345, -0.01), Vector3(0.042, 0.012, 0.022), Vector3(0, 0, 0.5), 7)
	s.ball(Vector3(-0.035, 0.345, -0.01), Vector3(0.042, 0.012, 0.022), Vector3(0, 0, -0.5), 7)


## Bob: one big warm head, as in his own game, here with the conqueror's
## crown and cape.
static func _bob(s: Sculpt) -> void:
	for side in [-1.0, 1.0]:
		s.use(Paint.BOB.darkened(0.3)).ball(Vector3(side * 0.1, 0.03, 0.04), Vector3(0.07, 0.035, 0.1), Vector3.ZERO, 10)
	s.use(Paint.RED).lathe(Vector3(0, 0.03, -0.07), [
		Vector2(0.27, 0.0), Vector2(0.22, 0.12), Vector2(0.2, 0.22)], 14)
	s.use(Paint.BOB, 0.2).ball(Vector3(0, 0.33, 0), Vector3(0.27, 0.265, 0.26), Vector3.ZERO, 22)
	for side in [-1.0, 1.0]:
		s.use(Color(1.0, 0.52, 0.36), 0.1).ball(Vector3(side * 0.17, 0.27, 0.19), Vector3(0.04, 0.024, 0.02),
			Vector3(0, side * 0.7, 0), 8)
	for i in 5:
		var a := (i - 2) * 0.24
		s.use(Paint.INK).ball(Vector3(sin(a) * 0.12, 0.265 - cos(a) * 0.035 + 0.02, 0.252 - absf(a) * 0.02),
			Vector3(0.014, 0.011, 0.01), Vector3.ZERO, 6)
	var top := Vector3(0, 0.55, -0.01)
	var band := [Vector2(0.135, 0.0), Vector2(0.15, 0.01), Vector2(0.15, 0.06), Vector2(0.13, 0.065)]
	s.use(Paint.GOLD, 0.15).lathe(top, band, 14)
	for i in 5:
		var a := TAU * i / 5.0 + PI / 2.0
		var foot := top + Vector3(cos(a) * 0.14, 0.05, sin(a) * 0.14)
		s.use(Paint.GOLD, 0.15).rod(foot, foot + Vector3(cos(a) * 0.02, 0.1, sin(a) * 0.02), 0.042, 0.004, 6)
		s.use(Paint.RED, 0.4).ball(foot + Vector3(cos(a) * 0.022, 0.1, sin(a) * 0.022), Vector3.ONE * 0.016, Vector3.ZERO, 6)


## A knot of noise: spikes, one eye, too many teeth.
static func _rauscher(s: Sculpt) -> void:
	for side in [-1.0, 1.0]:
		s.use(Paint.RAUSCHER_DARK).ball(Vector3(side * 0.1, 0.03, 0.03), Vector3(0.06, 0.035, 0.09), Vector3.ZERO, 8)
	s.use(Paint.RAUSCHER).ball(Vector3(0, 0.22, 0), Vector3(0.21, 0.195, 0.2), Vector3.ZERO, 16)
	for i in 17:
		var y := 1.0 - 1.45 * i / 16.0
		var r := sqrt(1.0 - y * y)
		var a := i * 2.4
		var dir := Vector3(cos(a) * r, y, sin(a) * r)
		if dir.z > 0.45 and dir.y < 0.75:
			continue  # the face stays free
		var foot := Vector3(0, 0.22, 0) + dir * 0.17
		s.use(Paint.RAUSCHER_DARK).rod(foot, foot + dir * (0.15 + 0.05 * (i % 3)) + Vector3(0, 0.02, -0.03), 0.045, 0.003, 6)
	s.use(Paint.RAUSCHER_DARK).ball(Vector3(0, 0.25, 0.165), Vector3(0.115, 0.11, 0.05), Vector3.ZERO, 14)
	s.box(Vector3(0, 0.345, 0.185), Vector3(0.21, 0.045, 0.07), Vector3(0.3, 0, 0.12), 0.02)
	s.use(Paint.INK).ball(Vector3(0, 0.115, 0.165), Vector3(0.09, 0.035, 0.03), Vector3.ZERO, 10)
	for i in 4:
		var x := -0.055 + i * 0.037
		s.use(Paint.STEM).rod(Vector3(x, 0.138, 0.188), Vector3(x, 0.1, 0.194), 0.015, 0.002, 5)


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
