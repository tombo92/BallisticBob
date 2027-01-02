class_name Garrison
extends RefCounted
## Warriors who hold watch posts. A level starts with some at the ship; more are
## drilled at the barracks. From there they walk to the posts by themselves until
## each has as many as the player wants, and replace whoever falls. At the walls
## it is man against man: the others wait their turn, and posts close by send
## help. When the last one is beaten the post falls, and with it the land it held
## and what stands there, and the ground is left poisoned.
##
## Same rules as Economy: fixed tick, no randomness.

const ROOM := [3, 5, 7, 9]  ## warriors a post holds, by its stage
const HP := 6.0
const STRIKE := 0.7  ## damage per second of a warrior at the walls
const RANKS := [1.0, 1.5, 2.0]  ## how much harder guard, sergeant and veteran stand and hit
const COST := {"guard": {Economy.Ware.METAL: 1}, "veteran": {Economy.Ware.METAL: 2}}
const REST := 5.0  ## seconds without a hit until the wounded are well again
const RESERVE := 2  ## warriors who stay with the ship while every post has somebody
const WALK := 1.0  ## tiles per second
const GAP := 1.0  ## seconds between two who leave the same door
const SHIP_FRONT := 3  ## who step out of the ship at once; out of a post it is one
const HELP := 5  ## tiles; a post this close sends help
const HELPERS := 3  ## who come to help at most
const LATE := 90.0  ## seconds after which metal for a promotion is asked for again

var toughness := 1.0  ## how much more a warrior at the walls stands, as a factor
var home: Array = []  ## warriors at the ship, each {hp, rank}
var walkers: Array[Dictionary] = []  ## on their way: {id, man, path, pos, before, to, back, helps}

var slain := 0  ## who fell at the walls
var casualties: Array[Dictionary] = []  ## the last of them, for the view: {id, foe}

var _eco: Economy
var _next_id := 0
var _next_out := 0.0  ## when the next one may leave the ship
var _line := {}  ## building id -> Fizzers who stood at its walls in this tick


func _init(eco: Economy, count: int) -> void:
	_eco = eco
	for i in count:
		enlist(0)


func enlist(rank: int) -> void:
	home.append({"hp": HP * RANKS[rank], "rank": rank})


static func room(b: Dictionary) -> int:
	return ROOM[Upgrades.stage(b) - 1]


static func inside(b: Dictionary) -> int:
	return (b.get("men", []) as Array).size()


## How many the player wants in post `b`; as many as fit unless told otherwise.
static func wish(b: Dictionary) -> int:
	return mini(b.get("wish", room(b)), room(b))


## One more wanted in the post (+1) or one less (-1). False at either end.
func want(b: Dictionary, delta: int) -> bool:
	var to := wish(b) + delta
	if to < 1 or to > room(b):
		return false
	b["wish"] = to
	if to == room(b):
		b.erase("wish")  # full, also once the post has grown
	return true


## Warriors on their way to stay in `b`.
func coming(b: Dictionary) -> int:
	return walkers.filter(func(w: Dictionary) -> bool: return w["to"] == b["id"] and not w["helps"]).size()


## Call right after Combat.tick().
func tick() -> void:
	_send_out()
	for w in walkers.duplicate():
		w["before"] = w["pos"]
		if w.get("foe", -1) != -1:
			continue  # fights on the way, see Skirmish
		w["pos"] += WALK * Economy.TICK * _eco.vigor
		if w["pos"] >= w["path"].size() - 1.0:
			walkers.erase(w)
			_arrive(w)
	for b in _eco.buildings:
		if b["state"] == Economy.State.DESTROYED:
			_leave(b)
		elif b["state"] == Economy.State.ACTIVE and (b["type"] == "outpost" or b["id"] == _eco.capsule_id):
			_keep(b)
	_line.clear()


## The ship sends whoever can be spared where the fewest are. An empty post gets
## somebody in any case.
func _send_out() -> void:
	if home.is_empty() or _eco.time < _next_out:
		return
	var ship := _eco.capsule()
	var best := {}
	var fewest := 99
	for b in _eco.buildings:
		if b["type"] != "outpost" or b["state"] != Economy.State.ACTIVE:
			continue
		var n := inside(b) + coming(b)
		if n < wish(b) and n < fewest:
			fewest = n
			best = b
	if best.is_empty() or (fewest > 0 and (home.size() <= RESERVE or _eco.time - ship["hit_at"] < REST)):
		return
	_next_out = _eco.time + GAP
	_go(home.pop_back(), ship["tile"], best["id"], _eco.capsule_id)


