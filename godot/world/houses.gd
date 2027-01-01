class_name Houses
extends RefCounted
## What the buildings look like. One unit is a tenth of the planet's radius;
## the door looks towards +z. Each type has a still body in one mesh and a few
## moving parts, which PlanetView animates by name (see parts()).

## Moving parts as {name, at}; the mesh comes from part_mesh(name).
const PARTS := {
	"capsule": [{"name": "dish", "at": Vector3(-0.62, 0.66, -0.52)}],
	"woodcutter": [{"name": "axe", "at": Vector3(0.62, 0.3, 0.3)}],
	"dryer": [{"name": "slices", "at": Vector3(0.05, 0.62, 0.3)}],
	"sawmill": [
		{"name": "blade", "at": Vector3(0.6, 0.3, 0.05)},
		{"name": "trunk", "at": Vector3(0.6, 0.3, 0.05)},
	],
	"quarry": [{"name": "crane", "at": Vector3(0.42, 0.0, -0.2)}],
	"well": [{"name": "wheel", "at": Vector3(0.62, 0.36, -0.34)}, {"name": "lever", "at": Vector3(-0.36, 0.62, 0.42)}],
	"farm": [{"name": "crop", "at": Vector3(0.16, 0.05, 0.3)}],
	"mine": [{"name": "cart", "at": Vector3(0, 0, 0.6)}, {"name": "winder", "at": Vector3(0, 1.5, -0.42)}],
	"smelter": [{"name": "bellows", "at": Vector3(-0.92, 0.04, -0.12)}],
	"pit": [{"name": "drill", "at": Vector3(-0.05, 0.22, 0.02)}],
	"enricher": [{"name": "rotor", "at": Foundry.ROTORS[0]}],
	"reactor": [{"name": "core", "at": Foundry.CORE}],
	"outpost": [
		{"name": "crystal", "at": Vector3(0.0, 2.0, 0.0)},
		{"name": "pennant", "at": Vector3(0.33, 1.22, 0.0)},
	],
	"cannon": [{"name": "barrel", "at": Vector3(0.0, 0.62, 0.0)}],
	"shipyard": [{"name": "lander", "at": PADS[0]}],
}
## Building -> its lamps and windows, see lights().
const LIGHTS := {
	"capsule": [
		{"at": Vector3(0, 1.2, 0.42), "color": Paint.WINDOW, "size": 0.55},
		{"at": Vector3(-0.62, 0.42, 0.42), "color": Paint.WINDOW, "size": 0.5},
	],
	"wreck": [
		{"at": Vector3(0.12, 0.14, 1.12), "color": Color(1.0, 0.55, 0.2), "size": 0.9},
		{"at": Vector3(0.62, 0.3, 0.4), "color": Paint.WINDOW, "size": 0.7},
		{"at": Vector3(0.95, 0.95, 0.1), "color": Color(1.0, 0.4, 0.15), "size": 0.5},
	],
	"dryer": [{"at": Vector3(-0.45, 0.38, -0.02), "color": Paint.WINDOW, "size": 0.4}],
	"woodcutter": [{"at": Vector3(-0.17, 0.42, 0.42), "color": Paint.WINDOW, "size": 0.45}],
	"sawmill": [{"at": Vector3(-0.2, 0.42, 0.42), "color": Paint.WINDOW, "size": 0.5}],
	"quarry": [{"at": Vector3(-0.3, 0.35, 0.34), "color": Paint.WINDOW, "size": 0.45}],
	"wreck_patched": [
		{"at": Vector3(0.12, 0.14, 1.12), "color": Color(1.0, 0.55, 0.2), "size": 0.9},
		{"at": Vector3(0.62, 0.3, 0.4), "color": Paint.WINDOW, "size": 0.7},
	],
	"lab": [
		{"at": Study.LAMP, "color": Paint.WINDOW, "size": 0.45},
		{"at": Vector3(0.27, 0.42, 0.44), "color": Paint.WINDOW, "size": 0.4},
	],
	"raised": [{"at": Vector3(0, 1.2, 0.42), "color": Paint.WINDOW, "size": 0.55}],
	"well": [{"at": Vector3(-0.52, 0.62, -0.32), "color": Paint.WINDOW, "size": 0.5}],
	"grower": [{"at": Vector3(-0.25, 0.42, 0.18), "color": Paint.WINDOW, "size": 0.5}],
	"farm": [{"at": Vector3(-0.42, 0.42, -0.2), "color": Paint.WINDOW, "size": 0.5}],
	"mine": [
		{"at": Vector3(0.42, 0.42, 0.14), "color": Paint.WINDOW, "size": 0.45},
		{"at": Vector3(-0.66, 0.25, 0.52), "color": Paint.WINDOW, "size": 0.35},
	],
	"pit": [
		{"at": Vector3(-0.05, 1.56, 0.02), "color": Color(1.0, 0.5, 0.3), "size": 0.45},
		{"at": Vector3(-0.42, 0.34, -0.2), "color": Foundry.RAYS, "size": 0.7},
		{"at": Vector3(0.62, 0.34, -0.3), "color": Foundry.RAYS, "size": 0.5},
	],
	"enricher": [
		{"at": Vector3(-0.38, 0.4, -0.06), "color": Paint.WINDOW, "size": 0.4},
		{"at": Vector3(0.38, 0.4, -0.06), "color": Paint.WINDOW, "size": 0.4},
	],
	"reactor": [{"at": Vector3(-0.56, 0.28, -0.2), "color": Paint.WINDOW, "size": 0.45}],
	"outpost": [
		{"at": Vector3(0, 2.0, 0), "color": Paint.CRYSTAL, "size": 1.0},
		{"at": Vector3(0, 0.75, 0.32), "color": Paint.WINDOW, "size": 0.35},
	],
	"cannon": [{"at": Vector3(0, 0.3, 0.46), "color": Paint.CRYSTAL, "size": 0.4}],
	"shipyard": [{"at": Vector3(0, 0.55, -0.4), "color": Paint.WINDOW, "size": 0.5}],
	"wall": [
		{"at": Vector3(-0.45, 0.72, 0), "color": Paint.CRYSTAL, "size": 0.42},
		{"at": Vector3(0.45, 0.72, 0), "color": Paint.CRYSTAL, "size": 0.42},
	],
}

const CHIMNEYS := {
	"woodcutter": Vector3(-0.3, 1.25, -0.15), "sawmill": Vector3(-0.42, 1.15, -0.15),
	"quarry": Vector3(-0.42, 0.85, 0.0), "farm": Vector3(-0.62, 0.98, -0.42), "enricher": Vector3(0.42, 1.0, -0.4),
}

## Where the ships stand on the shipyard.
const PADS := [Vector3(-0.42, 0.1, 0.12), Vector3(0.42, 0.1, 0.12)]

static var _meshes := {}


