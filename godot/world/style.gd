class_name Style
extends RefCounted
## How a village looks that follows a way of game/ideas.gd: colours of roofs,
## walls and cloth, small things at the houses, and what grows between them.
## "" is the look everybody starts with.

const COATS := {
	"craft": {
		Paint.ROOF: Color(0.95, 0.66, 0.2), Paint.ROOF_DARK: Color(0.74, 0.42, 0.12),
		Paint.RED: Color(0.38, 0.68, 0.3), Paint.PLASTER: Color(1.0, 0.93, 0.76),
		Paint.BLUE: Color(0.42, 0.66, 0.34), Paint.BLUE_DARK: Color(0.26, 0.46, 0.22),
		Paint.CAPS[0]: Color(0.97, 0.56, 0.2),
	},
	"guard": {
		Paint.ROOF: Color(0.33, 0.37, 0.52), Paint.ROOF_DARK: Color(0.2, 0.22, 0.35),
		Paint.RED: Color(0.9, 0.2, 0.2), Paint.PLASTER: Color(0.83, 0.8, 0.78),
		Paint.BLUE: Color(0.76, 0.22, 0.22), Paint.BLUE_DARK: Color(0.5, 0.13, 0.15),
		Paint.CAPS[0]: Color(0.5, 0.14, 0.22),
	},
	"star": {
		Paint.ROOF: Color(0.16, 0.68, 0.72), Paint.ROOF_DARK: Color(0.09, 0.42, 0.55),
		Paint.RED: Color(0.62, 0.42, 0.95), Paint.PLASTER: Color(0.93, 0.95, 1.0),
		Paint.BLUE: Color(0.52, 0.4, 0.9), Paint.BLUE_DARK: Color(0.33, 0.24, 0.65),
		Paint.CAPS[0]: Color(0.56, 0.36, 0.93),
	},
}
const PLOTS := {
	"": ["garden", "solar", "greenhouse", "cargo", "garden", "scope"],
	"craft": ["market", "garden", "market", "greenhouse", "garden", "cargo"],
	"guard": ["camp", "torches", "camp", "garden", "torches", "cargo"],
	"star": ["beacon", "solar", "scope", "beacon", "solar", "greenhouse"],
}
## Buildings that get no extra decoration: there is no room for it.
const BARE := ["wall", "cannon", "wreck", "wreck_patched", "raised", "farm", "mine", "smelter", "pit", "enricher",
		"reactor"]


## Small things in the yard of a house.
static func adorn(s: Sculpt, type: String, way: String) -> void:
	if way == "" or type in BARE:
		return
	for side in [-1.0, 1.0]:
		var at := Vector3(side * 0.72, 0, 0.62)
		match way:
			"craft":
				# Flower tubs, and a string of pennants between two poles.
				s.use(Paint.WOOD).rod(at, at + Vector3(0, 0.14, 0), 0.1, 0.13, 8)
				for i in 5:
					var out := Vector3(cos(i * 1.26), 0, sin(i * 1.26)) * 0.07
					s.use([Color(1.0, 0.5, 0.6), Paint.GOLD, Color.WHITE][i % 3])
					s.ball(at + out + Vector3(0, 0.2, 0), Vector3.ONE * 0.05, Vector3.ZERO, 6)
				s.use(Paint.WOOD_PALE).rod(at + Vector3(0, 0, -0.12), at + Vector3(0, 0.85, -0.12), 0.018)
			"guard":
				_torch(s, at)
				s.use(Paint.WOOD_DARK)
				for i in 3:
					var foot := at + Vector3(-side * (0.12 + i * 0.1), 0, 0.02)
					s.rod(foot, foot + Vector3(0, 0.26, 0), 0.04, 0.005, 5)
			"star":
				crystal(s, at, 0.3)
				crystal(s, at + Vector3(-side * 0.09, 0, 0.06), 0.17)
	if way == "craft":
		for i in 6:
			var k := (i + 0.5) / 6.0
			var hang := Vector3(lerpf(-0.72, 0.72, k), 0.84 - 0.16 * sin(k * PI), 0.5)
			s.use([Paint.GOLD, Color(1.0, 0.5, 0.45), Color(0.45, 0.75, 0.4)][i % 3])
			s.box(hang, Vector3(0.09, 0.1, 0.012), Vector3(0, 0, 0.8), 0.004)


static func _torch(s: Sculpt, at: Vector3) -> void:
	s.use(Paint.WOOD_DARK).rod(at, at + Vector3(0, 0.5, 0), 0.03, 0.04, 6)
	s.use(Paint.METAL_DARK).rod(at + Vector3(0, 0.48, 0), at + Vector3(0, 0.56, 0), 0.05, 0.07, 8)
	s.use(Color(1.0, 0.55, 0.18), 1.0).rod(at + Vector3(0, 0.55, 0), at + Vector3(0, 0.76, 0), 0.06, 0.004, 6)


