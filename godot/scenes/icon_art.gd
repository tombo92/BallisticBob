class_name IconArt
extends RefCounted
## Every icon of the interface, drawn in code (docs/art-style.md): wares,
## buildings and signs. All sizes are multiples of `r`, half the icon's
## height. Light comes from the top left: each shape is filled in its shadow
## tone, then a smaller copy moved to the top left in the base tone, and a
## thin ink outline closes it. Below r = 12 the fine parts are left out.
##
## Contact sheet: tools/icon_sheet.gd. Tests draw each icon at every size.

const NAMES := [
	"log", "plank", "stone", "water", "food", "ore", "metal", "uranium", "fuel", "dried",
	"mine", "smelter", "pit", "enricher", "reactor", "power", "field", "plate", "twin",
	"capsule", "woodcutter", "grower", "dryer", "sawmill", "quarry", "well", "hunter", "farm", "outpost", "barracks",
			"house", "wall", "cannon", "shipyard", "bridge", "stove", "heatwell", "lab",
	"tower", "keep", "shield", "foe", "ship", "glimmer",
	"bob", "hand", "film", "home", "chart", "pause", "play", "close", "star", "wave", "path", "tap", "flag", "road",
	"clock", "hammer", "trash", "sound", "mute", "lock", "check", "retry", "heart", "book", "map",
]
const SMALL := 12.0


## Draws icon `name` centred on `c`. `tint` colours the signs; wares and
## buildings keep their own colours, `tint`'s alpha dims them.
static func draw(ci: CanvasItem, name: String, c: Vector2, r: float, tint := Color.WHITE) -> void:
	var pen := Pen.new(ci, c, r, tint)
	match name:
		"log", "dried", "plank", "stone", "water", "food":
			_ware(pen, name)
		"well", "farm", "hunter", "grower":
			_garden(pen, name)
		_ when name in IconTech.NAMES:
			IconTech.draw(pen, name)
		"capsule", "woodcutter", "dryer", "sawmill", "quarry", "outpost", "barracks", "house", "wall", "bridge", \
				"cannon", "shipyard":
			_building(pen, name)
		"tower", "keep", "shield", "foe", "ship", "glimmer":
			_war(pen, name)
		"bob", "hand", "film":
			_guide(pen, name)
		"wave", "path", "tap", "flag", "road", "hammer", "trash", "heart", "star":
			_thing(pen, name)
		_:
			_sign(pen, name)


static func _ware(p: Pen, name: String) -> void:
	match name:
		"water", "food":
			_supper(p, name)
		"log":
			p.solid(Pen.capsule(Vector2(-0.05, 0.55), Vector2(0.05, -0.1), 0.34), Palette.MUSHROOM_STEM)
			p.solid(PackedVector2Array([
				Vector2(-0.85, 0.0), Vector2(-0.6, -0.5), Vector2(0.0, -0.78), Vector2(0.6, -0.5), Vector2(0.85, 0.0),
			]), Palette.WARES[0])
			if p.r >= SMALL:
				p.dot(Vector2(-0.3, -0.35), 0.12, Palette.MUSHROOM_STEM)
				p.dot(Vector2(0.28, -0.25), 0.1, Palette.MUSHROOM_STEM)
		"dried":
			p.line([Vector2(-0.7, 0.5), Vector2(-0.3, 0.25), Vector2(0.0, 0.2), Vector2(0.3, -0.12)], 0.3, Palette.WARES[9])
			p.solid(Pen.oval(Vector2(0.4, -0.3), Vector2(0.3, 0.46), 0.75), Palette.WARES[0].darkened(0.35))
			if p.r >= SMALL:
				for x in [-0.45, -0.1]:
					p.line([Vector2(x - 0.08, 0.2), Vector2(x + 0.08, 0.45)], 0.07, Palette.WARES[9].darkened(0.3))
		"plank":
			for i in 3:
				var y := 0.42 - i * 0.4
				p.solid(PackedVector2Array([
					Vector2(-0.85, y), Vector2(0.45, y), Vector2(0.85, y - 0.34), Vector2(-0.45, y - 0.34),
				]), Palette.WARES[1].darkened(0.12 - i * 0.06))
		"stone":
			p.solid(PackedVector2Array([
				Vector2(-0.82, 0.55), Vector2(-0.7, -0.1), Vector2(-0.2, -0.62), Vector2(0.4, -0.5),
				Vector2(0.8, 0.05), Vector2(0.72, 0.55),
			]), Palette.WARES[2])
			if p.r >= SMALL:
				p.line([Vector2(-0.2, -0.55), Vector2(0.05, -0.05), Vector2(0.7, 0.08)], 0.07,
						Palette.WARES[2].darkened(0.3))
				p.line([Vector2(0.05, -0.05), Vector2(-0.12, 0.5)], 0.07, Palette.WARES[2].darkened(0.3))


