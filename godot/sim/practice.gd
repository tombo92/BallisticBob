class_name Practice
extends RefCounted
## How the village reaches its next age: every ware that is made is practice.
## Once there is enough of it, the glimmers in the researchers' hut dare a
## masterpiece (Workpieces.MASTER), a bigger machine that joins those they know
## already. It opens the age for every house, in every level.

const HUT := "lab"
const NEED := {2: 60, 3: 200, 4: 350}  ## age -> wares made in this village
const WANTS := {3: "smelter", 4: "reactor"}  ## ages that are of no use before a level has these


## The first age the village has not opened yet, 0 if all are.
static func missing(researched: Array) -> int:
	for age: int in Puzzles.AGES:
		if not Puzzles.AGES[age] in researched:
			return age
	return 0


## The age the hut of `level` works on, 0 if there is none for it here.
static func offered(level: Level, researched: Array) -> int:
	var age := missing(researched)
	var type: String = WANTS.get(age, HUT)
	return age if type in level.allowed or type in level.start else 0


## Wares made in this village, torn down workshops included.
static func made(eco: Economy) -> int:
	var out := 0
	for b in eco.buildings:
		if Economy.TYPES[b["type"]]["output"] != -1:
			out += b["produced"]
	return out


static func share(eco: Economy) -> float:
	return minf(1.0, made(eco) / float(NEED[eco.next_age])) if eco.next_age > 0 else 1.0


static func is_enough(eco: Economy) -> bool:
	return eco.next_age > 0 and made(eco) >= NEED[eco.next_age]


## The finished hut, or {}.
static func hut(eco: Economy) -> Dictionary:
	for b in eco.buildings:
		if b["type"] == HUT and b["state"] == Economy.State.ACTIVE:
			return b
	return {}


## Whether `b` is the hut and a masterpiece can begin there.
static func calls(eco: Economy, b: Dictionary) -> bool:
	return not b.is_empty() and b["type"] == HUT and b["state"] == Economy.State.ACTIVE and is_enough(eco)


## Whether a machine is to be put together at `b`: at a building site whose
## machine nobody knows yet, or a masterpiece in the hut.
static func is_riddle(eco: Economy, b: Dictionary) -> bool:
	if calls(eco, b):
		return true
	return not b.is_empty() and b["state"] == Economy.State.CONSTRUCTION and eco.unknown.has(b["type"])


## What is put together at `b`: the masterpiece of the hut or the machine of
## the building itself, as Workpieces.make() wants it.
static func work_at(eco: Economy, b: Dictionary) -> String:
	return Puzzles.AGES[eco.next_age] if calls(eco, b) else b["type"]