## `way` is the style of the village, see world/style.gd.
static func body(type: String, way := "") -> ArrayMesh:
	var key := type + way
	if not _meshes.has(key):
		var s := Sculpt.new()
		s.coat = Style.COATS.get(way, {})
		s.way = way
		s.shade = 0.34
		match type:
			"capsule": _capsule(s)
			"wreck":
				Wreck.body(s)
				_stores(s)
			"wreck_patched":
				Wreck.body(s, true)
				_stores(s)
			"raised":
				Wreck.raised(s)
				_stores(s)
			"well": Farmstead.well(s)
			"farm": Farmstead.farm(s)
			"grower": Farmstead.grower(s)
			"hunter": Farmstead.hunter(s)
			"mine": Foundry.mine(s)
			"smelter": Foundry.smelter(s)
			"pit": Foundry.pit(s)
			"enricher": Foundry.enricher(s)
			"reactor": Foundry.reactor(s)
			"woodcutter": _woodcutter(s)
			"dryer": _dryer(s)
			"sawmill": _sawmill(s)
			"quarry": _quarry(s)
			"outpost": _outpost(s)
			"barracks": _barracks(s)
			"wall": _wall(s)
			"stove": Warmth.stove(s)
			"heatwell": Warmth.heatwell(s)
			"lab": Study.hut(s)
			"bridge": _bridge_start(s)
			"house": _cottage(s, Vector3(-0.1, 0, -0.1), 1.0, Paint.RED)
			"cannon": _cannon(s)
			"shipyard": _shipyard(s)
		Ways.finish(s, type)
		Style.adorn(s, type, way)
		_meshes[key] = s.done()
	return _meshes[key]


## A hollowed giant mushroom to live in: door, round windows, a smoking cap.
static func _cottage(s: Sculpt, at: Vector3, size: float, cap: Color) -> void:
	s.use(Paint.PLASTER).lathe(at, [Vector2(0.42 * size, 0.0), Vector2(0.36 * size, 0.3 * size),
			Vector2(0.38 * size, 0.62 * size), Vector2(0.0, 0.66 * size)], 12)
	s.use(cap).lathe(at + Vector3(0, 0.6 * size, 0), [Vector2(0.3, -0.05) * size, Vector2(0.72, 0.0) * size,
			Vector2(0.56, 0.28) * size, Vector2(0.26, 0.42) * size, Vector2(0.0, 0.46) * size], 16)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		s.use(Color.WHITE, 0.2).ball(at + Vector3(cos(a) * 0.48, 0.88, sin(a) * 0.48) * size,
				Vector3(0.09, 0.05, 0.09) * size, Vector3.ZERO, 8)
	s.use(Paint.WOOD_DARK).box(at + Vector3(0, 0.17, 0.38) * size, Vector3(0.2, 0.34, 0.08) * size, Vector3.ZERO, 0.06)
	for x in [-0.23, 0.23]:
		s.use(Color(1.0, 0.82, 0.42), 1.0).ball(at + Vector3(x, 0.36, 0.3) * size, Vector3.ONE * 0.075 * size,
				Vector3.ZERO, 8)
	s.use(Paint.STONE).rod(at + Vector3(0.3, 0.8, -0.15) * size, at + Vector3(0.34, 1.12, -0.17) * size,
			0.06 * size, 0.05 * size, 8)


static func parts(type: String) -> Array:
	return PARTS.get(type, [])


## Where warm or cold light comes from: {at, color, size}, drawn as halos.
static func lights(type: String) -> Array:
	return LIGHTS.get(type, [])


## Where smoke rises while the building works.
static func chimney(type: String) -> Vector3:
	return CHIMNEYS.get(type, Vector3(0, 1.0, 0))


static func lantern(s: Sculpt, at: Vector3) -> void:
	s.use(Paint.WOOD_DARK).rod(at, at + Vector3(0, 0.36, 0), 0.025)
	s.use(Paint.WINDOW, 0.9).ball(at + Vector3(0, 0.42, 0), Vector3(0.055, 0.07, 0.055), Vector3.ZERO, 8)
	s.use(Paint.INK).rod(at + Vector3(0, 0.47, 0), at + Vector3(0, 0.53, 0), 0.07, 0.01)


static func door(s: Sculpt, at: Vector3, high := 0.34) -> void:
	s.use(Paint.WOOD_DARK).box(at + Vector3(0, high / 2.0, 0), Vector3(0.27, high + 0.06, 0.06), Vector3.ZERO, 0.03)
	s.use(Paint.WOOD).box(at + Vector3(0, high / 2.0, 0.02), Vector3(0.2, high, 0.06), Vector3.ZERO, 0.03)
	s.use(Paint.GOLD).ball(at + Vector3(0.06, high * 0.48, 0.06), Vector3.ONE * 0.018, Vector3.ZERO, 6)


static func window(s: Sculpt, at: Vector3, size := 0.15) -> void:
	s.use(Paint.WOOD_DARK).box(at, Vector3(size + 0.07, size + 0.07, 0.05), Vector3.ZERO, 0.02)
	s.use(Paint.WINDOW, 0.85).box(at + Vector3(0, 0, 0.02), Vector3(size, size, 0.04), Vector3.ZERO, 0.02)
	s.use(Paint.WOOD_DARK).box(at + Vector3(0, 0, 0.04), Vector3(0.02, size, 0.02), Vector3.ZERO, 0.005)
	s.box(at + Vector3(0, 0, 0.04), Vector3(size, 0.02, 0.02), Vector3.ZERO, 0.005)


## Dried mushroom stalks, stacked.
static func pile(s: Sculpt, at: Vector3, length := 0.42) -> void:
	for spot in [Vector2(-0.085, 0.07), Vector2(0.085, 0.07), Vector2(0.0, 0.21)]:
		Creatures.stalk(s, at + Vector3(-length * 0.08, spot.y, spot.x), length * 0.86, 0.068)


static func barrel(s: Sculpt, at: Vector3, size := 1.0) -> void:
	s.use(Paint.WOOD).lathe(at, [
		Vector2(0.07, 0.0) * size, Vector2(0.09, 0.09) * size, Vector2(0.07, 0.19) * size, Vector2(0.0, 0.185) * size], 9)
	for h in [0.045, 0.14]:
		s.use(Paint.METAL_DARK).lathe(at, [Vector2(0.087, h - 0.01) * size, Vector2(0.09, h + 0.01) * size], 9)


static func crate(s: Sculpt, at: Vector3, size: float, turn: float) -> void:
	at.y += size / 2.0
	s.use(Paint.WOOD).box(at, Vector3.ONE * size, Vector3(0, turn, 0), 0.02)
	s.use(Paint.WOOD_PALE).box(at, Vector3(size * 1.05, size * 0.2, size * 1.05), Vector3(0, turn, 0), 0.015)


## Posts with two rails, from one corner to the next.
static func fence(s: Sculpt, corners: Array) -> void:
	for i in corners.size() - 1:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[i + 1]
		var posts := maxi(1, roundi(a.distance_to(b) / 0.2))
		for k in posts + 1:
			var foot := a.lerp(b, float(k) / posts)
			s.use(Paint.WOOD_DARK).rod(foot, foot + Vector3(0, 0.17 + 0.02 * (k % 2), 0), 0.018, 0.014, 5)
		for h in [0.07, 0.13]:
			s.use(Paint.WOOD).rod(a + Vector3(0, h, 0), b + Vector3(0, h + 0.01, 0), 0.012, 0.012, 4)


## Striped cloth on two poles, hung from a wall at `at` and falling towards +z.
static func _awning(s: Sculpt, at: Vector3, wide: float, deep: float) -> void:
	for i in 5:
		s.use(Paint.BLUE if i % 2 == 0 else Paint.PLASTER)
		var x := (i - 2) * wide / 5.0
		s.box(at + Vector3(x, -0.05, deep / 2.0), Vector3(wide / 5.0, 0.02, deep * 1.04), Vector3(0.25, 0, 0), 0.008)
	for x in [-wide / 2.0, wide / 2.0]:
		var top := at + Vector3(x, -0.1, deep)
		s.use(Paint.WOOD_DARK).rod(Vector3(top.x, 0, top.z), top, 0.018)


