class_name Timber
extends RefCounted
## The work between a standing mushroom and a dry stalk: the cutter walks into
## the woods, fells one mushroom with the axe and carries it home, and the
## drying racks fill and shrivel. Only what is seen, the sim counts the wares.

## Shares of one load: walking out, chopping, the mushroom falling; the rest is
## the way back.
const OUT := 0.25
const CHOP := 0.62
const FALL := 0.75
const BLOWS := 3
const FURTHER := 3  ## tiles beyond the reach that are searched for a mushroom
const SIZE := 1.9  ## of the mushroom that is felled
const DOOR := Vector3(0.62, 0.0, 0.8)


static func fell(village: Settlement, b: Dictionary, look: Dictionary, at: Transform3D, busy: bool) -> void:
	var done: float = b["timer"] / Economy.TYPES["woodcutter"]["cycle"]
	var stump := Vector3(0.62, 0.3, 0.3)
	var tile := _wood(village._eco, b) if busy else -1
	if tile == -1:
		village.crowd.put("axe", at * Transform3D(Basis.IDENTITY, stump))
		village._worker(at * village._spot(DOOR, PI), "woodcutter", b["id"], 0.0, 0.1, Folk.HANG)
		return
	var sites: Sites = village._eco.sites
	var from: Vector3 = (at * DOOR).normalized()
	var trunk: Vector3 = sites.spot(b["tile"]).slerp(village._eco.planet.centers[tile], 0.8).normalized()
	var stand := from.slerp(trunk, 0.82)
	var up := from.slerp(stand, clampf(done / OUT, 0.0, 1.0))
	var ahead := trunk - from
	if done >= FALL:
		up = stand.slerp(from, clampf((done - FALL) / (1.0 - FALL), 0.0, 1.0))
		ahead = from - trunk
	var walking := done < OUT or done >= FALL
	var there := village.home_at(up, ahead)
	var chop := clampf((done - OUT) / (CHOP - OUT), 0.0, 1.0)
	var blow := 0.0
	if not walking:
		var k := fposmod(chop * BLOWS, 1.0)
		blow = smoothstep(0.0, 0.62, k) * (1.0 - smoothstep(0.7, 0.8, k)) if done < CHOP else 0.0
	var step: float = village._clock * 11.0
	var waddle := Basis(Vector3.BACK, sin(step) * 0.2) if walking else Basis.IDENTITY
	var pose := there * Transform3D(waddle, Vector3(0, absf(sin(step)) * 0.04 if walking else 0.0, 0))
	var arms := -2.2 if done >= FALL else (-0.5 - blow * 1.9)
	village._worker(pose, "woodcutter", b["id"], 0.0, 0.0 if walking else 0.25 - blow * 0.3, arms)
	if done >= FALL:
		# Home with it, held high.
		village.crowd.put("log", pose * Transform3D(Basis.from_scale(Vector3.ONE * 2.2), Vector3(0, 0.62, 0.02)))
		village.crowd.put("axe", pose * Transform3D(Basis(Vector3.RIGHT, -1.3), Vector3(-0.16, 0.2, -0.12)))
		return
	var grip := Transform3D(Basis(Vector3.RIGHT, 0.4 - blow * 1.6), Vector3(0.14, 0.26, 0.08))
	village.crowd.put("axe", pose * grip * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 0.32)))
	var tip := smoothstep(CHOP, FALL, done)
	var hit := sin(village._clock * 40.0) * 0.06 if not walking and blow < 0.15 and done < CHOP else 0.0
	var root := village.home_at(trunk, stand - trunk)
	var fallen := Basis(Vector3.RIGHT, -tip * tip * 1.45) * Basis(Vector3.BACK, hit)
	village._shroom(root * Transform3D(fallen.scaled(Vector3.ONE * SIZE), Vector3.ZERO))
	if village._struck(look, blow, done < CHOP):
		village.hear("chop")
		village.effects.burst("chip", root * Vector3(0, 0.18, 0), Color(0.93, 0.86, 0.7), 6, 0.008, 0.2)
	if done >= FALL - 0.02:
		village.effects.burst("chip", root * Vector3(0, 0.1, -0.4), Color(0.75, 0.62, 0.45), 4, 0.01, 0.12)


