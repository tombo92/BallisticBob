class_name Power
extends RefCounted
## Energy: a reactor burns fuel rods, and as long as one burns its power goes
## to one of three places, chosen by the player and changed at any time: the
## workshops, the cannons or a force field over the village. A reactor that the
## Rauscher bring down bursts and hurts everything around it.

const BURN := 40.0  ## seconds a fuel rod lasts
const USES := ["works", "cannons", "field"]
const WORKS := 1.5  ## how much faster workshops work
const CANNONS := 2.0  ## how much faster cannons load
const FIELD := 0.4  ## share of a hit that gets through the field
const BLAST := 7.0  ## what a bursting reactor does to buildings near by
const BLAST_REACH := 2

var eco: Economy
var conquest: Conquest  ## null where there is no war

var _burst := {}  ## ids of reactors that have burst


func _init(economy: Economy, war: Conquest) -> void:
	eco = economy
	conquest = war


## Call right after Economy.tick().
func tick() -> void:
	for b in eco.buildings:
		if b["type"] != "reactor":
			continue
		if b["state"] == Economy.State.ACTIVE:
			_burn(b)
		elif b["state"] == Economy.State.DESTROYED and b["hp"] <= 0.0 and not _burst.has(b["id"]):
			_burst[b["id"]] = true
			_blast(b)
	eco.powered = is_on()
	eco.current = WORKS if feeds("works") else 1.0
	eco.screen = FIELD if feeds("field") else 1.0
	if conquest != null:
		conquest.charge = CANNONS if feeds("cannons") else 1.0


## Where the power of reactor `b` goes.
static func use_of(b: Dictionary) -> String:
	return b.get("use", USES[0])


static func is_burning(b: Dictionary) -> bool:
	return b["type"] == "reactor" and b["state"] == Economy.State.ACTIVE and b["timer"] > 0.0


## Whether some reactor gives power to `use` right now.
func feeds(use: String) -> bool:
	return eco.buildings.any(func(b: Dictionary) -> bool: return is_burning(b) and use_of(b) == use)


func is_on() -> bool:
	return eco.buildings.any(func(b: Dictionary) -> bool: return is_burning(b))


func _burn(b: Dictionary) -> void:
	b["timer"] = maxf(0.0, b["timer"] - Economy.TICK)
	if b["timer"] == 0.0 and Craft.is_manned(eco, b) and Conquest._use_input(b):
		b["timer"] = BURN
		b["produced"] += 1


func _blast(b: Dictionary) -> void:
	var near := eco.planet.tiles_within(b["tile"], BLAST_REACH)
	for other in eco.buildings:
		if other["tile"] in near and other["state"] != Economy.State.DESTROYED and other["id"] != eco.capsule_id:
			eco.damage(other["id"], BLAST)