## A round plaster turret with a pointed red roof.
static func _turret(s: Sculpt, at: Vector3, radius: float, high: float) -> void:
	s.use(Paint.STONE).lathe(at, [Vector2(radius * 1.15, 0.0), Vector2(radius * 1.05, 0.16)], 12)
	s.use(Paint.PLASTER).lathe(at, [Vector2(radius, 0.14), Vector2(radius * 0.95, high)], 12)
	s.use(Paint.BLUE).lathe(at, [Vector2(radius * 1.02, high - 0.12), Vector2(radius * 1.02, high - 0.07)], 12)
	for i in 6:
		var out := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * radius
		var top := at + out * 0.96 + Vector3(0, high, 0)
		s.use(Paint.WOOD_DARK).rod(at + out + Vector3(0, 0.14, 0), top, 0.02, 0.02, 4)
	if s.way != "":
		Ways.turret_top(s, at + Vector3(0, high, 0), radius)
		return
	var roof := at + Vector3(0, high - 0.02, 0)
	for ring in [[1.45, 0.0, 1.05, 0.14], [1.1, 0.12, 0.7, 0.28], [0.74, 0.26, 0.0, 0.52]]:
		s.use(Paint.ROOF if ring[1] != 0.12 else Paint.ROOF.lerp(Paint.ROOF_DARK, 0.45))
		s.lathe(roof, [Vector2(radius * ring[0], ring[1]), Vector2(radius * ring[2], ring[3])], 12)
	s.use(Paint.GOLD).ball(roof + Vector3(0, 0.53, 0), Vector3.ONE * 0.03, Vector3.ZERO, 6)


## A glass dome on a metal ring.
static func _dome(s: Sculpt, at: Vector3, r: float, glass: Color) -> void:
	s.use(Paint.METAL).lathe(at, [Vector2(1.08, 0.0) * r, Vector2(1.08, 0.18) * r, Vector2(0.98, 0.24) * r], 14)
	s.use(glass, 0.35).lathe(at, [
		Vector2(1.0, 0.2) * r, Vector2(0.92, 0.55) * r, Vector2(0.6, 0.92) * r, Vector2(0.0, 1.05) * r], 14)
	for i in 6:
		var out := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
		var bend := at + (out * 0.63 + Vector3(0, 0.92, 0)) * r
		s.use(Paint.METAL).rod(at + (out + Vector3(0, 0.2, 0)) * r, bend, r * 0.045, r * 0.04, 4)
		s.rod(bend, at + Vector3(0, r * 1.06, 0), r * 0.04, r * 0.04, 4)


static func _solar(s: Sculpt, at: Vector3, turn: float, size := 1.0) -> void:
	var tilt := Vector3(0.5, turn, 0)
	s.use(Paint.METAL_DARK).rod(at, at + Vector3(0, 0.22, 0) * size, 0.02 * size, 0.02 * size, 5)
	var top := at + Vector3(0, 0.27, 0) * size
	s.use(Paint.METAL).box(top, Vector3(0.4, 0.018, 0.28) * size, tilt, 0.006)
	var up := Basis.from_euler(tilt)
	for i in 6:
		var cell := up * (Vector3((i % 3 - 1) * 0.125, 0.012, (i / 3 - 0.5) * 0.125) * size)
		s.use(Color(0.16, 0.27, 0.62).lightened(0.07 * (i % 2)), 0.15)
		s.box(top + cell, Vector3(0.11, 0.012, 0.11) * size, tilt, 0.004)


static func _antenna(s: Sculpt, at: Vector3, high: float) -> void:
	s.use(Paint.METAL_DARK).rod(at, at + Vector3(0, high, 0), 0.02, 0.01, 5)
	s.rod(at + Vector3(-0.07, high * 0.7, 0), at + Vector3(0.07, high * 0.7, 0), 0.009, 0.009, 4)
	s.use(Paint.CRYSTAL, 1.0).ball(at + Vector3(0, high, 0), Vector3.ONE * 0.042, Vector3.ZERO, 7)


## A cannon on a round stone foot, with a heap of stones to fire.
static func _cannon(s: Sculpt) -> void:
	s.use(Paint.STONE_DARK).lathe(Vector3.ZERO, [
		Vector2(0.62, 0.0), Vector2(0.58, 0.14), Vector2(0.5, 0.18), Vector2(0.0, 0.18)], 16)
	for i in 10:
		var out := Vector3(cos(TAU * i / 10.0), 0, sin(TAU * i / 10.0))
		var turn := Vector3(0, -TAU * i / 10.0, 0)
		s.use(Paint.STONE).box(out * 0.55 + Vector3(0, 0.2, 0), Vector3(0.12, 0.13, 0.17), turn, 0.025)
	s.use(Paint.WOOD).lathe(Vector3.ZERO, [Vector2(0.36, 0.17), Vector2(0.34, 0.27), Vector2(0.0, 0.27)], 14)
	for side in [-1.0, 1.0]:
		s.use(Paint.WOOD_DARK).box(Vector3(side * 0.27, 0.44, 0), Vector3(0.08, 0.42, 0.26), Vector3.ZERO, 0.03)
		s.use(Paint.GOLD).ball(Vector3(side * 0.32, 0.61, 0), Vector3(0.03, 0.07, 0.07), Vector3.ZERO, 8)
	var balls := [
		Vector3(-0.68, 0.08, 0.42), Vector3(-0.8, 0.08, 0.28), Vector3(-0.62, 0.08, 0.26), Vector3(-0.7, 0.2, 0.32)]
	for ball: Vector3 in balls:
		s.use(Paint.STONE).ball(ball, Vector3.ONE * 0.09, Vector3.ZERO, 8)
	barrel(s, Vector3(0.72, 0, -0.1))
	_solar(s, Vector3(-0.66, 0, -0.42), 0.4)
	_antenna(s, Vector3(0.6, 0, -0.45), 0.7)


## Two launch pads in front of a hall with a red roof and a crane.
static func _shipyard(s: Sculpt) -> void:
	for pad in PADS:
		var foot := Vector3(pad.x, 0, pad.z)
		s.use(Paint.STONE_DARK).lathe(foot, [Vector2(0.38, 0.0), Vector2(0.36, 0.09), Vector2(0.0, 0.09)], 16)
		s.use(Paint.GOLD, 0.5).lathe(foot, [Vector2(0.31, 0.092), Vector2(0.26, 0.098)], 16)
	s.use(Paint.STONE).box(Vector3(0, 0.06, -0.55), Vector3(1.1, 0.12, 0.5), Vector3.ZERO, 0.03)
	s.use(Paint.PLASTER).box(Vector3(0, 0.33, -0.55), Vector3(1.0, 0.44, 0.42), Vector3.ZERO, 0.03)
	for x in [-0.5, -0.17, 0.17, 0.5]:
		s.use(Paint.WOOD_DARK).box(Vector3(x, 0.33, -0.33), Vector3(0.05, 0.46, 0.04), Vector3.ZERO, 0.01)
	Ways.roof(s, Vector3(0, 0.54, -0.55), Vector3(1.2, 0.34, 0.66), 4)
	window(s, Vector3(-0.33, 0.34, -0.33), 0.1)
	window(s, Vector3(0.33, 0.34, -0.33), 0.1)
	door(s, Vector3(0, 0.1, -0.33), 0.3)
	_antenna(s, Vector3(0.45, 0.72, -0.55), 0.4)
	# The crane between the pads.
	s.use(Paint.WOOD_DARK).rod(Vector3(0, 0, -0.1), Vector3(0, 1.15, -0.1), 0.045, 0.035)
	s.use(Paint.WOOD).rod(Vector3(-0.42, 1.08, 0.05), Vector3(0.42, 1.12, 0.05), 0.035, 0.03)
	s.use(Paint.WOOD_PALE).rod(Vector3(0.38, 1.1, 0.05), Vector3(0.38, 0.86, 0.05), 0.012)
	s.use(Paint.WOOD_DARK).rod(Vector3(0, 0.8, -0.1), Vector3(0.24, 1.09, 0.03), 0.02)
	barrel(s, Vector3(0.78, 0, -0.3))
	_solar(s, Vector3(-0.78, 0, -0.45), 0.3)