## What goes on in a house that warriors hold.
func _keep(b: Dictionary) -> void:
	var foes: int = _line.get(b["id"], 0)
	if foes > 1:
		_call_help(b, foes)
	if foes > 0 or _eco.time - b["hit_at"] <= REST:
		return
	for man: Dictionary in b.get("men", home if b["id"] == _eco.capsule_id else []):
		man["hp"] = HP * RANKS[man["rank"]]
	for one: Dictionary in b.get("aid", []):
		_go(one["man"], b["tile"], one["back"], _eco.capsule_id)
	b.erase("aid")
	if b["id"] == _eco.capsule_id:
		return
	if inside(b) > wish(b):
		_go(b["men"].pop_back(), b["tile"], _eco.capsule_id, _eco.capsule_id)
	_promote(b)


## Whoever was in a house that is torn down walks back.
func _leave(b: Dictionary) -> void:
	for man: Dictionary in b.get("men", []):
		_go(man, b["tile"], _eco.capsule_id, _eco.capsule_id)
	for one: Dictionary in b.get("aid", []):
		_go(one["man"], b["tile"], one["back"], _eco.capsule_id)
	b.erase("men")
	b.erase("aid")


func _go(man: Dictionary, from: int, to: int, back: int, helps := false) -> void:
	var path := _eco.planet.way(from, _eco.buildings[to]["tile"])
	var walker := {"id": _next_id, "man": man, "path": path, "pos": 0.0, "before": 0.0, "to": to, "back": back,
		"helps": helps}
	_next_id += 1
	if path.size() < 2:
		_arrive(walker)
	else:
		walkers.append(walker)


## A guard who was out with a squad goes back to his post from `tile`.
func walk_back(unit: Dictionary, tile: int) -> void:
	_go({"hp": unit["hp"], "rank": unit["rank"]}, tile, unit["post"], _eco.capsule_id)


func _arrive(w: Dictionary) -> void:
	var b: Dictionary = _eco.buildings[w["to"]]
	if b["id"] == _eco.capsule_id and not w["helps"]:
		home.append(w["man"])
	elif b["state"] != Economy.State.ACTIVE or (not w["helps"] and inside(b) >= room(b)):
		# Nothing to hold there any more.
		_go(w["man"], b["tile"], w["back"] if w["helps"] else _eco.capsule_id, _eco.capsule_id)
	elif w["helps"]:
		b.get_or_add("aid", []).append({"man": w["man"], "back": w["back"]})
	else:
		b.get_or_add("men", []).append(w["man"])


## Where a walker is, as a unit vector; `part` blends from the step before.
func walker_dir(w: Dictionary, part := 1.0) -> Vector3:
	var path: PackedInt32Array = w["path"]
	var pos := clampf(lerpf(w["before"], w["pos"], part), 0.0, path.size() - 1.0)
	var i := mini(int(pos), path.size() - 2)
	return _eco.planet.centers[path[i]].slerp(_eco.planet.centers[path[i + 1]], pos - i).normalized()


# --- At the walls ---------------------------------------------------------------------


## One warrior from the house close by that can best spare him.
func _call_help(b: Dictionary, foes: int) -> void:
	var here: int = (b.get("aid", []) as Array).size()
	here += walkers.filter(func(w: Dictionary) -> bool: return w["to"] == b["id"] and w["helps"]).size()
	if here >= mini(HELPERS, foes - 1) or _eco.time - b.get("called", -INF) < GAP:
		return
	var best := {}
	var most := 1
	var near := _eco.planet.tiles_within(b["tile"], HELP)
	for other in _eco.buildings:
		if other["type"] == "outpost" and other["id"] != b["id"] and other["state"] == Economy.State.ACTIVE \
				and inside(other) > most and not _line.has(other["id"]) and other["tile"] in near:
			most = inside(other)
			best = other
	if not best.is_empty():
		b["called"] = _eco.time
		_go(best["men"].pop_back(), best["tile"], b["id"], best["id"], true)


