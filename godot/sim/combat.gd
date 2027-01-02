class_name Combat
extends RefCounted
## Attack waves of the Rauscher and Bob's defence (milestone M1).
##
## Waves land in pods on a far side of the planet, then every Rauscher walks
## over free tiles to the nearest watch post or to Bob's ship and hits it until
## it falls; the houses in between fall with the land that a post holds. Where
## no warriors are about (no Garrison) the nearest building will do. Buildings
## block the way, roads and flags do not, so a Kraterwall makes them go round,
## or stop to break it where there is no other way. Parties out of a camp
## ("raid", see Raids) go for one post; they belong to no wave. Watch posts (and, weakly, the
## landing capsule) shoot the nearest Rauscher within reach.
##
## Same rules as Economy: fixed tick, no randomness, ordered iteration.

enum Phase { LANDING, WALKING, ATTACKING }

const LANDING_TIME := 3.0
const ENEMY_SPEED := 0.7  ## tiles per second
const ENEMY_HP := 3.0
const ENEMY_DPS := 1.0  ## damage per second to a building
const HEAVY := {"speed": 0.7, "hp": 2.0, "dps": 2.0}  ## how an armoured Rauscher differs, as factors
const DENT := 0.3  ## what a shot without metal does to armour, as a factor
const SPREAD := 2  ## tiles round the landing place they come down on, unless the wave says otherwise
const SHOT_LIFE := 0.35
const PRIZES := ["outpost", "capsule"]  ## what they are after
const FRIEND_REACH := 4
const FRIEND_COOLDOWN := 2.4
const FRIEND_WALK := 0.35  ## radians per second round the capsule
const CALL_SECONDS_PER_WARE := 15.0  ## waiting time skipped per bonus ware
const CALL_BONUS_MAX := 4  ## planks and stones each, per wave called early
const CALL_MIN_LEFT := 5.0  ## no calling when the wave is about to land anyway

## Building type -> {reach (tiles), cooldown (s), damage}.
const SHOOTERS := {
	"outpost": {"reach": 3, "cooldown": 1.2, "damage": 1.0},
	"capsule": {"reach": 2, "cooldown": 2.0, "damage": 1.0},
}

var eco: Economy
var waves: Array = []  ## {at, count, heavy}, sorted by time; see also _land()
var next_wave := 0
var landing_tile := -1
var enemies: Array[Dictionary] = []  ## {id, tile, next, step, hp, phase, timer, target}
var shots: Array[Dictionary] = []  ## {from, to (Vector3 unit dirs), age}, for the view
var killed := 0
var weaker := 0  ## Rauscher missing from every wave (forts lost on their own planet)
var more_reach := 0  ## tiles watch posts reach further, a reward (Level.rewards)

var punch := 1.0  ## how much harder they hit
var haste := 1.0  ## how much faster watch posts shoot
var lens := false  ## the capsule shoots like a watch post

var drag := 1.0  ## how fast Fizzers walk, as a factor

var calls := true  ## whether the player may call waves early
var grudge := 0  ## Rauscher more in every wave that is still to be listed, see anger()
var friend := false  ## a Rauscher lives in the village and helps (Meetings)
var crystal := false  ## a Crystallite sits by the ship and helps, on this planet only

var scouting := false  ## they look for the weakest side before every wave, see Scouts
var careless := 0  ## so many waves still land where most warriors stand, before they learn to look
var seized: Array = []  ## tiles of watch posts that a party has just taken, for Raids

var _scouted := -1  ## the wave that the landing place was chosen for
var _places: Array = []  ## where they landed before
var _standing := {}  ## tile -> type of every house, when the steps were counted
var _goal_steps := {}  ## building id -> steps to it from everywhere, see _steps_to()
var _friend_waits := 0.0
var _crystal_waits := 0.0
var _next_enemy := 0
var _steps := {}  ## tile -> steps from there to the nearest prize
var _steps_for := 0  ## hash of the houses that _steps was counted with
var _cooldowns := {}  ## building id -> seconds until it may shoot again
var _reach_cache := {}  ## "tile:reach" -> {tile: true}


func _init(economy: Economy, wave_list: Array = []) -> void:
	eco = economy
	for w in wave_list:
		waves.append({"at": float(w["at"]), "count": int(w["count"]), "heavy": int(w.get("heavy", 0))})
	waves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"] < b["at"])
	landing_tile = far_tile()


