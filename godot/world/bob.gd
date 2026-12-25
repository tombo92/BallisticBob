class_name BobBody
extends RefCounted
## Bob as he looks in his own 3D game (tombo92/PhysicsGame,
## scenes3d/bob_3d.gd): a huge cream head with dark eyes and a small smile on
## a tiny body with arms, short legs and feet. The measures are the same, only
## the drawing is the crowd's: every part is one mesh that is put each frame.
## Crown and cape come later, when he is a conqueror.

const K := 0.32  ## his units in ours
const HEAD_R := 0.85 * K
const HEAD_AT := Vector3(0, 1.5 * K, 0)
const TORSO_AT := Vector3(0, 0.5 * K, 0)
const SHOULDER := Vector3(0.15, 0.64, 0.0) * K
const HIP := Vector3(0.1, 0.32, 0.0) * K
const HANG := 0.0
const PARTS := ["head", "eyes", "torso", "arm", "leg", "crown", "cape"]
const SKIN := Color(1.0, 0.955, 0.87)
const INK := Color(0.102, 0.114, 0.169)

static var _meshes := {}

var crowned := true
var _crowd: Crowd


func _init(crowd: Crowd) -> void:
	_crowd = crowd
	for name in PARTS:
		crowd.add_kind("bob_" + name, mesh(name), Materials.shaded("solid"), true)


## Draws him standing in `at`. `left` and `right` are arm angles (0 hangs,
## -PI/2 points ahead, -PI up), `step` runs the legs with swing `stride`, `nod`
## turns the head, `shut` closes the eyes.
func put(at: Transform3D, left := HANG, right := HANG, step := 0.0, stride := 0.0, nod := Basis.IDENTITY,
		shut := false) -> void:
	var bounce := absf(sin(step)) * 0.06 * K * float(stride > 0.0)
	_crowd.put("bob_torso", at * Transform3D(Basis.IDENTITY, TORSO_AT + Vector3(0, bounce, 0)))
	for side in [-1.0, 1.0]:
		var swing: float = sin(step) * stride * side
		_crowd.put("bob_leg", at * Transform3D(Basis(Vector3.RIGHT, swing), HIP * Vector3(side, 1, 1)))
		var arm := Basis(Vector3.RIGHT, left if side < 0.0 else right) * Basis(Vector3.BACK, side * 0.38)
		_crowd.put("bob_arm", at * Transform3D(arm, SHOULDER * Vector3(side, 1, 1) + Vector3(0, bounce, 0)))
	# The heavy head follows a beat later.
	var lag := absf(sin(step - 0.7)) * 0.1 * K * float(stride > 0.0)
	put_head(at * Transform3D(nod, HEAD_AT + Vector3(0, lag, 0)), Vector3(1.0, 0.12 if shut else 1.0, 1.0))
	if crowned:
		_crowd.put("bob_cape", at * Transform3D(Basis(Vector3.RIGHT, 0.12 + 0.3 * stride), TORSO_AT + Vector3(0, bounce, 0)))


## Only the head, round its own middle; `eyes` stretches the eyes.
func put_head(at: Transform3D, eyes := Vector3.ONE, light := Color.WHITE) -> void:
	_crowd.put("bob_head", at, light)
	_crowd.put("bob_eyes", at * Transform3D(Basis.from_scale(eyes), Vector3.ZERO))
	if crowned:
		_crowd.put("bob_crown", at)


## The end of the arm at `side` in the frame that put() was given.
static func hand(side: float, angle: float) -> Transform3D:
	var arm := Basis(Vector3.RIGHT, angle) * Basis(Vector3.BACK, side * 0.38)
	return Transform3D(arm, SHOULDER * Vector3(side, 1, 1)) * Transform3D(Basis.IDENTITY, Vector3(0, -0.27 * K, 0))


static func mesh(name: String) -> ArrayMesh:
	if _meshes.has(name):
		return _meshes[name]
	var s := Sculpt.new()
	match name:
		"head":
			s.use(SKIN, 0.12).ball(Vector3.ZERO, Vector3(1.0, 0.94, 0.96) * HEAD_R, Vector3.ZERO, 30)
			for i in 7:
				var t := i / 6.0 * 2.0 - 1.0
				s.use(INK, 0.25)  # painted on: glowing a little keeps the dark line off
				s.ball(Vector3(t * 0.15, -0.2 - (1.0 - t * t) * 0.05, 0.85 * 0.93) * K, Vector3.ONE * 0.03 * K, Vector3.ZERO, 6)
		"eyes":
			for side in [-1.0, 1.0]:
				var at := Vector3(side * 0.31, -0.03, 0.85 * 0.9) * K
				s.use(INK).ball(at, Vector3(0.125, 0.19, 0.06) * K, Vector3(0, side * 0.3, 0), 14)
				s.use(Color.WHITE, 1.0).ball(at + Vector3(-0.04, 0.08, 0.045) * K, Vector3(0.045, 0.05, 0.02) * K, Vector3.ZERO, 8)
		"torso":
			s.use(SKIN, 0.08).ball(Vector3.ZERO, Vector3(0.22, 0.25, 0.19) * K, Vector3.ZERO, 16)
		"arm":
			s.use(SKIN, 0.08).rod(Vector3.ZERO, Vector3(0, -0.21, 0) * K, 0.062 * K, 0.065 * K, 10)
			s.ball(Vector3.ZERO, Vector3.ONE * 0.063 * K, Vector3.ZERO, 10)
			s.ball(Vector3(0, -0.23, 0) * K, Vector3.ONE * 0.08 * K, Vector3.ZERO, 10)
		"leg":
			s.use(SKIN, 0.08).rod(Vector3.ZERO, Vector3(0, -0.24, 0) * K, 0.075 * K, 0.072 * K, 10)
			s.ball(Vector3(0, -0.265, 0.05) * K, Vector3(0.115, 0.055, 0.16) * K, Vector3.ZERO, 12)
		"crown":
			var top := Vector3(0, 0.86 * HEAD_R, -0.02)
			var band := [Vector2(0.115, 0.0), Vector2(0.128, 0.01), Vector2(0.13, 0.05), Vector2(0.112, 0.055)]
			s.use(Paint.GOLD, 0.15).lathe(top, band, 14)
			for i in 5:
				var a := TAU * i / 5.0 + PI / 2.0
				var foot := top + Vector3(cos(a) * 0.12, 0.045, sin(a) * 0.12)
				s.use(Paint.GOLD, 0.15).rod(foot, foot + Vector3(cos(a) * 0.02, 0.085, sin(a) * 0.02), 0.036, 0.004, 6)
				s.use(Paint.RED, 0.4).ball(foot + Vector3(cos(a) * 0.022, 0.088, sin(a) * 0.022), Vector3.ONE * 0.014,
					Vector3.ZERO, 6)
		"cape":
			for i in 7:
				var a := -1.05 + i * 0.35
				var out := Vector3(sin(a), 0, -cos(a))
				s.use(Paint.RED.darkened(0.12 * (i % 2)))
				s.rod(out * 0.056 + Vector3(0, 0.055, 0), out * 0.105 + Vector3(0, -0.115, 0), 0.02, 0.026, 6)
			s.use(Paint.GOLD).ball(Vector3(0, 0.05, 0.062), Vector3(0.016, 0.016, 0.01), Vector3.ZERO, 7)
	_meshes[name] = s.done()
	return _meshes[name]