static func _supper(p: Pen, name: String) -> void:
	if name == "water":
		p.solid(_drop(Vector2(0, 0.3), 0.56), Palette.WARES[3])
		if p.r >= SMALL:
			p.dot(Vector2(-0.2, 0.25), 0.11, Color.WHITE)
		return
	p.solid(Pen.oval(Vector2(-0.3, 0.22), Vector2(0.46, 0.5)), Palette.WARES[4])
	p.solid(Pen.oval(Vector2(0.32, 0.22), Vector2(0.46, 0.5)), Palette.WARES[4])
	p.line([Vector2(0.0, -0.15), Vector2(0.1, -0.7)], 0.12, Palette.WOOD)
	p.solid(Pen.oval(Vector2(0.4, -0.58), Vector2(0.3, 0.15), -0.4), Palette.GRASS)


static func _garden(p: Pen, name: String) -> void:
	match name:
		"well":
			p.solid(PackedVector2Array([
				Vector2(-0.6, 0.85), Vector2(-0.5, 0.1), Vector2(0.3, 0.1), Vector2(0.4, 0.85),
			]), Palette.WOOD)
			p.solid(Pen.capsule(Vector2(-0.1, 0.0), Vector2(-0.1, -0.6), 0.2), Palette.METAL)
			p.line([Vector2(-0.1, -0.55), Vector2(-0.85, -0.8)], 0.15, Palette.WOOD)
			p.line([Vector2(-0.05, -0.35), Vector2(0.55, -0.35), Vector2(0.55, -0.1)], 0.17, Palette.METAL)
			p.solid(_drop(Vector2(0.56, 0.35), 0.26), Palette.WARES[3])
		"grower":
			p.solid(Pen.capsule(Vector2(-0.62, 0.68), Vector2(0.62, 0.68), 0.2), Palette.WOOD)
			for row: Array in [[-0.52, 0.3, 1], [0.5, 0.42, 2], [0.0, 0.7, 0]]:
				var top: float = 0.5 - row[1] * 1.15
				p.solid(Pen.capsule(Vector2(row[0], 0.5), Vector2(row[0], top), 0.16 * (0.5 + row[1])), Palette.MUSHROOM_STEM)
				p.solid(Pen.dome(Vector2(row[0], top + 0.1), 0.62 * (0.25 + row[1]), 0.6 * (0.2 + row[1])),
						Palette.MUSHROOM_CAPS[row[2]])
		"hunter":
			p.solid(PackedVector2Array([
				Vector2(-0.8, 0.82), Vector2(-0.15, -0.55), Vector2(0.5, 0.82),
			]), Palette.WOOD)
			p.solid(PackedVector2Array([Vector2(-0.3, 0.8), Vector2(-0.15, 0.25), Vector2(0.0, 0.8)]), Palette.ROOF)
			p.line([Vector2(0.45, 0.8), Vector2(0.72, -0.45)], 0.11, Palette.WOOD)
			p.solid(PackedVector2Array([
				Vector2(0.58, -0.4), Vector2(0.82, -0.88), Vector2(0.88, -0.32),
			]), Palette.METAL)
		"farm":
			p.solid(Pen.capsule(Vector2(-0.62, 0.66), Vector2(0.62, 0.66), 0.22), Palette.WARES[0])
			for x in [-0.5, 0.0, 0.5]:
				var high := 0.75 if x == 0.0 else 0.5
				p.line([Vector2(x, 0.55), Vector2(x, 0.5 - high)], 0.1, Palette.GRASS.darkened(0.2))
				p.solid(Pen.oval(Vector2(x - 0.15, 0.42 - high * 0.4), Vector2(0.17, 0.09), 0.6), Palette.GRASS)
				p.solid(Pen.oval(Vector2(x + 0.15, 0.36 - high * 0.5), Vector2(0.17, 0.09), -0.6), Palette.GRASS)
				p.solid(Pen.oval(Vector2(x, 0.42 - high), Vector2(0.2, 0.2)), Palette.WARES[4])