## A landing ship: a chubby rocket on three legs, a round window with a face.
static func _ship(s: Sculpt) -> void:
	s.use(Paint.METAL_DARK).lathe(Vector3.ZERO, [Vector2(0.13, 0.08), Vector2(0.08, 0.18)], 12)
	s.use(Paint.METAL).lathe(Vector3.ZERO, [
		Vector2(0.1, 0.16), Vector2(0.21, 0.32), Vector2(0.24, 0.55), Vector2(0.17, 0.82)], 16)
	s.use(Paint.BLUE).lathe(Vector3.ZERO, [Vector2(0.222, 0.34), Vector2(0.24, 0.42)], 16)
	s.use(Paint.ROOF).lathe(Vector3.ZERO, [Vector2(0.18, 0.8), Vector2(0.1, 0.97), Vector2(0.0, 1.06)], 16)
	s.use(Paint.WINDOW, 0.9).ball(Vector3(0, 0.6, 0.21), Vector3(0.085, 0.085, 0.045), Vector3.ZERO, 10)
	for i in 3:
		var out := Vector3(cos(TAU * i / 3.0 + 0.5), 0, sin(TAU * i / 3.0 + 0.5))
		s.use(Paint.ROOF).rod(out * 0.17 + Vector3(0, 0.36, 0), out * 0.31, 0.045, 0.028, 6)


## Bob's rocket on its pad, with a ladder tower.
static func _flower_box(s: Sculpt, at: Vector3, wide: float) -> void:
	s.use(Paint.WOOD).box(at, Vector3(wide, 0.05, 0.06), Vector3.ZERO, 0.012)
	for i in 4:
		s.use([Paint.RED, Paint.GOLD, Color(1, 0.95, 0.9)][i % 3])
		s.ball(at + Vector3((i - 1.5) * wide / 4.5, 0.045, 0.01), Vector3.ONE * 0.027, Vector3.ZERO, 5)


## Bob's mended ship on three legs: the heart of every settlement.
static func _capsule(s: Sculpt) -> void:
	Wreck.mended(s)
	_stores(s)
	lantern(s, Vector3(-0.62, 0, 0.42))
	_well(s, Vector3(-0.76, 0, -0.1))


## Crates and barrels of the store.
static func _stores(s: Sculpt) -> void:
	for crate in [
		[Vector3(0.66, 0.12, 0.34), 0.24, 0.3],
		[Vector3(0.72, 0.1, 0.05), 0.2, -0.2],
		[Vector3(0.68, 0.32, 0.25), 0.17, 0.7],
	]:
		var size: float = crate[1]
		s.use(Paint.WOOD).box(crate[0], Vector3.ONE * size, Vector3(0, crate[2], 0), 0.02)
		s.use(Paint.WOOD_PALE).box(crate[0], Vector3(size * 1.05, size * 0.2, size * 1.05), Vector3(0, crate[2], 0), 0.015)
	barrel(s, Vector3(0.86, 0, 0.22))
	barrel(s, Vector3(0.52, 0, 0.56), 0.85)


static func _well(s: Sculpt, well: Vector3) -> void:
	s.use(Paint.STONE).lathe(well, [Vector2(0.17, 0.0), Vector2(0.17, 0.15), Vector2(0.11, 0.16), Vector2(0.11, 0.05)], 10)
	s.use(Paint.CRYSTAL, 0.3).lathe(well, [Vector2(0.12, 0.09), Vector2(0.0, 0.09)], 10)
	for x in [-0.15, 0.15]:
		s.use(Paint.WOOD_DARK).rod(well + Vector3(x, 0, 0), well + Vector3(x, 0.4, 0), 0.02)
	s.use(Paint.ROOF).roof(well + Vector3(0, 0.36, 0), Vector3(0.42, 0.13, 0.36), Paint.ROOF_DARK, 2)


## A house grown out of a giant mushroom.
static func _woodcutter(s: Sculpt) -> void:
	s.use(Paint.STEM).lathe(Vector3(-0.17, 0, -0.05), [
		Vector2(0.5, 0.0), Vector2(0.44, 0.08), Vector2(0.38, 0.35), Vector2(0.36, 0.6), Vector2(0.4, 0.72)], 16)
	s.use(Paint.STEM.darkened(0.18)).lathe(Vector3(-0.17, 0, -0.05), [
		Vector2(0.36, 0.62), Vector2(0.6, 0.66), Vector2(0.7, 0.68)], 18)
	Ways.cap(s, Vector3(-0.17, 0, -0.05))
	s.use(Paint.STONE_DARK).rod(Vector3(-0.3, 1.0, -0.15), Vector3(-0.3, 1.27, -0.15), 0.07, 0.08)
	door(s, Vector3(-0.17, 0.02, 0.36), 0.32)
	window(s, Vector3(-0.17, 0.5, 0.32), 0.12)
	# Timber frame around the trunk, a small lean-to over the logs.
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0 + PI / 2.0
		var out := Vector3(cos(a), 0, sin(a))
		var foot := Vector3(-0.17, 0, -0.05)
		s.use(Paint.WOOD_DARK).rod(foot + out * 0.47, foot + out * 0.385 + Vector3(0, 0.68, 0), 0.03, 0.026, 5)
	pile(s, Vector3(0.45, 0, -0.32))
	pile(s, Vector3(0.42, 0, -0.6), 0.36)
	for x in [0.24, 0.7]:
		s.use(Paint.WOOD_DARK).rod(Vector3(x, 0, -0.16), Vector3(x, 0.44, -0.16), 0.022)
	s.use(Paint.ROOF).box(Vector3(0.47, 0.47, -0.4), Vector3(0.62, 0.04, 0.62), Vector3(0.16, 0, 0), 0.015)
	s.use(Paint.ROOF_DARK).box(Vector3(0.47, 0.5, -0.4), Vector3(0.62, 0.03, 0.2), Vector3(0.16, 0, 0), 0.015)
	barrel(s, Vector3(-0.62, 0, 0.32))
	_antenna(s, Vector3(-0.05, 1.16, -0.05), 0.35)
	_solar(s, Vector3(-0.72, 0, -0.45), 0.3)
	# The chopping block, the foot of a felled mushroom; the axe is a moving part.
	s.use(Paint.STEM.darkened(0.12)).rod(Vector3(0.62, 0, 0.3), Vector3(0.62, 0.2, 0.3), 0.13, 0.12, 10)
	s.use(Paint.WOOD_PALE).rod(Vector3(0.62, 0.2, 0.3), Vector3(0.62, 0.21, 0.3), 0.1, 0.1, 10)
	s.use(Paint.WOOD_PALE).box(Vector3(0.38, 0.03, 0.42), Vector3(0.12, 0.05, 0.05), Vector3(0, 0.7, 0), 0.02)
	s.box(Vector3(0.8, 0.03, 0.45), Vector3(0.12, 0.05, 0.05), Vector3(0, -0.5, 0), 0.02)


