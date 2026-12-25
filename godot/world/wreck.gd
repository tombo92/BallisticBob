class_name Wreck
extends RefCounted
## Bob's ship after the fall: the same hull as in the film (world/rocket.gd),
## nose in the ground, tail in the air, and the camp the glimmers make of it.
## In later levels it stands on its legs again, patched up with planks.
## Built in the frame of a house: the door side looks towards +z.

const PITCH := 0.55  ## radians the nose points down
const BIG := 1.25  ## the ship is the largest thing in the village
const YAW := 0.3  ## and away from the player
const COCKPIT := Vector3(0.0, 0.7, 0.5)  ## in the frame of the rocket
const TAIL := Vector3(0.0, -0.75, 0.0)
const STANDS := 0.8  ## size of the mended ship


## Where the rocket's frame lies, seen from the house.
static func lying() -> Transform3D:
	var ahead := Vector3(-cos(PITCH), -sin(PITCH), 0).rotated(Vector3.UP, -YAW)
	var side := ahead.cross(Vector3.UP).normalized()
	var turn := Basis(side, ahead, side.cross(ahead)) * Basis.from_scale(Vector3.ONE * BIG)
	return Transform3D(turn, Vector3(0.06, 0.8, -0.28))


## With `patched` the holes in the hull are closed.
static func body(s: Sculpt, patched := false) -> void:
	var lies := lying()
	s.inside(lies)
	if patched:
		Rocket.mended_hull(s)
		for patch in [[-1.1, 0.05, 0.3], [2.6, 0.35, -0.2], [0.5, 0.75, 0.15], [3.9, 0.6, 0.4], [0.3, -0.25, -0.3],
				[1.5, 0.1, 0.1]]:
			_patch(s, patch[0], patch[1], patch[2])
	else:
		Rocket.broken_hull(s)
	s.inside(Transform3D.IDENTITY)
	_earth(s, lies)
	_props(s, lies)
	_tent(s, lies)
	_camp(s, lies)


## The ground the nose has pushed up, with torn plates in it.
static func _earth(s: Sculpt, lies: Transform3D) -> void:
	var nose := lies * Vector3(0, 1.22, 0)
	for i in 15:
		var a := TAU * i / 15.0
		var out := Vector3(cos(a), 0, sin(a))
		if out.x > 0.75:
			continue
		var big := 0.2 + 0.09 * (i * 7 % 4)
		s.use([Color(0.42, 0.29, 0.19), Color(0.33, 0.22, 0.16), Color(0.5, 0.36, 0.23)][i % 3])
		s.stone(Vector3(nose.x, 0.02, nose.z) + out * (0.46 + 0.07 * (i % 3)), Vector3(big, big * 0.95, big), i)
	for i in 5:
		var a := 1.4 + i * 0.95
		var at := Vector3(nose.x + cos(a) * 0.68, 0.08, nose.z + sin(a) * 0.62)
		s.use(Paint.METAL.darkened(0.12 * (i % 3))).plate([Vector2(-0.12, -0.14), Vector2(0.12, -0.12), Vector2(0.09, 0.15),
			Vector2(-0.06, 0.2)], 0.022, Transform3D(Basis.from_euler(Vector3(-0.5, a, 0.4 * (i % 2))), at))


## Beams that keep the tail from coming down.
static func _props(s: Sculpt, lies: Transform3D) -> void:
	for y in [-0.42, 0.05]:
		var belly := lies * Vector3(0, y, -0.46)
		for side in [-1.0, 1.0]:
			var foot := Vector3(belly.x + 0.08, 0, belly.z + side * 0.42)
			s.use(Paint.WOOD_DARK).rod(foot, belly + Vector3(0, 0.05, side * 0.12), 0.04, 0.034, 6)
			s.use(Paint.STONE_DARK).stone(foot, Vector3(0.13, 0.08, 0.13), int(y * 10.0) + 6)
		s.use(Paint.WOOD).box(belly + Vector3(0, -0.02, 0), Vector3(0.09, 0.07, 0.62), Vector3.ZERO, 0.02)
		s.use(Paint.WOOD_PALE).rod(Vector3(belly.x + 0.06, belly.y * 0.4, belly.z - 0.3),
			Vector3(belly.x + 0.06, belly.y * 0.55, belly.z + 0.3), 0.022, 0.022, 5)


