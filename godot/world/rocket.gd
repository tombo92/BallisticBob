class_name Rocket
extends RefCounted
## Bob's rocket in the opening film. Built lying in its own frame: the nose
## points along y, the cockpit looks along z, one unit is a tenth of a planet's
## radius. The same hull lies in the crater afterwards, see world/wreck.gd.

const SIZE := 0.1
const SEAT := Vector3(0, 0.6, 0.36)
const GLASS := Vector3(0, 0.7, 0.4)
const NOZZLE := Vector3(0, -0.86, 0)
const POD := 0.74  ## how far the side engines sit from the middle
const HULL := [
	Vector2(0.3, -0.56), Vector2(0.42, -0.42), Vector2(0.5, -0.15), Vector2(0.54, 0.2), Vector2(0.535, 0.6),
	Vector2(0.48, 1.0), Vector2(0.4, 1.28)]

static var _meshes := {}

var pods := [true, true]  ## the side engines that are still there
var burnt := false  ## after the last hit: no tail, no engine, soot
var fear := 0.0  ## 0..1, Bob's eyes and mouth
var alarm := 0.0  ## 0..1, red light in the cockpit
var look := 0.0  ## where Bob looks, angle from straight ahead
var hop := 0.0
var power := 1.0  ## of the engines

var _crowd: Crowd


func _init(crowd: Crowd) -> void:
	_crowd = crowd
	for name in ["hull", "tail", "wreck", "pod_engine", "scrap", "scrap_long", "foe_fighter",
		"missile", "gasp", "rock"]:
		crowd.add_kind(name, mesh(name), Materials.shaded("solid"), true, false)
	for name in ["bob", "bob_eyes"]:
		crowd.add_kind(name, Creatures.mesh(name), Materials.shaded("solid"), true, false)
	var jet := Sculpt.new()
	jet.lathe(Vector3.ZERO, [Vector2(0.0, -1.0), Vector2(0.55, -0.62), Vector2(0.9, -0.25), Vector2(1.0, 0.0)], 16)
	crowd.add_kind("jet", jet.done(), Materials.shaded("jet"), true, false)
	var bubble := Sculpt.new()
	bubble.ball(GLASS, Vector3(0.33, 0.52, 0.56), Vector3.ZERO, 28)
	crowd.add_kind("glass", bubble.done(), Materials.shaded("glass"), true, false)


## The frame of a rocket at `at` that flies along `ahead`, cockpit towards `up`.
static func frame(at: Vector3, ahead: Vector3, up: Vector3, roll := 0.0) -> Transform3D:
	var y := ahead.normalized()
	var x := y.cross(up).normalized()
	return Transform3D(Basis(y, roll) * Basis(x, y, x.cross(y)) * Basis.from_scale(Vector3.ONE * SIZE), at)


func draw(pose: Transform3D, clock: float, eye: Vector3) -> void:
	_crowd.put("wreck" if burnt else "hull", pose)
	if not burnt:
		_crowd.put("tail", pose)
	for i in 2:
		if pods[i]:
			var side := -1.0 if i == 0 else 1.0
			_crowd.put("pod_engine", pose * Transform3D(Basis.from_scale(Vector3(side, 1, 1)),
				Vector3(side * POD, 0, 0)))
			if not burnt:
				_jet(pose, Vector3(side * POD, -0.62, 0), 0.09, 0.55, clock + i, eye)
	if not burnt:
		_jet(pose, NOZZLE, 0.24, 1.5, clock, eye)
	draw_pilot(pose, clock)


func _jet(pose: Transform3D, at: Vector3, wide: float, long: float, clock: float, eye: Vector3) -> void:
	var beat := power * (1.0 + 0.07 * sin(clock * 61.0) + 0.05 * sin(clock * 97.0))
	for part in [[1.0, 1.0], [0.55, 0.62]]:
		var size := Vector3(wide * part[0], long * beat * part[1], wide * part[0])
		_crowd.put("jet", pose * Transform3D(Basis.from_scale(size), at))
	_crowd.halo(pose * (at + Vector3(0, -0.1, 0)), Color(0.55, 0.75, 1.0), wide * SIZE * 4.5, 0.55 * power, eye)


