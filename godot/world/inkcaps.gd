class_name Inkcaps
extends RefCounted
## The Inkcaps and what they build, for a Crowd: a pale cap that runs out into
## black ink, green eyes under it, a dark robe. Figures in the measures of
## Glimmer, houses in those of Houses.

const KINDS := ["inkcap", "ink_eyes", "ink_arm", "ink_foot", "ink_plate", "ink_hook", "ink_ball",
		"ink_loot"]
const HOUSES := ["ink_post", "ink_hall"]
const SIZE := 0.1  ## of their houses
const ROBE := Color(0.36, 0.42, 0.44)
const PALE := Color(0.78, 0.82, 0.8)
const INK := Color(0.13, 0.16, 0.2)
const GLOW := Color(0.25, 1.0, 0.45)
const SKY := Color(0.3, 0.75, 0.65)  ## what flies when one melts away

static var _houses := {}


static func add_kinds(crowd: Crowd) -> void:
	for name: String in KINDS:
		crowd.add_kind(name, mesh(name), Materials.shaded("solid"), true, name in ["inkcap", "ink_plate"])


static func add_houses(crowd: Crowd) -> void:
	for name: String in HOUSES:
		if not _houses.has(name):
			_houses[name] = mesh(name)
		crowd.add_kind(name, _houses[name], Materials.shaded("solid"), true)


## One Inkcap standing in `at`. Arms and steps as in Folk.put(); `tint` lights him up when he is hit.
static func put(crowd: Crowd, at: Transform3D, kind: String, blink: Transform3D, left: float, right: float,
		step := 0.0, tint := Color.WHITE) -> void:
	crowd.put("inkcap", at, tint)
	crowd.put("ink_eyes", at * blink)
	if kind == "shield":
		crowd.put("ink_plate", at, tint)
	for side: float in [-1.0, 1.0]:
		var arm := Folk._arm(at, side, left if side < 0.0 else right)
		crowd.put("ink_arm", arm)
		if side > 0.0 and kind != "shield":
			crowd.put("ink_ball" if kind == "thrower" else "ink_hook", arm)
		var stride := Basis(Vector3.RIGHT, -sin(step) * side * Folk.STRIDE)
		crowd.put("ink_foot", at * Transform3D(stride, Vector3(side * Glimmer.HIP.x, Glimmer.HIP.y, 0)))


## One who fights, in a pose of Moves.
static func act(crowd: Crowd, at: Transform3D, kind: String, blink: Transform3D, pose: PackedFloat32Array,
		tint := Color.WHITE) -> void:
	var body := at * Moves.body(pose)
	crowd.put("inkcap", body, tint)
	crowd.put("ink_eyes", body * blink)
	if kind == "shield":
		crowd.put("ink_plate", body, tint)
	for side: float in [-1.0, 1.0]:
		var arm := body * Moves.arm(pose, side, Vector3(side * Glimmer.SHOULDER.x, Glimmer.SHOULDER.y, 0.0))
		crowd.put("ink_arm", arm)
		if side > 0.0 and kind != "shield":
			crowd.put("ink_ball" if kind == "thrower" else "ink_hook", arm * Moves.grip(pose[Moves.P.GRIP]))
		crowd.put("ink_foot", at * Moves.foot(pose, side))


