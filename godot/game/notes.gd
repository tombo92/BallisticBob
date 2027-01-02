class_name Notes
extends RefCounted
## Bob's logbook: the background of what one meets, to read again at any time.
## A page shows from its level on. A page about a building has its type as id.

const PAGES := [
	{"id": "story", "level": 1, "title": "How Bob got here",
		"text": "Bob only wanted to get some milk. Baron Entropy shot the ship down, and now it sits in its own " \
				+ "crater. Rebuild it, and a village grows around it."},
	{"id": "glimmers", "level": 1, "title": "The Glimmers",
		"text": "They have never seen a tool. Whatever Bob shows them once, they can do, and they get faster each " \
				+ "time. Every workshop needs one of them, so free hands are precious."},
	{"id": "ground", "level": 1, "title": "The place decides",
		"text": "A workshop lives from what is around it. More mushrooms, rock or water in reach means more " \
				+ "goods. Good neighbours add to it, dust and noise take away. Look at the output before you build."},
	{"id": "supplies", "level": 1, "title": "Water and food",
		"text": "Everybody drinks and eats from the store. A body works on stored energy and water, so when one " \
				+ "runs out, all work only half as fast. Secure both before you grow."},
	{"id": "roads", "level": 1, "title": "Roads and carriers",
		"text": "A carrier brings goods all the way, one at a time. One can do it all, more are quicker. Ground that is " \
				+ "walked often turns from meadow to track to cobbles to a firm road."},
	{"id": "ship", "level": 1, "title": "Bob's ship",
		"text": "First the hull, so no rain gets in. Then the legs, so it stands. Last the engine: electricity " \
				+ "splits water into hydrogen and oxygen, and burning them again pushes the ship."},
	{"id": "well", "level": 1, "title": "Water pump",
		"text": "Draws drinking water from the lake. A pump cannot suck water much higher than ten metres, so it " \
				+ "stands close to the shore. More lake in reach, more water."},
	{"id": "woodcutter", "level": 1, "title": "Mushroom cutter",
		"text": "Fells giant mushrooms one by one. On their own they take very long to grow back. More mushrooms around, " \
				+ "more of them. If food runs out, the fresh ones in the store are eaten."},
	{"id": "grower", "level": 1, "title": "Mushroom gardener",
		"text": "A giant mushroom grows from threads under the ground. The gardener brings them to a bed you lay " \
				+ "out, and a minute or two later new woods stand there, animals and all. Without a bed of yours he " \
				+ "only mends what was felled near a cutter."},
	{"id": "dryer", "level": 1, "title": "Drying racks",
		"text": "Fresh mushrooms are mostly water. Sun and wind take it out, and what is left is as tough as " \
				+ "wood: the timber of this world."},
	{"id": "sawmill", "level": 1, "title": "Sawmill",
		"text": "Saws dried mushroom stalks into planks, which nearly every house needs. Next to the cutter both " \
				+ "work faster. Its dust bothers the garden."},
	{"id": "quarry", "level": 1, "title": "Quarry",
		"text": "Breaks stone out of the rocks. Rock does not grow back, so what is gone is gone."},
	{"id": "hunter", "level": 1, "title": "Animals of the woods",
		"text": "Skitterlings eat what falls from the giant mushrooms, tall stilters graze on the caps, and " \
				+ "drifters float between them on light gas. Each one feeds as many. What is hunted is gone for " \
				+ "long, and where the woods are felled, none come."},
	{"id": "house", "level": 1, "title": "Mushroom House",
		"text": "A hollow giant mushroom keeps Glimmers warm. More come only to a feast at Bob's fire, and only " \
				+ "while there is a roof for them. In hunger some move on."},
	{"id": "lab", "level": 1, "title": "Practice and masterpiece",
		"text": "Nobody learns a craft from a book alone. Every ware that is made is practice. Once there is enough " \
				+ "of it, the researchers' hut dares a masterpiece: several machines that drive each other. It " \
				+ "opens a new age, and every house may grow."},
	{"id": "farm", "level": 2, "title": "Garden",
		"text": "Plants make their food from light, water and air. So the garden wants open meadow, the pump " \
				+ "close by and no dust on its leaves."},
	{"id": "fizzers", "level": 2, "title": "The Fizzers",
		"text": "Baron Entropy's Fizzers turn order into noise. They look for your weakest side, land there and " \
				+ "head for your watch posts and the ship. Red dots show their way. Warriors stop them on the road, but " \
				+ "carriers and builders they meet may fall."},
	{"id": "outpost", "level": 1, "title": "Watch post and border",
		"text": "Only land inside your border may be built on. A watch post with a guard widens it, and it shoots at " \
				+ "Fizzers that pass. Warriors walk there by themselves, and posts close by " \
				+ "help. If it falls, its land and houses are lost."},
	{"id": "fog", "level": 1, "title": "Fog, patrols and the map",
		"text": "Nobody knows what lies in the fog. Land near your border is clear, so every watch post shows more of " \
				+ "the planet. Or tap the fog and send a patrol: one warrior looks round and comes home by himself, if " \
				+ "nobody catches him. The map keeps whatever somebody has seen."},
	{"id": "bridge", "level": 2, "title": "Rivers and bridges",
		"text": "A river stops everyone, Fizzers too. Build a bridge to open the far bank, and guard it: " \
				+ "whoever lives there comes over it as well. Mountains let nobody over, only their passes do."},
	{"id": "army", "level": 2, "title": "Warriors",
		"text": "A barracks drills attackers. Swordfighters beat throwers. Archers beat hoppers and shoot along from " \
				+ "behind, but shields stop their arrows. Tap a camp to send them, and its tower " \
				+ "is yours. On rocks and in the woods they lie in wait. Camps raid posts with few warriors."},
	{"id": "mine", "level": 2, "title": "Ore and metal",
		"text": "A mine digs ore from the rock. In the smelter heat and carbon take the oxygen out of it, and " \
				+ "metal is left. Mine and smelter belong together."},
	{"id": "reactor", "level": 3, "title": "Uranium and power",
		"text": "Only a small part of natural uranium can be split, so it is enriched first. In the reactor " \
				+ "splitting nuclei give heat, and heat gives power. Fusing hydrogen comes much later."},
	{"id": "conquest", "level": 3, "title": "Tower by tower",
		"text": "Cannons break the shields, ships carry your Glimmers across. A captured tower is yours and opens " \
				+ "the way to the next."},
	{"id": "frost", "level": 4, "title": "The cold and the fire",
		"text": "Only watch posts stand on frozen ground. Every stove warms three tiles around it, as long as " \
				+ "carriers bring dried stalks; a heat well warms four and lives from hot water of the deep. Ice floats on " \
				+ "water and carries everybody, Fizzers too. Thaw a river and it stops them."},
	{"id": "captain", "level": 4, "title": "The captain",
		"text": "No fire burns beside a cold tower. Take it, and it warms four tiles around. The captain goes along with " \
				+ "one squad. Storm: fast and hard, but they take more blows and then need to rest. Hold: they stand " \
				+ "behind their shields, recover on the way and wait for the others."},
	{"id": "inkcaps", "level": 5, "title": "The Inkcaps",
		"text": "The caps of real ink mushrooms melt into black ink, and people used to write with it. The Inkcaps hold " \
				+ "the woods holy. Felling angers them, planting calms them. Wary ones rob roads that no post " \
				+ "watches, angry ones storm your posts and keep them."},
	{"id": "pact", "level": 5, "title": "War or peace",
		"text": "A pact wants five gifts, new mushrooms and calm. Then their posts shoot at Fizzers, and " \
				+ "their land is open to you. In a war every post you take is yours, land and all, but every squad " \
				+ "makes them angrier."},
]
## Buildings and steps that share a page.
const SAME := {
	"smelter": "mine", "pit": "reactor", "enricher": "reactor", "wall": "outpost", "barracks": "army",
	"cannon": "conquest", "stove": "frost", "heatwell": "frost",
	"shipyard": "conquest",
}


## The pages a player of `level` can read.
static func pages(level: int) -> Array:
	return PAGES.filter(func(p: Dictionary) -> bool: return p["level"] <= level)


## The page that belongs to what is to be done next (see Objective).
static func page_for(level: Level, next: Dictionary) -> String:
	var type: String = next.get("type", "")
	if type != "":
		return SAME.get(type, type)
	match next.get("kind", ""):
		"ship":
			return "ship"
		"wait":
			return "ship" if level.ship != null else "roads"
	return {"build": "supplies", "waves": "fizzers",
		"scout": "fog", "ink": "pact", "conquer": "conquest"}.get(next.get("kind", ""), "story")
