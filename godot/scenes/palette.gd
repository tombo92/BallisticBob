class_name Palette
extends RefCounted
## Colours of the bright space look. Terrain and building tones are muted
## pastels on a deep friendly blue; glimmers (Bob's people) glow warm.

const SPACE := Color(0.09, 0.13, 0.27)
const AMBIENT := Color(0.62, 0.68, 0.9)
const SUN := Color(1.0, 0.95, 0.85)
const TERRAIN := [
	Color(0.55, 0.78, 0.42),  # meadow
	Color(0.36, 0.6, 0.48),  # mushroom forest floor
	Color(0.66, 0.58, 0.52),  # rock
	Color(0.88, 0.94, 0.98),  # ice
	Color(0.42, 0.38, 0.46),  # crater
]
const MUSHROOM_STEM := Color(0.96, 0.92, 0.8)
const MUSHROOM_CAPS := [Color(0.85, 0.36, 0.5), Color(0.6, 0.45, 0.85), Color(0.95, 0.6, 0.3)]
const BOULDER := Color(0.6, 0.55, 0.52)
const ROAD := Color(0.84, 0.74, 0.56)
const FLAG_POLE := Color(0.35, 0.3, 0.28)
const FLAG := Color(0.98, 0.42, 0.35)
const WOOD := Color(0.78, 0.6, 0.42)
const ROOF := Color(0.42, 0.55, 0.85)
const STONE := Color(0.75, 0.73, 0.72)
const METAL := Color(0.85, 0.88, 0.92)
const SCAFFOLD := Color(0.9, 0.78, 0.5)
const GLIMMER := Color(1.0, 0.86, 0.45)
const BUILDER_HAT := Color(1.0, 0.55, 0.2)
const WARES := [Color(0.62, 0.42, 0.3), Color(0.92, 0.8, 0.55), Color(0.7, 0.7, 0.72)]
