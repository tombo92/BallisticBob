class_name Puzzles
extends RefCounted
## The puzzles of the workshop and what each of them researches. A building
## of the later levels can be built once its puzzle was solved; that is
## remembered for every level (Progress.researched). A puzzle opens with its
## level. The buildings of level 1 are not locked: their machines are put
## together at the building site (puzzles/workpieces.gd).

const BANK := "res://puzzles/bank.json"
const BUILD_BONUS := 1.25  ## how much faster everyone builds after "drone"

## `unlocks` are building types, "drone" is the research of general use. Those
## without any open an age (AGES) or are there for the fun of it.
## `cost` is what a hint takes from the store, in planks.
const ALL: Array[Dictionary] = [
	{"id": "pipes", "name": "Pipe Network", "topic": "Hydraulics", "level": 1, "cost": 1, "icon": "h_well",
		"unlocks": [],
		"rule": "Tap a pipe to turn it. The water has to reach every piece and may not leak anywhere."},
	{"id": "gears", "name": "Gear Works", "topic": "Mechanics", "level": 1, "cost": 2, "icon": "motor",
		"unlocks": [],
		"rule": "Drag gears onto the pegs to connect the motor with the saw. It has to turn the way of the arrow. " \
			+ "Every gear on a peg has to move. One gear is left over."},
	{"id": "trees", "name": "Felling Plan", "topic": "Statics", "level": 1, "cost": 1, "icon": "shroom0",
		"unlocks": [],
		"rule": "Swipe from a mushroom towards where it shall fall. Its number says how far it reaches and takes others " \
			+ "with it. No house may be hit. Three blows."},
	{"id": "seesaw", "name": "Seesaw", "topic": "Law of the lever", "level": 1, "cost": 1, "icon": "block",
		"unlocks": [],
		"rule": "Drag all the stones onto the beam until it rests level. Further out, a stone weighs more."},
	{"id": "garden", "name": "Flower Breeding", "topic": "Genetics", "level": 2, "cost": 2, "icon": "flower_pink",
		"unlocks": ["farm"],
		"rule": "Breed the wanted flower. Colour: RR red, Rr pink, rr white. Size: one G is enough to be tall."},
	{"id": "light", "name": "Light Path", "topic": "Optics", "level": 2, "cost": 3, "icon": "h_outpost",
		"unlocks": ["barracks"],
		"rule": "Drag three mirrors onto the field. Every crystal needs light of its colour. Filters colour the " \
			+ "beam, the splitter makes two of one."},
	{"id": "sonar", "name": "Echo Sounder", "topic": "Geophysics", "level": 2, "cost": 2, "icon": "ore",
		"unlocks": ["mine", "pit"],
		"rule": "Find three ore veins. A knock tells how many steps the nearest vein is away (not diagonal), found " \
			+ "ones too. Digging brings it up."},
	{"id": "molecule", "name": "Molecules", "topic": "Chemistry", "level": 2, "cost": 2, "icon": "atom_O",
		"unlocks": ["smelter"],
		"rule": "Drag from atom to atom to bind them, up to three times. Every arm needs a bond, all hang together, " \
			+ "nothing crosses."},
	{"id": "cannon", "name": "Moon Cannon", "topic": "Ballistics", "level": 2, "cost": 2, "icon": "h_cannon",
		"unlocks": ["cannon"],
		"rule": "Hold your finger where the cannon shall aim. Further away means more charge. Then FIRE. Hit all " \
			+ "three crystals with five shots."},
	{"id": "rotor", "name": "Spin Balance", "topic": "Centre of mass", "level": 3, "cost": 3, "icon": "drum",
		"unlocks": ["enricher"],
		"rule": "Put in all tubes so that the centre of mass lies exactly in the middle. Then start."},
	{"id": "circuit", "name": "Lamps", "topic": "Circuits", "level": 3, "cost": 3, "icon": "bulb_on",
		"unlocks": ["shipyard"],
		"rule": "Close exactly the right number of switches until every lamp glows as bright as wanted. Beware of a " \
			+ "short circuit."},
	{"id": "drone", "name": "Builder Drone", "topic": "Special research", "level": 3, "cost": 4, "icon": "drone",
		"unlocks": ["drone"],
		"rule": "Program the drone: fetch the plank, then fly to the house. ×2 doubles the next arrow. The places " \
			+ "only suffice if you double cleverly."},
	{"id": "reactor", "name": "Reactor Core", "topic": "Nuclear physics", "level": 3, "cost": 4, "icon": "h_capsule",
		"unlocks": ["reactor"],
		"rule": "Set 7 control rods, never side by side. Every probe counts the fields its neutrons reach: its own " \
			+ "and in four directions up to the next rod."},
]


static func by_id(id: String) -> Dictionary:
	for p in ALL:
		if p["id"] == id:
			return p
	return {}


## The puzzle that researches `type`, or {}.
static func for_type(type: String) -> Dictionary:
	for p in ALL:
		if type in p["unlocks"]:
			return p
	return {}


## Buildings nobody has to research: what the glimmers have always done, how to
## pile up stones, how to keep a fire going; and the guide of the frozen moon
## shows the hot springs.
const FREE := ["house", "woodcutter", "grower", "dryer", "hunter", "wall", "bridge", "stove", "heatwell", "lab"]


## The types of `level` that still wait for their puzzle. What stands there from
## the start is known already.
static func locked(level: Level, researched: Array) -> Array:
	return level.allowed.filter(func(t: String) -> bool:
		return not t in researched and not t in level.start and not for_type(t).is_empty())


## The new rule of stage 2 and 3, for the puzzles that have them. A building
## grows a stage once its puzzle was solved with that rule.
const STAGES := {
	"gears": ["Worn teeth: two wheels of the same size may not touch.",
		"Five wheels now, and still no two equal ones may touch."],
	"garden": ["The bee never pollinates a flower with itself: cross two different ones.",
		"Still two different flowers, and not one crossing to spare."],
	"pipes": ["Linked valves: two pipes with the same dot turn together.",
		"Every turn counts: only a few are left."],
	"trees": ["The old mushroom in the green ring has to stay standing.",
		"The wind turns: every blow has to fall in another direction."],
	"seesaw": ["The beam is cracked: no two stones may hang side by side.",
		"Four stones now, and still no two side by side."],
}


## What is kept in Progress.researched once an age is open for the whole village.
## The names are those of the puzzles that did it before there were masterpieces
## (Workpieces.MASTER), so nobody has to earn an age twice.
const AGES := {2: "gears:2", 3: "seesaw:3", 4: "pipes:3"}


## The age that has to be opened before `b` may grow, as its key in AGES, or "".
static func stage_lock(b: Dictionary, researched: Array) -> String:
	var key: String = AGES.get(Upgrades.stage(b) + 1, "")
	return "" if key in researched else key


## A new puzzle of this kind with a task from the bank. `pick` chooses the task.
static func make(id: String, pick: int, stage := 1) -> Puzzle:
	var tasks: Array = (load(BANK) as JSON).data[id + (str(stage) if stage > 1 else "")]
	var puzzle: Puzzle = load("res://puzzles/kinds/%s.gd" % id).new()
	puzzle.stage = stage
	puzzle.setup(tasks[posmod(pick, tasks.size())])
	return puzzle