## Two racks in the sun and a little shed for what is dry.
static func _dryer(s: Sculpt) -> void:
	s.use(Paint.STONE).box(Vector3(0, 0.02, 0.05), Vector3(1.5, 0.04, 1.2), Vector3.ZERO, 0.02)
	for z in [0.3, -0.05]:
		var high := 0.62 if z > 0.0 else 0.82
		s.use(Paint.WOOD_DARK)
		for x in [-0.4, 0.5]:
			s.rod(Vector3(x, 0, z + 0.1), Vector3(x, high + 0.04, z), 0.028, 0.022, 6)
			s.rod(Vector3(x, 0, z - 0.1), Vector3(x, high + 0.04, z), 0.028, 0.022, 6)
		s.use(Paint.WOOD_PALE).rod(Vector3(-0.46, high, z), Vector3(0.56, high, z), 0.022, 0.022, 6)
	s.use(Paint.PLASTER).box(Vector3(-0.45, 0.27, -0.32), Vector3(0.5, 0.46, 0.4), Vector3.ZERO, 0.04)
	Ways.roof(s, Vector3(-0.45, 0.5, -0.32), Vector3(0.66, 0.3, 0.58), 3)
	door(s, Vector3(-0.45, 0.06, -0.11), 0.24)
	barrel(s, Vector3(-0.66, 0, 0.42), 0.9)
	crate(s, Vector3(0.66, 0, 0.45), 0.18, 0.3)
	pile(s, Vector3(0.45, 0, -0.45), 0.36)


## A timber hall with an open shed for the saw.
static func _sawmill(s: Sculpt) -> void:
	s.use(Paint.STONE).box(Vector3(-0.2, 0.06, 0), Vector3(0.86, 0.12, 0.84), Vector3.ZERO, 0.04)
	s.use(Paint.PLASTER).box(Vector3(-0.2, 0.36, 0), Vector3(0.76, 0.52, 0.72), Vector3.ZERO, 0.04)
	s.use(Paint.WOOD_DARK)
	for x in [-0.57, -0.2, 0.17]:
		for z in [-0.36, 0.36]:
			s.box(Vector3(x, 0.36, z), Vector3(0.07, 0.54, 0.05), Vector3.ZERO, 0.02)
	for z in [-0.36, 0.36]:
		s.box(Vector3(-0.2, 0.6, z), Vector3(0.82, 0.07, 0.06), Vector3.ZERO, 0.02)
	Ways.roof(s, Vector3(-0.2, 0.62, 0), Vector3(0.96, 0.42, 1.0), 4)
	s.use(Paint.STONE_DARK).box(Vector3(-0.42, 0.98, -0.15), Vector3(0.15, 0.36, 0.15), Vector3.ZERO, 0.03)
	door(s, Vector3(-0.39, 0.1, 0.37), 0.32)
	window(s, Vector3(-0.02, 0.38, 0.37), 0.15)
	_flower_box(s, Vector3(-0.02, 0.26, 0.42), 0.24)
	# Braces make it a timber frame, the turret gives it a face from afar.
	for brace in [[-0.57, -0.22], [0.17, -0.18]]:
		s.use(Paint.WOOD_DARK)
		s.rod(Vector3(brace[0], 0.12, -0.37), Vector3(brace[1], 0.58, -0.37), 0.024, 0.024, 4)
	s.rod(Vector3(0.19, 0.14, -0.34), Vector3(0.19, 0.6, 0.1), 0.024, 0.024, 4)
	s.rod(Vector3(-0.59, 0.14, -0.3), Vector3(-0.59, 0.6, 0.1), 0.024, 0.024, 4)
	_turret(s, Vector3(-0.56, 0, -0.44), 0.19, 0.98)
	barrel(s, Vector3(0.2, 0, 0.52), 0.9)
	crate(s, Vector3(0.1, 0, 0.64), 0.14, 0.4)
	if s.way == "":
		_dome(s, Vector3(0.05, 0.98, -0.02), 0.2, Paint.CRYSTAL)
		_antenna(s, Vector3(-0.56, 1.46, -0.44), 0.25)
	_solar(s, Vector3(0.5, 0.5, -0.32), 0.2)
	s.use(Paint.WOOD_DARK)
	for z in [-0.42, 0.42]:
		s.rod(Vector3(0.86, 0, z), Vector3(0.86, 0.5, z), 0.035)
	s.use(Paint.ROOF).box(Vector3(0.56, 0.56, -0.24), Vector3(0.74, 0.05, 0.5), Vector3(0, 0, -0.16), 0.02)
	s.use(Paint.WOOD)
	s.box(Vector3(0.6, 0.18, 0.05), Vector3(0.24, 0.06, 0.92), Vector3.ZERO, 0.02)
	for z in [-0.3, 0.4]:
		s.box(Vector3(0.6, 0.08, z), Vector3(0.2, 0.16, 0.06), Vector3.ZERO, 0.02)
	for i in 4:
		s.use(Paint.WOOD_PALE.darkened(0.06 * (i % 2)))
		s.box(Vector3(-0.72 + 0.02 * (i % 2), 0.03 + i * 0.055, 0.3), Vector3(0.18, 0.045, 0.5), Vector3.ZERO, 0.012)


## A stone hut under a rock face, with a crane.
static func _quarry(s: Sculpt) -> void:
	s.use(Paint.STONE_DARK).stone(Vector3(0.12, 0.1, -0.42), Vector3(0.55, 0.6, 0.32), 3)
	s.use(Paint.STONE).stone(Vector3(-0.35, 0.1, -0.45), Vector3(0.4, 0.42, 0.3), 5)
	s.use(Paint.STONE).stone(Vector3(0.6, 0.05, -0.45), Vector3(0.3, 0.36, 0.28), 8)
	s.use(Paint.CRYSTAL, 0.5).rod(Vector3(0.02, 0.5, -0.25), Vector3(-0.05, 0.86, -0.15), 0.07, 0.005, 5)
	s.rod(Vector3(0.12, 0.45, -0.22), Vector3(0.2, 0.68, -0.1), 0.05, 0.005, 5)
	s.use(Paint.STONE).box(Vector3(-0.42, 0.26, 0.05), Vector3(0.5, 0.52, 0.5), Vector3.ZERO, 0.07)
	for block in [Vector3(-0.6, 0.12, 0.3), Vector3(-0.2, 0.35, 0.3), Vector3(-0.62, 0.38, 0.3)]:
		s.use(Paint.STONE_DARK).box(block, Vector3(0.14, 0.09, 0.03), Vector3.ZERO, 0.015)
	Ways.roof(s, Vector3(-0.42, 0.5, 0.05), Vector3(0.62, 0.28, 0.68), 3)
	door(s, Vector3(-0.42, 0.0, 0.31), 0.28)
	for cut in [[Vector3(0.12, 0.08, 0.36), 0.2], [Vector3(0.36, 0.07, 0.44), -0.3], [Vector3(0.2, 0.21, 0.4), 0.5]]:
		s.use(Paint.STONE).box(cut[0], Vector3(0.2, 0.14, 0.15), Vector3(0, cut[1], 0), 0.02)
	lantern(s, Vector3(-0.08, 0, 0.28))
	_awning(s, Vector3(-0.42, 0.46, 0.33), 0.42, 0.24)
	barrel(s, Vector3(-0.74, 0, 0.42), 0.9)
	_antenna(s, Vector3(-0.62, 0.74, 0.0), 0.35)
	# A drill with a glowing ring eats into the rock.
	s.use(Paint.METAL).rod(Vector3(-0.05, 0.13, 0.0), Vector3(0.3, 0.13, 0.12), 0.075, 0.06, 10)
	s.use(Paint.CRYSTAL, 0.8).rod(Vector3(0.08, 0.13, 0.045), Vector3(0.13, 0.13, 0.062), 0.08, 0.08, 10)
	crate(s, Vector3(0.6, 0, 0.5), 0.15, 0.8)


