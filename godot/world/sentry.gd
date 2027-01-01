class_name Sentry
extends RefCounted
## The warrior on a watch post: walks the gallery from corner to corner, stands
## and looks out, and hurls the spear when Fizzers come within reach.

const HIGH := 1.12  ## of the gallery
const OUT := 0.47  ## how far from the middle of the tower
const SIZE := 0.72
const WALK := 1.3  ## seconds from one corner to the next
const STAND := 2.4  ## seconds of looking out there
const THROW := 0.55  ## seconds of one throw


static func watch(village: Settlement, b: Dictionary, look: Dictionary, at: Transform3D, aim: Vector3) -> void:
	if village._absent:
		return
	var clock: float = village._clock + b["id"] * 1.9
	if aim != Vector3.ZERO:
		look["aim"] = aim
		if village._clock - float(look.get("thrown", -9.0)) > THROW:
			look["thrown"] = village._clock
	var since: float = village._clock - float(look.get("thrown", -9.0))
	var fighting := since < 1.4
	var round := floorf(clock / (WALK + STAND))
	var t := fposmod(clock, WALK + STAND)
	var k := smoothstep(0.0, 1.0, clampf(t / WALK, 0.0, 1.0))
	var angle := (round + k) * PI / 2.0 + PI / 4.0
	var facing := angle + PI / 2.0 if t < WALK else angle + sin((t - WALK) * 2.2) * 0.6
	var step := 0.0 if t >= WALK or fighting else clock * 11.0
	var arm := -0.5
	var lean := 0.0
	if fighting:
		var local: Vector3 = at.affine_inverse() * ((look["aim"] as Vector3) * at.origin.length())
		facing = atan2(local.x, local.z)
		angle = facing
		var p := clampf(since / THROW, 0.0, 1.0)
		arm = lerpf(-0.5, -3.0, smoothstep(0.0, 0.45, p)) if p < 0.45 else lerpf(-3.0, -1.2, (p - 0.45) / 0.2)
		arm = clampf(arm, -3.0, -0.5)
		lean = -0.2 if p < 0.45 else 0.25
	var post := Vector3(sin(angle), 0, cos(angle)) * OUT + Vector3(0, HIGH + absf(sin(step)) * 0.02, 0)
	var breath := 1.0 + sin(clock * 2.6) * 0.02
	var turn := Basis(Vector3.UP, facing) * Basis(Vector3.BACK, sin(step) * 0.05) * Basis(Vector3.RIGHT, lean)
	var pose := at * Transform3D(turn * Basis.from_scale(Vector3(SIZE / breath, SIZE * breath, SIZE)), post)
	var march := -sin(step) * 0.5 if step != 0.0 else 0.0
	village.folk.put(pose, "shieldbearer", b["id"], -0.5 + march, arm, step)
	# The spear stays in the right hand; gone for a moment after the throw.
	if not fighting or since < THROW * 0.55 or since > THROW * 1.5:
		var hand := Folk._arm(pose, 1.0, arm)
		var level := -arm + (1.5 if fighting else 0.0)
		village.crowd.put("spear", hand * Transform3D(Basis(Vector3.RIGHT, level), Vector3(0, -0.14, 0))
				* Transform3D(Basis.IDENTITY, Vector3(0, -0.22, 0)))
