class_name Scouts
extends RefCounted
## Where the next wave lands, once the Fizzers have learned to look first: the
## places round the village are compared, and the one whose way meets the fewest
## warriors is taken. The last places are left out, so that no two waves in a
## row come from the same side. The first Combat.careless waves have not learned
## it yet and run into the best guarded side.
##
## Same rules as Economy: fixed tick, no randomness.

const SIDES := 6  ## directions, seen from the ship
const FAR := 1.75  ## how far from the ship they like to land, in radians
const STEPS := 9  ## no landing closer to the ship than this walk
const REST := 2  ## so many of the last places are left out
const APART := 0.7  ## how far from those the next one is at least (chord)
const SIGHT := 3  ## tiles; a post this close to their way counts
const ROOM := 2  ## tiles they keep from roads and houses, whose ground they would poison
const LONG_WAY := 0.05  ## what a step more on the way weighs, in warriors


## The best place for the next wave. `last` are the tiles they used before.
static func choose(combat: Combat, last: Array) -> int:
	var places := _places(combat)
	var fresh := places.filter(func(t: int) -> bool: return last.slice(-REST).all(func(old: int) -> bool:
		return combat.eco.planet.centers[t].distance_to(combat.eco.planet.centers[old]) > APART))
	var best := -1
	var least := INF
	for t: int in places if fresh.is_empty() else fresh:
		var risk := _risk(combat, t)
		if combat.next_wave < combat.careless:
			risk = -risk  # straight at the warriors
		if risk < least - 1e-6:
			least = risk
			best = t
	return best if best != -1 else combat.far_tile()


## One place for each side: beyond the border, and with a dry way to the ship.
static func _places(combat: Combat) -> Array[int]:
	var eco := combat.eco
	var planet := eco.planet
	var home: int = eco.capsule()["tile"]
	var up := planet.centers[home]
	var right := up.cross(Vector3.UP).normalized()
	var ahead := up.cross(right)
	var steps := planet.steps_from(home)
	var best := {}
	var off := {}
	for t: int in steps:
		if steps[t] < STEPS or eco.tile_use(t) != "" or (eco.border != null and eco.border.holds(t)):
			continue
		var at := planet.centers[t]
		var side := posmod(floori(atan2(at.dot(right), at.dot(ahead)) / TAU * SIDES), SIDES)
		var miss := absf(up.angle_to(at) - FAR)
		if miss < off.get(side, INF) - 1e-6 and _has_room(combat, t, steps):
			off[side] = miss
			best[side] = t
	var out: Array[int] = []
	out.assign(best.values())
	out.sort()
	return out


## Whether nothing of the village is close to `tile` and the whole wave fits round it.
static func _has_room(combat: Combat, tile: int, dry: Dictionary) -> bool:
	for t in combat.eco.planet.tiles_within(tile, ROOM):
		if not combat.eco.tile_use(t) in ["", "camp"]:
			return false
	var wave: Dictionary = combat.waves[combat.next_wave] if combat.next_wave < combat.waves.size() else {}
	var spots := Array(combat.eco.planet.tiles_within(tile, wave.get("spread", Combat.SPREAD)))
	return spots.filter(func(t: int) -> bool: return dry.has(t)).size() >= int(wave.get("count", 0))


## Warriors along the way from `tile`, and a little for its length.
static func _risk(combat: Combat, tile: int) -> float:
	var eco := combat.eco
	var near := {}
	var way := combat.attack_path(tile)
	for t in way:
		for n in eco.planet.tiles_within(t, SIGHT):
			near[n] = true
	var out := way.size() * LONG_WAY
	for b in eco.buildings:
		if b["type"] == "outpost" and b["state"] == Economy.State.ACTIVE and near.has(b["tile"]):
			out += 1.0 + Garrison.inside(b)
	return out