## Bob's parachute did not open in the air, so now it is a roof.
static func _tent(s: Sculpt, lies: Transform3D) -> void:
	var top := lies * Vector3(0.3, -0.3, 0.36)
	var feet := [Vector3(0.98, 0.34, 0.0), Vector3(1.0, 0.32, 0.36), Vector3(0.86, 0.32, 0.68), Vector3(0.58,
		0.34, 0.86),
		Vector3(0.28, 0.42, 0.84)]
	for i in feet.size() - 1:
		for half in 2:
			var a: Vector3 = (feet[i] as Vector3).lerp(feet[i + 1], half * 0.5)
			var b: Vector3 = (feet[i] as Vector3).lerp(feet[i + 1], half * 0.5 + 0.5)
			s.use(Paint.ROOF if half == 0 else Paint.PLASTER)
			_cloth(s, top, a, b)
	for i in feet.size():
		var foot: Vector3 = feet[i]
		s.use(Paint.WOOD_DARK).rod(Vector3(foot.x, 0, foot.z), foot + Vector3(0, 0.04, 0), 0.02, 0.018, 5)
		s.use(Paint.WOOD_PALE).rod(foot, Vector3(foot.x, 0, foot.z) + Vector3(foot.x, 0, foot.z).normalized() * 0.16,
			0.007, 0.007, 4)
		s.use(Paint.GOLD).ball(foot + Vector3(0, 0.06, 0), Vector3.ONE * 0.028, Vector3.ZERO, 6)
	# Below it: beds of straw and what was saved from the hold.
	for i in 2:
		s.use(Paint.GOLD.darkened(0.2)).box(Vector3(0.52 + i * 0.24, 0.05, 0.4), Vector3(0.18, 0.08, 0.34),
			Vector3.ZERO, 0.03)
		s.use([Paint.BLUE, Paint.RED][i]).box(Vector3(0.52 + i * 0.24, 0.1, 0.46), Vector3(0.19, 0.04, 0.22),
			Vector3.ZERO, 0.015)


## One strip of cloth that hangs through a little between its corners.
static func _cloth(s: Sculpt, top: Vector3, a: Vector3, b: Vector3) -> void:
	var before := [top, top]
	for i in range(1, 5):
		var k := i / 4.0
		var sag := Vector3(0, -0.07 * sin(k * PI), 0)
		var row := [top.lerp(a, k) + sag, top.lerp(b, k) + sag]
		_sheet(s, before[0], before[1], row[1], row[0])
		before = row


