class_name Garrison
extends RefCounted
## Warriors who hold watch posts. A level starts with some at the ship; more are
## drilled at the barracks. A post under attack sends them out one by one. When
## the last one is beaten the post falls, and with it the land it held and what
## stands there, and the ground is left poisoned.
##
## Same rules as Economy: fixed tick, no randomness.

const ROOM := [3, 5, 7, 9]  ## warriors a post holds, by its stage
const HP := 6.0
const STRIKE := 0.7  ## damage per second of a warrior at the walls
const ELITE := 2.0  ## how much harder a veteran stands and hits
const COST := {"guard": {Economy.Ware.METAL: 1}, "veteran": {Economy.Ware.METAL: 2}}
const REST := 5.0  ## seconds without a hit until the wounded are well again

var toughness := 1.0  ## how much more a warrior at the walls stands, as a factor
var home: Array = []  ## warriors at the ship, each {hp, veteran}

var _eco: Economy


func _init(eco: Economy, count: int) -> void:
	_eco = eco
	for i in count:
		enlist(false)


func enlist(veteran: bool) -> void:
	home.append({"hp": HP * (ELITE if veteran else 1.0), "veteran": veteran})


static func room(b: Dictionary) -> int:
	return ROOM[Upgrades.stage(b) - 1]


static func inside(b: Dictionary) -> int:
	return (b.get("men", []) as Array).size()


## One more into the post (+1) or one back to the ship (-1). One stays.
func move(b: Dictionary, delta: int) -> bool:
	if delta > 0:
		if home.is_empty() or inside(b) >= room(b):
			return false
		if not b.has("men"):
			b["men"] = []
		b["men"].append(home.pop_back())
		return true
	if inside(b) <= 1:
		return false
	home.append(b["men"].pop_back())
	return true


## A new post gets its first warrior by itself, and the wounded recover.
func tick() -> void:
	for b in _eco.buildings:
		if b["state"] != Economy.State.ACTIVE or b["type"] != "outpost":
			continue
		if inside(b) == 0:
			move(b, 1)
		elif _eco.time - b["hit_at"] > REST:
			for man: Dictionary in b["men"]:
				man["hp"] = HP * (ELITE if man["veteran"] else 1.0)


## A Rauscher hits `b` for a tick. True if a warrior stood in the way.
func defend(b: Dictionary, enemy: Dictionary, dps: float) -> bool:
	var at_ship: bool = b["id"] == _eco.capsule_id
	if not at_ship and b["type"] != "outpost":
		return false
	var men: Array = home if at_ship else b.get("men", [])
	if men.is_empty():
		return false
	var man: Dictionary = men[-1]
	man["hp"] -= dps * shelter(b) * Economy.TICK
	enemy["hp"] -= STRIKE * (ELITE if man["veteran"] else 1.0) * Economy.TICK
	b["hit_at"] = _eco.time
	if man["hp"] <= 0.0:
		men.pop_back()
		if men.is_empty() and not at_ship:
			_fall(b)
	return true


## Share of a blow that gets through to the warriors of `b`: strong walls, a
## steel coat, thick walls and the force field protect whoever fights there.
func shelter(b: Dictionary) -> float:
	var walls: float = Forge.full_hp(b) / Economy.TYPES[b["type"]]["hp"]
	return _eco.softness * _eco.screen / (walls * toughness)


## The post is lost, and everything on the land that only it held.
func _fall(post: Dictionary) -> void:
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
	if _eco.blight != null:
		_eco.blight.foul(tile)


func state_hash() -> int:
	return str([home, _eco.buildings.map(func(b: Dictionary) -> Array: return b.get("men", []))]).hash()