## A round tower with a balcony; the crystal hovers above it.
static func _wheels(s: Sculpt, wide: float, long: float) -> void:
	for x in [-wide, wide]:
		for z in [-long, long]:
			s.use(Paint.METAL_DARK).rod(Vector3(x - 0.03, 0.1, z), Vector3(x + 0.03, 0.1, z), 0.1, 0.1, 10)


## A long hall with a red roof, a rack of spears, a banner and a drill post.
static func _barracks(s: Sculpt) -> void:
	s.use(Paint.STONE_DARK).box(Vector3(0, 0.07, -0.15), Vector3(1.3, 0.14, 0.75), Vector3.ZERO, 0.03)
	s.use(Paint.PLASTER).box(Vector3(0, 0.38, -0.15), Vector3(1.2, 0.5, 0.66), Vector3.ZERO, 0.04)
	for x in [-0.59, -0.2, 0.2, 0.59]:
		s.use(Paint.WOOD_DARK).box(Vector3(x, 0.38, 0.185), Vector3(0.045, 0.5, 0.02), Vector3.ZERO, 0.008)
	Ways.roof(s, Vector3(0, 0.63, -0.15), Vector3(1.24, 0.38, 0.72), 4)
	_watch_turret(s, Vector3(-0.56, 0, -0.56))
	# A straw dummy to practise on, and shields along the wall.
	s.use(Paint.WOOD_DARK).rod(Vector3(0.18, 0, 0.66), Vector3(0.18, 0.34, 0.66), 0.022)
	s.rod(Vector3(0.04, 0.27, 0.66), Vector3(0.32, 0.27, 0.66), 0.016)
	s.use(Paint.GOLD.darkened(0.2)).ball(Vector3(0.18, 0.22, 0.66), Vector3(0.075, 0.1, 0.06), Vector3.ZERO, 10)
	s.use(Paint.GOLD).ball(Vector3(0.18, 0.4, 0.66), Vector3.ONE * 0.06, Vector3.ZERO, 8)
	for i in 2:
		var at := Vector3(0.5 - i * 0.02, 0.24 + i * 0.001, 0.22 + i * 0.06)
		at.x -= i * 0.14
		s.use(Paint.BLUE).ball(at, Vector3(0.09, 0.11, 0.025), Vector3.ZERO, 10)
		s.use(Paint.GOLD).ball(at + Vector3(0, 0, 0.025), Vector3.ONE * 0.028, Vector3.ZERO, 8)
	door(s, Vector3(0, 0.1, 0.19), 0.34)
	for x in [-0.38, 0.38]:
		window(s, Vector3(x, 0.42, 0.18), 0.1)
	s.use(Paint.WOOD_DARK).rod(Vector3(0.66, 0, 0.28), Vector3(0.66, 1.25, 0.28), 0.025, 0.02, 6)
	s.use(Paint.BLUE).box(Vector3(0.79, 1.08, 0.28), Vector3(0.24, 0.28, 0.015), Vector3.ZERO, 0.006)
	s.use(Paint.WOOD).rod(Vector3(-0.78, 0.3, 0.35), Vector3(-0.34, 0.3, 0.35), 0.018)
	for i in 3:
		var foot := Vector3(-0.72 + i * 0.16, 0, 0.38)
		s.use(Paint.WOOD_DARK).rod(foot, foot + Vector3(0, 0.6, -0.04), 0.014, 0.014, 5)
		s.use(Paint.METAL).rod(foot + Vector3(0, 0.58, -0.038), foot + Vector3(0, 0.7, -0.048), 0.032, 0.003, 5)


static func _watch_turret(s: Sculpt, foot: Vector3) -> void:
	s.use(Paint.STONE).lathe(foot, [Vector2(0.22, 0.0), Vector2(0.18, 0.2), Vector2(0.17, 0.92),
			Vector2(0.23, 0.97), Vector2(0.23, 1.04), Vector2(0.0, 1.04)], 10)
	for i in 6:
		var a := TAU * i / 6.0
		s.use(Paint.STONE_DARK).box(foot + Vector3(cos(a) * 0.2, 1.09, sin(a) * 0.2), Vector3(0.08, 0.09, 0.08),
				Vector3(0, -a, 0), 0.015)
	s.use(Paint.RED).lathe(foot + Vector3(0, 1.1, 0), [Vector2(0.17, 0.0), Vector2(0.07, 0.2), Vector2(0.0, 0.3)], 10)
	s.use(Paint.WINDOW, 1.0).ball(foot + Vector3(0, 0.66, 0.175), Vector3(0.035, 0.07, 0.02), Vector3.ZERO, 8)


## What stands in the river while a bridge is being built: its posts.
static func _bridge_start(s: Sculpt) -> void:
	for x in [-0.3, 0.3]:
		for z in [-0.6, 0.0, 0.6]:
			s.use(Paint.WOOD_DARK).rod(Vector3(x, -0.3, z), Vector3(x, 0.16, z), 0.06, 0.05, 7)
	s.use(Paint.WOOD_PALE).box(Vector3(0, 0.08, -0.55), Vector3(0.7, 0.06, 0.34), Vector3.ZERO, 0.02)


## A finished bridge in the planet's own measure: z runs from bank to bank.
static func _deck(s: Sculpt) -> void:
	for i in 11:
		var z := (i - 5) * 0.017
		var rise := 0.014 * (1.0 - pow(z / 0.093, 2.0))
		s.use(Paint.WOOD if i % 3 else Paint.WOOD_PALE).box(Vector3(0, rise - 0.004, z),
				Vector3(0.062, 0.006, 0.0158), Vector3.ZERO, 0.002)
	for side in [-1.0, 1.0]:
		for i in 5:
			var z := (i - 2) * 0.042
			var rise := 0.014 * (1.0 - pow(z / 0.093, 2.0))
			var foot := Vector3(side * 0.031, rise - 0.03, z)
			s.use(Paint.STONE_DARK).rod(foot, foot + Vector3(0, 0.052, 0), 0.0036, 0.003, 6)
			if i < 4:
				var next := 0.014 * (1.0 - pow((z + 0.042) / 0.093, 2.0))
				s.use(Paint.WOOD_DARK).rod(Vector3(side * 0.031, rise + 0.02, z),
						Vector3(side * 0.031, next + 0.02, z + 0.042), 0.0022, 0.0022, 5)
		s.use(Paint.WINDOW, 1.0).ball(Vector3(side * 0.031, 0.02, -0.086), Vector3.ONE * 0.0045, Vector3.ZERO, 7)


