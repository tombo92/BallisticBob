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
	Color(0.42, 0.5, 0.44),  # uranium vein
]
const MUSHROOM_STEM := Color(0.96, 0.92, 0.8)
const MUSHROOM_CAPS := [Color(0.85, 0.36, 0.5), Color(0.6, 0.45, 0.85), Color(0.95, 0.6, 0.3)]
const GRASS := Color(0.45, 0.7, 0.36)
const FLOWERS := [Color(1.0, 0.93, 0.7), Color(0.93, 0.72, 0.9)]
const BOULDER := Color(0.6, 0.55, 0.52)
const ROAD := Color(0.84, 0.74, 0.56)
const FLAG_POLE := Color(0.35, 0.3, 0.28)
const FLAG := Color(0.98, 0.42, 0.35)
const WOOD := Color(0.78, 0.6, 0.42)
const ROOF := Color(0.42, 0.55, 0.85)
const STONE := Color(0.75, 0.73, 0.72)
const METAL := Color(0.85, 0.88, 0.92)
const SCAFFOLD := Color(0.9, 0.78, 0.5)
const BOB := Color(1.0, 0.973, 0.925)
const GLIMMER := Color(1.0, 0.86, 0.45)
const BUILDER_HAT := Color(1.0, 0.55, 0.2)
const WARES := [Color(0.93, 0.45, 0.33), Color(0.92, 0.8, 0.55), Color(0.7, 0.7, 0.72),
	Color(0.36, 0.76, 0.98), Color(0.95, 0.42, 0.36),
	Color(0.72, 0.45, 0.32), Color(0.62, 0.72, 0.86), Color(0.45, 0.92, 0.4), Color(0.6, 1.0, 0.45),
	Color(0.62, 0.42, 0.3)]
const CRYSTAL := Color(0.55, 0.9, 1.0)
const WALL := Color(0.62, 0.58, 0.6)
const RUBBLE := Color(0.5, 0.46, 0.44)
const DUST := Color(0.85, 0.8, 0.72)
const SMOKE := Color(0.95, 0.95, 0.98)
const SPARK := Color(1.0, 0.85, 0.5)
const HURT := Color(0.95, 0.3, 0.3)
const HEALTHY := Color(0.45, 0.9, 0.45)
const BAR_BACK := Color(0.15, 0.15, 0.2)
const RAUSCHER := Color(0.36, 0.34, 0.46)
const RAUSCHER_DARK := Color(0.2, 0.19, 0.28)
const EYE := Color(1.0, 0.25, 0.3)
const POD := Color(0.3, 0.29, 0.4)
const FLAME := Color(1.0, 0.6, 0.25)
const SELECT := Color(1.0, 1.0, 1.0)
const ROAD_MARK := Color(1.0, 0.8, 0.3)
const DOOR := Color(0.45, 0.3, 0.22)
const WINDOW := Color(1.0, 0.85, 0.5)
const HINT := Color(1.0, 0.9, 0.4)

# Interface (docs/art-style.md, "Surfaces"): dark night-blue surfaces with a
# hairline of light; amber only for the one main button of a card.
const INK := Color(0.1, 0.09, 0.2)
const CARD := Color(0.105, 0.135, 0.255)
const EDGE_LIGHT := Color(0.78, 0.84, 1.0, 0.14)
const KEY := Color(0.2, 0.245, 0.41)
const KEY_LIP := Color(0.125, 0.155, 0.285)
const ACCENT := Color(1.0, 0.8, 0.4)
const ACCENT_LIP := Color(0.78, 0.52, 0.18)
const TEXT := Color(0.94, 0.955, 1.0)
const TEXT_DIM := Color(0.68, 0.73, 0.88)
const SHORT := Color(1.0, 0.56, 0.52)  ## a ware you do not have enough of
const GOOD := Color(0.56, 0.9, 0.6)
## The mood of each level (0: the menu): glow low in the sky, clouds of
## stars, body of the far moons, sunlight, light in the shade, air at the rim,
## how strongly lamps shine, and where
## the Rauscher's planet hangs (seen from the camera, zero: not at all).
## "far" moves the big ringed planet: in the menu clear of the level list.
const LOOKS := [
	{
		"glow": Color(0.16, 0.24, 0.5), "mist": Color(0.36, 0.3, 0.68), "moon": Color(0.3, 0.36, 0.62),
		"sun": Color(1.0, 0.94, 0.82), "shade": Color(0.66, 0.74, 1.0), "air": Color(0.45, 0.68, 1.0),
		"lamps": 0.55, "foe": Vector3.ZERO, "far": Vector3(-1.2, 5.4, -13.0),
	},
	{
		"glow": Color(0.42, 0.27, 0.42), "mist": Color(0.2, 0.42, 0.66), "moon": Color(0.5, 0.4, 0.5),
		"sun": Color(1.0, 0.86, 0.62), "shade": Color(0.64, 0.7, 1.0), "air": Color(0.95, 0.76, 0.62),
		"lamps": 0.55, "foe": Vector3(2.6, 3.3, -13.0),
	},
	{
		"glow": Color(0.36, 0.17, 0.42), "mist": Color(0.42, 0.24, 0.62), "moon": Color(0.42, 0.28, 0.5),
		"sun": Color(1.0, 0.77, 0.64), "shade": Color(0.58, 0.54, 0.95), "air": Color(0.66, 0.5, 0.98),
		"lamps": 1.0, "foe": Vector3(1.35, 1.75, -6.2),
	},
	{
		"glow": Color(0.16, 0.24, 0.42), "mist": Color(0.3, 0.32, 0.66), "moon": Color(0.36, 0.36, 0.56),
		"sun": Color(1.0, 0.88, 0.7), "shade": Color(0.6, 0.66, 1.0), "air": Color(0.5, 0.72, 1.0),
		"lamps": 0.75, "foe": Vector3(1.3, 1.65, -5.6),
	},
	{
		"glow": Color(0.1, 0.3, 0.42), "mist": Color(0.22, 0.44, 0.6), "moon": Color(0.4, 0.46, 0.66),
		"sun": Color(1.0, 0.9, 0.78), "shade": Color(0.56, 0.68, 1.0), "air": Color(0.6, 0.85, 1.0),
		"lamps": 1.0, "foe": Vector3.ZERO, "aurora": 0.5,
	},
	{
		"glow": Color(0.1, 0.27, 0.27), "mist": Color(0.2, 0.36, 0.42), "moon": Color(0.34, 0.44, 0.46),
		"sun": Color(0.98, 0.92, 0.74), "shade": Color(0.55, 0.72, 0.9), "air": Color(0.45, 0.85, 0.72),
		"lamps": 1.0, "foe": Vector3.ZERO,
	},
]
## On the Rauscher's own planet; "foe" is where Bob's planet hangs there.
const FOE_LOOK := {
	"glow": Color(0.38, 0.14, 0.34), "mist": Color(0.44, 0.2, 0.56), "moon": Color(0.42, 0.28, 0.5),
	"sun": Color(1.0, 0.8, 0.7), "shade": Color(0.68, 0.6, 1.0), "air": Color(0.8, 0.45, 0.95),
	"lamps": 1.0, "foe": Vector3(-1.55, 1.6, -5.6),
}
