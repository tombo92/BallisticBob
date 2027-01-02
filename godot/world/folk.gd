class_name Folk
extends RefCounted
## The glimmers, in their space suits or as Bob first met them (`native`). Body, arms and legs are
## separate meshes (world/glimmer.gd), so everybody swings the arms while
## walking, holds a ware over the head or brings a hammer down. The band round
## the cap, belt and cuffs tell the job.

const JOBS := {
	"carrier": Color(0.3, 0.5, 0.9),
	"builder": Color(1.0, 0.55, 0.2),
	"hunter": Color(0.62, 0.42, 0.24),
	"woodcutter": Color(0.42, 0.72, 0.32),
	"dryer": Color(0.85, 0.6, 0.2),
	"sawyer": Color(1.0, 0.8, 0.3),
	"mason": Color(0.66, 0.5, 0.9),
	"miner": Color(0.8, 0.5, 0.32),
	"smith": Color(0.95, 0.45, 0.22),
	"digger": Color(0.72, 0.95, 0.3),
	"chemist": Color(0.92, 0.96, 1.0),
	"pumper": Color(0.25, 0.65, 0.95),
	"gardener": Color(0.55, 0.8, 0.3),
	"guard": Color(0.92, 0.34, 0.32),
	"gunner": Color(0.72, 0.36, 0.3),
	"soldier": Color(0.2, 0.5, 1.0),
	"sword": Color(0.25, 0.55, 1.0),
	"archer": Color(0.45, 0.85, 0.3),
	"shieldbearer": Color(0.25, 0.55, 1.0),
	"thrower": Color(1.0, 0.78, 0.2),
	"hopper": Color(1.0, 0.4, 0.72),
	"villager0": Color(1.0, 0.62, 0.74),
	"villager1": Color(0.45, 0.85, 0.85),
	"villager2": Color(0.8, 0.88, 0.45),
}
const HANG := -0.15
const CARRY := -3.0  ## arm angle with a ware over the head
## Too small to be missed in the shadow.
const SMALL := ["suit_trim", "face", "glove", "boot", "native_trim", "gear", "paw", "foot"]
const STRIDE := 0.5  ## how far a leg swings to the front
const WARE_AT := Vector3(0, 0.45, 0)  ## where a carried ware lies

var clock := 0.0
var skilled := false  ## with tool belt and goggles, set before put()
var native := false  ## they still live as they always did: leaves, beads and bare feet
var age := 1  ## of the village, 1..4: what the warriors wear
var _crowd: Crowd


func _init(crowd: Crowd) -> void:
	_crowd = crowd
	for name: String in Glimmer.KINDS:
		crowd.add_kind(name, Glimmer.mesh(name), Materials.shaded("solid"), true, name not in SMALL)
	crowd.add_kind("hammer", Creatures.mesh("hammer"), Materials.shaded("solid"), true, false)
	for name: String in Garde.KINDS:
		crowd.add_kind(name, Garde.mesh(name), Materials.shaded("solid"), true, false)


## Draws one glimmer standing in `at`. `left` and `right` are arm angles (0
## hangs down, -PI/2 points ahead, -PI up), `step` runs the feet (0 stands).
func put(at: Transform3D, job: String, own: float, left := HANG, right := HANG, step := 0.0) -> void:
	_body(at, job, blink(own, Glimmer.EYES), 1.0)
	for side in [-1.0, 1.0]:
		var arm := _arm(at, side, left if side < 0.0 else right)
		_sleeve(arm, job)
		_hold(arm, job, side)
		var stride := Basis(Vector3.RIGHT, -sin(step) * side * STRIDE)
		_shoe(at * Transform3D(stride, Vector3(side * Glimmer.HIP.x, Glimmer.HIP.y, 0)))


