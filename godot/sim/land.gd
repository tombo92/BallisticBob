class_name Land
extends RefCounted
## Where one may build and walk. Water, mushroom forest, rock and ice stay
## free of houses and roads. Cutters, quarries and mines work their way into
## what is around them: after every few loads a tile is cleared and open.
## Mushrooms grow back after a while if nobody has built there; rock and ore
## never do.

const CLEARS := {
	"woodcutter": Planet.Terrain.FOREST, "quarry": Planet.Terrain.ROCK, "mine": Planet.Terrain.ROCK,
}
const LOADS := 3  ## wares a workshop brings out of one tile before it is cleared
const REGROW := 180.0  ## seconds until mushrooms stand again
const REACH := 2  ## tiles around the workshop
const NEAR := 0.8  ## a load from next door comes quicker than one from further out
const FAR := 1.2  ## a load from two tiles away


static func is_open(eco: Economy, tile: int) -> bool:
	return eco.planet.is_buildable(tile) or eco.cleared.has(tile)


## How much longer `b` takes for a load: the next mushroom or rock is not
## always beside the house.
static func walk(eco: Economy, b: Dictionary) -> float:
	if b["type"] != "hunter" and (not CLEARS.has(b["type"]) or b["type"] == "mine"):
		return 1.0
	var tile := game_near(eco, b) if b["type"] == "hunter" else next_to_clear(eco, b)
	if tile == -1:
		return FAR
	return NEAR if tile in eco.planet.neighbours[b["tile"]] or tile == b["tile"] else FAR


## `b` has made another ware.
static func work(eco: Economy, b: Dictionary) -> void:
	if not CLEARS.has(b["type"]) or b["produced"] % LOADS != 0:
		return
	var tile := next_to_clear(eco, b)
	if tile != -1:
		eco.cleared[tile] = eco.time
		eco.sites.changes += 1


## Call with every step: what nobody uses grows again.
static func grow_back(eco: Economy) -> void:
	for t: int in eco.cleared.keys():
		if eco.planet.terrain[t] != Planet.Terrain.FOREST or eco.time - eco.cleared[t] < REGROW:
			continue
		# A house or a road on it, or a wall close by, keeps it short.
		if eco.tile_use(t) == "" and not eco.sites.crowds(eco.planet.centers[t], Sites.SHORE_ROOM):
			eco.cleared.erase(t)
			eco.sites.changes += 1


## The nearest tile that `b` has left to clear, or -1.
static func next_to_clear(eco: Economy, b: Dictionary) -> int:
	return _nearest(eco, b, CLEARS[b["type"]], REACH)


## The nearest mushroom woods with animals around a hunter, or -1.
static func game_near(eco: Economy, b: Dictionary) -> int:
	return _nearest(eco, b, Planet.Terrain.FOREST, Economy.TYPES["hunter"]["reach"])


static func _nearest(eco: Economy, b: Dictionary, ground: int, reach: int) -> int:
	var best := -1
	var far := INF
	for t in eco.planet.tiles_within(b["tile"], reach):
		if eco.planet.terrain[t] != ground or eco.cleared.has(t):
			continue
		var gap := eco.planet.centers[t].distance_to(eco.sites.spot(b["tile"]))
		if gap < far:
			far = gap
			best = t
	return best
