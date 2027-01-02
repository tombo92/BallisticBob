class_name Moves
extends RefCounted
## How they fight man against man. Two who have met take turns: one strikes in
## one of several ways, the other takes it on the shield or staggers. Both read
## the same clock and the same number of their fight, so blow and parry meet.
##
## A pose is a list of numbers, see P. A move is a list of key poses, each with
## the share of the move at which it is reached.

enum P { PITCH, TWIST, AHEAD, UP, RIGHT, RIGHT_SWING, GRIP, LEFT, LEFT_SWING, FEET }

const BEAT := 1.05  ## seconds of one blow and its answer
const HIT := 0.5  ## share of it at which the blow lands
const WARRIOR := ["chop", "slash", "thrust", "backhand", "bash"]
const TAR := ["slam", "lash", "gulp"]
const INK := ["chop", "slash", "backhand"]
const SLAM := ["bash"]  ## who has nothing but a shield
## Pitch and twist of the body, steps ahead and up, right arm (0 hangs, -PI/2
## ahead), its swing to the outside, the turn of the hand, left arm and its
## swing (to the inside), feet apart.
const READY := [0.06, 0.15, 0.0, 0.0, -0.9, 0.15, 0.3, -1.1, 0.35, 0.35]
const KEYS := {
	"chop": [
		[0.0, READY],
		[0.32, [-0.24, 0.3, -0.14, 0.02, -2.9, 0.1, 0.7, -1.2, 0.3, 0.3]],
		[HIT, [0.42, -0.2, 0.34, 0.0, -0.65, -0.25, 1.1, -0.5, -0.2, 0.9]],
		[0.64, [0.46, -0.22, 0.35, 0.0, -0.5, -0.3, 1.15, -0.5, -0.2, 0.9]],
		[1.0, READY]],
	"slash": [
		[0.0, READY],
		[0.32, [-0.05, 0.75, -0.1, 0.0, -1.5, 1.0, 1.5, -1.2, 0.0, 0.5]],
		[HIT, [0.2, -0.35, 0.28, 0.0, -1.4, -0.35, 1.45, -0.7, -0.2, 0.8]],
		[0.64, [0.18, -0.75, 0.28, 0.0, -1.35, -0.9, 1.4, -0.5, -0.3, 0.8]],
		[1.0, READY]],
	"backhand": [
		[0.0, READY],
		[0.32, [0.0, -0.7, -0.06, 0.0, -1.7, -0.9, 1.3, -0.5, -0.2, 0.5]],
		[HIT, [0.16, 0.25, 0.3, 0.0, -1.5, 0.25, 1.5, -0.9, 0.2, 0.8]],
		[0.64, [0.12, 0.7, 0.28, 0.0, -1.5, 1.0, 1.5, -1.0, 0.3, 0.8]],
		[1.0, READY]],
	"thrust": [
		[0.0, READY],
		[0.34, [0.0, 0.55, -0.2, 0.0, 0.6, 0.25, -0.6, -1.35, 0.1, 0.4]],
		[HIT, [0.3, -0.3, 0.46, 0.0, -1.5, 0.1, 1.5, -0.5, -0.3, 1.1]],
		[0.62, [0.3, -0.3, 0.46, 0.0, -1.5, 0.1, 1.5, -0.5, -0.3, 1.1]],
		[1.0, READY]],
	"bash": [
		[0.0, READY],
		[0.34, [-0.1, -0.45, -0.2, 0.0, -0.3, 0.3, 0.3, -0.7, 0.2, 0.3]],
		[HIT, [0.26, 0.35, 0.46, 0.05, 0.4, 0.4, 0.2, -1.55, 0.3, 1.0]],
		[0.62, [0.26, 0.35, 0.44, 0.0, 0.4, 0.4, 0.2, -1.55, 0.3, 1.0]],
		[1.0, READY]],
	"block": [
		[0.0, READY],
		[0.38, [0.1, 0.1, 0.02, -0.02, -0.5, 0.5, 0.2, -1.6, 0.6, 0.6]],
		[HIT, [-0.1, 0.1, -0.06, 0.0, -0.5, 0.5, 0.2, -1.5, 0.55, 0.7]],
		[0.6, [-0.28, 0.15, -0.2, 0.0, -0.4, 0.7, 0.2, -1.3, 0.5, 0.8]],
		[1.0, READY]],
	"stagger": [
		[0.0, READY],
		[HIT, [0.0, 0.1, 0.0, 0.0, -0.8, 0.2, 0.3, -1.1, 0.3, 0.4]],
		[0.6, [-0.5, -0.3, -0.34, 0.08, -1.5, 0.9, 0.0, -1.4, -0.9, 0.7]],
		[0.78, [-0.25, -0.15, -0.28, 0.0, -0.9, 0.5, 0.2, -1.1, -0.3, 0.8]],
		[1.0, READY]],
	"draw": [  # an arrow: bow ahead, string to the ear
		[0.0, [0.0, 0.2, 0.0, 0.0, -1.1, 0.0, 0.0, -1.3, -0.2, 0.4]],
		[0.16, [0.02, 0.3, 0.0, 0.0, -1.5, -0.25, 0.0, -1.57, -0.3, 0.5]],
		[0.42, [-0.1, 0.5, -0.05, 0.0, -1.65, 1.2, 0.0, -1.68, -0.5, 0.6]],
		[HIT, [-0.1, 0.5, -0.05, 0.0, -1.65, 1.25, 0.0, -1.68, -0.5, 0.6]],
		[0.56, [-0.2, 0.55, -0.1, 0.0, -1.5, 1.8, 0.0, -1.45, -0.5, 0.6]],
		[1.0, [0.0, 0.2, 0.0, 0.0, -1.1, 0.0, 0.0, -1.3, -0.2, 0.4]]],
	"hurl": [
		[0.0, READY],
		[0.34, [-0.3, 0.5, -0.12, 0.0, -3.0, 0.4, 0.6, -1.5, 0.0, 0.5]],
		[HIT, [0.3, -0.3, 0.2, 0.0, -1.5, 0.0, 1.2, -0.3, -0.3, 0.9]],
		[0.62, [0.4, -0.4, 0.22, 0.0, -0.6, -0.3, 1.0, -0.2, -0.3, 0.9]],
		[1.0, READY]],
	"slam": [
		[0.0, READY],
		[0.34, [-0.35, 0.0, -0.12, 0.12, -2.9, 0.1, 0.0, -2.9, -0.1, 0.0]],
		[HIT, [0.5, 0.0, 0.3, 0.0, -0.9, -0.2, 0.0, -0.9, 0.2, 0.0]],
		[0.66, [0.45, 0.0, 0.28, 0.0, -0.8, -0.2, 0.0, -0.8, 0.2, 0.0]],
		[1.0, READY]],
	"lash": [
		[0.0, READY],
		[0.34, [-0.1, 0.9, -0.08, 0.0, -1.5, 1.1, 0.0, -0.8, 0.0, 0.0]],
		[HIT, [0.2, -0.4, 0.22, 0.05, -1.45, -0.2, 0.0, -0.4, -0.5, 0.0]],
		[0.66, [0.15, -0.9, 0.2, 0.0, -1.4, -0.9, 0.0, -0.4, -0.7, 0.0]],
		[1.0, READY]],
	"gulp": [
		[0.0, READY],
		[0.3, [-0.2, 0.0, -0.22, -0.02, -0.3, 0.6, 0.0, -0.3, -0.6, 0.0]],
		[HIT, [0.55, 0.0, 0.5, 0.22, -1.7, 0.4, 0.0, -1.7, -0.4, 0.0]],
		[0.64, [0.3, 0.0, 0.42, 0.0, -1.3, 0.1, 0.0, -1.3, -0.1, 0.0]],
		[1.0, READY]],
}