static func mesh(name: String) -> ArrayMesh:
	var s := Sculpt.new()
	s.plain = Grain.Kind.CLOTH
	match name:
		"inkcap":
			Glimmer._body(s, ROBE)
			_cap(s)
		"ink_eyes":
			for side in [-1.0, 1.0]:
				s.use(GLOW, 0.95).ball(Vector3(side * 0.021, 0.318, 0.07), Vector3(0.014, 0.007, 0.006),
						Vector3(0, 0, side * 0.35), 8)
		"ink_arm":
			Glimmer._arm(s, ROBE, INK, 0.022)
		"ink_foot":
			Glimmer._leg(s, INK)
		"ink_plate":  # a cap of horn over the other, and a broad one before the body
			s.inside(_lean())
			s.use(Color(0.5, 0.56, 0.5), 0.12).of(Grain.Kind.METAL).lathe(Vector3.ZERO, [Vector2(0.125, 0.4),
					Vector2(0.15, 0.42), Vector2(0.12, 0.5), Vector2(0.07, 0.585), Vector2(0.0, 0.645)], 14)
			s.inside(Transform3D.IDENTITY)
			s.ball(Vector3(0, 0.17, 0.12), Vector3(0.1, 0.12, 0.03), Vector3.ZERO, 12)
			s.use(INK).ball(Vector3(0, 0.17, 0.145), Vector3(0.035, 0.045, 0.015), Vector3.ZERO, 8)
		"ink_hook":
			s.use(Paint.WOOD_DARK).rod(Vector3(0, -0.14, -0.05), Vector3(0, -0.14, 0.13), 0.013, 0.013, 6)
			s.use(Paint.METAL.lightened(0.2), 0.12).rod(Vector3(0, -0.14, 0.12), Vector3(0, -0.07, 0.19), 0.018, 0.012, 6)
			s.rod(Vector3(0, -0.07, 0.19), Vector3(0, -0.02, 0.15), 0.012, 0.002, 6)
		"ink_ball":
			s.use(INK.lightened(0.05), 0.1).ball(Vector3(0, -0.17, 0.02), Vector3.ONE * 0.055, Vector3.ZERO, 10)
			s.use(GLOW, 0.5).ball(Vector3(0.02, -0.15, 0.06), Vector3.ONE * 0.012, Vector3.ZERO, 6)
		"ink_loot":
			s.use(Paint.WOOD_PALE).of(Grain.Kind.CLOTH).ball(Vector3(0, 0.72, 0), Vector3(0.1, 0.085, 0.1), Vector3.ZERO, 10)
			s.use(Paint.WOOD_DARK).rod(Vector3(0, 0.79, 0), Vector3(0, 0.85, 0), 0.02, 0.045, 7)
		"ink_post":
			_post(s)
		"ink_hall":
			_hall(s)
	return s.done()


static func _lean() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.02, 0.03))


static func _cap(s: Sculpt) -> void:
	s.inside(_lean())
	_dripping(s, Vector3.ZERO, [Vector2(0.03, 0.375), Vector2(0.108, 0.335), Vector2(0.114, 0.352), Vector2(0.1, 0.43)],
			[Vector2(0.1, 0.43), Vector2(0.078, 0.51), Vector2(0.042, 0.585), Vector2(0.0, 0.625)], 9, 0.11, 0.345, 0.013)
	s.inside(Transform3D.IDENTITY)


## A cap with an inky rim: two turned shapes and `drops` that run down from it.
static func _dripping(s: Sculpt, at: Vector3, rim: Array, top: Array, drops: int, wide: float, low: float,
		thick: float) -> void:
	s.use(INK, 0.05).of(Grain.Kind.CLOTH).lathe(at, rim, 16)
	s.use(PALE, 0.14).of(Grain.Kind.CLOTH).lathe(at, top, 16)
	for i in drops:
		var a := TAU * i / drops
		var out := Vector3(cos(a), 0, sin(a))
		var far := thick * (2.0 + 1.5 * (i % 3))
		s.use(INK, 0.05).of(Grain.Kind.CLOTH).rod(at + out * wide + Vector3(0, low, 0),
				at + out * wide + Vector3(0, low - far, 0), thick, thick * 0.4, 6)
		s.ball(at + out * wide + Vector3(0, low - far, 0), Vector3.ONE * thick * 0.8, Vector3.ZERO, 6)