## Four corners seen from both sides.
static func _sheet(s: Sculpt, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var x := (c - d).normalized()
	var y := ((a + b) / 2.0 - (c + d) / 2.0).normalized()
	var z := x.cross(y).normalized()
	y = z.cross(x)
	var frame := Transform3D(Basis(x, y, z), d)
	var flat := []
	for p: Vector3 in ([d, c, a] if a.is_equal_approx(b) else [d, c, b, a]):
		flat.append(Vector2((p - d).dot(x), (p - d).dot(y)))
	s.plate(flat, 0.014, frame)


## Ladder, stores, a fire place, lamps on a line, and a flag on the tail.
static func _camp(s: Sculpt, lies: Transform3D) -> void:
	var sill := lies * Vector3(-0.34, 0.62, 0.42)
	var foot := Vector3(sill.x - 0.06, 0, sill.z + 0.5)
	for side in [-0.08, 0.08]:
		s.use(Paint.WOOD).rod(foot + Vector3(side, 0, 0), sill + Vector3(side, 0.1, 0), 0.022, 0.02, 6)
	for i in 6:
		var at := foot.lerp(sill, (i + 0.7) / 6.5)
		s.use(Paint.WOOD_PALE).rod(at - Vector3(0.09, 0, 0), at + Vector3(0.09, 0, 0), 0.015, 0.015, 5)
	Houses.pile(s, Vector3(-0.98, 0, 0.5))
	# The fire everybody sits around.
	var fire := Vector3(0.12, 0, 1.12)
	for i in 8:
		var a := TAU * i / 8.0
		s.use(Paint.STONE_DARK).stone(fire + Vector3(cos(a) * 0.14, 0.02, sin(a) * 0.14), Vector3.ONE * 0.07, i)
	for i in 3:
		var a := i * 2.1
		s.use(Paint.LOG).rod(fire + Vector3(cos(a) * 0.1, 0.02, sin(a) * 0.1), fire + Vector3(0, 0.13, 0), 0.022, 0.018, 5)
	s.use(Color(1.0, 0.5, 0.15), 1.0).rod(fire + Vector3(0, 0.03, 0), fire + Vector3(0.01, 0.2, 0), 0.06, 0.003, 7)
	# A line with lamps from the tail to a pole.
	var from := lies * Vector3(0.0, -0.5, 0.5)
	var to := Vector3(-0.72, 0.86, 0.74)
	s.use(Paint.WOOD_DARK).rod(Vector3(to.x, 0, to.z), to + Vector3(0, 0.05, 0), 0.026, 0.02, 6)
	var last := from
	for i in range(1, 11):
		var k := i / 10.0
		var here := from.lerp(to, k) - Vector3(0, 0.2 * sin(k * PI), 0)
		s.use(Paint.INK).rod(last, here, 0.006, 0.006, 4)
		if i < 10:
			s.use([Paint.WINDOW, Paint.EYE, Paint.CRYSTAL][i % 3], 1.0).ball(here - Vector3(0, 0.03, 0),
				Vector3(0.026, 0.034, 0.026), Vector3.ZERO, 6)
		last = here
	# A torn off engine serves as a barrel, pipes and a wheel lie about.
	s.inside(Transform3D(Basis.from_euler(Vector3(1.4, 0.7, 0.0)), Vector3(-0.62, 0.15, -0.82)))
	Rocket.engine(s)
	s.inside(Transform3D.IDENTITY)
	for i in 4:
		var at := Vector3(0.4 + i * 0.16, 0.03, -0.88 + 0.1 * (i % 2))
		s.use(Paint.METAL_DARK).rod(at, at + Vector3(0.22, 0.03, 0.1 - 0.07 * i), 0.026, 0.026, 7)


## The mended ship: upright on three legs, with planks over the holes.
static func mended(s: Sculpt) -> void:
	var stands := Transform3D(Basis.from_scale(Vector3.ONE * STANDS), Vector3(0, 0.62, 0))
	s.inside(stands)
	Rocket.mended_hull(s)
	for patch in [[-1.1, 0.05, 0.3], [2.6, 0.35, -0.2], [0.5, 0.75, 0.15], [3.9, 0.6, 0.4]]:
		_patch(s, patch[0], patch[1], patch[2])
	s.inside(Transform3D.IDENTITY)
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2.0 + PI / 3.0
		var out := Vector3(cos(a), 0, sin(a))
		var hip := out * 0.36 + Vector3(0, 0.52, 0)
		var foot := out * 0.72 + Vector3(0, 0.06, 0)
		s.use(Paint.METAL_DARK).rod(hip, foot, 0.055, 0.042, 9)
		s.use(Paint.GOLD).rod(hip.lerp(foot, 0.3), hip.lerp(foot, 0.62), 0.068, 0.068, 9)
		s.use(Paint.METAL_DARK).rod(out * 0.2 + Vector3(0, 0.3, 0), hip.lerp(foot, 0.75), 0.026, 0.026, 6)
		s.use(Paint.BLUE_DARK).ball(foot - Vector3(0, 0.02, 0), Vector3(0.15, 0.055, 0.15), Vector3.ZERO, 12)
	# Steps up to the cockpit.
	for i in 7:
		var k := i / 6.0
		var at := Vector3(0, 0.06 + k * 0.66, 0.98 - k * 0.5)
		s.use(Paint.WOOD_PALE if i % 2 else Paint.WOOD).box(at, Vector3(0.3, 0.035, 0.12), Vector3.ZERO, 0.01)
	for side in [-0.15, 0.15]:
		s.use(Paint.WOOD_DARK).rod(Vector3(side, 0.02, 1.02), Vector3(side, 0.74, 0.46), 0.026, 0.024, 6)
		s.use(Paint.WOOD_DARK).rod(Vector3(side * 1.1, 0.0, 0.98), Vector3(side * 1.1, 0.34, 0.98), 0.016, 0.016, 5)
		s.use(Paint.WOOD).rod(Vector3(side * 1.1, 0.34, 0.98), Vector3(side * 1.1, 1.0, 0.5), 0.014, 0.014, 5)


## Upright again, but the engine still lies beside it and the crane is up.
static func raised(s: Sculpt) -> void:
	mended(s)
	s.inside(Transform3D(Basis(Vector3.BACK, 1.35) * Basis.from_scale(Vector3.ONE * 0.85), Vector3(-0.95, 0.34, 0.35)))
	Rocket.engine(s)
	s.inside(Transform3D.IDENTITY)
	for x in [-1.15, -0.72]:
		s.use(Paint.WOOD).box(Vector3(x, 0.05, 0.35), Vector3(0.07, 0.09, 0.62), Vector3.ZERO, 0.02)
	var mast := Vector3(0.82, 0, -0.5)
	s.use(Paint.WOOD_DARK).rod(mast, mast + Vector3(0, 2.1, 0), 0.055, 0.045, 7)
	s.rod(mast + Vector3(0.35, 0, 0.2), mast + Vector3(0, 1.1, 0), 0.035, 0.03, 6)
	s.rod(mast + Vector3(0.1, 0, -0.38), mast + Vector3(0, 1.1, 0), 0.035, 0.03, 6)
	s.use(Paint.WOOD).rod(mast + Vector3(0.35, 1.95, -0.1), mast + Vector3(-0.85, 2.25, 0.5), 0.045, 0.032, 6)
	s.use(Paint.WOOD_PALE).rod(mast + Vector3(0, 1.4, 0), mast + Vector3(-0.42, 2.14, 0.28), 0.022, 0.022, 5)
	s.rod(mast + Vector3(-0.85, 2.23, 0.5), mast + Vector3(-0.85, 1.62, 0.5), 0.01, 0.01, 4)
	s.use(Paint.METAL_DARK).ball(mast + Vector3(-0.85, 1.6, 0.5), Vector3.ONE * 0.05, Vector3.ZERO, 7)


## A piece of wood nailed on the hull at angle `a` and height `y`.
static func _patch(s: Sculpt, a: float, y: float, tilt: float) -> void:
	var out := Vector3(sin(a), 0, cos(a))
	var at := out * (Rocket.radius(y) + 0.008) + Vector3(0, y, 0)
	var turn := Basis(Vector3.UP, a) * Basis(Vector3.BACK, tilt)
	for i in 3:
		s.use(Paint.WOOD.lerp(Paint.WOOD_PALE, i * 0.35))
		s.box(at + turn * Vector3(0, (i - 1) * 0.085, 0), Vector3(0.34 - 0.04 * (i % 2), 0.075, 0.03),
			turn.get_euler(), 0.01)
		for side in [-0.12, 0.12]:
			s.use(Paint.METAL_DARK).ball(at + turn * Vector3(side, (i - 1) * 0.085, 0.018), Vector3.ONE * 0.012,
				Vector3.ZERO, 5)