static func crystal(s: Sculpt, at: Vector3, high: float) -> void:
	s.use(Paint.CRYSTAL, 0.8).rod(at, at + Vector3(0.02, high * 0.75, 0.01), high * 0.22, high * 0.26, 6)
	s.rod(at + Vector3(0.02, high * 0.75, 0.01), at + Vector3(0.03, high * 1.2, 0.01), high * 0.26, 0.004, 6)


## What stands between the houses, one tile each (see Village).
static func plot(s: Sculpt, name: String) -> void:
	match name:
		"market":
			for stall in [[Vector3(-0.28, 0, -0.12), 0.25, Color(0.93, 0.4, 0.34)], [Vector3(0.32, 0, 0.12), -0.3, Paint.GOLD]]:
				s.inside(Transform3D(Basis(Vector3.UP, stall[1]), stall[0]))
				s.use(Paint.WOOD).box(Vector3(0, 0.12, 0.05), Vector3(0.46, 0.2, 0.24), Vector3.ZERO, 0.02)
				for x in [-0.22, 0.22]:
					s.use(Paint.WOOD_DARK).rod(Vector3(x, 0, -0.1), Vector3(x, 0.52, -0.1), 0.02)
					s.rod(Vector3(x, 0, 0.18), Vector3(x, 0.42, 0.18), 0.02)
				for i in 5:
					s.use(stall[2] if i % 2 == 0 else Color.WHITE)
					s.box(Vector3(-0.21 + i * 0.105, 0.5, 0.04), Vector3(0.105, 0.03, 0.4), Vector3(0.3, 0, 0), 0.01)
				for i in 5:
					s.use([Paint.RED, Paint.LEAF_PALE, Paint.GOLD][i % 3])
					s.ball(Vector3(-0.17 + i * 0.085, 0.25, 0.06), Vector3.ONE * 0.04, Vector3.ZERO, 6)
			s.inside(Transform3D.IDENTITY)
		"camp":
			s.use(Color(0.72, 0.26, 0.24))
			for side in [-1.0, 1.0]:
				s.box(Vector3(-0.15 + side * 0.13, 0.22, -0.1), Vector3(0.03, 0.52, 0.6), Vector3(0, 0, side * 0.52), 0.01)
			s.use(Paint.WOOD_DARK).rod(Vector3(-0.15, 0.45, -0.42), Vector3(-0.15, 0.45, 0.24), 0.022)
			s.use(Paint.STONE_DARK)
			for i in 6:
				s.stone(Vector3(0.34 + cos(i * 1.05) * 0.13, 0.03, 0.2 + sin(i * 1.05) * 0.13), Vector3.ONE * 0.07, i)
			s.use(Color(1.0, 0.55, 0.18), 1.0).rod(Vector3(0.34, 0.03, 0.2), Vector3(0.34, 0.26, 0.2), 0.08, 0.004, 6)
			# Something to practise on.
			s.use(Paint.WOOD).rod(Vector3(0.36, 0, -0.32), Vector3(0.36, 0.34, -0.32), 0.03)
			s.use(Color.WHITE).rod(Vector3(0.36, 0.4, -0.3), Vector3(0.36, 0.4, -0.27), 0.15, 0.15, 14)
			s.use(Color(0.9, 0.2, 0.2)).rod(Vector3(0.36, 0.4, -0.28), Vector3(0.36, 0.4, -0.26), 0.09, 0.09, 12)
			s.use(Paint.GOLD).rod(Vector3(0.36, 0.4, -0.27), Vector3(0.36, 0.4, -0.25), 0.035, 0.035, 8)
		"torches":
			for i in 7:
				var a := -0.9 + i * 0.3
				var foot := Vector3(sin(a) * 0.55, 0, cos(a) * 0.55 - 0.25)
				s.use(Paint.WOOD_DARK if i % 2 else Paint.WOOD)
				s.rod(foot, foot + Vector3(0, 0.42, 0), 0.075, 0.07, 7)
				s.rod(foot + Vector3(0, 0.42, 0), foot + Vector3(0, 0.54, 0), 0.07, 0.004, 7)
			_torch(s, Vector3(-0.3, 0, -0.1))
			_torch(s, Vector3(0.3, 0, -0.1))
		"beacon":
			s.use(Paint.STONE).lathe(Vector3.ZERO, [Vector2(0.4, 0.0), Vector2(0.36, 0.08), Vector2(0.0, 0.08)], 12)
			s.use(Paint.METAL).lathe(Vector3.ZERO, [Vector2(0.2, 0.08), Vector2(0.12, 0.3), Vector2(0.0, 0.3)], 10)
			crystal(s, Vector3(0, 0.3, 0), 0.55)
			for i in 5:
				var a := i * TAU / 5.0
				crystal(s, Vector3(cos(a) * 0.32, 0.05, sin(a) * 0.32), 0.14 + 0.05 * (i % 2))
