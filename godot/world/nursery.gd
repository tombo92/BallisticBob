class_name Nursery
extends RefCounted
## What is seen of the mushroom gardener: he carries a seedling out to the
## bed, digs, sets it and comes home with empty hands. The sim does the rest.

## Shares of one planting: walking out and digging; the rest is the way back.
const OUT := 0.34
const SET := 0.66
const DIGS := 3
const DOOR := Vector3(0.3, 0.0, 0.84)
const SEEDLING := 0.8  ## size of what he carries
const SPAWN := Color(0.94, 0.9, 0.78)
const SOIL := Color(0.42, 0.3, 0.2)


static func tend(village: Settlement, b: Dictionary, look: Dictionary, at: Transform3D) -> void:
	var eco := village._eco
	var tile: int = b.get("spot", -1) if b["timer"] > 0.0 and Craft.is_manned(eco, b) else -1
	if tile == -1:
		village._worker(at * village._spot(DOOR, PI), "gardener", b["id"], 0.0, 0.1, Folk.HANG)
		return
	var done: float = b["timer"] / Economy.TYPES["grower"]["cycle"]
	var from: Vector3 = (at * DOOR).normalized()
	var hole: Vector3 = eco.planet.centers[tile]
	var stand := from.slerp(hole, 0.9)
	var back := done >= SET
	var walking := done < OUT or back
	var up := from.slerp(stand, clampf(done / OUT, 0.0, 1.0))
	if back:
		up = stand.slerp(from, clampf((done - SET) / (1.0 - SET), 0.0, 1.0))
	var step: float = village._clock * 11.0
	var waddle := Basis(Vector3.BACK, sin(step) * 0.2) if walking else Basis.IDENTITY
	var pose := village.home_at(up, from - hole if back else hole - from) \
			* Transform3D(waddle, Vector3(0, absf(sin(step)) * 0.04 if walking else 0.0, 0))
	var k := fposmod(clampf((done - OUT) / (SET - OUT), 0.0, 0.999) * DIGS, 1.0)
	var blow := 0.0 if walking else smoothstep(0.0, 0.62, k) * (1.0 - smoothstep(0.7, 0.8, k))
	if done < OUT:
		village._worker(pose, "gardener", b["id"], 0.0, 0.0, -1.2)
		village.crowd.put("shroom", pose * Transform3D(Basis.from_scale(Vector3.ONE * SEEDLING), Vector3(0, 0.2, 0.2)),
				SPAWN)
		return
	village._worker(pose, "gardener", b["id"], 0.0, 0.0 if walking else 0.3, Folk.HANG, -1.0 if walking else blow)
	if village._struck(look, blow, not walking):
		village.effects.burst("chip", village.home_at(hole, stand - hole) * Vector3(0, 0.08, 0), SOIL, 5, 0.007, 0.14)