const STEPS := 120  ## poses kept of each move

static var _poses := {}  ## move -> its poses, see pose()


## Whose turn it is in fight number `id`, and how far: {k, n, ours}. In even
## beats Bob's side strikes, in odd ones the others.
static func turn(clock: float, id: int) -> Dictionary:
	var t := clock / BEAT + (id % 89) * 0.74
	var n := floori(t)
	return {"k": t - n, "n": n, "ours": n % 2 == 0}


## Whether the blow of this beat has landed within the last `delta` seconds.
static func lands(now: Dictionary, delta: float) -> bool:
	return now["k"] >= HIT and now["k"] - delta / BEAT < HIT


## One of `ways` for beat `n`: another one each time it is his turn again.
static func pick(ways: Array, n: int, id: int) -> String:
	@warning_ignore("integer_division")
	return ways[posmod(n / 2 + id, ways.size())]


## What a fighter of Bob's (`ours`) or of the others does in fight `id`.
static func fight(now: Dictionary, id: int, ours: bool, ways: Array, parry := "block") -> PackedFloat32Array:
	return pose(pick(ways, now["n"], id) if now["ours"] == ours else parry, now["k"])


## The pose at share `k` of a move. All are worked out once: a big fight asks for
## a hundred in each picture. Change a duplicate(), not what you get.
static func pose(move: String, k: float) -> PackedFloat32Array:
	var list: Array = _poses.get_or_add(move, [])
	if list.is_empty():
		for i in STEPS + 1:
			list.append(_blend(move, float(i) / STEPS))
	return list[clampi(roundi(k * STEPS), 0, STEPS)]