## The walkable tile with the longest walk from the capsule.
func far_tile() -> int:
	if eco.capsule_id < 0:
		return 0
	var best: int = eco.capsule()["tile"]
	var dist := eco.planet.steps_from(best)
	for t: int in dist:
		if dist[t] > dist[best] or (dist[t] == dist[best] and t < best):
			best = t
	return best


func waves_done() -> bool:
	return next_wave >= waves.size() and not _wave_here()


## Fizzers on the planet; Inkcaps on a raid do not count.
func fizzers() -> int:
	return enemies.reduce(func(n: int, e: Dictionary) -> int: return n + int(not e.has("ink")), 0)


## Whether Fizzers of a wave are about; a party out of a camp is none.
func _wave_here() -> bool:
	return enemies.any(func(e: Dictionary) -> bool: return not e.has("raid") and not e.has("ink"))


## How many of wave `i` wear armour. They are part of its size.
func heavies(i: int) -> int:
	return mini(waves[i].get("heavy", 0), wave_size(i))


## Waves that landed and were stopped completely.
func waves_beaten() -> int:
	return next_wave - int(_wave_here())


## Bob made the Baron angry: `more` Rauscher in the next wave, or in all that come.
func anger(more: int, always: bool) -> void:
	if always:
		grudge += more
	for i in range(next_wave, waves.size() if always else mini(next_wave + 1, waves.size())):
		waves[i]["count"] += more


## Seconds until the next wave lands, or -1 if none is left.
func time_to_next_wave() -> float:
	if next_wave >= waves.size():
		return -1.0
	return maxf(0.0, waves[next_wave]["at"] - eco.time)


## Planks and stones (each) the player would get for calling the next wave
## now, 0 while that is not possible: none left, the last one still here, or
## it lands in a moment anyway.
func call_bonus() -> int:
	if not calls:
		return 0
	var left := time_to_next_wave()
	if left < CALL_MIN_LEFT or not enemies.is_empty() or eco.lost:
		return 0
	return clampi(ceili(left / CALL_SECONDS_PER_WARE), 1, CALL_BONUS_MAX)


## For the player: the next wave lands at once, the later ones move up by the
## same time, and the capsule gets the bonus. Returns the bonus.
func call_next_wave() -> int:
	var bonus := call_bonus()
	if bonus == 0:
		return 0
	var skipped := time_to_next_wave()
	for i in range(next_wave, waves.size()):
		waves[i]["at"] -= skipped
	for w in [Economy.Ware.PLANK, Economy.Ware.STONE]:
		eco.capsule()["stock"][w] += bonus
	return bonus


## The way the next wave would take right now: tiles from the landing site to
## the first building it reaches. Or the way `from` another tile.
func attack_path(from := landing_tile) -> PackedInt32Array:
	return _walk_path(from)


## Tiles a building of `type` on `tile` can shoot at, or warm (empty for all others).
func reach_of(type: String, tile: int) -> PackedInt32Array:
	if Frost.REACH.has(type):
		return eco.planet.tiles_within(tile, Frost.REACH[type])
	if not SHOOTERS.has(type):
		return PackedInt32Array()
	return eco.planet.tiles_within(tile, _reach(type))


## Which kind of shooter a building is at the moment.
func _as(type: String) -> String:
	return "outpost" if lens and type == "capsule" else type


func _reach(type: String) -> int:
	return SHOOTERS[_as(type)]["reach"] + (more_reach if _as(type) == "outpost" else 0)


## How many Rauscher wave `i` brings.
func wave_size(i: int) -> int:
	return maxi(1, waves[i]["count"] - weaker)


## Call right after Economy.tick().
func tick() -> void:
	if eco.lost:
		return
	_scout()
	while next_wave < waves.size() and eco.time >= waves[next_wave]["at"] - 1e-6:
		_land(wave_size(next_wave), heavies(next_wave), waves[next_wave])
		next_wave += 1
	_update_enemies()
	_update_shooters()
	for s in shots.duplicate():
		s["age"] += Economy.TICK
		if s["age"] >= SHOT_LIFE:
			shots.erase(s)


func advance(seconds: float) -> void:
	for _i in roundi(seconds / Economy.TICK):
		eco.tick()
		tick()


