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
## Buildings that get no extra decoration: there is no room for it.
const BARE := ["wall", "cannon", "wreck", "wreck_patched", "raised", "farm", "hunter", "grower", "mine",
		"smelter", "pit", "enricher",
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
