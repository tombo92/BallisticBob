class_name People
extends RefCounted
## The glimmers as the most precious thing of a settlement. Whoever lives in
## the village and has no job yet is `free`. A finished building takes one of
## them, who learns the job there before the work begins; ships take a whole
## crew. More glimmers come to a feast at Bob's fire, as long as there is a house
## for them, and some are freed from Fizzer camps. How many this planet has is
## a secret: they are few, and once all have come the woods stay quiet. While
## the village goes hungry, free glimmers move on. A building that goes gives
## its glimmer back, and what somebody has learned is not forgotten.

const JOBS := {
	"well": "Pump Keeper", "hunter": "Hunter", "farm": "Gardener", "woodcutter": "Mushroom Cutter",
			"dryer": "Mushroom Dryer",
	"sawmill": "Sawyer", "grower": "Mushroom Gardener",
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
const FEWEST := 3  ## up to here somebody comes even without a feast
const YARD_ROOM := 6  ## room for the crews, for every shipyard
const SPARE := 4  ## room in the ship beyond those who start there
const HOUSE_ROOM := [3, 4, 6, 8]  ## what a house holds, by its stage
const FEAST := {Economy.Ware.FOOD: 2, Economy.Ware.WATER: 2}
const GUESTS := 3  ## at most so many come to one feast
const REST := 45.0  ## seconds until the next feast
const PATIENCE := 2  ## meals missed in a row before somebody moves on
const TIMBER := ["woodcutter", "dryer", "sawmill"]  ## the way to planks
## Workshops that run by themselves from this stage on.
const AUTOMATED := ["well", "dryer", "sawmill", "quarry"]
const AUTO_STAGE := 3

var free := 0
var crew := {}  ## "carrier"/"builder" -> glimmers doing that, see Crew; empty: no limit
var skilled := {}  ## building type -> free glimmers who know its job already
var soldiers := 0  ## how many have boarded ships
var cap := 0  ## how many may still come to this planet; never shown
var home := 0  ## room in Bob's ship
var guests := GUESTS
var rest := REST
var rest_until := 0.0  ## when the next feast may be held
var hungry := 0  ## meals missed in a row
var gone := 0  ## how many have moved on

var _eco: Economy


func _init(eco: Economy, count: int, more: int = 20) -> void:
	_eco = eco
	free = count
	home = count + SPARE
	cap = more


func tick() -> void:
	for b in _eco.buildings:
		if b["skill"] >= 0.0 and b["state"] == Economy.State.ACTIVE and runs_itself(b):
			release(b)
	var waiting := _eco.buildings.filter(func(b: Dictionary) -> bool: return needs_somebody(b) \
			and (_eco.garrison == null or b["type"] != "outpost"))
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
## good, and without planks a house or a feast could never be had again:
## somebody comes out of the woods for it.
func _call_a_provider(waiting: Array) -> void:
	if free > 0:
		return
	for b in waiting:
		var tended := _eco.buildings.any(func(o: Dictionary) -> bool:
			return o["type"] == b["type"] and o["state"] == Economy.State.ACTIVE and o["skill"] >= 0.0)
		var vital: bool = b["type"] in FIRST or (b["type"] in TIMBER and _eco.stored(Economy.Ware.PLANK) == 0)
		if vital and not tended and skilled.get(b["type"], 0) == 0:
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
	return b["state"] == Economy.State.ACTIVE and JOBS.has(b["type"]) and b["skill"] < 0.0 and not runs_itself(b)


static func runs_itself(b: Dictionary) -> bool:
	return b["type"] in AUTOMATED and Upgrades.stage(b) >= AUTO_STAGE


## After a meal. Whoever is well fed stays; a tiny village is never left alone.
func grow(fed: bool) -> void:
	if fed:
		hungry = 0
	if count() < FEWEST:
		free += 1


## A meal that could not be served. After some of these, one moves on.
func starve() -> void:
	hungry += 1
	if hungry >= PATIENCE and free > 0 and count() > FEWEST:
		free -= 1
		gone += 1
		_keep_skills()


func room() -> int:
	var out := home
	for b in _eco.buildings:
		if b["state"] != Economy.State.ACTIVE:
			continue
		if b["type"] == "house":
			out += HOUSE_ROOM[Upgrades.stage(b) - 1]
		elif b["type"] == "shipyard":
			out += YARD_ROOM
	return out


## Why no feast can be held now: "resting", "no room", "no food" or "".
func feast_problem() -> String:
	if _eco.time < rest_until:
		return "resting"
	if count() >= room():
		return "no room"
	if not FEAST.keys().all(func(w: int) -> bool: return _eco.stored(w) >= FEAST[w]):
		return "no food"
	return ""


## Bob lights the fire. Returns how many came; with none, nothing is eaten.
func feast() -> int:
	if feast_problem() != "":
		return 0
	rest_until = _eco.time + rest
	var came := welcome(mini(guests, room() - count()))
	if came > 0:
		for w: int in FEAST:
			_eco.capsule()["stock"][w] -= FEAST[w]
	return came


## Up to `n` more glimmers join, as many as the planet still has.
func welcome(n: int) -> int:
	var came := clampi(n, 0, cap)
	cap -= came
	free += came
	return came


## Everybody in the village, at work or not.
func count() -> int:
	var helping := 0
	for role in crew:
		helping += crew[role]
	return free + helping + _eco.buildings.filter(func(b: Dictionary) -> bool:
		return b["state"] == Economy.State.ACTIVE and b["skill"] >= 0.0).size()


## `crew` free glimmers put on their helmets and board a ship, if there are so many.
func enlist(crew: int) -> bool:
	if free < crew:
		return false
	free -= crew
	soldiers += crew
	_keep_skills()
	return true


## These carry and build from the start, beside those who do the jobs.
func staff(wanted: Dictionary) -> void:
	for role: String in Crew.ROLES:
		crew[role] = int(wanted.get(role, 1))
		home += crew[role]


## `n` free glimmers take up carrying or building, or come back from it (n < 0).
func hand_over(n: int) -> void:
	free -= n
	_keep_skills()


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