## Once the wave before is beaten, or at the last moment, they choose where the
## next one lands. So the red dots show its way while there is time to get ready.
func _scout() -> void:
	if not scouting or next_wave >= waves.size() or _scouted == next_wave:
		return
	if _wave_here() and eco.time < waves[next_wave]["at"] - 1e-6:
		return
	_scouted = next_wave
	_places.append(landing_tile)
	landing_tile = Scouts.choose(self, _places)


## `wave` may say how far they spread and how much harder than usual they are ("might").
func _land(count: int, heavy: int, wave := {}) -> void:
	var might: float = wave.get("might", 1.0)
	# All on one side of the water, or some could never reach the village.
	var shore := eco.planet.steps_from(landing_tile)
	var spots := Array(eco.planet.tiles_within(landing_tile, wave.get("spread", SPREAD))).filter(func(t: int) -> bool:
		return shore.has(t))
	var placed := 0
	for t in spots:
		if placed >= count:
			break
		if not eco.planet.is_walkable(t):
			continue
		var big := placed < heavy
		enemies.append({
			"id": _next_enemy, "tile": t, "next": -1, "step": 0.0, "hp": ENEMY_HP * might * (HEAVY["hp"] if big else 1.0),
			"heavy": big, "might": might,
			"phase": Phase.LANDING, "timer": LANDING_TIME + placed * 0.4, "target": -1,
		})
		_next_enemy += 1
		placed += 1
	# One more out of every nest, nearer to the village than the landing.
	for nest: int in eco.blight.nests() if eco.blight != null else []:
		enemies.append({"id": _next_enemy, "tile": nest, "next": -1, "step": 0.0, "hp": ENEMY_HP, "heavy": false,
			"phase": Phase.LANDING, "timer": LANDING_TIME, "target": -1})
		_next_enemy += 1


func _update_enemies() -> void:
	for e: Dictionary in enemies.duplicate():
		match e["phase"]:
			Phase.LANDING:
				e["timer"] -= Economy.TICK
				if e["timer"] <= 0.0:
					e["phase"] = Phase.WALKING
			Phase.ATTACKING:
				var target: Dictionary = eco.buildings[e["target"]]
				if target["state"] == Economy.State.DESTROYED or e.get("done", false):
					e["phase"] = Phase.WALKING
					e["target"] = -1
				else:
					_strike_at(e, target)
			Phase.WALKING:
				_walk(e)


## Warriors step in front of a post or the ship; otherwise the walls take it.
func _strike_at(e: Dictionary, target: Dictionary) -> void:
	if e.get("ink", "") == "thrower" and not e.has("thrown") and target["type"] == "outpost":
		e["thrown"] = true
		target["blind"] = Inkfolk.BLIND
	var dps: float = ENEMY_DPS * (HEAVY["dps"] if e["heavy"] else 1.0) * e.get("might", 1.0)
	var was_post: bool = target["type"] == "outpost" and target["state"] == Economy.State.ACTIVE
	if eco.garrison == null or not eco.garrison.defend(target, e, dps):
		eco.damage(target["id"], dps * Economy.TICK)
	elif e["hp"] <= 0.0:
		_fell(e)
	if was_post and e.has("raid") and target["state"] == Economy.State.DESTROYED:
		seized.append(target["tile"])


## Blows from somebody who met it on the way, see Skirmish.
func _wound(e: Dictionary, amount: float) -> void:
	e["hp"] -= amount
	if e["hp"] <= 0.0:
		_fell(e)


func _walk(e: Dictionary) -> void:
	if e.has("held"):
		return  # somebody stands in its way, see Skirmish
	if e["next"] == -1 and Inkfolk.strays(e):
		e["next"] = eco.ink.prowl(e)
		if e["next"] == -1:
			return
	elif e["next"] == -1:
		_count_steps()
		var goal := _goal_of(e)
		var adjacent := _adjacent_building(e["tile"], PRIZES if _steps.has(e["tile"]) else [])
		if goal != -1:
			adjacent = goal if _steps_to(goal)[e["tile"]] == 0 else -1
		if adjacent != -1:
			e["phase"] = Phase.ATTACKING
			e["target"] = adjacent
			return
		e["next"] = _first_step(e["tile"]) if goal == -1 else _down(_steps_to(goal), e["tile"])[1]
		if e["next"] == -1:
			return  # nowhere to go: nothing left standing
	if eco.building_at(e["next"]).size() > 0:
		e["next"] = -1  # something was built in the way: think again
		e["step"] = 0.0
		return
	e["step"] += drag * ENEMY_SPEED * (HEAVY["speed"] if e["heavy"] else 1.0) * Economy.TICK
	if e["step"] >= 1.0:
		e["tile"] = e["next"]
		e["next"] = -1
		e["step"] = 0.0