## Bob in his bubble, without the ship round him.
func draw_pilot(pose: Transform3D, clock: float) -> void:
	# He sits upright in the bubble: his up is the rocket's z, he looks along y.
	var sits := Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP)
	var nod := Basis(Vector3.UP, look) * Basis(Vector3.BACK, sin(clock * 3.1) * 0.07 * (1.0 - fear))
	nod = nod * Basis(Vector3.RIGHT, fear * 0.1 * sin(clock * 47.0))
	var bob := pose * Transform3D(sits * nod * Basis.from_scale(Vector3.ONE * 0.74), SEAT + Vector3(0, 0, hop * 0.1))
	var light := Color(1.0, 1.0, 1.0).lerp(Color(1.3, 0.66, 0.6), alarm)
	_crowd.put("bob", bob, light)
	var shut := 0.1 if fposmod(clock, 2.7) < 0.12 and fear < 0.3 else 1.0
	var wide := 1.0 + 0.4 * fear
	_crowd.put("bob_eyes", bob * Transform3D(Basis.from_scale(Vector3(1.0 + 0.12 * fear, shut * wide,
		1.0 + 0.04 * fear)),
		Vector3(0, 0.36 * (1.0 - shut * wide), 0)))
	if fear > 0.05:
		_crowd.put("gasp", bob * Transform3D(Basis.from_scale(Vector3(1.0, fear, 1.0)), Vector3(0, 0.235, 0.243)))
	_crowd.put("glass", pose)


# --- Meshes -------------------------------------------------------------------------


static func mesh(name: String) -> ArrayMesh:
	if _meshes.has(name):
		return _meshes[name]
	var s := Sculpt.new()
	match name:
		"hull":
			_hull(s)
		"wreck":
			broken_hull(s)
		"tail":
			_tail(s)
		"pod_engine":
			engine(s)
		"foe_fighter":
			_fighter(s)
		"missile":
			s.use(Paint.RAUSCHER_DARK).rod(Vector3(0, 0, -0.5), Vector3(0, 0, 0.3), 0.1, 0.12, 10)
			s.use(Paint.EYE, 0.7).rod(Vector3(0, 0, 0.3), Vector3(0, 0, 0.62), 0.12, 0.01, 10)
			for i in 4:
				var turn := Transform3D(Basis(Vector3.BACK, i * PI / 2.0), Vector3.ZERO)
				s.use(Paint.RAUSCHER).inside(turn).box(Vector3(0, 0.17, -0.42), Vector3(0.03, 0.2,
					0.18), Vector3.ZERO, 0.01)
			s.inside(Transform3D.IDENTITY)
		"scrap":
			s.use(Paint.METAL.darkened(0.25)).plate([Vector2(-0.5, -0.3), Vector2(0.4, -0.5), Vector2(0.55, 0.2),
				Vector2(-0.1, 0.5)], 0.08)
			s.use(Paint.INK).plate([Vector2(-0.4, -0.2), Vector2(0.3, -0.35), Vector2(0.1, 0.3)], 0.12)
		"scrap_long":
			s.use(Paint.METAL_DARK).rod(Vector3(-0.6, 0, 0), Vector3(0.6, 0.1, 0), 0.07, 0.05, 6)
			s.use(Paint.RED).plate([Vector2(0.0, 0.0), Vector2(0.5, 0.05), Vector2(0.3, 0.45)], 0.06)
		"gasp":
			s.use(Paint.INK).ball(Vector3.ZERO, Vector3(0.055, 0.06, 0.025), Vector3.ZERO, 12)
			s.use(Color(0.85, 0.3, 0.3)).ball(Vector3(0, -0.028, 0.012), Vector3(0.032, 0.022, 0.018),
				Vector3.ZERO, 8)
		"rock":
			s.use(Color(0.4, 0.37, 0.47)).stone(Vector3.ZERO, Vector3(1.0, 0.8, 0.9), 3)
			s.use(Color(0.47, 0.43, 0.53)).stone(Vector3(0.45, 0.25, 0.2), Vector3(0.6, 0.55, 0.5), 8)
	_meshes[name] = s.done()
	return _meshes[name]


static func radius(y: float) -> float:
	for i in range(1, HULL.size()):
		if y <= HULL[i].y:
			return lerpf(HULL[i - 1].x, HULL[i].x, inverse_lerp(HULL[i - 1].y, HULL[i].y, y))
	return HULL[-1].x


