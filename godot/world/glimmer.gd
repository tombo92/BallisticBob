class_name Glimmer
extends RefCounted
## The mushroom folk in parts, for Folk: a broad cap over a face that stays in
## the shadow, two warm lights in it, a pleated robe. At first the cap has
## grown, in a suit it is made of metal. White is painted in the colour of the
## job. Same measures as Creatures; arms and legs hang from the origin.

const KINDS := ["suit", "suit_trim", "face", "arm", "glove", "boot", "native", "native_trim", "gear", "paw", "foot"]
const SHOULDER := Vector2(0.078, 0.27)  ## to the side and up
const HIP := Vector2(0.04, 0.12)
const EYES := 0.325  ## how high they are
const ARM := 0.145  ## from the shoulder to the hand

const SKIN := Color(0.84, 0.78, 0.66)
const CAP := Color(0.56, 0.27, 0.21)
const ROBE := Color(0.53, 0.43, 0.35)
const SUIT := Color(0.58, 0.59, 0.63)
const STEEL := Color(0.6, 0.63, 0.7)
const RUBBER := Color(0.25, 0.25, 0.29)
const EYE := Color(1.0, 0.84, 0.5)
## Shines a little by itself: in a village one often looks against the light.
const LIT := 0.14
## The cap leans back, so one sees the face from above.
const LEAN := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.971, -0.238), Vector3(0, 0.238, 0.971)),
		Vector3(0, 0.03, 0.072))


static func mesh(name: String) -> ArrayMesh:
	var s := Sculpt.new()
	s.plain = Grain.Kind.CLOTH
	match name:
		"native":
			_body(s, ROBE)
			_grown_cap(s)
		"suit":
			_body(s, SUIT)
			_steel_cap(s)
			_metal(s, STEEL.darkened(0.35)).box(Vector3(0, 0.2, -0.085), Vector3(0.1, 0.13, 0.06), Vector3.ZERO, 0.02)
			_ring(_metal(s, STEEL.darkened(0.2)), 0.056, 0.285, 0.014)
		"native_trim", "suit_trim":
			_trim(s)
		"gear":
			_gear(s)
		"face":
			for side in [-1.0, 1.0]:
				s.use(EYE, 0.9).ball(Vector3(side * 0.021, EYES, 0.068), Vector3(0.011, 0.0075, 0.006),
						Vector3(0, side * 0.35, 0), 8)
		"paw":
			_arm(s, ROBE, SKIN, 0.021)
		"arm":
			_arm(s, SUIT, RUBBER, 0.024)
		"glove":
			dyed(s).rod(Vector3(0, -0.095, 0), Vector3(0, -0.111, 0), 0.029, 0.029, 8)
		"foot":
			_leg(s, SKIN.darkened(0.3))
		"boot":
			_leg(s, RUBBER)
	return s.done()


static func _cloth(s: Sculpt, color: Color) -> Sculpt:
	return s.use(color, LIT).of(Grain.Kind.CLOTH)


## Cloth in the colour of the job, which Folk puts over the white.
static func dyed(s: Sculpt) -> Sculpt:
	return s.use(Color.WHITE, 0.2).of(Grain.Kind.CLOTH, 0.4)


static func _metal(s: Sculpt, color: Color) -> Sculpt:
	return s.use(color, LIT).of(Grain.Kind.METAL)


static func _ring(s: Sculpt, wide: float, high: float, thick: float) -> void:
	s.lathe(Vector3(0, high, 0), [Vector2(wide, -thick), Vector2(wide + thick, -thick * 0.4),
			Vector2(wide + thick, thick * 0.4), Vector2(wide, thick)], 12)


static func _body(s: Sculpt, robe: Color) -> void:
	_cloth(s, robe).lathe(Vector3.ZERO, [Vector2(0.0, 0.05), Vector2(0.095, 0.045), Vector2(0.083, 0.12),
			Vector2(0.068, 0.2), Vector2(0.074, 0.26), Vector2(0.045, 0.3)], 12)
	for i in 9:
		var out := Vector3(cos(TAU * i / 9.0), 0, sin(TAU * i / 9.0))
		s.rod(out * 0.092 + Vector3(0, 0.05, 0), out * 0.066 + Vector3(0, 0.2, 0), 0.011, 0.005, 4)
	_cloth(s, SKIN).ball(Vector3(0, 0.33, 0), Vector3(0.06, 0.07, 0.058), Vector3.ZERO, 10)
	_cloth(s, SKIN.darkened(0.64)).ball(Vector3(0, 0.326, 0.018), Vector3(0.052, 0.042, 0.053), Vector3.ZERO, 10)