## The lowest-id standing building next to `tile`, or -1; only of `types` if
## there are any.
func _adjacent_building(tile: int, types: Array = []) -> int:
	var best := -1
	for n in eco.planet.neighbours[tile]:
		var b := eco.building_at(n)
		if not b.is_empty() and (best == -1 or b["id"] < best) and (types.is_empty() or b["type"] in types):
			best = b["id"]
	return best


## Counts the free steps to the prizes from everywhere, once for all Fizzers and
## again only when a house came or went. Nothing is counted without warriors,
## and tiles that are walled off are left out.
func _count_steps() -> void:
	if eco.garrison == null:
		return
	_standing = {}
	var standing := _standing
	var opened := 0
	for b in eco.buildings:
		if b["state"] != Economy.State.DESTROYED:
			standing[b["tile"]] = b["type"]
			opened += int(b["type"] == "bridge" and b["state"] == Economy.State.ACTIVE)
	var now := [standing, opened, eco.bridged, eco.thaws].hash()
	if now == _steps_for:
		return
	_steps_for = now
	_goal_steps = {}
	_steps = _spread(standing.keys().filter(func(t: int) -> bool: return standing[t] in PRIZES))


## Free tile -> steps from there to the nearest of the houses on `goals`.
func _spread(goals: Array) -> Dictionary:
	var out := {}
	var queue: Array[int] = []
	for tile: int in goals:
		for n in eco.planet.neighbours[tile]:
			if not out.has(n) and not _standing.has(n) and eco.planet.is_walkable(n):
				out[n] = 0
				queue.append(n)
	var head := 0
	while head < queue.size():
		var t := queue[head]
		head += 1
		for n in eco.planet.neighbours[t]:
			if not out.has(n) and not _standing.has(n) and eco.planet.is_walkable(n):
				out[n] = out[t] + 1
				queue.append(n)
	return out


## Free tile -> steps from there to building `id`; only where there are warriors.
func _steps_to(id: int) -> Dictionary:
	_count_steps()
	if not _goal_steps.has(id):
		_goal_steps[id] = _spread([eco.buildings[id]["tile"]])
	return _goal_steps[id]


## The post a raider is after, or -1 once it is gone or out of reach.
func _goal_of(e: Dictionary) -> int:
	var goal: int = e.get("goal", -1)
	if goal == -1 or eco.buildings[goal]["state"] == Economy.State.DESTROYED or not _steps_to(goal).has(e["tile"]):
		return -1
	return goal


## The walk from `from` down `steps`.
func _down(steps: Dictionary, from: int) -> PackedInt32Array:
	var path := PackedInt32Array([from])
	while steps[path[-1]] > 0:
		var best := -1
		for n in eco.planet.neighbours[path[-1]]:
			if steps.has(n) and (best == -1 or steps[n] < steps[best] or (steps[n] == steps[best] and n < best)):
				best = n
		path.append(best)
	return path


## First tile on the shortest free walk to any tile next to a standing building.
func _first_step(from: int) -> int:
	var path := _walk_path(from)
	return path[1] if path.size() > 1 else -1


## That whole walk, `from` included; empty if there is nowhere to go.
func _walk_path(from: int) -> PackedInt32Array:
	_count_steps()
	if _steps.has(from):
		return _down(_steps, from)
	var prev := {from: -1}
	var queue := [from]
	var head := 0
	while head < queue.size():
		var t: int = queue[head]
		head += 1
		if t != from and _adjacent_building(t) != -1:
			var path := PackedInt32Array()
			var cur := t
			while cur != -1:
				path.append(cur)
				cur = prev[cur]
			path.reverse()
			return path
		var ns := Array(eco.planet.neighbours[t])
		ns.sort()
		for n in ns:
			if prev.has(n) or not eco.planet.is_walkable(n) or not eco.building_at(n).is_empty():
				continue
			prev[n] = t
			queue.append(n)
	return PackedInt32Array()