static func _blend(move: String, k: float) -> PackedFloat32Array:
	var keys: Array = KEYS[move]
	var i := 0
	while i < keys.size() - 2 and k >= keys[i + 1][0]:
		i += 1
	var from: Array = keys[i]
	var to: Array = keys[i + 1]
	var share := clampf((k - from[0]) / (to[0] - from[0]), 0.0, 1.0)
	# A blow gets faster until it lands, all else starts and ends softly.
	share = share * share if to[0] == HIT else smoothstep(0.0, 1.0, share)
	var out := PackedFloat32Array()
	for p in P.size():
		out.append(lerpf(from[1][p], to[1][p], share))
	return out


## Ready and watching: shifts from foot to foot, and now and then shakes the weapon.
static func wait(clock: float, own: float) -> PackedFloat32Array:
	var out := PackedFloat32Array(READY)
	var sway := sin(clock * 2.3 + own * 1.7)
	out[P.PITCH] += 0.05 * sway
	out[P.TWIST] += 0.14 * sin(clock * 1.1 + own)
	out[P.UP] = 0.008 * absf(sway)
	out[P.LEFT] += 0.08 * sway
	var shout := fposmod(clock + own * 1.9, 5.3)
	if shout < 1.1:
		var high := smoothstep(0.0, 0.2, shout) * (1.0 - smoothstep(0.85, 1.1, shout))
		out[P.RIGHT] = lerpf(out[P.RIGHT], -2.7 + 0.25 * sin(shout * 20.0), high)
		out[P.UP] += 0.04 * high * absf(sin(shout * 10.0))
	return out


## The body in `pose`: bent over its hips, which stay above the feet.
static func body(pose: PackedFloat32Array) -> Transform3D:
	const HIPS := Vector3(0, 0.1, 0)
	var bend := Basis(Vector3.UP, pose[P.TWIST]) * Basis(Vector3.RIGHT, pose[P.PITCH])
	return Transform3D(bend, Vector3(0, pose[P.UP], pose[P.AHEAD]) + HIPS - bend * HIPS)


## Where the foot on `side` stands: they follow the body, one before the other.
static func foot(pose: PackedFloat32Array, side: float) -> Transform3D:
	var stride := Basis(Vector3.RIGHT, side * pose[P.FEET] * 0.55)
	var at := Vector3(side * Glimmer.HIP.x * 1.25, Glimmer.HIP.y + pose[P.UP], pose[P.AHEAD] - side * pose[P.FEET] * 0.03)
	return Transform3D(stride, at)


## The arm on `side`, hanging from `shoulder`.
static func arm(pose: PackedFloat32Array, side: float, shoulder: Vector3) -> Transform3D:
	var high := pose[P.LEFT] if side < 0.0 else pose[P.RIGHT]
	var swing := pose[P.LEFT_SWING] if side < 0.0 else pose[P.RIGHT_SWING]
	var spread := 0.12 + 0.6 * smoothstep(1.6, 2.8, -high)
	var turned := Basis(Vector3.UP, swing) * Basis(Vector3.RIGHT, high) * Basis(Vector3.BACK, side * spread)
	return Transform3D(turned, shoulder)


## A turn of the hand at the end of an arm.
static func grip(angle: float) -> Transform3D:
	const HAND := Vector3(0, -0.14, 0)
	var turned := Basis(Vector3.RIGHT, angle)
	return Transform3D(turned, HAND - turned * HAND)


## A streak of light behind whatever strikes: `tip` tells where its point is in a pose.
static func trail(crowd: Crowd, now: Dictionary, move: String, tip: Callable, color: Color, size: float,
		eye: Vector3) -> void:
	const LONG := 6
	var k: float = now["k"]
	if k < 0.4 or k > 0.72:
		return
	var fade := 1.0 - smoothstep(0.55, 0.72, k)
	for i in LONG:
		var back := k - i * 0.018
		if back < 0.36:
			return
		var share := 1.0 - float(i) / LONG
		crowd.halo(tip.call(pose(move, minf(back, 0.64))), color, size * (0.45 + 0.55 * share), 0.6 * fade * share, eye)