static func _grown_cap(s: Sculpt) -> void:
	s.inside(LEAN)
	_cloth(s, CAP).lathe(Vector3.ZERO, [Vector2(0.03, 0.372), Vector2(0.15, 0.352), Vector2(0.158, 0.366),
			Vector2(0.13, 0.405), Vector2(0.07, 0.44), Vector2(0.0, 0.452)], 16)
	_cloth(s, SKIN.darkened(0.2)).lathe(Vector3.ZERO, [Vector2(0.146, 0.3505), Vector2(0.05, 0.3655)], 16)
	for i in 7:
		var a := i * 2.4
		var out := 0.04 + 0.009 * i
		_cloth(s, SKIN).ball(Vector3(cos(a) * out, 0.452 - out * out * 2.1, sin(a) * out), Vector3(0.014, 0.007, 0.014),
				Vector3.ZERO, 6)
	s.inside(Transform3D.IDENTITY)


static func _steel_cap(s: Sculpt) -> void:
	s.inside(LEAN)
	_metal(s, STEEL).lathe(Vector3.ZERO, [Vector2(0.03, 0.372), Vector2(0.148, 0.352), Vector2(0.156, 0.364),
			Vector2(0.13, 0.4), Vector2(0.07, 0.438), Vector2(0.0, 0.45)], 16)
	_ring(_metal(s, STEEL.darkened(0.35)), 0.15, 0.358, 0.008)
	s.rod(Vector3(0, 0.44, 0), Vector3(0, 0.468, 0), 0.016, 0.01, 8)
	s.inside(Transform3D.IDENTITY)


## The band round the cap, the one thing to be seen from far above, the belt
## and its loose end.
static func _trim(s: Sculpt) -> void:
	s.inside(LEAN)
	dyed(s).lathe(Vector3.ZERO, [Vector2(0.14, 0.396), Vector2(0.112, 0.423), Vector2(0.092, 0.431)], 16)
	s.inside(Transform3D.IDENTITY)
	_ring(dyed(s), 0.073, 0.185, 0.013)
	s.box(Vector3(0.02, 0.125, 0.084), Vector3(0.045, 0.11, 0.012), Vector3(-0.16, 0, 0), 0.004)


## What they wear as soon as they have learned a job: a bag for tools and a
## lamp made from the wreck's glass.
static func _gear(s: Sculpt) -> void:
	s.use(Paint.WOOD_DARK).box(Vector3(-0.088, 0.155, 0.03), Vector3(0.04, 0.06, 0.05), Vector3.ZERO, 0.01)
	s.use(Paint.METAL).rod(Vector3(-0.09, 0.17, 0.035), Vector3(-0.095, 0.225, 0.04), 0.008, 0.008, 5)
	s.use(Paint.GOLD).rod(Vector3(0.09, 0.168, 0.045), Vector3(0.09, 0.176, 0.045), 0.02, 0.014, 8)
	s.use(Paint.CRYSTAL, 0.8).ball(Vector3(0.09, 0.15, 0.045), Vector3(0.017, 0.022, 0.017), Vector3.ZERO, 8)


static func _arm(s: Sculpt, sleeve: Color, hand: Color, thick: float) -> void:
	_cloth(s, sleeve).ball(Vector3.ZERO, Vector3.ONE * 0.031, Vector3.ZERO, 8)
	s.rod(Vector3.ZERO, Vector3(0, -0.115, 0), 0.028, thick, 8)
	_cloth(s, hand).ball(Vector3(0, -0.133, 0), Vector3(thick, thick * 1.25, thick), Vector3.ZERO, 8)


static func _leg(s: Sculpt, shoe: Color) -> void:
	_cloth(s, ROBE.darkened(0.3)).rod(Vector3.ZERO, Vector3(0, -0.07, 0), 0.032, 0.028, 8)
	_cloth(s, shoe).rod(Vector3(0, -0.06, 0), Vector3(0, -0.1, 0), 0.031, 0.031, 8)
	s.ball(Vector3(0, -0.1, 0.018), Vector3(0.032, 0.021, 0.053), Vector3.ZERO, 8)