func _update_shooters() -> void:
	for b in eco.buildings:
		if b["state"] != Economy.State.ACTIVE or not SHOOTERS.has(b["type"]) or not Craft.is_manned(eco, b):
			continue
		if b.get("blind", 0.0) > 0.0:  # ink over the slits until the guards have wiped it off
			b["blind"] -= Economy.TICK * clampi(Garrison.inside(b), 1, 3)
			continue
		var spec: Dictionary = SHOOTERS[_as(b["type"])]
		var cd: float = _cooldowns.get(b["id"], 0.0) - Economy.TICK
		_cooldowns[b["id"]] = cd
		if cd > 0.0:
			continue
		var target := _nearest_enemy(b["tile"], _reach(b["type"]))
		if target.is_empty():
			continue
		_cooldowns[b["id"]] = spec["cooldown"] * Forge.wait(b) / (haste if _as(b["type"]) == "outpost" else 1.0)
		_hit(target, eco.sites.spot(b["tile"]),
				spec["damage"] * (punch if _as(b["type"]) == "outpost" else 1.0), b["fitting"] != "")
	if friend:
		_friend_waits = _help(_friend_waits, friend_dir())
	if crystal:
		_crystal_waits = _help(_crystal_waits, crystal_dir())


## Somebody at the ship who is ready again in `waits` seconds shoots from `from`.
func _help(waits: float, from: Vector3) -> float:
	var left := waits - Economy.TICK
	var foe := _nearest_enemy(eco.capsule()["tile"], FRIEND_REACH) if left <= 0.0 else {}
	if foe.is_empty():
		return left
	_hit(foe, from, 1.0)
	return FRIEND_COOLDOWN


## A shot from somebody who is no building, see Army.
func strike(target: Dictionary, from: Vector3, damage: float) -> void:
	_hit(target, from, damage)


## Metal goes through armour, anything else only dents it.
func _hit(target: Dictionary, from: Vector3, damage: float, metal := false) -> void:
	shots.append({"from": from, "to": enemy_dir(target), "age": 0.0})
	target["hp"] -= damage * (DENT if target["heavy"] and not metal else 1.0)
	if target["hp"] <= 0.0:
		_fell(target)


func _fell(e: Dictionary) -> void:
	enemies.erase(e)
	killed += 1
	if e.has("ink"):
		eco.ink.melt(e)


## Where the friend is on its walk round the capsule, as a unit vector.
func friend_dir() -> Vector3:
	var home := eco.planet.centers[eco.capsule()["tile"]]
	var next := eco.planet.centers[eco.planet.neighbours[eco.capsule()["tile"]][0]]
	var out := home.slerp(next, 0.8).normalized()
	return out.rotated(home, eco.time * FRIEND_WALK)


## The Crystallite walks on the other side of the ship.
func crystal_dir() -> Vector3:
	var home := eco.planet.centers[eco.capsule()["tile"]]
	return home.slerp(friend_dir(), 0.75).rotated(home, PI)


## The nearest enemy within `reach` that somebody on `tile` can see.
func _nearest_enemy(tile: int, reach: int) -> Dictionary:
	var key := "%d:%d" % [tile, reach]
	if not _reach_cache.has(key):
		var area := {}
		for t in eco.planet.tiles_within(tile, reach):
			area[t] = true
		_reach_cache[key] = area
	var area: Dictionary = _reach_cache[key]
	var best := {}
	var best_d := INF
	var here := eco.planet.centers[tile]
	for e in enemies:
		if e["phase"] == Phase.LANDING or e.get("done", false) and eco.ink.peace or not area.has(e["tile"]):
			continue
		if eco.ink != null and not eco.ink.is_seen(e, tile):
			continue
		var d := here.distance_to(enemy_dir(e))
		if d < best_d - 1e-6:
			best_d = d
			best = e
	return best


## Where a Rauscher stands, as a unit vector (between two tiles while walking).
func enemy_dir(e: Dictionary) -> Vector3:
	var a := eco.planet.centers[e["tile"]]
	if e["next"] == -1:
		return a
	return a.slerp(eco.planet.centers[e["next"]], e["step"]).normalized()


## Share of hit points a building has left, 0..1.
static func health(b: Dictionary) -> float:
	return b["hp"] / Forge.full_hp(b)


func state_hash() -> int:
	var parts := [eco.state_hash(), next_wave, killed]
	for e in enemies:
		parts.append([e["id"], e["tile"], e["next"], snappedf(e["step"], 0.001), e["hp"], e["phase"]])
	return str(parts).hash()
