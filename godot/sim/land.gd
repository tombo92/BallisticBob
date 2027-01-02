class_name Land
extends RefCounted
## Where one may build and walk. Water, mushroom forest, rock and ice stay
## free of houses and roads. Cutters, quarries and mines work their way into
## what is around them: after every few loads a tile is cleared and open.
## Mushrooms grow back by themselves if nobody has built there, but so slowly
## that a village wants gardeners (sim/grove.gd); rock and ore never do.
## Animals graze in the mushroom woods: each one that is hunted is gone, and
## only after a long while another moves in.

## The animals of the mushroom woods. They differ in looks and ways only: each
## one is hunted alike and feeds as many.
enum Game { SKITTERLING, DRIFTER, STILTER }

const CLEARS := {
	"woodcutter": Planet.Terrain.FOREST, "quarry": Planet.Terrain.ROCK, "mine": Planet.Terrain.ROCK,
}
const LOADS := 8  ## mushrooms a cutter brings out of one tile before it is cleared
const REGROW := 1200.0  ## seconds until mushrooms stand again without a gardener
const REACH := 2  ## tiles around the workshop
const NEAR := 0.8  ## a load from next door comes quicker than one from further out
const FAR := 1.2  ## a load from two tiles away
const FURTHER := 3  ## tiles beyond the reach that workshops go, once nothing is nearer
const STONE_LOADS := 9  ## stones out of one tile of rock, which never comes back
const ORE_LOADS := 18  ## ore out of one tile: a mine goes deep
const GAME_EVERY := 2  ## one tile of mushroom wood in this many has an animal
const MEALS := 2  ## food out of one animal, whatever its kind
const BREED := 90.0  ## seconds until an animal moves in where one was hunted


static func is_open(eco: Economy, tile: int) -> bool:
	return eco.planet.is_buildable(tile) or eco.cleared.has(tile) or eco.planet.terrain[tile] == Planet.Terrain.FORD


## How much longer `b` takes for a load: the next mushroom or rock is not
## always beside the house.
static func walk(eco: Economy, b: Dictionary) -> float:
	if b["type"] != "hunter" and (not CLEARS.has(b["type"]) or b["type"] == "mine"):
		return 1.0
	var tile := game_near(eco, b) if b["type"] == "hunter" else next_to_clear(eco, b)
	if tile == -1:
		return FAR
	# A hunter stalks anyway: only a long way out costs extra.
	if b["type"] == "hunter":
		return NEAR if tile in eco.planet.tiles_within(b["tile"], 2) else FAR
	return NEAR if tile in eco.planet.neighbours[b["tile"]] or tile == b["tile"] else FAR


## Whether the stone at `tile` lies at a mountain's foot: there is twice as much.
static func is_rich(eco: Economy, tile: int) -> bool:
	for n in eco.planet.neighbours[tile]:
		if eco.planet.terrain[n] == Planet.Terrain.PEAK:
			return true
	return false


## `b` has made another ware.
static func work(eco: Economy, b: Dictionary) -> void:
	if b["type"] == "hunter":
		var prey := prey_of(eco, b)
		if prey != -1:
			eco.hunted[prey] = eco.time
		return
	if not CLEARS.has(b["type"]):
		return
	var tile := next_to_clear(eco, b)
	if tile != -1 and eco.planet.ore.has(tile):
		return  # the only ore of a planet goes so deep that no mine gets to its end
	var loads: int = {"quarry": STONE_LOADS, "mine": ORE_LOADS}.get(b["type"], LOADS)
	if tile != -1 and b["type"] != "woodcutter" and is_rich(eco, tile):
		loads *= 2
	if b["produced"] % loads != 0:
		return
	if tile != -1:
		eco.cleared[tile] = eco.time
		if eco.ink != null and b["type"] == "woodcutter":
			eco.ink.felled()
		eco.sites.changes += 1


## Call with every step: what nobody uses grows again.
static func grow_back(eco: Economy) -> void:
	for t: int in eco.hunted.keys():
		if eco.time - eco.hunted[t] >= BREED:
			eco.hunted.erase(t)
	for t: int in eco.cleared.keys():
		var wait := REGROW * (0.6 if eco.planet.fertile.has(t) else 1.0)
		if eco.planet.terrain[t] != Planet.Terrain.FOREST or eco.time - eco.cleared[t] < wait:
			continue
		# A house or a road on it, or a wall close by, keeps it short.
		if eco.tile_use(t) == "" and not is_crowded(eco, t):
			eco.cleared.erase(t)
			eco.sites.changes += 1


## Whether a house, a flag or a road stands too near for giant mushrooms on `tile`.
static func is_crowded(eco: Economy, tile: int) -> bool:
	for n in eco.planet.neighbours[tile]:
		if eco.tile_use(n) != "" and eco.sites.spot(n).distance_to(eco.planet.centers[tile]) < Sites.SHORE_ROOM:
			return true
	return false


## Whether `tile` is ground a `type` lives from. Where a level says which rocks have
## ore, mines need those and quarries leave them alone.
static func feeds(eco: Economy, type: String, tile: int) -> bool:
	if Sites.FED_BY.get(type, -1) != eco.planet.terrain[tile] or eco.cleared.has(tile):
		return false
	return eco.planet.ore.is_empty() or not type in ["quarry", "mine"] or eco.planet.ore.has(tile) == (type == "mine")


## The nearest tile that `b` has left to clear, or -1.
static func next_to_clear(eco: Economy, b: Dictionary) -> int:
	return _nearest(eco, b, REACH + FURTHER)


## Whether there is nothing left for `b` to fetch: no animal for the hunter, no mushroom for the cutter, no rock for
## stonemason and miner. The hunter remembers which one it goes after.
static func used_up(eco: Economy, b: Dictionary) -> bool:
	if b["type"] == "hunter":
		b["prey"] = game_near(eco, b)
		return b["prey"] == -1
	return CLEARS.has(b["type"]) and next_to_clear(eco, b) == -1


## Whether an animal grazes on `tile`.
static func has_game(eco: Economy, tile: int) -> bool:
	return tile % GAME_EVERY == 0 and eco.planet.terrain[tile] == Planet.Terrain.FOREST \
			and not eco.cleared.has(tile) and not eco.hunted.has(tile) and eco.tile_use(tile) == ""


## Which kind of animal lives on `tile`. Neighbouring tiles differ, so every
## wood has a bit of each.
static func kind_of(tile: int) -> Game:
	return ((tile / GAME_EVERY) % Game.size()) as Game


## The nearest animal a hunter can reach, as its tile, or -1.
static func game_near(eco: Economy, b: Dictionary) -> int:
	return _nearest(eco, b, Economy.TYPES["hunter"]["reach"] + FURTHER, true)


## The animal `b` is after: the one it set out for while that still lives.
static func prey_of(eco: Economy, b: Dictionary) -> int:
	var prey: int = b.get("prey", -1)
	return prey if prey != -1 and has_game(eco, prey) else game_near(eco, b)


static func _nearest(eco: Economy, b: Dictionary, reach: int, alive := false) -> int:
	var best := -1
	var far := INF
	for t in eco.planet.tiles_within(b["tile"], reach):
		if not feeds(eco, b["type"], t) or (alive and not has_game(eco, t)):
			continue
		var gap := eco.planet.centers[t].distance_to(eco.sites.spot(b["tile"]))
		if gap < far:
			far = gap
			best = t
	return best
