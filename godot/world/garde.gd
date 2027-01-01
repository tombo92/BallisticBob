class_name Garde
extends RefCounted
## The space suit guard: what a warrior wears and holds, one look for each age
## of the village. Meshes in Creatures' measures, see Folk for who wears them.

## Job -> what it holds in its hands.
const ARMS := {
	"shieldbearer": ["shield"], "guard": ["shield", "blade"], "soldier": ["blade"],
	"sword": ["shield", "blade"], "archer": ["bow"],
	"hopper": ["blade", "blade_left"], "thrower": ["sling"],
}
const KINDS := ["garde1", "garde2", "garde3", "garde4", "garde_trim", "shield", "shield_rim", "blade",
		"blade_power", "sling", "bow", "quiver", "arrow"]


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
		"bow":  # held upright by an arm that points ahead
			for side in [-1.0, 1.0]:
				s.use(Paint.WOOD_PALE).rod(Vector3(0, -0.19, 0), Vector3(0, -0.16, side * 0.14), 0.02, 0.016, 6)
				s.rod(Vector3(0, -0.16, side * 0.14), Vector3(0, -0.07, side * 0.25), 0.016, 0.008, 6)
			s.use(Paint.STEM).rod(Vector3(0, -0.07, -0.25), Vector3(0, -0.07, 0.25), 0.005, 0.005, 4)
		"quiver":  # across the back, the feathers show beside the cap
			s.use(Paint.WOOD_DARK).rod(Vector3(-0.05, 0.08, -0.12), Vector3(0.1, 0.25, -0.17), 0.035, 0.042, 8)
			for i in 3:
				var at := Vector3(0.1 + i * 0.016, 0.25 + (i % 2) * 0.014, -0.18 + i * 0.012)
				var end := at + Vector3(0.085, 0.095, -0.028)
				s.use(Paint.WOOD_PALE).rod(at, end, 0.007, 0.007, 4)
				s.use(Color.WHITE).ball(end, Vector3(0.02, 0.032, 0.02), Vector3(0, 0, -0.7), 6)
		"arrow":
			s.use(Paint.WOOD_PALE).rod(Vector3(0, 0, -0.5), Vector3(0, 0, 0.4), 0.05, 0.05, 5)
			s.use(Paint.METAL).rod(Vector3(0, 0, 0.4), Vector3(0, 0, 0.65), 0.13, 0.01, 5)
			s.use(Color.WHITE).box(Vector3(0, 0, -0.45), Vector3(0.26, 0.02, 0.22), Vector3.ZERO, 0.005)
		"sling":
			s.use(Paint.METAL_DARK).rod(Vector3(0, -0.15, -0.02), Vector3(0, -0.13, 0.12), 0.028, 0.038, 8)
			s.use(Color(1.0, 0.85, 0.4), 1.0).ball(Vector3(0, -0.128, 0.135), Vector3.ONE * 0.032, Vector3.ZERO, 8)
		_:
			_armour(s, int(name.right(1)))
	return s.done()


## Leather, then plates, then steel with a point on the cap, then armour that
## runs on power.
static func _armour(s: Sculpt, age: int) -> void:
	var plate: Color = [Paint.WOOD, Paint.WOOD_PALE, Paint.METAL, Color(0.9, 0.93, 1.0)][age - 1]
	var wide := 0.032 + 0.004 * age
	for side in [-1.0, 1.0]:
		s.use(plate).ball(Vector3(side * 0.09, 0.275, 0), Vector3(wide, wide * 0.7, wide), Vector3(0, 0, -side * 0.5), 10)
		s.ball(Vector3(side * 0.103, 0.253, 0), Vector3(wide, wide * 0.6, wide) * 0.9, Vector3(0, 0, -side * 0.7), 10)
	if age >= 2:
		s.use(plate).box(Vector3(0, 0.235, 0.07), Vector3(0.1, 0.085, 0.03), Vector3(-0.1, 0, 0), 0.014)
	s.inside(Glimmer.LEAN)
	if age < 3:  # a studded rim
		s.use(plate.darkened(0.15)).beads(0.362, 0.153, 10, 0.014)
	else:
		s.use(plate).rod(Vector3(0, 0.44, 0), Vector3(0, 0.53, 0), 0.02, 0.002, 8)
	if age == 4:
		s.use(Color(0.55, 0.95, 1.0), 1.0).lathe(Vector3.ZERO, [Vector2(0.15, 0.349), Vector2(0.161, 0.358),
				Vector2(0.157, 0.367)], 16)
	s.inside(Transform3D.IDENTITY)
	if age == 4:
		for side in [-1.0, 1.0]:
			s.rod(Vector3(side * 0.035, 0.16, -0.12), Vector3(side * 0.035, 0.25, -0.12), 0.014, 0.01, 6)


## The top of the cap in the colour of the troop: workers only have the band.
static func _trim(s: Sculpt) -> void:
	s.inside(Glimmer.LEAN)
	Glimmer.dyed(s).lathe(Vector3.ZERO, [Vector2(0.094, 0.43), Vector2(0.07, 0.444), Vector2(0.03, 0.454),
			Vector2(0.0, 0.456)], 16)
	s.inside(Transform3D.IDENTITY)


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


## An arrow on its way, and from age 4 on a beam, see shot().
static func arrow(crowd: Crowd, from: Vector3, to: Vector3, k: float, age: int, color: Color, eye: Vector3) -> void:
	if age >= 4:
		shot(crowd, from, to, k, age, color, eye)
		return
	var up := from.normalized()
	var along := to - from
	var high := along.length() * 0.35
	var way := (along + up * cos(k * PI) * PI * high).normalized()
	var side := way.cross(up).normalized()
	var turn := Basis(side, way.cross(side), way).orthonormalized()
	var at := from + along * k + up * sin(k * PI) * high
	crowd.put("arrow", Transform3D(turn * Basis.from_scale(Vector3.ONE * 0.026), at))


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