static func _hull(s: Sculpt) -> void:
	s.use(Paint.METAL).lathe(Vector3.ZERO, HULL, 36)
	s.use(Paint.BLUE).lathe(Vector3.ZERO, [
		Vector2(0.41, 1.26), Vector2(0.4, 1.32), Vector2(0.33, 1.52), Vector2(0.21, 1.74), Vector2(0.08, 1.87),
		Vector2(0.0, 1.89)], 36)
	s.use(Paint.GOLD).lathe(Vector3.ZERO, [
		Vector2(0.4, 1.21), Vector2(0.435, 1.23), Vector2(0.43, 1.28), Vector2(0.39, 1.31)], 36)
	s.use(Paint.METAL_DARK).rod(Vector3(0, 1.87, 0), Vector3(0, 2.2, 0), 0.02, 0.008, 6)
	s.use(Paint.EYE, 0.8).ball(Vector3(0, 2.2, 0), Vector3.ONE * 0.028, Vector3.ZERO, 8)
	# A red belt, panel lines with rivets, and the seams between the panels.
	s.use(Paint.RED).lathe(Vector3.ZERO, [
		Vector2(radius(-0.12), -0.12), Vector2(radius(-0.12) + 0.012, -0.11), Vector2(radius(0.03) + 0.012, 0.02),
		Vector2(radius(0.03), 0.03)], 36)
	var line := Paint.METAL_DARK.darkened(0.15)
	for y in [-0.3, 0.16, 0.98]:
		var r := radius(y)
		s.use(line).lathe(Vector3.ZERO, [Vector2(r, y - 0.008), Vector2(r + 0.004, y), Vector2(r, y + 0.008)], 36)
		s.use(Paint.METAL_DARK).beads(y + 0.05, radius(y + 0.05), 26, 0.011)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		if out.z > 0.5:
			continue
		s.use(line).rod(out * (radius(0.16) + 0.001) + Vector3(0, 0.16, 0),
			out * (radius(0.6) + 0.001) + Vector3(0, 0.6, 0),
			0.007, 0.007, 5)
		s.rod(out * (radius(0.6) + 0.001) + Vector3(0, 0.6, 0), out * (radius(0.98) + 0.001) + Vector3(0, 0.98, 0),
			0.007, 0.007, 5)
	for side in [-1.0, 1.0]:
		# Portholes and a hatch.
		s.use(Paint.GOLD).ball(Vector3(side * 0.51, 0.42, 0.06), Vector3(0.05, 0.115, 0.115), Vector3.ZERO, 14)
		s.use(Paint.WINDOW, 0.7).ball(Vector3(side * 0.535, 0.42, 0.06), Vector3(0.04, 0.085, 0.085),
			Vector3.ZERO, 14)
	_cockpit(s)


static func _cockpit(s: Sculpt) -> void:
	s.use(Paint.INK).ball(GLASS + Vector3(0, 0, -0.02), Vector3(0.3, 0.49, 0.16), Vector3.ZERO, 24)
	for i in 28:
		var a := TAU * i / 28.0
		var b := TAU * (i + 1) / 28.0
		var spot := func(t: float) -> Vector3:
			var y: float = GLASS.y + sin(t) * 0.51
			var x := cos(t) * 0.325
			return Vector3(x, y, sqrt(maxf(0.02, pow(radius(y), 2.0) - x * x)) + 0.012)
		s.use(Paint.GOLD).rod(spot.call(a), spot.call(b), 0.034, 0.034, 7)
	s.use(Paint.RED.darkened(0.15)).box(Vector3(0, 0.36, 0.62), Vector3(0.34, 0.08, 0.36), Vector3(0.12, 0, 0), 0.04)
	s.use(Paint.METAL_DARK).box(Vector3(0, 0.98, 0.52), Vector3(0.36, 0.1, 0.16), Vector3(-0.5, 0, 0), 0.03)
	for i in 5:
		s.use([Paint.CRYSTAL, Paint.GOLD, Paint.EYE, Paint.GOLD, Paint.CRYSTAL][i], 1.0)
		s.ball(Vector3(-0.12 + i * 0.06, 0.94, 0.61), Vector3.ONE * 0.02, Vector3.ZERO, 6)
	s.use(Paint.WOOD_DARK).rod(Vector3(0, 0.9, 0.5), Vector3(0, 0.84, 0.66), 0.014)


