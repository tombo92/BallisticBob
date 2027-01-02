class_name Muster
extends RefCounted
## All warriors of a level, counted by kind: who is at the ship and can be
## placed, and who stands or walks somewhere already.

const RANKS := ["guard", "sergeant", "veteran"]  ## names of Garrison.RANKS


## {kind, home, out} for guards, then for the attackers. Ranks nobody has yet are left out.
static func of(level: Level) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var army := level.army
	if level.eco.garrison != null:
		var home := _by_rank(level.eco.garrison.home)
		var away := _by_rank(_guards_out(level))
		for rank in RANKS.size():
			if rank == 0 or home[rank] + away[rank] > 0:
				out.append({"kind": RANKS[rank], "home": home[rank], "out": away[rank]})
	for kind: String in army.kinds if army != null else []:
		var gone := army.posts.filter(func(p: Dictionary) -> bool: return p["kind"] == kind).size()
		for squad in army.squads:
			gone += squad["units"].filter(func(u: Dictionary) -> bool: return u["kind"] == kind).size()
		for p in level.eco.patrols.out if level.eco.patrols != null else []:
			gone += int(p["man"].get("kind", "") == kind)
		out.append({"kind": kind, "home": army.pool[kind], "out": gone})
	return out


## How many wait at the ship.
static func at_home(level: Level) -> int:
	return of(level).reduce(func(sum: int, one: Dictionary) -> int: return sum + one["home"], 0)


## The watch posts as [warriors who are there or on their way, warriors the player wants there].
static func posts(level: Level) -> Array[int]:
	var there := 0
	var wanted := 0
	for b in level.eco.buildings:
		if b["type"] == "outpost" and b["state"] == Economy.State.ACTIVE:
			there += Garrison.inside(b) + level.eco.garrison.coming(b)
			wanted += Garrison.wish(b)
	return [there, wanted]


## Guards in the posts, helping at another one, on the way, or along with a squad.
static func _guards_out(level: Level) -> Array:
	var men := level.eco.garrison.walkers.map(func(w: Dictionary) -> Dictionary: return w["man"])
	for p in level.eco.patrols.out if level.eco.patrols != null else []:
		if not p["man"].has("kind"):
			men.append(p["man"])
	for b in level.eco.buildings:
		men.append_array(b.get("men", []))
		men.append_array(b.get("aid", []).map(func(one: Dictionary) -> Dictionary: return one["man"]))
	for squad in level.army.squads if level.army != null else []:
		men.append_array(squad["units"].filter(func(u: Dictionary) -> bool: return u["kind"] == "guard"))
	return men


static func _by_rank(men: Array) -> Array[int]:
	var count: Array[int] = [0, 0, 0]
	for man: Dictionary in men:
		count[man["rank"]] += 1
	return count