## Draws one who fights: a pose of Moves. `glare` lights him up when he is hit.
func act(at: Transform3D, job: String, own: float, pose: PackedFloat32Array, glare := 1.0, asleep := false) -> void:
	var body := at * Moves.body(pose)
	var eyes := Transform3D(Basis.from_scale(Vector3(1.0, 0.1, 1.0)), Vector3(0, Glimmer.EYES * 0.9, 0))
	_body(body, job, eyes if asleep else blink(own, Glimmer.EYES), glare)
	for side in [-1.0, 1.0]:
		var arm := body * Moves.arm(pose, side, Vector3(side * Glimmer.SHOULDER.x, Glimmer.SHOULDER.y, 0.0))
		_sleeve(arm, job)
		_hold(arm * Moves.grip(_grip_of(job, side, pose)), job, side)
		_shoe(at * Moves.foot(pose, side))


## Where the point of the sword is in a pose, see Moves.trail().
static func tip(at: Transform3D, pose: PackedFloat32Array) -> Vector3:
	var arm := Moves.arm(pose, 1.0, Vector3(Glimmer.SHOULDER.x, Glimmer.SHOULDER.y, 0.0))
	return at * Moves.body(pose) * arm * Moves.grip(pose[Moves.P.GRIP]) * Vector3(0, -0.14, 0.24)


## A shield always faces ahead, whatever the arm does.
static func _grip_of(job: String, side: float, pose: PackedFloat32Array) -> float:
	if side > 0.0:
		return pose[Moves.P.GRIP]
	return -pose[Moves.P.LEFT] if "shield" in Garde.ARMS.get(job, []) else 0.0


func _body(at: Transform3D, job: String, eyes: Transform3D, glare: float) -> void:
	var lit := Color(glare, glare, glare)
	var tint: Color = JOBS[job] * lit
	_crowd.put("native" if native else "suit", at, lit)
	_crowd.put("native_trim" if native else "suit_trim", at, tint)
	if native and skilled:
		_crowd.put("gear", at)
	_crowd.put("face", at * eyes)
	if Garde.ARMS.has(job):
		_crowd.put("garde%d" % clampi(age, 1, 4), at, lit)
		_crowd.put("garde_trim", at, tint)
		if "bow" in Garde.ARMS[job]:
			_crowd.put("quiver", at)


func _sleeve(arm: Transform3D, job: String) -> void:
	_crowd.put("paw" if native else "arm", arm)
	_crowd.put("glove", arm, JOBS[job])


func _shoe(at: Transform3D) -> void:
	_crowd.put("foot" if native else "boot", at)


## What a warrior has in the hand on `side`.
func _hold(arm: Transform3D, job: String, side: float) -> void:
	var held: Array = Garde.ARMS.get(job, [])
	var blade := "blade_power" if age >= 4 else "blade"
	if side < 0.0:
		if "shield" in held:
			_crowd.put("shield", arm)
			_crowd.put("shield_rim", arm, JOBS[job])
		elif "bow" in held:
			_crowd.put("bow", arm)
		elif "blade_left" in held:
			_crowd.put(blade, arm)
	elif "blade" in held:
		_crowd.put(blade, arm)
	elif "sling" in held:
		_crowd.put("sling", arm)


## The hammer in the right hand; `blow` 1 is up, 0 has hit.
func put_hammer(at: Transform3D, blow: float) -> void:
	var hand := Transform3D(Basis(Vector3.RIGHT, 0.95 * (1.0 - blow)), Vector3(0, -0.15, 0))
	_crowd.put("hammer", _arm(at, 1.0, hammer_arm(blow)) * hand)


static func hammer_arm(blow: float) -> float:
	return -1.0 - 1.5 * blow


static func _arm(at: Transform3D, side: float, angle: float) -> Transform3D:
	# Arms that go up spread, past the brim of the cap.
	var spread := 0.2 + 0.55 * smoothstep(1.6, 2.8, -angle)
	var turn := Basis(Vector3.RIGHT, angle) * Basis(Vector3.BACK, side * spread)
	return at * Transform3D(turn, Vector3(side * Glimmer.SHOULDER.x, Glimmer.SHOULDER.y, 0.0))


## Squeezes the eyes shut for a moment every few seconds; `high` is where the
## eyes are.
func blink(own: float, high: float) -> Transform3D:
	var shut := 1.0 - 0.9 * float(fposmod(clock + own * 1.37, 3.7) < 0.13)
	return Transform3D(Basis.from_scale(Vector3(1.0, shut, 1.0)), Vector3(0, high * (1.0 - shut), 0))
