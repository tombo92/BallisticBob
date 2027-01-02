class_name TarFoe
extends RefCounted
## Draws one Rauscher: a wobbling lump of tar in its puddle, with bubbles that
## swell out of it and burst.

const KINDS := ["rauscher", "rauscher_bare", "rauscher_eye", "tar_arm", "tar_bubble", "tar_puddle"]
const SHADOWED := ["rauscher", "rauscher_bare", "rauscher_eye"]
const SHOULDER := Vector3(0.15, 0.24, 0.03)
const BUBBLES := 3
const PERIOD := 1.3  ## seconds in which a bubble swells and bursts


static func add_kinds(crowd: Crowd) -> void:
	for name: String in KINDS:
		crowd.add_kind(name, Creatures.mesh(name), Materials.shaded("solid"), true,
				name in SHADOWED)


## `at` is where it stands, `own` sets it out of step with the others, `blink`
## is the eye's share of the pose.
static func put(crowd: Crowd, at: Transform3D, clock: float, own: float, blink: Transform3D,
		tint := Color.WHITE) -> void:
	var soft := at * _wobble(clock, own)
	crowd.put("rauscher", soft, tint)
	_boil(crowd, at, soft, clock, own, blink, tint)


## One that fights, in a pose of Moves: the stubs have grown into arms with heavy fists.
static func act(crowd: Crowd, at: Transform3D, clock: float, own: float, blink: Transform3D, pose: PackedFloat32Array,
		tint := Color.WHITE) -> void:
	var soft := at * Moves.body(pose) * _wobble(clock, own)
	crowd.put("rauscher_bare", soft, tint)
	for side: float in [-1.0, 1.0]:
		crowd.put("tar_arm", soft * Moves.arm(pose, side, Vector3(side * SHOULDER.x, SHOULDER.y, SHOULDER.z)), tint)
	_boil(crowd, at, soft, clock, own, blink, tint)


## Where its right fist is in a pose, see Moves.trail().
static func fist(at: Transform3D, pose: PackedFloat32Array) -> Vector3:
	return at * Moves.body(pose) * Moves.arm(pose, 1.0, SHOULDER) * Vector3(0, -0.27, 0)


static func _wobble(clock: float, own: float) -> Transform3D:
	var sway := sin(clock * 3.1 + own * 1.7) * 0.055
	return Transform3D(Basis.from_scale(Vector3(1.0 + sway, 1.0 - sway, 1.0 + sway * 0.5)), Vector3.ZERO)


## The eye, the puddle it stands in and the bubbles.
static func _boil(crowd: Crowd, at: Transform3D, soft: Transform3D, clock: float, own: float, blink: Transform3D,
		tint: Color) -> void:
	crowd.put("rauscher_eye", soft * blink)
	crowd.put("tar_puddle", at, tint)
	for i in BUBBLES:
		var k := fposmod(clock / PERIOD + own * 0.37 + i / float(BUBBLES), 1.0)
		var a := own * 2.0 + i * 2.6 + floorf(clock / PERIOD + own * 0.37 + i / float(BUBBLES)) * 1.9
		var spot := Vector3(cos(a) * 0.15, 0.17 + 0.16 * fposmod(a * 0.31, 1.0) + k * 0.05, -absf(sin(a)) * 0.15)
		var size := sin(minf(k * 1.15, 1.0) * PI * 0.62) * (1.0 if k < 0.87 else 0.0)
		crowd.put("tar_bubble", soft * Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), spot), tint)