static func _drop(at: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array([at + Vector2(0, -1.75 * r)])
	for i in 13:
		var a := -0.45 + (PI + 0.9) * i / 12.0
		out.append(at + Vector2(cos(a), sin(a)) * r)
	return out


static func _building(p: Pen, name: String) -> void:
	match name:
		"capsule":
			p.solid(PackedVector2Array([
				Vector2(-0.72, 0.8), Vector2(-0.4, 0.1), Vector2(0.4, 0.1), Vector2(0.72, 0.8),
			]), Palette.ROOF)
			p.solid(Pen.capsule(Vector2(0, -0.45), Vector2(0, 0.25), 0.46), Palette.METAL)
			p.solid(Pen.oval(Vector2(0, -0.35), Vector2(0.22, 0.22)), Palette.GLIMMER)
		"dryer":
			for x in [-0.7, 0.7]:
				p.solid(Pen.capsule(Vector2(x, 0.85), Vector2(x, -0.55), 0.16), Palette.WOOD)
			p.solid(Pen.capsule(Vector2(-0.8, -0.5), Vector2(0.8, -0.5), 0.16), Palette.WOOD)
			for x in [-0.38, 0.0, 0.38]:
				p.solid(Pen.oval(Vector2(x, -0.05), Vector2(0.17, 0.3)), Palette.WARES[0])
		"woodcutter":
			p.solid(PackedVector2Array([
				Vector2(-0.2, 0.85), Vector2(-0.13, -0.1), Vector2(0.13, -0.1), Vector2(0.24, 0.85),
			]), Palette.MUSHROOM_STEM)
			p.solid(Pen.dome(Vector2(0, 0.05), 0.82, 0.85), Palette.MUSHROOM_CAPS[0])
			if p.r >= SMALL:
				for spot in [Vector2(-0.35, -0.2), Vector2(0.05, -0.5), Vector2(0.4, -0.18)]:
					p.dot(spot, 0.11, Palette.MUSHROOM_STEM)
		"sawmill":
			p.solid(Pen.gear(Vector2(0, -0.12), 0.72, 0.56, 10), Palette.METAL)
			p.dot(Vector2(0, -0.12), 0.16, Palette.INK)
			p.solid(PackedVector2Array([
				Vector2(-0.9, 0.3), Vector2(0.9, 0.3), Vector2(0.9, 0.72), Vector2(-0.9, 0.72),
			]), Palette.WOOD)
		"quarry":
			p.solid(PackedVector2Array([
				Vector2(-0.88, 0.8), Vector2(-0.6, 0.15), Vector2(-0.1, -0.05), Vector2(0.45, 0.2), Vector2(0.88, 0.8),
			]), Palette.STONE)
			p.line([Vector2(-0.35, 0.45), Vector2(0.4, -0.55)], 0.15, Palette.WOOD)
			p.solid(PackedVector2Array([
				Vector2(-0.28, -0.72), Vector2(0.15, -0.88), Vector2(0.6, -0.68), Vector2(0.86, -0.28),
				Vector2(0.88, 0.12), Vector2(0.62, -0.25), Vector2(0.36, -0.46), Vector2(0.05, -0.62),
			]), Palette.METAL)
		"outpost":
			p.solid(PackedVector2Array([
				Vector2(-0.42, 0.88), Vector2(-0.32, -0.2), Vector2(0.32, -0.2), Vector2(0.42, 0.88),
			]), Palette.STONE)
			p.solid(PackedVector2Array([Vector2(-0.6, -0.12), Vector2(0, -0.66), Vector2(0.6, -0.12)]), Palette.ROOF)
			p.solid(PackedVector2Array([
				Vector2(0, -0.98), Vector2(0.2, -0.74), Vector2(0, -0.5), Vector2(-0.2, -0.74),
			]), Palette.CRYSTAL)
			if p.r >= SMALL:
				p.solid(Pen.dome(Vector2(0, 0.88), 0.17, 0.45), Palette.DOOR)
		"house":
			p.solid(Pen.capsule(Vector2(0.0, 0.72), Vector2(0.0, 0.2), 0.42), Palette.MUSHROOM_STEM)
			p.solid(PackedVector2Array([
				Vector2(-0.88, 0.05), Vector2(-0.6, -0.55), Vector2(0.0, -0.82), Vector2(0.6, -0.55), Vector2(0.88, 0.05),
			]), Palette.ROOF)
			p.solid(Pen.capsule(Vector2(0.0, 0.78), Vector2(0.0, 0.5), 0.17), Palette.WOOD)
			p.dot(Vector2(-0.35, -0.32), 0.13, Palette.MUSHROOM_STEM)
			p.dot(Vector2(0.3, -0.25), 0.11, Palette.MUSHROOM_STEM)
		"barracks":
			p.solid(PackedVector2Array([
				Vector2(-0.72, 0.82), Vector2(-0.72, -0.05), Vector2(0.5, -0.05), Vector2(0.5, 0.82),
			]), Palette.STONE)
			p.solid(PackedVector2Array([Vector2(-0.86, -0.02), Vector2(-0.11, -0.66), Vector2(0.66, -0.02)]), Palette.ROOF)
			p.line([Vector2(0.74, 0.82), Vector2(0.74, -0.9)], 0.11, Palette.WOOD)
			p.solid(PackedVector2Array([Vector2(0.74, -0.88), Vector2(0.99, -0.7), Vector2(0.74, -0.52)]), Palette.CRYSTAL)
			if p.r >= SMALL:
				p.solid(Pen.dome(Vector2(-0.11, 0.82), 0.2, 0.5), Palette.DOOR)
		"cannon":
			p.solid(Pen.capsule(Vector2(-0.2, 0.15), Vector2(0.55, -0.55), 0.3), Palette.ROOF)
			p.solid(PackedVector2Array([
				Vector2(-0.8, 0.85), Vector2(-0.55, 0.3), Vector2(0.35, 0.3), Vector2(0.6, 0.85),
			]), Palette.STONE)
			if p.r >= SMALL:
				p.dot(Vector2(-0.12, 0.1), 0.13, Palette.GLIMMER)
		"shipyard":
			p.solid(PackedVector2Array([
				Vector2(-0.92, 0.62), Vector2(0.92, 0.62), Vector2(0.74, 0.92), Vector2(-0.74, 0.92),
			]), Palette.STONE)
			p.solid(PackedVector2Array([
				Vector2(-0.26, 0.4), Vector2(0.26, 0.4), Vector2(0.52, 0.66), Vector2(-0.52, 0.66),
			]), Palette.FLAG)
			p.solid(PackedVector2Array([
				Vector2(-0.28, 0.5), Vector2(-0.33, -0.1), Vector2(-0.22, -0.55), Vector2(0, -0.92),
						Vector2(0.22, -0.55),
				Vector2(0.33, -0.1), Vector2(0.28, 0.5),
			]), Palette.METAL)
			p.dot(Vector2(0, -0.12), 0.14, Palette.WINDOW)
		"bridge":
			p.solid(PackedVector2Array([
				Vector2(-0.95, 0.5), Vector2(-0.95, -0.05), Vector2(-0.45, -0.35), Vector2(0.45, -0.35),
				Vector2(0.95, -0.05), Vector2(0.95, 0.5), Vector2(0.55, 0.5), Vector2(0.3, 0.12),
				Vector2(-0.3, 0.12), Vector2(-0.55, 0.5),
			]), Palette.WALL)
		"wall":
			p.solid(PackedVector2Array([
				Vector2(-0.9, 0.7), Vector2(-0.9, -0.45), Vector2(-0.5, -0.45), Vector2(-0.5, -0.15),
				Vector2(-0.2, -0.15), Vector2(-0.2, -0.45), Vector2(0.2, -0.45), Vector2(0.2, -0.15),
				Vector2(0.5, -0.15), Vector2(0.5, -0.45), Vector2(0.9, -0.45), Vector2(0.9, 0.7),
			]), Palette.WALL)
			if p.r >= SMALL:
				var seam := Palette.WALL.darkened(0.35)
				p.line([Vector2(-0.82, 0.26), Vector2(0.82, 0.26)], 0.06, seam)
				p.line([Vector2(-0.3, 0.26), Vector2(-0.3, 0.64)], 0.06, seam)
				p.line([Vector2(0.35, 0.26), Vector2(0.35, 0.64)], 0.06, seam)
				p.line([Vector2(0, -0.1), Vector2(0, 0.26)], 0.06, seam)


static func _war(p: Pen, name: String) -> void:
	match name:
		"tower", "keep":
			var wide := 1.0 if name == "tower" else 1.5
			p.solid(PackedVector2Array([
				Vector2(-0.5 * wide, 0.88), Vector2(-0.3 * wide, 0.1), Vector2(-0.4 * wide, -0.35), Vector2(0, -0.95),
				Vector2(0.4 * wide, -0.35), Vector2(0.3 * wide, 0.1), Vector2(0.5 * wide, 0.88),
			]), Palette.RAUSCHER)
			p.solid(Pen.oval(Vector2(0, -0.22), Vector2(0.2, 0.2) * wide), Palette.EYE)
			if name == "keep" and p.r >= SMALL:
				p.dot(Vector2(0, -0.22), 0.1, Palette.INK)
		"shield":
			p.solid(PackedVector2Array([
				Vector2(0, -0.92), Vector2(0.72, -0.62), Vector2(0.68, 0.15), Vector2(0.4, 0.62), Vector2(0, 0.92),
				Vector2(-0.4, 0.62), Vector2(-0.68, 0.15), Vector2(-0.72, -0.62),
			]), Color(1.0, 0.45, 0.52))
		"foe":
			p.solid(Pen.oval(Vector2.ZERO, Vector2(0.72, 0.72)), Color(0.56, 0.44, 0.72))
			p.dot(Vector2(0.22, 0.12), 0.2, Palette.EYE)
			if p.r >= SMALL:
				p.dot(Vector2(-0.3, -0.24), 0.12, Palette.RAUSCHER_DARK)
				p.dot(Vector2(-0.18, 0.36), 0.1, Palette.RAUSCHER_DARK)
		"ship":
			p.solid(PackedVector2Array([
				Vector2(-0.3, 0.3), Vector2(0.3, 0.3), Vector2(0.62, 0.86), Vector2(0.2, 0.62), Vector2(-0.2, 0.62),
				Vector2(-0.62, 0.86),
			]), Palette.FLAG)
			p.solid(PackedVector2Array([
				Vector2(-0.34, 0.5), Vector2(-0.4, -0.1), Vector2(-0.26, -0.6), Vector2(0, -0.95), Vector2(0.26, -0.6),
				Vector2(0.4, -0.1), Vector2(0.34, 0.5),
			]), Palette.METAL)
			p.solid(Pen.oval(Vector2(0, -0.16), Vector2(0.17, 0.17)), Palette.WINDOW)
		"glimmer":
			p.solid(PackedVector2Array([
				Vector2(-0.24, 0.3), Vector2(0.24, 0.3), Vector2(0.5, 0.9), Vector2(-0.5, 0.9),
			]), Palette.WOOD)
			p.solid(Pen.oval(Vector2(0, 0.14), Vector2(0.38, 0.36)), Palette.INK)
			for x in [-0.15, 0.15]:
				p.dot(Vector2(x, 0.16), 0.085, Palette.GLIMMER)
			p.solid(PackedVector2Array([
				Vector2(-0.9, -0.04), Vector2(-0.78, -0.36), Vector2(-0.48, -0.66), Vector2(0, -0.8), Vector2(0.48, -0.66),
				Vector2(0.78, -0.36), Vector2(0.9, -0.04), Vector2(0, 0.04),
			]), Palette.ROOF)


static func _guide(p: Pen, name: String) -> void:
	match name:
		"bob":
			p.solid(Pen.oval(Vector2(0, 0.7), Vector2(0.3, 0.26)), Palette.BOB)
			p.solid(Pen.oval(Vector2(0, -0.1), Vector2(0.86, 0.8)), Palette.BOB)
			for x in [-0.32, 0.32]:
				p.solid(Pen.oval(Vector2(x, -0.08), Vector2(0.13, 0.21)), Palette.INK)
				p.dot(Vector2(x - 0.04, -0.17), 0.05, Color.WHITE)
			p.arc(Vector2(0, 0.1), 0.2, 0.35, PI - 0.35, 0.07, Palette.INK)
		"hand":
			p.solid(PackedVector2Array([
				Vector2(-0.38, -0.72), Vector2(-0.24, -0.86), Vector2(-0.08, -0.74), Vector2(0.04, -0.2),
				Vector2(0.24, -0.3), Vector2(0.38, -0.16), Vector2(0.56, -0.2), Vector2(0.68, -0.02),
				Vector2(0.84, 0.0), Vector2(0.9, 0.3), Vector2(0.76, 0.78), Vector2(0.2, 0.92),
				Vector2(-0.16, 0.7), Vector2(-0.56, 0.22), Vector2(-0.44, 0.06), Vector2(-0.18, 0.18),
			]), Color(1.0, 0.97, 0.9))
			p.line([Vector2(0.3, 0.2), Vector2(0.34, 0.5)], 0.07, Palette.INK)
			p.line([Vector2(0.56, 0.16), Vector2(0.58, 0.46)], 0.07, Palette.INK)
		"film":
			p.solid(PackedVector2Array([
				Vector2(-0.85, -0.2), Vector2(0.85, -0.2), Vector2(0.85, 0.75), Vector2(-0.85, 0.75),
			]), Palette.KEY.lightened(0.25))
			p.solid(PackedVector2Array([
				Vector2(-0.88, -0.36), Vector2(0.78, -0.82), Vector2(0.86, -0.5), Vector2(-0.8, -0.06),
			]), Palette.TEXT)
			p.flat(PackedVector2Array([Vector2(-0.18, 0.02), Vector2(0.32, 0.28), Vector2(-0.18, 0.54)]))


static func _thing(p: Pen, name: String) -> void:
	match name:
		"star":
			p.solid(Pen.gear(Vector2(0, 0.06), 0.95, 0.44, 5), p.tint)
		"wave":
			p.solid(Pen.gear(Vector2.ZERO, 0.95, 0.68, 9), Palette.RAUSCHER)
			p.dot(Vector2(0, -0.02), 0.32, Palette.EYE)
			p.dot(Vector2(-0.1, -0.12), 0.1, Color.WHITE)
		"path":
			for i in 4:
				p.dot(Vector2(-0.75 + i * 0.38, 0.6 - i * i * 0.075), 0.12 + i * 0.02, Palette.EYE)
			p.solid(Pen.gear(Vector2(0.66, -0.5), 0.36, 0.22, 4), Palette.EYE)
		"tap":
			p.ring(Vector2(-0.05, -0.45), 0.42, Palette.HINT)
			p.solid(Pen.oval(Vector2(0.12, 0.5), Vector2(0.5, 0.4)), Palette.GLIMMER)
			p.solid(Pen.capsule(Vector2(-0.05, -0.4), Vector2(-0.05, 0.45), 0.19), Palette.GLIMMER)
		"flag":
			p.line([Vector2(-0.5, 0.9), Vector2(-0.5, -0.85)], 0.14, Palette.MUSHROOM_STEM)
			p.solid(PackedVector2Array([
				Vector2(-0.42, -0.85), Vector2(0.1, -0.72), Vector2(0.75, -0.8), Vector2(0.5, -0.4),
				Vector2(0.75, 0.0), Vector2(0.1, 0.08), Vector2(-0.42, -0.05),
			]), Palette.FLAG)
		"road":
			p.solid(PackedVector2Array([
				Vector2(-0.75, 0.85), Vector2(-0.3, 0.0), Vector2(0.15, -0.8), Vector2(0.6, -0.8),
				Vector2(0.35, 0.05), Vector2(0.2, 0.85),
			]), Palette.ROAD)
		"hammer":
			p.line([Vector2(-0.6, 0.75), Vector2(0.2, -0.2)], 0.2, Palette.WOOD)
			p.solid(PackedVector2Array([
				Vector2(-0.32, -0.5), Vector2(0.12, -0.9), Vector2(0.88, -0.1), Vector2(0.46, 0.3),
			]), Palette.METAL)
		"trash":
			p.solid(PackedVector2Array([
				Vector2(-0.55, -0.35), Vector2(0.55, -0.35), Vector2(0.42, 0.85), Vector2(-0.42, 0.85),
			]), p.tint)
			p.line([Vector2(-0.75, -0.55), Vector2(0.75, -0.55)], 0.18, p.tint)
			p.line([Vector2(-0.22, -0.75), Vector2(0.22, -0.75)], 0.18, p.tint)
		"heart":
			p.solid(PackedVector2Array([
				Vector2(0, 0.8), Vector2(-0.72, 0.1), Vector2(-0.85, -0.3), Vector2(-0.6, -0.66), Vector2(-0.25, -0.66),
				Vector2(0, -0.36), Vector2(0.25, -0.66), Vector2(0.6, -0.66), Vector2(0.85, -0.3), Vector2(0.72, 0.1),
			]), Palette.HURT)


## Flat one-colour signs for buttons.
static func _sign(p: Pen, name: String) -> void:
	match name:
		"home":
			p.flat(PackedVector2Array([Vector2(-0.85, -0.02), Vector2(0, -0.8), Vector2(0.85, -0.02)]))
			p.flat(PackedVector2Array([
				Vector2(-0.58, 0.08), Vector2(0.58, 0.08), Vector2(0.58, 0.78), Vector2(-0.58, 0.78),
			]))
		"book":
			for side in [-1.0, 1.0]:
				p.line([Vector2(0, -0.4), Vector2(0.75 * side, -0.6), Vector2(0.75 * side, 0.45), Vector2(0, 0.65),
						Vector2(0, -0.4)], 0.16, p.tint)
		"map":
			# A sheet with two folds, and a cross where one wants to go.
			for i in 3:
				var x := -0.84 + 0.56 * i
				var up := 0.2 if i % 2 == 0 else 0.0
				p.line([Vector2(x, -0.72 + up), Vector2(x + 0.56, -0.52 - up), Vector2(x + 0.56, 0.72 - up),
						Vector2(x, 0.52 + up), Vector2(x, -0.72 + up)], 0.13, p.tint)
			p.line([Vector2(0.4, -0.18), Vector2(0.72, 0.18)], 0.15, p.tint)
			p.line([Vector2(0.72, -0.18), Vector2(0.4, 0.18)], 0.15, p.tint)
		"pause":
			p.line([Vector2(-0.32, -0.55), Vector2(-0.32, 0.55)], 0.32, p.tint)
			p.line([Vector2(0.32, -0.55), Vector2(0.32, 0.55)], 0.32, p.tint)
		"play":
			p.flat(PackedVector2Array([Vector2(-0.45, -0.7), Vector2(0.75, 0), Vector2(-0.45, 0.7)]))
		"close":
			p.line([Vector2(-0.5, -0.5), Vector2(0.5, 0.5)], 0.24, p.tint)
			p.line([Vector2(0.5, -0.5), Vector2(-0.5, 0.5)], 0.24, p.tint)
		"chart":
			for i in 3:
				var x := -0.55 + i * 0.55
				p.line([Vector2(x, 0.65), Vector2(x, 0.25 - i * 0.45)], 0.3, p.tint)
		"check":
			p.line([Vector2(-0.6, 0.05), Vector2(-0.15, 0.5), Vector2(0.65, -0.5)], 0.26, p.tint)
		"clock":
			p.ring(Vector2.ZERO, 0.75, p.tint)
			p.line([Vector2(0, -0.45), Vector2.ZERO, Vector2(0.32, 0.18)], 0.18, p.tint)
		"retry":
			p.arc(Vector2.ZERO, 0.62, -0.2, TAU - 1.3, 0.22, p.tint)
			p.flat(PackedVector2Array([Vector2(0.1, -0.98), Vector2(0.66, -0.52), Vector2(0.0, -0.2)]))
		"lock":
			p.arc(Vector2(0, -0.15), 0.38, PI, TAU, 0.2, p.tint)
			p.flat(PackedVector2Array([
				Vector2(-0.62, -0.1), Vector2(0.62, -0.1), Vector2(0.62, 0.78), Vector2(-0.62, 0.78),
			]))
		"sound", "mute":
			p.flat(PackedVector2Array([
				Vector2(-0.85, -0.25), Vector2(-0.5, -0.25), Vector2(-0.05, -0.65), Vector2(-0.05, 0.65),
				Vector2(-0.5, 0.25), Vector2(-0.85, 0.25),
			]))
			if name == "sound":
				p.arc(Vector2(0.05, 0), 0.35, -0.9, 0.9, 0.16, p.tint)
				p.arc(Vector2(0.05, 0), 0.7, -0.9, 0.9, 0.16, p.tint)
			else:
				p.line([Vector2(0.25, -0.3), Vector2(0.85, 0.3)], 0.18, p.tint)
				p.line([Vector2(0.85, -0.3), Vector2(0.25, 0.3)], 0.18, p.tint)


## Draws shapes given in icon units onto a CanvasItem.
class Pen:
	var ci: CanvasItem
	var c: Vector2
	var r: float
	var tint: Color

	func _init(item: CanvasItem, centre: Vector2, radius: float, colour: Color) -> void:
		ci = item
		c = centre
		r = radius
		tint = colour

	func _place(points: PackedVector2Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for q in points:
			out.append(c + q * r)
		return out

	func _dim(color: Color) -> Color:
		return Color(color, color.a * tint.a)

	## Shadow tone, base tone towards the light, ink outline.
	func solid(points: PackedVector2Array, color: Color) -> void:
		var placed := _place(points)
		if r < SMALL:
			ci.draw_colored_polygon(placed, _dim(color))
		else:
			ci.draw_colored_polygon(placed, _dim(color.darkened(0.28)))
			var mid := Vector2.ZERO
			var low := placed[0]
			for q in placed:
				mid += q
				low = low.min(q)
			mid /= placed.size()
			var light := mid.lerp(low, 0.35)
			var lit := PackedVector2Array()
			for q in placed:
				lit.append(light + (q - light) * 0.86)
			ci.draw_colored_polygon(lit, _dim(color))
		# The loop closes between two corners, so no corner gets a spike.
		var loop := PackedVector2Array([(placed[-1] + placed[0]) / 2.0])
		loop.append_array(placed)
		loop.append(loop[0])
		ci.draw_polyline(loop, _dim(Palette.INK), clampf(0.07 * r, 1.0, 2.5), true)

	func flat(points: PackedVector2Array) -> void:
		var placed := _place(points)
		ci.draw_colored_polygon(placed, tint)
		var loop := PackedVector2Array([(placed[-1] + placed[0]) / 2.0])
		loop.append_array(placed)
		loop.append(loop[0])
		ci.draw_polyline(loop, tint, maxf(1.0, 0.1 * r), true)

	func line(points: Array, width: float, color: Color) -> void:
		var placed := _place(PackedVector2Array(points))
		var w := maxf(1.0, width * r)
		ci.draw_polyline(placed, _dim(color), w, true)
		if w > 2.0:
			ci.draw_circle(placed[0], w * 0.5, _dim(color), true, -1.0, true)
			ci.draw_circle(placed[-1], w * 0.5, _dim(color), true, -1.0, true)

	func dot(at: Vector2, radius: float, color: Color) -> void:
		ci.draw_circle(c + at * r, maxf(1.0, radius * r), _dim(color), true, -1.0, true)

	func ring(at: Vector2, radius: float, color: Color) -> void:
		arc(at, radius, 0.0, TAU, 0.16, color)

	func arc(at: Vector2, radius: float, from: float, to: float, width: float, color: Color) -> void:
		ci.draw_arc(c + at * r, radius * r, from, to, 28, _dim(color), maxf(1.0, width * r), true)

	static func oval(at: Vector2, size: Vector2, turn := 0.0) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in 20:
			out.append(at + (Vector2.from_angle(TAU * i / 20.0) * size).rotated(turn))
		return out

	## A thick line with round ends.
	static func capsule(a: Vector2, b: Vector2, radius: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		var along := (b - a).angle()
		for i in 9:
			out.append(b + Vector2.from_angle(along - PI / 2.0 + PI * i / 8.0) * radius)
		for i in 9:
			out.append(a + Vector2.from_angle(along + PI / 2.0 + PI * i / 8.0) * radius)
		return out

	## Half an oval standing on its flat side.
	static func dome(foot: Vector2, half_width: float, height: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in 13:
			var a := PI + PI * i / 12.0
			out.append(foot + Vector2(cos(a) * half_width, sin(a) * height))
		return out

	## Teeth between two radii: saw blade, star, spiky ball.
	static func gear(at: Vector2, outer: float, inner: float, teeth: int) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in teeth * 2:
			out.append(at + Vector2.from_angle(PI * i / teeth - PI / 2.0) * (outer if i % 2 == 0 else inner))
		return out
