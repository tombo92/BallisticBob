class_name TarFoe
extends RefCounted
## Draws one Rauscher: a wobbling lump of tar in its puddle, with bubbles that
## swell out of it and burst.

const KINDS := ["rauscher", "rauscher_eye", "tar_bubble", "tar_puddle"]
const BUBBLES := 3
const PERIOD := 1.3  ## seconds in which a bubble swells and bursts


static func add_kinds(crowd: Crowd) -> void:
	for name: String in KINDS:
		crowd.add_kind(name, Creatures.mesh(name), Materials.shaded("solid"), true,
				name == "rauscher" or name == "rauscher_eye")


## `at` is where it stands, `own` sets it out of step with the others, `blink`
## is the eye's share of the pose.
static func put(crowd: Crowd, at: Transform3D, clock: float, own: float, blink: Transform3D,
		tint := Color.WHITE) -> void:
	var sway := sin(clock * 3.1 + own * 1.7) * 0.055
	var soft := at * Transform3D(Basis.from_scale(Vector3(1.0 + sway, 1.0 - sway, 1.0 + sway * 0.5)), Vector3.ZERO)
	crowd.put("rauscher", soft, tint)
	crowd.put("rauscher_eye", soft * blink)
	crowd.put("tar_puddle", at, tint)
	for i in BUBBLES:
		var k := fposmod(clock / PERIOD + own * 0.37 + i / float(BUBBLES), 1.0)
		var a := own * 2.0 + i * 2.6 + floorf(clock / PERIOD + own * 0.37 + i / float(BUBBLES)) * 1.9
		var spot := Vector3(cos(a) * 0.15, 0.17 + 0.16 * fposmod(a * 0.31, 1.0) + k * 0.05, -absf(sin(a)) * 0.15)
		var size := sin(minf(k * 1.15, 1.0) * PI * 0.62) * (1.0 if k < 0.87 else 0.0)
		crowd.put("tar_bubble", soft * Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), spot), tint)