static func dry(village: Settlement, b: Dictionary, at: Transform3D, busy: bool) -> void:
	var spec: Dictionary = Economy.TYPES["dryer"]
	var done: float = b["timer"] / spec["cycle"] if busy else 0.0
	var hang: Vector3 = Houses.PARTS["dryer"][0]["at"]
	if busy:
		# In the sun the slices shrink and turn brown.
		var shade := Color(1.0, 1.0, 1.0).lerp(Color(0.62, 0.55, 0.42), done)
		var shrunk := Basis.from_scale(Vector3(1.0 - done * 0.2, 1.0 - done * 0.3, 1.0))
		village.crowd.put("slices", at * Transform3D(shrunk, hang), shade)
		var back := hang + Vector3(0, 0.2, -0.35)
		village.crowd.put("slices", at * Transform3D(shrunk, back), Color(0.62, 0.55, 0.42))
	for i in mini(int(b["stock"][spec["input"]]), 3):
		var spot := Vector3(0.66, 0.2 + 0.06 * i, 0.45)
		village.crowd.put("log", at * Transform3D(Basis(Vector3.UP, i * 2.1), spot))
	var along := sin(village._clock * 0.7 + b["id"]) * 0.3 if busy else 0.0
	var arms := -1.9 + sin(village._clock * 5.0) * 0.35 if busy else Folk.HANG
	village._worker(at * village._spot(Vector3(0.05 + along, 0.0, 0.64), PI), "dryer", b["id"], 0.0, 0.05, arms)


## The nearest mushroom woods around the cutter, or -1. Once all in reach is
## felled the cutter walks further out.
static func _wood(eco: Economy, b: Dictionary) -> int:
	var spec: Dictionary = Economy.TYPES[b["type"]]
	var best := -1
	var best_far := INF
	for t in eco.planet.tiles_within(b["tile"], spec["reach"] + FURTHER):
		if eco.planet.terrain[t] != spec["needs_terrain"] or eco.cleared.has(t):
			continue
		var far := eco.sites.spot(b["tile"]).distance_to(eco.planet.centers[t])
		if far < best_far:
			best = t
			best_far = far
	return best


## The stonemason walks out to the rock, breaks a block out of it and carries
## it home. What is taken does not come back.
static func quarry(village: Settlement, b: Dictionary, look: Dictionary, at: Transform3D, busy: bool) -> void:
	var tile := Land.next_to_clear(village._eco, b) if busy else -1
	if tile == -1:
		village._worker(at * village._spot(Vector3(0.24, 0.0, 0.72), PI), "mason", b["id"], 0.0, 0.1, Folk.HANG, 0.12)
		return
	var done: float = b["timer"] / Economy.TYPES["quarry"]["cycle"]
	var from: Vector3 = (at * DOOR).normalized()
	var rock: Vector3 = village._eco.sites.spot(b["tile"]).slerp(village._eco.planet.centers[tile], 0.85).normalized()
	var stand := from.slerp(rock, 0.86)
	var back := done >= FALL
	var walking := done < OUT or back
	var up := from.slerp(stand, clampf(done / OUT, 0.0, 1.0))
	if back:
		up = stand.slerp(from, clampf((done - FALL) / (1.0 - FALL), 0.0, 1.0))
	var there := village.home_at(up, from - rock if back else rock - from)
	var k := fposmod(clampf((done - OUT) / (FALL - OUT), 0.0, 0.999) * BLOWS, 1.0)
	var blow := 0.0 if walking else smoothstep(0.0, 0.62, k) * (1.0 - smoothstep(0.7, 0.8, k))
	var step: float = village._clock * 11.0
	var waddle := Basis(Vector3.BACK, sin(step) * 0.2) if walking else Basis.IDENTITY
	var pose := there * Transform3D(waddle, Vector3(0, absf(sin(step)) * 0.04 if walking else 0.0, 0))
	if back:
		village._worker(pose, "mason", b["id"], 0.0, 0.05, -2.2)
		var load := Transform3D(Basis.from_scale(Vector3.ONE * 2.0), Vector3(0, 0.62, 0.02))
		village.crowd.put("stone", pose * load)
		return
	village._worker(pose, "mason", b["id"], 0.0, 0.0 if walking else 0.25 - blow * 0.3, -0.5,
			-1.0 if walking else blow)
	if village._struck(look, blow, not walking):
		village.hear("pick")
		var hit := village.home_at(rock, stand - rock) * Vector3(0, 0.25, 0.1)
		village.effects.burst("chip", hit, Color(0.85, 0.82, 0.86), 7, 0.009, 0.22)
		village.effects.flash(hit, Color(1.0, 0.85, 0.5), 0.05, 0.12)