static func _fin(s: Sculpt, turn: float) -> void:
	# The outline lies in a plane through the rocket's axis.
	var frame := Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
	s.use(Paint.RED).plate([Vector2(0.4, 0.0), Vector2(0.96, -0.62), Vector2(0.98, -0.98), Vector2(0.62, -0.72),
		Vector2(0.36, -0.52)], 0.07, frame)
	s.use(Paint.METAL).plate([Vector2(0.72, -0.35), Vector2(0.84, -0.485), Vector2(0.84, -0.88), Vector2(0.72, -0.8)],
		0.078, frame)


static func _tail(s: Sculpt) -> void:
	for turn in [PI / 2.0, PI + 0.5, -0.5]:
		_fin(s, turn)
	s.use(Paint.METAL_DARK).lathe(Vector3.ZERO, [
		Vector2(0.17, -0.5), Vector2(0.15, -0.58), Vector2(0.2, -0.72), Vector2(0.28, -0.88), Vector2(0.26, -0.88),
		Vector2(0.14, -0.62), Vector2(0.0, -0.6)], 24)
	s.use(Color(0.7, 0.85, 1.0), 1.0).lathe(Vector3.ZERO, [Vector2(0.21, -0.78), Vector2(0.0, -0.7)], 18)
	for i in 6:
		var a := TAU * i / 6.0
		var out := Vector3(cos(a), 0, sin(a))
		s.use(Paint.STONE_DARK).rod(out * 0.3 + Vector3(0, -0.5, 0), out * 0.21 + Vector3(0, -0.74, 0),
			0.022, 0.022, 6)


static func engine(s: Sculpt) -> void:
	s.use(Paint.METAL_DARK).box(Vector3(-0.16, 0.0, 0), Vector3(0.24, 0.34, 0.07), Vector3.ZERO, 0.03)
	s.use(Paint.METAL).lathe(Vector3.ZERO, [
		Vector2(0.1, -0.5), Vector2(0.155, -0.36), Vector2(0.17, 0.0), Vector2(0.155, 0.32)], 18)
	s.use(Paint.BLUE).lathe(Vector3.ZERO, [
		Vector2(0.158, 0.31), Vector2(0.12, 0.5), Vector2(0.05, 0.62), Vector2(0.0, 0.64)], 18)
	s.use(Paint.GOLD).lathe(Vector3.ZERO, [Vector2(0.155, 0.29), Vector2(0.175, 0.3), Vector2(0.172,
		0.33), Vector2(0.15, 0.34)], 18)
	s.use(Paint.RED).lathe(Vector3.ZERO, [Vector2(0.16, -0.3), Vector2(0.172, -0.29), Vector2(0.176,
		-0.2), Vector2(0.165, -0.19)], 18)
	s.use(Paint.METAL_DARK).lathe(Vector3.ZERO, [Vector2(0.08, -0.48), Vector2(0.12, -0.64),
		Vector2(0.1, -0.64), Vector2(0.0, -0.5)], 16)


## What is left after the last hit: one fin gone, the others bitten off.
static func broken_hull(s: Sculpt) -> void:
	_hull(s)
	_torn(s)
	for turn in [PI / 2.0, PI + 0.5]:
		var frame := Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
		s.use(Paint.RED).plate([Vector2(0.4, 0.0), Vector2(0.9, -0.55), Vector2(0.98, -0.8), Vector2(0.8, -0.7),
			Vector2(0.72, -0.86), Vector2(0.56, -0.64), Vector2(0.36, -0.52)], 0.07, frame)
		s.use(Paint.INK).plate([Vector2(0.86, -0.6), Vector2(0.98, -0.8), Vector2(0.8, -0.7), Vector2(0.72, -0.86),
			Vector2(0.62, -0.66)], 0.076, frame)
	# The engine hangs crooked, ribs show where the plates are gone.
	s.use(Paint.METAL_DARK.darkened(0.25)).rod(Vector3(0.04, -0.5, 0), Vector3(0.12, -0.92, 0.05), 0.13, 0.27, 14)
	s.use(Paint.INK).rod(Vector3(0.119, -0.915, 0.05), Vector3(0.121, -0.925, 0.051), 0.23, 0.22, 14)
	for y in [-0.3, -0.12, 0.06]:
		s.use(Paint.GOLD.darkened(0.35)).rod(Vector3(-0.12, y, radius(y) + 0.004), Vector3(0.16, y + 0.02,
			radius(y)), 0.02, 0.02, 6)
	for i in 5:
		s.use([Paint.EYE, Paint.GOLD, Paint.CRYSTAL][i % 3])
		s.rod(Vector3(-0.08 + i * 0.05, -0.34, radius(-0.34)), Vector3(-0.14 + i * 0.08, -0.52 - 0.05 * (i % 2),
			radius(-0.3) + 0.1), 0.011, 0.009, 5)


