class_name Quirks
extends RefCounted
## Now and then a Glimmer on its way does something odd. For looks only and
## worked out from the clock, so the simulation knows nothing about it.

const KINDS := ["flip", "spin", "headstand", "moonwalk", "balloon", "sneeze", "spores", "nap"]
const EVERY := 40.0  ## seconds in which a Glimmer may get one idea
const LASTS := 2.8
const CHANCE := 55  ## percent of those times it really does
const MIDDLE := Vector3(0, 0.25, 0)  ## what a somersault turns around


## {kind, t} with t from 0 to 1, or {} when whoever `own` is behaves.
static func now(clock: float, own: float) -> Dictionary:
	var at := clock + own * 17.3
	var round := floori(at / EVERY)
	var into := at - round * EVERY
	var dice := absi(hash(Vector2i(roundi(own * 100.0), round)))
	if into >= LASTS or dice % 100 >= CHANCE:
		return {}
	@warning_ignore("integer_division")
	return {"kind": KINDS[(dice / 100) % KINDS.size()], "t": into / LASTS}


## How the body stands and what the arms do: {pose, left, right, step}.
## Starts and ends upright.
static func act(kind: String, t: float, clock: float) -> Dictionary:
	var swell := sin(t * PI)  # 0 at both ends, 1 half way
	var held := clampf(swell * 2.5, 0.0, 1.0)  # quickly there, long held
	var out := {"pose": Transform3D.IDENTITY, "left": Folk.HANG, "right": Folk.HANG, "step": 0.0}
	match kind:
		"flip":
			out["pose"] = _around(Basis(Vector3.RIGHT, -TAU * smoothstep(0.2, 0.8, t)), swell * 0.55)
			out["left"] = -2.8 * held
			out["right"] = -2.8 * held
		"spin":
			out["pose"] = _around(Basis(Vector3.UP, TAU * 3.0 * smoothstep(0.0, 1.0, t)), swell * 0.08)
			out["left"] = -1.6 * held
			out["right"] = -1.6 * held
		"headstand":
			out["pose"] = _around(Basis(Vector3.BACK, PI * held), held * 0.06)
			out["step"] = clock * 14.0
		"moonwalk":
			out["pose"] = _around(Basis(Vector3.UP, PI * held) * Basis(Vector3.RIGHT, -0.2 * held), 0.0)
			out["step"] = -clock * 5.0
		"balloon":
			out["pose"] = _around(Basis(Vector3.BACK, sin(clock * 3.0) * 0.3 * held), swell * 1.1)
			out["left"] = -3.0 * held
			out["right"] = -3.0 * held
		"sneeze":
			# Draws breath for a long time, then all of it goes out at once.
			var lean := -0.45 * smoothstep(0.0, 0.6, t) + 1.2 * smoothstep(0.6, 0.66, t) - 0.75 * smoothstep(0.75, 1.0, t)
			out["pose"] = _around(Basis(Vector3.RIGHT, lean), 0.0)
		"spores":
			# Shakes the cap until it dusts.
			out["pose"] = _around(Basis(Vector3.RIGHT, 0.35 * held) * Basis(Vector3.UP, sin(clock * 22.0) * 0.35 * held), 0.0)
			out["left"] = -0.9 * held
			out["right"] = -0.9 * held
		"nap":
			out["pose"] = _around(Basis(Vector3.BACK, 1.5 * held), -0.13 * held)
	return out


static func _around(turn: Basis, lift: float) -> Transform3D:
	return Transform3D(turn, MIDDLE - turn * MIDDLE + Vector3(0, lift, 0))
