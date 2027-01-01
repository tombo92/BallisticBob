class_name Study
extends RefCounted
## The researchers' hut: a wide mushroom with a dome to watch the sky from, a
## brass telescope, and a bench outside full of things that turn and bubble.
## Same frame as Houses.

const CAP := Color(0.36, 0.42, 0.78)
const BRASS := Color(0.9, 0.68, 0.3)
const COPPER := Color(0.6, 0.84, 0.76)
const LAMP := Vector3(-0.56, 0.5, 0.5)


static func hut(s: Sculpt) -> void:
	s.use(Paint.STONE_DARK).lathe(Vector3.ZERO, [Vector2(0.74, 0.0), Vector2(0.7, 0.08), Vector2(0.0, 0.08)], 18)
	s.use(Paint.PLASTER).lathe(Vector3.ZERO, [Vector2(0.5, 0.06), Vector2(0.44, 0.36), Vector2(0.47, 0.72),
			Vector2(0.0, 0.76)], 16)
	# The cap, open at the top for the dome.
	s.use(CAP).lathe(Vector3(0, 0.68, 0), [Vector2(0.34, -0.05), Vector2(0.86, 0.0), Vector2(0.74, 0.2),
			Vector2(0.44, 0.36), Vector2(0.3, 0.4), Vector2(0.0, 0.4)], 20)
	for i in 7:
		var a := TAU * i / 7.0 + 0.25
		s.use(Color.WHITE, 0.2).ball(Vector3(cos(a) * 0.64, 0.95, sin(a) * 0.64), Vector3(0.085, 0.045, 0.085),
				Vector3.ZERO, 8)
	for i in 18:
		var out := Vector3(cos(TAU * i / 18.0), 0, sin(TAU * i / 18.0))
		s.use(Paint.PLASTER.darkened(0.15)).rod(out * 0.44 + Vector3(0, 0.66, 0), out * 0.8 + Vector3(0, 0.67, 0),
				0.014, 0.008, 4)
	_dome(s)
	Houses.door(s, Vector3(0.0, 0.06, 0.46), 0.36)
	for x: float in [-0.27, 0.27]:
		s.use(BRASS).ball(Vector3(x, 0.42, 0.385), Vector3(0.1, 0.1, 0.05), Vector3(0, x * 1.9, 0), 12)
		s.use(Paint.WINDOW, 0.9).ball(Vector3(x * 1.03, 0.42, 0.4), Vector3(0.075, 0.075, 0.05), Vector3(0, x * 1.9, 0), 12)
	_bench(s)
	Houses.lantern(s, LAMP - Vector3(0, 0.42, 0))


## A copper dome with a slit, and the telescope that looks out of it.
static func _dome(s: Sculpt) -> void:
	s.use(Paint.PLASTER).lathe(Vector3(0, 1.04, 0), [Vector2(0.31, 0.0), Vector2(0.31, 0.12), Vector2(0.0, 0.12)], 16)
	s.use(BRASS).lathe(Vector3(0, 1.14, 0), [Vector2(0.3, -0.01), Vector2(0.345, 0.01), Vector2(0.3, 0.04)], 16)
	s.use(COPPER).lathe(Vector3(0, 1.17, 0), [Vector2(0.31, 0.0), Vector2(0.28, 0.14), Vector2(0.18, 0.25),
			Vector2(0.0, 0.3)], 16)
	s.use(Paint.INK).box(Vector3(0.1, 1.33, 0.19), Vector3(0.13, 0.22, 0.16), Vector3(-0.75, 0.45, 0), 0.02)
	var foot := Vector3(0.06, 1.28, 0.12)
	var tip := Vector3(0.3, 1.66, 0.56)
	s.use(BRASS).rod(foot, foot.lerp(tip, 0.55), 0.062, 0.062, 10)
	s.rod(foot.lerp(tip, 0.5), tip, 0.085, 0.09, 10)
	s.use(Paint.WOOD_DARK).rod(foot.lerp(tip, 0.48), foot.lerp(tip, 0.56), 0.1, 0.1, 10)
	s.use(Paint.CRYSTAL, 0.8).rod(foot.lerp(tip, 0.985), foot.lerp(tip, 1.01), 0.075, 0.07, 10)


## The bench: a wheel on trial, a flask and a pile of books.
static func _bench(s: Sculpt) -> void:
	var at := Vector3(0.74, 0, 0.3)
	s.use(Paint.WOOD_PALE).box(at + Vector3(0, 0.27, 0), Vector3(0.5, 0.05, 0.28), Vector3.ZERO, 0.01)
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.1, 0.1]:
			s.use(Paint.WOOD_DARK).rod(at + Vector3(x, 0, z), at + Vector3(x, 0.26, z), 0.022, 0.022, 5)
	var hub := at + Vector3(-0.12, 0.45, -0.02)
	s.use(BRASS).rod(hub - Vector3(0, 0, 0.025), hub + Vector3(0, 0, 0.025), 0.11, 0.11, 12)
	for i in 8:
		var a := TAU * i / 8.0
		s.box(hub + Vector3(cos(a), sin(a), 0) * 0.125, Vector3(0.05, 0.045, 0.045), Vector3(0, 0, a), 0.01)
	s.use(Paint.WOOD_DARK).rod(hub - Vector3(0, 0, 0.05), hub + Vector3(0, 0, 0.05), 0.03, 0.03, 8)
	s.use(Color(0.45, 0.95, 0.6), 0.6).ball(at + Vector3(0.08, 0.36, 0.03), Vector3(0.06, 0.06, 0.06), Vector3.ZERO, 10)
	s.use(Color(0.85, 0.95, 1.0)).rod(at + Vector3(0.08, 0.4, 0.03), at + Vector3(0.08, 0.5, 0.03), 0.02, 0.026, 8)
	for i in 3:
		s.use([Paint.RED, CAP, Paint.GOLD][i])
		s.box(at + Vector3(0.19, 0.315 + i * 0.04, -0.03), Vector3(0.1, 0.036, 0.14), Vector3(0, 0.25 * i, 0), 0.005)