static func _outpost(s: Sculpt) -> void:
	s.use(Paint.STONE_DARK).lathe(Vector3.ZERO, [
		Vector2(0.5, 0.0), Vector2(0.46, 0.1), Vector2(0.38, 0.16)], 14)
	s.use(Paint.STONE).lathe(Vector3.ZERO, [
		Vector2(0.38, 0.12), Vector2(0.32, 0.5), Vector2(0.29, 0.95), Vector2(0.33, 1.05)], 14)
	for i in 11:
		var a := i * 2.4
		var h := 0.24 + i * 0.065
		var r := 0.36 - h * 0.07
		s.use(Paint.STONE_DARK.lerp(Paint.STONE, 0.35))
		s.box(Vector3(cos(a) * r, h, sin(a) * r), Vector3(0.05, 0.08, 0.15), Vector3(0, -a, 0), 0.02)
	s.use(Paint.WOOD).lathe(Vector3.ZERO, [
		Vector2(0.3, 1.02), Vector2(0.62, 1.06), Vector2(0.62, 1.12), Vector2(0.0, 1.12)], 14)
	for i in 7:
		var a := TAU * i / 7.0
		var foot := Vector3(cos(a) * 0.57, 1.12, sin(a) * 0.57)
		s.use(Paint.WOOD_DARK).rod(foot, foot + Vector3(0, 0.14, 0), 0.025)
		var b := TAU * (i + 1) / 7.0
		s.rod(foot + Vector3(0, 0.12, 0), Vector3(cos(b) * 0.57, 1.24, sin(b) * 0.57), 0.022)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var foot := Vector3(cos(a) * 0.24, 1.12, sin(a) * 0.24)
		s.use(Paint.WOOD_DARK).rod(foot, foot + Vector3(0, 0.36, 0), 0.035)
	Ways.lookout(s)
	s.use(Paint.GOLD).lathe(Vector3.ZERO, [
		Vector2(0.1, 1.74), Vector2(0.15, 1.78), Vector2(0.12, 1.83), Vector2(0.0, 1.8)], 12)
	door(s, Vector3(0, 0.06, 0.38), 0.32)
	window(s, Vector3(0, 0.75, 0.31), 0.1)
	for side in [-1.0, 1.0]:
		# Banners in Bob's colours beside the door.
		var turn := Vector3(-0.05, side * 0.75, 0)
		s.use(Paint.BLUE).box(Vector3(side * 0.24, 0.62, 0.25), Vector3(0.11, 0.3, 0.015), turn, 0.006)
		s.use(Paint.GOLD).ball(Vector3(side * 0.243, 0.64, 0.262), Vector3(0.028, 0.028, 0.012), Vector3.ZERO, 6)
	barrel(s, Vector3(0.5, 0, 0.4), 0.9)
	crate(s, Vector3(-0.55, 0, 0.38), 0.17, 0.4)
	crate(s, Vector3(-0.52, 0.17, 0.36), 0.12, 0.9)
	_solar(s, Vector3(0.68, 0, 0.0), 0.2, 0.9)
	s.use(Paint.CRYSTAL, 0.9).lathe(Vector3.ZERO, [Vector2(0.335, 0.9), Vector2(0.335, 0.94)], 14)
	fence(s, [Vector3(-0.72, 0, 0.1), Vector3(-0.62, 0, -0.45), Vector3(0, 0, -0.76), Vector3(0.62, 0, -0.45)])


## Heavy stones with crystals set into the two towers.
static func _wall(s: Sculpt) -> void:
	for i in 5:
		var x := -0.5 + i * 0.25
		s.use(Paint.STONE.darkened(0.08 * (i % 2)))
		s.box(Vector3(x, 0.17, 0.02 * (i % 2)), Vector3(0.25, 0.36, 0.34), Vector3(0, 0.06 * (i % 3 - 1), 0), 0.05)
		if i < 4:
			s.use(Paint.STONE.darkened(0.08 * ((i + 1) % 2)))
			s.box(Vector3(x + 0.125, 0.43, 0), Vector3(0.24, 0.2, 0.3), Vector3(0, -0.05 * (i % 3 - 1), 0), 0.05)
	for x in [-0.12, 0.12]:
		s.use(Paint.STONE).box(Vector3(x, 0.58, 0), Vector3(0.14, 0.14, 0.26), Vector3.ZERO, 0.04)
	for side in [-1.0, 1.0]:
		var at := Vector3(side * 0.45, 0, 0)
		s.use(Paint.STONE_DARK).lathe(at, [
			Vector2(0.27, 0.0), Vector2(0.22, 0.12), Vector2(0.2, 0.5), Vector2(0.26, 0.58), Vector2(0.26, 0.66),
			Vector2(0.0, 0.66)], 10)
		s.use(Paint.CRYSTAL, 0.75).rod(at + Vector3(0, 0.62, 0), at + Vector3(0, 0.92, 0), 0.09, 0.005, 5)
		s.use(Paint.LEAF).ball(at + Vector3(0.05, 0.03, 0.24), Vector3(0.12, 0.09, 0.08), Vector3.ZERO, 7)


