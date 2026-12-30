class_name Garde
extends RefCounted
## The space suit guard: what a warrior wears and holds, one look for each age
## of the village. Meshes in Creatures' measures, see Folk for who wears them.

## Job -> what it holds in its hands.
const ARMS := {
	"shieldbearer": ["shield"], "guard": ["shield", "blade"], "soldier": ["blade"],
	"hopper": ["blade", "blade_left"], "thrower": ["sling"],
}
const KINDS := ["garde1", "garde2", "garde3", "garde4", "garde_trim", "shield", "shield_rim", "blade",
		"blade_power", "sling"]


static func mesh(name: String) -> ArrayMesh:
	var s := Sculpt.new()
	s.plain = Grain.Kind.CLOTH
	match name:
		"garde_trim":
			_trim(s)
		"shield":
			s.use(Paint.METAL).box(Vector3(0, -0.11, 0.06), Vector3(0.14, 0.18, 0.025), Vector3.ZERO, 0.02)
			s.use(Paint.METAL_DARK).ball(Vector3(0, -0.11, 0.078), Vector3(0.035, 0.035, 0.016), Vector3.ZERO, 8)
		"shield_rim":
			for side in [-1.0, 1.0]:
				s.use(Color.WHITE, 0.35).box(Vector3(side * 0.072, -0.11, 0.062), Vector3(0.018, 0.19, 0.032),
						Vector3.ZERO, 0.006)
				s.box(Vector3(0, -0.11 + side * 0.092, 0.062), Vector3(0.16, 0.018, 0.032), Vector3.ZERO, 0.006)
		"blade":
			s.use(Paint.WOOD_DARK).rod(Vector3(0, -0.14, -0.03), Vector3(0, -0.14, 0.04), 0.014)
			s.use(Paint.GOLD).box(Vector3(0, -0.14, 0.045), Vector3(0.06, 0.018, 0.016), Vector3.ZERO, 0.004)
			s.use(Paint.METAL.lightened(0.3), 0.15).rod(Vector3(0, -0.14, 0.05), Vector3(0, -0.14, 0.24), 0.022, 0.003, 6)
		"blade_power":
			s.use(Paint.METAL_DARK).rod(Vector3(0, -0.14, -0.04), Vector3(0, -0.14, 0.05), 0.017)
			s.use(Color(0.6, 0.95, 1.0), 1.0).rod(Vector3(0, -0.14, 0.055), Vector3(0, -0.14, 0.29), 0.02, 0.012, 6)
		"sling":
			s.use(Paint.METAL_DARK).rod(Vector3(0, -0.15, -0.02), Vector3(0, -0.13, 0.12), 0.028, 0.038, 8)
			s.use(Color(1.0, 0.85, 0.4), 1.0).ball(Vector3(0, -0.128, 0.135), Vector3.ONE * 0.032, Vector3.ZERO, 8)
		_:
			_armour(s, int(name.right(1)))
	return s.done()


## Leather, then plates, then a metal helmet, then one that runs on power.
static func _armour(s: Sculpt, age: int) -> void:
	var plate: Color = [Paint.WOOD, Paint.WOOD_PALE, Paint.METAL, Color(0.9, 0.93, 1.0)][age - 1]
	var wide := 0.04 + 0.008 * age
	for side in [-1.0, 1.0]:
		s.use(plate).ball(Vector3(side * 0.125, 0.225, 0), Vector3(wide, wide * 0.7, wide), Vector3(0, 0, -side * 0.45), 10)
		if age >= 3:
			s.use(Paint.GOLD).ball(Vector3(side * 0.15, 0.25, 0), Vector3.ONE * 0.016, Vector3.ZERO, 6)
	if age >= 2:
		s.use(plate).box(Vector3(0, 0.165, 0.105), Vector3(0.12, 0.095, 0.035), Vector3(-0.2, 0, 0), 0.02)
	s.use(plate).ball(Vector3(0, 0.395, -0.015), Vector3(0.133, 0.07, 0.13), Vector3.ZERO, 14)
	if age >= 3:
		for side in [-1.0, 1.0]:
			s.use(Paint.METAL_DARK).box(Vector3(side * 0.12, 0.3, 0.035), Vector3(0.028, 0.085, 0.07), Vector3.ZERO, 0.012)
		s.use(plate).box(Vector3(0, 0.398, 0.105), Vector3(0.16, 0.026, 0.045), Vector3(0.25, 0, 0), 0.01)
	if age == 4:
		s.use(Color(0.55, 0.95, 1.0), 1.0).box(Vector3(0, 0.372, 0.122), Vector3(0.14, 0.016, 0.02), Vector3.ZERO, 0.006)
		for side in [-1.0, 1.0]:
			s.rod(Vector3(side * 0.05, 0.2, -0.17), Vector3(side * 0.05, 0.33, -0.19), 0.02, 0.014, 6)


## The crest on the helmet, in the colour of the troop.
static func _trim(s: Sculpt) -> void:
	for i in 6:
		var a := -0.9 + i * 0.36
		var at := Vector3(0, 0.355 + cos(a) * 0.115, sin(a) * 0.12 - 0.02)
		s.use(Color.WHITE, 0.45).ball(at, Vector3(0.018, 0.032, 0.028), Vector3(a, 0, 0), 8)
	s.use(Color.WHITE, 0.9).ball(Vector3(0, 0.17, 0.128), Vector3(0.026, 0.026, 0.012), Vector3.ZERO, 8)


## A shot that is `k` of its way (0..1) from `from` to `to`, as the age throws
## it: a lobbed glow at first, then a flat bolt, at last a beam. The crowd
## needs the kind "bolt" and the halos.
static func shot(crowd: Crowd, from: Vector3, to: Vector3, k: float, age: int, color: Color, eye: Vector3) -> void:
	var up := from.normalized()
	var along := to - from
	if age >= 4:
		var fade := 1.0 - absf(k * 2.0 - 1.0) * 0.6
		for i in 9:
			crowd.halo(from + along * (i / 8.0), color, 0.022, 1.5 * fade, eye)
		crowd.halo(to, Color.WHITE, 0.05, fade, eye)
		return
	var lift := up * sin(k * PI) * along.length() * (0.55 if age < 3 else 0.08)
	var at := from + along * k + lift
	if age < 3:
		crowd.halo(at, color, 0.05, 1.3, eye)
		crowd.halo(from + along * maxf(0.0, k - 0.1) + up * sin(maxf(0.0, k - 0.1) * PI) * along.length() * 0.55,
				color, 0.03, 0.7, eye)
		return
	var side := along.normalized().cross(up).normalized()
	crowd.put("bolt", Transform3D(Basis(side, up.cross(side) * -1.0, along.normalized()).orthonormalized()
			* Basis.from_scale(Vector3.ONE * 0.07), at))
	crowd.halo(at, color, 0.05, 1.0, eye)


## Where a blow is at `k` (0..1) of its swing: draws back, strikes, holds for a
## moment when it lands, and returns. -0.35 is all the way back, 0.55 the hit.
static func blow(k: float) -> float:
	if k < 0.45:
		return -0.35 * smoothstep(0.0, 0.45, k)
	if k < 0.56:
		return -0.35 + 0.9 * (k - 0.45) / 0.11
	if k < 0.72:
		return 0.55
	return 0.55 * (1.0 - smoothstep(0.72, 1.0, k))
