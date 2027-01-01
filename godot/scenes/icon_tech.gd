class_name IconTech
extends RefCounted
## The icons of metal and energy, drawn like the rest in scenes/icon_art.gd.

const ORE := Color(0.62, 0.55, 0.55)
const RAYS := Color(0.45, 0.92, 0.4)
const BRICK := Color(0.8, 0.46, 0.36)
const FIRE := Color(1.0, 0.66, 0.25)

const NAMES := ["ore", "metal", "uranium", "fuel", "mine", "smelter", "pit", "enricher", "reactor", "power", "field",
	"plate", "twin", "stove", "heatwell", "lab"]


static func draw(p: IconArt.Pen, name: String) -> void:
	match name:
		"ore", "metal", "uranium", "fuel":
			_ware(p, name)
		"mine", "smelter", "pit", "enricher", "reactor", "stove", "heatwell", "lab":
			_house(p, name)
		_:
			_power(p, name)


static func _points(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in flat.size() / 2:
		out.append(Vector2(flat[i * 2], flat[i * 2 + 1]))
	return out


static func _ware(p: IconArt.Pen, name: String) -> void:
	match name:
		"ore":
			p.solid(_points([-0.82, 0.6, -0.74, -0.08, -0.28, -0.62, 0.36, -0.56, 0.8, 0.0, 0.76, 0.6]), ORE)
			for spot in [Vector3(-0.3, 0.16, 0.2), Vector3(0.3, -0.18, 0.17), Vector3(0.38, 0.34, 0.15)]:
				p.dot(Vector2(spot.x, spot.y), spot.z, Palette.WARES[5].lightened(0.15))
				if p.r >= IconArt.SMALL:
					p.dot(Vector2(spot.x - 0.05, spot.y - 0.06), spot.z * 0.4, Palette.ACCENT)
		"metal":
			for bar: Vector2 in [Vector2(-0.42, 0.42), Vector2(0.42, 0.42), Vector2(0.0, -0.18)]:
				p.solid(_points([bar.x - 0.46, bar.y + 0.28, bar.x - 0.3, bar.y - 0.26, bar.x + 0.3, bar.y - 0.26,
					bar.x + 0.46, bar.y + 0.28]), Palette.WARES[6])
		"uranium":
			for gem in [[-0.38, 0.2, 0.62, -0.25], [0.42, 0.24, 0.55, 0.25], [0.0, 0.3, 1.1, 0.0]]:
				var x: float = gem[0]
				var w: float = gem[1]
				var high: float = gem[2]
				var lean: float = gem[3]
				p.solid(_points([x - w, 0.7, x - w + lean * 0.6, 0.62 - high * 0.85, x + lean, 0.55 - high * 1.35,
					x + w + lean * 0.6, 0.62 - high * 0.85, x + w, 0.7]), RAYS)
		"fuel":
			for x in [-0.45, 0.45]:
				p.solid(IconArt.Pen.capsule(Vector2(x, -0.5), Vector2(x, 0.5), 0.27), RAYS)
				for y in [-0.62, 0.62]:
					p.solid(_points([x - 0.3, y - 0.2, x + 0.3, y - 0.2, x + 0.3, y + 0.2, x - 0.3, y + 0.2]), Palette.METAL)


static func _house(p: IconArt.Pen, name: String) -> void:
	match name:
		"mine":
			p.solid(_points([-0.95, 0.8, -0.66, -0.2, -0.15, -0.72, 0.4, -0.5, 0.95, 0.8]), Palette.STONE)
			p.solid(IconArt.Pen.dome(Vector2(0, 0.8), 0.42, 0.85), Palette.INK)
			p.line([Vector2(-0.45, 0.78), Vector2(-0.42, 0.0), Vector2(0.42, 0.0), Vector2(0.45, 0.78)], 0.15, Palette.WOOD)
			p.dot(Vector2(-0.12, -0.4), 0.13, Palette.WARES[5].lightened(0.15))
		"smelter":
			p.solid(_points([-0.75, 0.85, -0.62, 0.1, -0.24, -0.3, -0.24, -0.92, 0.24, -0.92, 0.24, -0.3, 0.62, 0.1, 0.75,
				0.85]), BRICK)
			p.solid(IconArt.Pen.dome(Vector2(0, 0.85), 0.36, 0.7), FIRE)
			p.dot(Vector2(0, 0.62), 0.15, Color(1.0, 0.93, 0.6))
		"stove":
			p.solid(_points([-0.14, -0.1, -0.14, -0.7, 0.14, -0.7, 0.14, -0.1]), Palette.MUSHROOM_STEM)
			p.solid(IconArt.Pen.dome(Vector2(0, -0.5), 0.52, 0.45), Palette.WARES[0])
			p.solid(IconArt.Pen.dome(Vector2(0, 0.85), 0.78, 1.05), BRICK)
			p.solid(IconArt.Pen.dome(Vector2(0, 0.85), 0.38, 0.6), FIRE)
			p.dot(Vector2(0, 0.66), 0.14, Color(1.0, 0.93, 0.6))
		"heatwell":
			p.solid(IconArt.Pen.capsule(Vector2(0.0, -0.1), Vector2(0.0, 0.5), 0.16), BRICK)
			p.line([Vector2(-0.55, 0.5), Vector2(-0.1, -0.42), Vector2(0.1, -0.42), Vector2(0.55, 0.5)], 0.13, Palette.WOOD)
			p.solid(_points([-0.85, 0.42, 0.85, 0.42, 0.68, 0.88, -0.68, 0.88]), Palette.STONE)
			for spot in [Vector3(-0.2, -0.66, 0.17), Vector3(0.14, -0.78, 0.2)]:
				p.dot(Vector2(spot.x, spot.y), spot.z, Color.WHITE)
		"lab":
			p.solid(_points([-0.46, 0.85, -0.4, 0.2, 0.4, 0.2, 0.46, 0.85]), Palette.MUSHROOM_STEM)
			p.solid(IconArt.Pen.dome(Vector2(0, 0.28), 0.9, 0.72), Color(0.42, 0.48, 0.86))
			p.line([Vector2(0.02, -0.38), Vector2(0.56, -0.84)], 0.26, Palette.ACCENT)
			p.solid(IconArt.Pen.capsule(Vector2(0, 0.85), Vector2(0, 0.6), 0.15), Palette.WOOD)
			if p.r >= IconArt.SMALL:
				p.dot(Vector2(-0.46, 0.02), 0.12, Color.WHITE)
				p.dot(Vector2(0.44, 0.04), 0.11, Color.WHITE)
		"pit":
			p.solid(_points([-0.9, 0.85, -0.55, 0.4, 0.5, 0.4, 0.9, 0.85]), Palette.STONE)
			p.line([Vector2(-0.5, 0.5), Vector2(-0.1, -0.85)], 0.13, Palette.METAL)
			p.line([Vector2(0.5, 0.5), Vector2(0.1, -0.85)], 0.13, Palette.METAL)
			p.line([Vector2(-0.33, -0.05), Vector2(0.33, -0.05)], 0.1, Palette.METAL)
			p.solid(_points([-0.17, -0.15, 0.17, -0.15, 0.17, 0.35, 0.0, 0.72, -0.17, 0.35]), RAYS)
		"enricher":
			for x in [-0.56, 0.0, 0.56]:
				p.solid(IconArt.Pen.capsule(Vector2(x, -0.3), Vector2(x, 0.4), 0.23), RAYS)
			p.solid(_points([-0.92, 0.55, 0.92, 0.55, 0.92, 0.85, -0.92, 0.85]), Palette.STONE)
			p.solid(_points([-0.92, -0.78, 0.92, -0.78, 0.92, -0.5, -0.92, -0.5]), Palette.METAL)
		"reactor":
			p.solid(_points([-0.72, 0.85, -0.5, 0.3, -0.36, -0.2, -0.42, -0.62, 0.42, -0.62, 0.36, -0.2, 0.5, 0.3, 0.72,
				0.85]), Palette.TEXT)
			_blades(p, Vector2(0, 0.28), 0.36)
			if p.r >= IconArt.SMALL:
				p.dot(Vector2(-0.16, -0.8), 0.15, Color.WHITE)
				p.dot(Vector2(0.16, -0.86), 0.13, Color.WHITE)


static func _blades(p: IconArt.Pen, at: Vector2, r: float) -> void:
	p.dot(at, r, Palette.ACCENT)
	for i in 3:
		var a := TAU * i / 3.0 - PI / 2.0
		p.line([at + Vector2.from_angle(a) * r * 0.45, at + Vector2.from_angle(a) * r * 0.72], r * 0.5, Palette.INK)
	p.dot(at, r * 0.16, Palette.INK)


static func _power(p: IconArt.Pen, name: String) -> void:
	match name:
		"power":
			p.solid(_points([0.2, -0.95, -0.6, 0.12, -0.06, 0.12, -0.24, 0.95, 0.62, -0.2, 0.08, -0.2]), Palette.CRYSTAL)
		"field":
			p.solid(IconArt.Pen.dome(Vector2(0, 0.6), 0.92, 1.3), Color(0.45, 0.8, 1.0, 0.75))
			p.solid(_points([-0.42, 0.7, -0.42, 0.18, 0.0, -0.18, 0.42, 0.18, 0.42, 0.7]), Palette.ROOF)
			p.solid(IconArt.Pen.capsule(Vector2(-0.85, 0.72), Vector2(0.85, 0.72), 0.13), Palette.GRASS)
		"plate":
			p.solid(_points([0, -0.92, 0.72, -0.62, 0.68, 0.15, 0.4, 0.62, 0, 0.92, -0.4, 0.62, -0.68, 0.15, -0.72, -0.62]),
				Palette.WARES[6])
			for spot in [Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2(-0.4, 0.15), Vector2(0.4, 0.15)]:
				p.dot(spot, 0.075, Palette.INK)
		"twin":
			for y in [-0.32, 0.32]:
				p.solid(IconArt.Pen.capsule(Vector2(-0.3, y + 0.1), Vector2(0.62, y - 0.18), 0.2), Palette.WARES[6])
				p.dot(Vector2(0.68, y - 0.2), 0.12, Palette.CRYSTAL)
			p.solid(IconArt.Pen.oval(Vector2(-0.5, 0.1), Vector2(0.38, 0.62)), Palette.METAL)