## A look-out on a stalk, with a ring of stakes and one green window to each side.
static func _post(s: Sculpt) -> void:
	s.use(INK, 0.05).of(Grain.Kind.CLOTH).lathe(Vector3.ZERO,
			[Vector2(0.62, -0.05), Vector2(0.5, 0.06), Vector2(0.0, 0.08)], 14)
	s.use(PALE.darkened(0.25), 0.06).of(Grain.Kind.CLOTH).lathe(Vector3.ZERO,
			[Vector2(0.34, 0.0), Vector2(0.22, 0.3), Vector2(0.19, 0.95),
			Vector2(0.3, 1.1), Vector2(0.3, 1.35), Vector2(0.0, 1.4)], 14)
	_dripping(s, Vector3.ZERO, [Vector2(0.15, 1.36), Vector2(0.54, 1.22), Vector2(0.57, 1.3), Vector2(0.48, 1.56)],
			[Vector2(0.48, 1.56), Vector2(0.36, 1.86), Vector2(0.18, 2.12), Vector2(0.0, 2.24)], 11, 0.55, 1.26, 0.05)
	for i in 4:
		var a := i * TAU / 4.0
		var out := Vector3(cos(a), 0, sin(a))
		s.use(GLOW, 0.9).ball(out * 0.3 + Vector3(0, 1.21, 0), Vector3(0.06, 0.06, 0.06), Vector3.ZERO, 8)
	for i in 9:
		var a := i * TAU / 9.0 + 0.2
		var out := Vector3(cos(a), 0, sin(a))
		s.use(Paint.WOOD_DARK).rod(out * 0.66 + Vector3(0, -0.04, 0), out * 0.78 + Vector3(0, 0.34, 0), 0.045, 0.006, 5)


## The Great Hall: a giant among the caps with a gate in its stalk, two small
## ones at its sides and lights along the rim.
static func _hall(s: Sculpt) -> void:
	s.use(INK, 0.05).of(Grain.Kind.CLOTH).lathe(Vector3.ZERO,
			[Vector2(1.0, -0.06), Vector2(0.86, 0.06), Vector2(0.0, 0.1)], 18)
	s.use(PALE.darkened(0.2), 0.07).of(Grain.Kind.CLOTH).lathe(Vector3.ZERO,
			[Vector2(0.62, 0.0), Vector2(0.48, 0.35), Vector2(0.42, 1.0),
			Vector2(0.55, 1.3), Vector2(0.0, 1.35)], 18)
	s.use(INK).ball(Vector3(0, 0.24, 0.47), Vector3(0.21, 0.36, 0.14), Vector3.ZERO, 12)
	s.use(GLOW, 0.75).ball(Vector3(0, 0.3, 0.57), Vector3(0.05, 0.14, 0.05), Vector3.ZERO, 8)
	_dripping(s, Vector3.ZERO, [Vector2(0.3, 1.34), Vector2(1.0, 1.12), Vector2(1.05, 1.24), Vector2(0.92, 1.62)],
			[Vector2(0.92, 1.62), Vector2(0.72, 2.1), Vector2(0.38, 2.56), Vector2(0.0, 2.78)], 17, 1.02, 1.18, 0.07)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.86, 0, 0.28)
		s.use(PALE.darkened(0.25), 0.06).of(Grain.Kind.CLOTH).rod(at, at + Vector3(0, 0.6, 0), 0.15, 0.1, 10)
		_dripping(s, at, [Vector2(0.08, 0.62), Vector2(0.28, 0.54), Vector2(0.3, 0.6), Vector2(0.24, 0.76)],
				[Vector2(0.24, 0.76), Vector2(0.17, 0.94), Vector2(0.0, 1.08)], 7, 0.29, 0.57, 0.035)
		s.use(GLOW, 0.9).ball(at + Vector3(0, 0.34, 0.13), Vector3(0.045, 0.07, 0.03), Vector3.ZERO, 8)
	for i in 8:
		var a := i * TAU / 8.0 + 0.2
		s.use(GLOW, 0.9).ball(Vector3(cos(a) * 0.5, 1.16, sin(a) * 0.5), Vector3.ONE * 0.055, Vector3.ZERO, 7)