static func part_mesh(name: String, way := "") -> ArrayMesh:
	var key := name + way
	if _meshes.has(key):
		return _meshes[key]
	var s := Sculpt.new()
	s.coat = Style.COATS.get(way, {})
	match name:
		"bridge_deck":
			_deck(s)
		"cloth":
			s.use(Paint.RED).box(Vector3(0.12, 0, 0), Vector3(0.22, 0.17, 0.016), Vector3.ZERO, 0.007)
			s.use(Paint.GOLD).ball(Vector3(0.11, 0, 0.0), Vector3(0.035, 0.035, 0.014), Vector3.ZERO, 8)
		"dish":
			s.use(Paint.METAL_DARK).rod(Vector3.ZERO, Vector3(0, 0.22, 0), 0.03)
			s.use(Paint.METAL).lathe(Vector3(0, 0.2, 0), [Vector2(0.0, 0.0), Vector2(0.12, 0.05), Vector2(0.17, 0.14)], 12)
			s.lathe(Vector3(0, 0.2, 0), [Vector2(0.17, 0.14), Vector2(0.11, 0.07), Vector2(0.0, 0.03)], 12)
			s.use(Paint.RED, 0.9).ball(Vector3(0, 0.4, 0), Vector3.ONE * 0.035, Vector3.ZERO, 8)
			s.use(Paint.METAL_DARK).rod(Vector3(0, 0.2, 0), Vector3(0, 0.38, 0), 0.012)
		"wheel", "lever", "crop":
			Farmstead.part(s, name)
		"cart", "winder", "bellows", "drill", "rotor", "core", "mail", "twin", "armour":
			Foundry.part(s, name)
		"axe":
			s.use(Paint.WOOD_PALE).rod(Vector3(0, -0.02, 0.32), Vector3.ZERO, 0.022)
			s.use(Paint.METAL).box(Vector3(0, -0.05, 0.02), Vector3(0.035, 0.17, 0.1), Vector3.ZERO, 0.015)
		"engine_ram":
			# A log with an iron head, slung on two pairs of wheels.
			s.use(Paint.WOOD_DARK).rod(Vector3(0, 0.22, -0.3), Vector3(0, 0.22, 0.3), 0.08, 0.08, 8)
			s.use(Paint.METAL).rod(Vector3(0, 0.22, 0.28), Vector3(0, 0.22, 0.42), 0.11, 0.04, 8)
			_wheels(s, 0.17, 0.2)
		"engine_catapult":
			# A frame on wheels with a throwing arm and a stone in its cup.
			s.use(Paint.WOOD).box(Vector3(0, 0.13, 0), Vector3(0.3, 0.07, 0.5), Vector3.ZERO, 0.02)
			s.use(Paint.WOOD_DARK).rod(Vector3(0, 0.15, 0.1), Vector3(0, 0.52, -0.22), 0.035, 0.028, 6)
			s.use(Paint.STONE_DARK).ball(Vector3(0, 0.57, -0.26), Vector3.ONE * 0.085, Vector3.ZERO, 8)
			_wheels(s, 0.18, 0.18)
		"vacant":
			# A round sign with a bar across: closed.
			s.use(Paint.RED, 0.35).ball(Vector3.ZERO, Vector3(0.21, 0.21, 0.04), Vector3.ZERO, 16)
			s.use(Color.WHITE, 0.6).box(Vector3(0, 0, 0.04), Vector3(0.25, 0.07, 0.02), Vector3.ZERO, 0.01)
			s.box(Vector3(0, 0, -0.04), Vector3(0.25, 0.07, 0.02), Vector3.ZERO, 0.01)
		"footing":
			# A round dry-stone wall that hangs one unit down from the floor.
			s.use(Paint.STONE).lathe(Vector3(0, -1.0, 0), [Vector2(0.66, 0.0), Vector2(0.58, 0.96), Vector2(0.54, 1.0),
					Vector2(0.0, 1.0)], 14)
		"spear":
			s.use(Paint.WOOD_DARK).rod(Vector3.ZERO, Vector3(0, 0.46, 0), 0.012, 0.012, 5)
			s.use(Paint.METAL).rod(Vector3(0, 0.45, 0), Vector3(0, 0.56, 0), 0.028, 0.002, 5)
		"slices":
			# Cut mushrooms on a string, hanging from the rail.
			for i in 4:
				var x := (i - 1.5) * 0.19
				s.use(Paint.METAL_DARK).rod(Vector3(x, 0.0, 0), Vector3(x, -0.07, 0), 0.006, 0.006, 4)
				s.use(Paint.CAPS[0]).ball(Vector3(x, -0.13, 0), Vector3(0.075, 0.075, 0.028), Vector3.ZERO, 10)
				s.use(Paint.STEM).ball(Vector3(x, -0.2, 0), Vector3(0.028, 0.06, 0.022), Vector3.ZERO, 8)
		"blade":
			s.use(Paint.METAL)
			for i in 14:
				var a := TAU * i / 14.0
				s.box(Vector3(0, sin(a) * 0.19, cos(a) * 0.19), Vector3(0.022, 0.09, 0.07), Vector3(-a + 0.4, 0, 0), 0.006)
			s.rod(Vector3(-0.012, 0, 0), Vector3(0.012, 0, 0), 0.2, 0.2, 18)
			s.use(Paint.RED).rod(Vector3(-0.03, 0, 0), Vector3(0.03, 0, 0), 0.05)
		"trunk":
			# A big dried mushroom on the saw bench, cap away from the blade.
			var lying := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
			s.inside(lying)
			Creatures.stalk(s, Vector3.ZERO, 0.48, 0.07)
			s.inside(Transform3D.IDENTITY)
		"crane":
			s.use(Paint.WOOD_DARK).rod(Vector3.ZERO, Vector3(0, 0.95, 0), 0.055, 0.045)
			s.use(Paint.WOOD).rod(Vector3(-0.12, 0.84, -0.12), Vector3(0.3, 1.02, 0.38), 0.045, 0.03)
			s.use(Paint.WOOD_DARK).rod(Vector3(0, 0.6, 0), Vector3(0.17, 0.95, 0.2), 0.025)
			s.use(Paint.WOOD_PALE).rod(Vector3(0.28, 1.0, 0.36), Vector3(0.28, 0.5, 0.36), 0.012)
			s.use(Paint.STONE).box(Vector3(0.28, 0.44, 0.36), Vector3(0.17, 0.14, 0.15), Vector3(0, 0.4, 0), 0.02)
		"crystal":
			s.use(Paint.CRYSTAL, 0.85).rod(Vector3.ZERO, Vector3(0, 0.22, 0), 0.12, 0.003, 6)
			s.rod(Vector3.ZERO, Vector3(0, -0.15, 0), 0.12, 0.003, 6)
			s.use(Color.WHITE, 1.0).ball(Vector3.ZERO, Vector3.ONE * 0.05, Vector3.ZERO, 8)
		"pennant":
			s.use(Paint.WOOD_DARK).rod(Vector3.ZERO, Vector3(0, 0.62, 0), 0.02)
			s.use(Paint.RED).box(Vector3(0.12, 0.53, 0), Vector3(0.22, 0.15, 0.015), Vector3.ZERO, 0.007)
			s.box(Vector3(0.27, 0.53, 0), Vector3(0.1, 0.08, 0.013), Vector3.ZERO, 0.006)
		"handcart":
			# Pushed from behind (-z), the load lies in the tray.
			s.use(Paint.WOOD).box(Vector3(0, 0.15, 0), Vector3(0.3, 0.05, 0.34), Vector3.ZERO, 0.015)
			for side in [-1.0, 1.0]:
				s.use(Paint.WOOD_PALE).box(Vector3(side * 0.14, 0.2, 0), Vector3(0.025, 0.07, 0.34), Vector3.ZERO, 0.008)
				s.use(Paint.WOOD_DARK).rod(Vector3(side * 0.16, 0.1, 0.04), Vector3(side * 0.2, 0.1, 0.04), 0.1, 0.1, 12)
				s.use(Paint.METAL).rod(Vector3(side * 0.2, 0.1, 0.04), Vector3(side * 0.212, 0.1, 0.04), 0.03, 0.03, 8)
				s.use(Paint.WOOD_PALE).rod(Vector3(side * 0.11, 0.17, -0.14), Vector3(side * 0.11, 0.29, -0.3), 0.016)
		"scaffold":
			for x in [-0.55, 0.55]:
				for z in [-0.5, 0.5]:
					s.use(Paint.WOOD_PALE).rod(Vector3(x, 0, z), Vector3(x, 1.0, z), 0.03)
				s.use(Paint.WOOD).rod(Vector3(x, 0.1, -0.5), Vector3(x, 0.85, 0.5), 0.02)
			for z in [-0.5, 0.5]:
				s.use(Paint.WOOD).box(Vector3(0, 0.62, z), Vector3(1.2, 0.035, 0.16), Vector3.ZERO, 0.012)
				s.use(Paint.WOOD_PALE).rod(Vector3(-0.55, 0.96, z), Vector3(0.55, 0.96, z), 0.022)
		"barrel":
			# Points along +z; Arsenal turns it to the other planet.
			s.use(Paint.METAL_DARK).ball(Vector3.ZERO, Vector3(0.24, 0.24, 0.26), Vector3.ZERO, 14)
			s.use(Paint.BLUE).rod(Vector3(0, 0, 0.1), Vector3(0, 0, 0.62), 0.2, 0.15, 14)
			s.use(Paint.GOLD).rod(Vector3(0, 0, 0.3), Vector3(0, 0, 0.36), 0.19, 0.185, 14)
			s.use(Paint.METAL).rod(Vector3(0, 0, 0.6), Vector3(0, 0, 0.72), 0.185, 0.2, 14)
			s.use(Paint.INK).rod(Vector3(0, 0, 0.7), Vector3(0, 0, 0.725), 0.13, 0.13, 12)
			for side in [-1.0, 1.0]:
				s.use(Paint.CRYSTAL, 0.8).rod(Vector3(side * 0.17, 0, 0.14), Vector3(side * 0.14, 0, 0.5), 0.03, 0.03, 6)
		"lander":
			_ship(s)
		"rubble":
			for i in 9:
				var a := i * 2.4
				var r := 0.12 + 0.05 * i
				s.use(Paint.STONE_DARK if i % 3 else Paint.WOOD_DARK)
				s.stone(Vector3(cos(a) * r, 0.05, sin(a) * r), Vector3(0.14, 0.12, 0.12) * (1.1 - i * 0.05), i + 20)
			s.use(Paint.WOOD_DARK).rod(Vector3(-0.3, 0.05, 0.1), Vector3(0.15, 0.32, -0.1), 0.035)
			s.rod(Vector3(0.3, 0.03, 0.25), Vector3(0.0, 0.2, 0.05), 0.03)
	_meshes[key] = s.done()
	return _meshes[key]