static func mended_hull(s: Sculpt) -> void:
	_hull(s)
	_tail(s)


## Soot, a torn edge and hot metal where the tail was.
static func _torn(s: Sculpt) -> void:
	for i in 15:
		var a := i * 2.4
		var y := -0.42 + 0.09 * (i % 7)
		var out := Vector3(cos(a), 0, sin(a))
		if out.z > 0.6 and y > 0.0:
			continue
		var r := radius(y)
		s.use(Paint.INK.lerp(Paint.METAL_DARK, 0.12 * (i % 4)))
		s.ball(out * (r - 0.02) + Vector3(0, y, 0), Vector3(0.05, 0.1 + 0.05 * (i % 3), 0.13), Vector3(0, -a, 0), 9)
	for i in 14:
		var a := TAU * i / 14.0
		var out := Vector3(cos(a), 0, sin(a))
		s.use(Paint.INK if i % 3 else Paint.METAL_DARK)
		s.rod(out * 0.33 + Vector3(0, -0.44, 0), out * (0.3 + 0.1 * (i % 3)) + Vector3(0,
			-0.66 - 0.05 * (i % 4), 0), 0.07, 0.008, 5)
	s.use(Color(1.0, 0.42, 0.12), 1.0).lathe(Vector3.ZERO, [Vector2(0.3, -0.54), Vector2(0.0, -0.46)], 16)


## A ship of the Rauscher: a beetle with claws, one eye and two engines.
static func _fighter(s: Sculpt) -> void:
	s.use(Paint.RAUSCHER).ball(Vector3.ZERO, Vector3(0.3, 0.2, 0.62), Vector3.ZERO, 18)
	s.use(Paint.RAUSCHER_DARK).ball(Vector3(0, 0.12, -0.12), Vector3(0.2, 0.16, 0.42), Vector3.ZERO, 14)
	s.use(Paint.EYE, 1.0).ball(Vector3(0, 0.08, 0.5), Vector3(0.13, 0.07, 0.12), Vector3.ZERO, 12)
	for side in [-1.0, 1.0]:
		var lies := Transform3D(Basis(Vector3.RIGHT * side, Vector3.BACK, Vector3.UP), Vector3(0, -0.02, 0))
		s.use(Paint.RAUSCHER_DARK).plate([Vector2(0.18, -0.35), Vector2(0.95, -0.5), Vector2(1.15,
			-0.1), Vector2(0.85, 0.1),
			Vector2(0.22, 0.3)], 0.07, lies)
		s.use(Paint.RAUSCHER).plate([Vector2(0.85, 0.05), Vector2(1.15, -0.12), Vector2(1.12, 0.35),
			Vector2(0.82, 0.85)],
			0.05, lies)
		for i in 3:
			var foot := Vector3(side * (0.3 + i * 0.26), 0.02, -0.38)
			s.use(Paint.RAUSCHER_DARK).rod(foot, foot + Vector3(side * 0.05, 0.16, -0.3), 0.05, 0.004, 5)
		s.use(Paint.RAUSCHER_DARK).rod(Vector3(side * 0.17, 0, -0.4), Vector3(side * 0.17, 0, -0.68), 0.1, 0.12, 10)
		s.use(Color(1.0, 0.36, 0.3), 1.0).ball(Vector3(side * 0.17, 0, -0.68), Vector3(0.09, 0.09,
			0.05), Vector3.ZERO, 8)
		s.use(Paint.METAL_DARK).rod(Vector3(side * 0.5, -0.06, 0.0), Vector3(side * 0.5, -0.06, 0.55),
			0.035, 0.025, 7)
	for i in 4:
		s.use(Paint.RAUSCHER_DARK).rod(Vector3(0, 0.22, 0.15 - i * 0.18), Vector3(0, 0.42 - i * 0.03,
			-0.05 - i * 0.2), 0.05, 0.004, 5)
