class_name People
extends RefCounted
## The glimmers as the most precious thing of a settlement. Whoever lives in
## the village and has no job yet is `free`. A finished building takes one of
## them, who learns the job there before the work begins; ships take a whole
## crew. More glimmers come out of the woods after a good meal, as long as
## there is water and food for them. A building that goes gives its glimmer
## back, and what somebody has learned is not forgotten.

const JOBS := {
	"well": "Pump Keeper", "hunter": "Hunter", "farm": "Gardener", "woodcutter": "Mushroom Cutter",
			"dryer": "Mushroom Dryer",
	"sawmill": "Sawyer",
	"mine": "Miner", "smelter": "Metalworker", "pit": "Uranium Miner", "enricher": "Lab Worker",
	"reactor": "Reactor Keeper", "quarry": "Stonemason", "outpost": "Warrior", "barracks": "Drill Sergeant",
	"cannon": "Gunner",
	"shipyard": "Shipwright",
}
const FIRST := ["well", "hunter", "farm"]  ## if there are too few, the ones everybody lives on
const LESSON := 6.0  ## seconds until a job is learned
## A watch post is only held by a trained warrior: the drill takes longer and
## the recruit takes a portion of food along.
const DRILL := 10.0
const RATION := {"outpost": Economy.Ware.FOOD}
const FEWEST := 6  ## up to here somebody comes even when the store is empty
const ROOM := 3  ## free glimmers a village has room for
const YARD_ROOM := 6  ## and more for every shipyard

var free := 0
var skilled := {}  ## building type -> free glimmers who know its job already
var soldiers := 0  ## how many have boarded ships

var _eco: Economy


func _init(eco: Economy, count: int) -> void:
	_eco = eco
	free = count


func tick() -> void:
	var waiting := _eco.buildings.filter(func(b: Dictionary) -> bool: return needs_somebody(b))
	waiting.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var first := [int(not a["type"] in FIRST), a["id"]]
		return first < [int(not b["type"] in FIRST), b["id"]])
	_call_a_provider(waiting)
	for b in waiting:
		if skilled.get(b["type"], 0) > 0:
			skilled[b["type"]] -= 1
			free -= 1
			b["skill"] = 1.0
		elif free > 0 and _take_ration(b["type"]):
			free -= 1
			b["skill"] = 0.0
			_keep_skills()
	for b in _eco.buildings:
		if b["skill"] >= 0.0 and b["skill"] < 1.0 and b["state"] == Economy.State.ACTIVE:
			var takes := DRILL if RATION.has(b["type"]) else LESSON
			b["skill"] = minf(1.0, b["skill"] + Economy.TICK * _eco.vigor / takes)


## A pump or a garden that nobody is left to tend would starve the village for
## good: somebody comes out of the woods for it.
func _call_a_provider(waiting: Array) -> void:
	if free > 0:
		return
	for b in waiting:
		var tended := _eco.buildings.any(func(o: Dictionary) -> bool:
			return o["type"] == b["type"] and o["state"] == Economy.State.ACTIVE and o["skill"] >= 0.0)
		if b["type"] in FIRST and not tended and skilled.get(b["type"], 0) == 0:
			free += 1
			return


func _take_ration(type: String) -> bool:
	if not RATION.has(type):
		return true
	var ware: int = RATION[type]
	if _eco.stored(ware) < 1:
		return false
	_eco.capsule()["stock"][ware] -= 1
	return true


## An active building whose job nobody does or learns.
static func needs_somebody(b: Dictionary) -> bool:
	return b["state"] == Economy.State.ACTIVE and JOBS.has(b["type"]) and b["skill"] < 0.0


## After a meal: who is well fed tells others. Every extra portion in the store
## brings one more.
func grow(fed: bool) -> void:
	var portions := mini(_eco.stored(Economy.Ware.WATER), _eco.stored(Economy.Ware.FOOD))
	var more := 0
	if fed and portions >= Needs.LOW:
		more = 1 + mini(2, (portions - Needs.LOW) / 3)
	elif count() < FEWEST:
		more = 1
	free += clampi(more, 0, maxi(0, room() - free))


func room() -> int:
	var yards := _eco.buildings.filter(func(b: Dictionary) -> bool:
		return b["type"] == "shipyard" and b["state"] == Economy.State.ACTIVE).size()
	return ROOM + YARD_ROOM * yards


## Everybody in the village, at work or not.
func count() -> int:
	return free + _eco.buildings.filter(func(b: Dictionary) -> bool:
		return b["state"] == Economy.State.ACTIVE and b["skill"] >= 0.0).size()


## `crew` free glimmers put on their helmets and board a ship, if there are so many.
func enlist(crew: int) -> bool:
	if free < crew:
		return false
	free -= crew
	soldiers += crew
	_keep_skills()
	return true


## The building `b` is gone: whoever worked there is free again.
func release(b: Dictionary) -> void:
	if b["skill"] < 0.0:
		return
	free += 1
	if b["skill"] >= 1.0:
		skilled[b["type"]] = skilled.get(b["type"], 0) + 1
	b["skill"] = -1.0


## Those who know no job go first. Only when nobody else is left does somebody
## give up a job, one that most of the free glimmers know: there are never more
## skills than free glimmers.
func _keep_skills() -> void:
	while _skilled() > free:
		var most := ""
		for type in skilled:
			if most == "" or skilled[type] > skilled[most]:
				most = type
		skilled[most] -= 1


func _skilled() -> int:
	var n := 0
	for type in skilled:
		n += skilled[type]
	return n
