class_name Endings
extends RefCounted
## One sentence at the end of each level that leads to the next one.

const ALL := {
	1: "Bob's ship stands again, and the Glimmers know how to build. But at night the ground begins to shake.",
	2: "The tribe has left the valley. Its tracks lead up, to the planet that hangs in the sky.",
	3: "In the keep Bob finds an old map: Glimmers once fled to a frozen moon.",
	4: "The Glimmers from the ice tell of their cousins, the Inkcaps, and of a great mushroom forest.",
	5: "Under the Great Hall Bob finds threads that lead to another world. Somebody is pulling on them.",
}
## The same after a pact.
const PEACE := {
	5: "The Inkcaps show Bob the threads under their woods. They lead to another world, and somebody is pulling on them.",
}


static func text(level: Level) -> String:
	if level.eco.ink != null and level.eco.ink.peace:
		return Lang.t(PEACE[level.number])
	return Lang.t(ALL[level.number]) if ALL.has(level.number) else ""