## A Rauscher stands at the walls of `b` for a tick. Each warrior outside takes
## on one, the others wait their turn. True if there was anybody to hold it up.
func defend(b: Dictionary, enemy: Dictionary, dps: float) -> bool:
	var at_ship: bool = b["id"] == _eco.capsule_id
	enemy.erase("duel")
	enemy.erase("rival")
	if not at_ship and b["type"] != "outpost":
		return false
	var men: Array = home if at_ship else b.get("men", [])
	var aid: Array = b.get("aid", [])
	if men.is_empty() and aid.is_empty():
		return false
	var turn: int = _line.get(b["id"], 0)
	_line[b["id"]] = turn + 1
	b["hit_at"] = _eco.time
	var own := mini(men.size(), SHIP_FRONT if at_ship else 1)
	if turn >= own + aid.size():
		enemy["duel"] = -1
		return true
	var man: Dictionary = men[-1 - turn] if turn < own else aid[turn - own]["man"]
	enemy["duel"] = man["rank"]
	man["hp"] -= dps * shelter(b) * Economy.TICK
	enemy["rival"] = clampf(man["hp"] / (HP * RANKS[man["rank"]]), 0.0, 1.0)
	enemy["hp"] -= STRIKE * RANKS[man["rank"]] * Economy.TICK
	if man["hp"] <= 0.0:
		slain += 1
		casualties.append({"id": slain, "foe": enemy.get("id", -1)})
		if casualties.size() > Skirmish.REMEMBER:
			casualties.pop_front()
		if turn < own:
			men.remove_at(men.size() - 1 - turn)
		else:
			aid.remove_at(turn - own)
		if men.is_empty() and aid.is_empty() and not at_ship:
			_fall(b, enemy.has("ink"))
	return true


## Share of a blow that gets through to the warriors of `b`: strong walls, a
## steel coat, thick walls and the force field protect whoever fights there.
func shelter(b: Dictionary) -> float:
	var walls: float = Forge.full_hp(b) / Economy.TYPES[b["type"]]["hp"]
	return _eco.softness * _eco.screen / (walls * toughness)


## The post is lost, and everything on the land that only it held. Inkcaps move in.
func _fall(post: Dictionary, to_ink := false) -> void:
	var before := _eco.border.tiles() if _eco.border != null else {}
	var tile: int = post["tile"]
	_eco.fallen += 1
	_eco.remove(post)
	if _eco.border != null:
		var after := _eco.border.tiles()
		for b in _eco.buildings:
			if b["state"] != Economy.State.DESTROYED and b["id"] != _eco.capsule_id \
					and before.has(b["tile"]) and not after.has(b["tile"]):
				_eco.fallen += 1
				_eco.remove(b)
	if to_ink:
		_eco.ink.settle(tile)
	elif _eco.blight != null:
		_eco.blight.foul(tile)


# --- Ranks ------------------------------------------------------------------------------


## The highest rank metal alone brings is the second; the last one needs power.
func top_rank() -> int:
	return RANKS.size() - 1 if _eco.powered else RANKS.size() - 2


## Who in `b` is promoted next: one of the lowest rank, or {}.
func _next_up(b: Dictionary) -> Dictionary:
	var best := {}
	for man: Dictionary in b.get("men", []):
		if man["rank"] < top_rank() and (best.is_empty() or man["rank"] < best["rank"]):
			best = man
	return best


## Turns the supply of metal for promotions in `b` on or off.
func set_promoting(b: Dictionary, on: bool) -> void:
	b["promote"] = on
	if not on and b.has("due") and b["wanted"][Economy.Ware.METAL] > 0:
		b["wanted"][Economy.Ware.METAL] -= 1
	if not on:
		b.erase("due")


## Carriers bring a bar of metal, and it makes a warrior one rank better.
func _promote(b: Dictionary) -> void:
	if not b.get("promote", false):
		return
	var man := _next_up(b)
	if man.is_empty():
		return
	if b["stock"][Economy.Ware.METAL] > 0:
		b["stock"][Economy.Ware.METAL] -= 1
		b.erase("due")
		b["raised"] = _eco.time
		man["rank"] += 1
		man["hp"] = HP * RANKS[man["rank"]]
	elif not Upgrades.is_ordered(b) and b["wanted"][Economy.Ware.METAL] == 0 \
			and _eco.time - b.get("due", -INF) > LATE:
		b["wanted"][Economy.Ware.METAL] += 1
		b["due"] = _eco.time


func state_hash() -> int:
	return str([home, _eco.buildings.map(func(b: Dictionary) -> Array: return [b.get("men", []), b.get("aid", [])]),
		walkers.map(func(w: Dictionary) -> Array: return [w["to"], snappedf(w["pos"], 0.001)])]).hash()
