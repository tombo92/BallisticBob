class_name StageArt
extends RefCounted
## What a building grows with each age, added on top of its body: stage 2, 3
## and 4, each in the style chosen for that building. The mesh of a stage holds
## everything up to it. Same frame as Houses. What moves (saws, wheels, arms,
## lights) is not part of that mesh but placed every frame by moving(), and
## puffs() says where steam, sparks and drops come out.

const GLASS := Color(0.6, 0.92, 0.95)
const BEAM := Color(1.0, 0.45, 0.85)
const GLOW := Color(1.0, 0.72, 0.3)
const CYAN := Color(0.5, 0.92, 1.0)

## The houses that have stages to show.
const TYPES := ["woodcutter", "dryer", "sawmill", "quarry", "well", "farm", "mine", "smelter", "outpost", "pit",
		"enricher", "reactor", "hunter"]

static var _meshes := {}
static var _parts := {}


## `way` paints it as the rest of the house is painted, see Style.COATS.
static func mesh(type: String, stage: int, way := "") -> ArrayMesh:
	var key := "%s%d%s" % [type, stage, way]
	if not _meshes.has(key):
		var s := Sculpt.new()
		s.coat = Style.COATS.get(way, {})
		_grow(s, type, stage)
		_meshes[key] = s.done()
	return _meshes[key]


static func _grow(s: Sculpt, type: String, n: int) -> void:
	match type:
		"woodcutter":
			_mushroom_house(s, n)
		"dryer":
			_kiln(s, n)
		"sawmill":
			_band_mill(s, n)
		"quarry":
			_cutter_beams(s, n)
		"well":
			_pump_works(s, n)
		"farm":
			_glass_houses(s, n)
		"mine":
			_digger(s, n)
		"smelter":
			_arc_furnace(s, n)
		"outpost":
			_shield_mast(s, n)
		"pit":
			_robot_arms(s, n)
		"enricher":
			_pipe_maze(s, n)
		"reactor":
			_cooling(s, n)
		"hunter":
			_lookout(s, n)
		"house":
			_neighbours(s, n)


## Every stage adds a smaller mushroom home beside the first.
static func _neighbours(s: Sculpt, n: int) -> void:
	var caps := [Color(0.3, 0.72, 0.8), Color(0.82, 0.42, 0.78), Color(0.95, 0.7, 0.25)]
	var spots := [Vector3(0.66, 0, 0.3), Vector3(-0.74, 0, 0.34), Vector3(0.5, 0, -0.66)]
	for i in n - 1:
		Houses._cottage(s, spots[i], 0.55, caps[i])


## The house turns into a giant mushroom.
static func _mushroom_house(s: Sculpt, n: int) -> void:
	var wide: float = [0.5, 0.68, 0.86][n - 2]
	var top: float = [1.5, 1.62, 1.76][n - 2]
	s.use(Paint.PLASTER).rod(Vector3(-0.05, 0.7, -0.1), Vector3(-0.05, top, -0.1), 0.22 + n * 0.02, 0.15, 10)
	s.use(Paint.RED).lathe(Vector3(-0.05, top, -0.1), [Vector2(wide * 0.3, -0.06), Vector2(wide, 0.0),
			Vector2(wide * 0.82, wide * 0.3), Vector2(wide * 0.4, wide * 0.5), Vector2(0.0, wide * 0.56)], 16)
	for i in 3 + n:
		var a := TAU * i / (3.0 + n)
		s.use(Color.WHITE, 0.2).ball(Vector3(-0.05 + cos(a) * wide * 0.7, top + wide * 0.34, -0.1 + sin(a) * wide * 0.7),
				Vector3(0.1, 0.05, 0.1) * wide, Vector3.ZERO, 8)
	if n >= 3:
		for side in [-1.0, 1.0]:
			var foot := Vector3(side * 0.82, 0, -0.45)
			s.use(Paint.PLASTER).rod(foot, foot + Vector3(0, 0.42, 0), 0.08, 0.06, 8)
			s.use(Paint.RED).lathe(foot + Vector3(0, 0.4, 0), [Vector2(0.27, 0.0), Vector2(0.18, 0.14),
					Vector2(0.0, 0.19)], 12)
	# Gills under the cap, a round window in the stem.
	for i in 14:
		var a := TAU * i / 14.0
		var out := Vector3(cos(a), 0, sin(a))
		s.use(Paint.PLASTER.darkened(0.12)).rod(Vector3(-0.05, top - 0.07, -0.1) + out * 0.18,
				Vector3(-0.05, top - 0.02, -0.1) + out * wide * 0.82, 0.012, 0.008, 4)
	for i in n - 1:
		var turn: float = [0.0, -0.8, 0.8][i]
		s.use(Paint.WINDOW, 1.0).ball(Vector3(-0.05 + sin(turn) * 0.2, top - 0.24, -0.1 + cos(turn) * 0.2),
				Vector3(0.065, 0.075, 0.035), Vector3(0, turn, 0), 8)


## Brick kilns with chimneys, at last a belt that feeds them.
static func _kiln(s: Sculpt, n: int) -> void:
	for i in n - 1:
		var x: float = [0.66, -0.66, 0.0][i]
		var z: float = [-0.3, -0.3, -0.72][i]
		var big := 1.0 + 0.12 * i
		s.use(Paint.RED.darkened(0.2)).lathe(Vector3(x, 0, z), [Vector2(0.3, 0.0) * big, Vector2(0.27, 0.3) * big,
				Vector2(0.14, 0.48) * big, Vector2(0.0, 0.52) * big], 12)
		s.use(Paint.STONE_DARK).rod(Vector3(x, 0.4, z), Vector3(x, 0.9 + 0.14 * i, z), 0.09, 0.07, 8)
		s.use(Paint.STONE).lathe(Vector3(x, 0, z), [Vector2(0.33, 0.0) * big, Vector2(0.32, 0.07) * big], 12)
		s.use(Paint.INK).box(Vector3(x, 0.15, z + 0.28 * big), Vector3(0.22, 0.2, 0.05), Vector3.ZERO, 0.06)
		s.use(GLOW, 1.0).box(Vector3(x, 0.14, z + 0.29 * big), Vector3(0.16, 0.14, 0.05), Vector3.ZERO, 0.04)
		s.use(Paint.METAL).rod(Vector3(x, 0.86 + 0.14 * i, z), Vector3(x, 0.92 + 0.14 * i, z), 0.1, 0.1, 8)
	if n == 4:
		s.use(Paint.METAL_DARK).box(Vector3(0, 0.1, 0.78), Vector3(1.4, 0.07, 0.2), Vector3.ZERO, 0.02)
		for x in [-0.7, 0.7]:
			s.use(Paint.METAL).rod(Vector3(x, 0.1, 0.68), Vector3(x, 0.1, 0.88), 0.075, 0.075, 10)


## A belt under more and more saw blades.
static func _band_mill(s: Sculpt, n: int) -> void:
	var long: float = [1.5, 1.8, 2.1][n - 2]
	s.use(Paint.METAL_DARK).box(Vector3(0, 0.14, 0.72), Vector3(long, 0.08, 0.24), Vector3.ZERO, 0.02)
	for side in [-1.0, 1.0]:
		s.use(Paint.METAL).rod(Vector3(side * long / 2.0, 0.14, 0.6), Vector3(side * long / 2.0, 0.14, 0.84), 0.07, 0.07, 10)
	for i in n - 1:
		var x := -0.45 + i * 0.45
		s.use(Paint.METAL_DARK).rod(Vector3(x, 0.14, 0.6), Vector3(x, 0.46, 0.6), 0.025, 0.025, 5)
		s.rod(Vector3(x, 0.46, 0.6), Vector3(x, 0.46, 0.72), 0.03, 0.03, 6)
		s.use(Paint.RED).box(Vector3(x, 0.66, 0.66), Vector3(0.3, 0.07, 0.14), Vector3.ZERO, 0.03)
	if n >= 3:
		s.use(Paint.STONE_DARK).rod(Vector3(-0.72, 0, -0.55), Vector3(-0.72, 1.3, -0.55), 0.11, 0.08, 8)
	if n == 4:
		for x in [-1.0, 1.0]:
			s.use(Paint.WOOD).rod(Vector3(x, 0, 0.72), Vector3(x, 0.95, 0.72), 0.04, 0.035, 6)
			# An open gantry with lamps over the belt, so the mill stays in sight.
		s.use(Paint.WOOD_DARK).rod(Vector3(-1.0, 0.93, 0.72), Vector3(1.0, 0.93, 0.72), 0.035, 0.035, 6)
		for x in [-0.55, 0.0, 0.55]:
			s.use(Paint.METAL_DARK).rod(Vector3(x, 0.93, 0.72), Vector3(x, 0.84, 0.72), 0.01, 0.01, 4)
			s.use(Paint.WINDOW, 1.0).ball(Vector3(x, 0.81, 0.72), Vector3(0.05, 0.045, 0.05), Vector3.ZERO, 8)


## Masts whose beams cut the rock, in the end under a ring of light.
static func _cutter_beams(s: Sculpt, n: int) -> void:
	for i in n - 1:
		var foot: Vector3 = MASTS[i]
		var tip := foot + Vector3(0, 1.0 + 0.1 * i, 0)
		s.use(Paint.STONE_DARK).lathe(foot, [Vector2(0.13, 0.0), Vector2(0.1, 0.12), Vector2(0.0, 0.14)], 8)
		s.use(Paint.METAL).rod(foot, tip, 0.05, 0.035, 6)
		for k in 3:
			var at := foot.lerp(tip, 0.35 + k * 0.2)
			s.use(Paint.METAL_DARK).lathe(at, [Vector2(0.07, 0.0), Vector2(0.07, 0.035)], 8)


## Pipes and flywheels, then a tank high above.
static func _pump_works(s: Sculpt, n: int) -> void:
	s.use(Paint.METAL).rod(Vector3(-0.8, 0.12, 0.5), Vector3(0.8, 0.12, 0.5), 0.06, 0.06, 8)
	for x in [-0.5, 0.0, 0.5]:
		s.use(Paint.METAL_DARK).rod(Vector3(x - 0.02, 0.12, 0.5), Vector3(x + 0.02, 0.12, 0.5), 0.085, 0.085, 8)
	for i in n - 1:
		var at: Vector3 = WHEELS[i]
		for side in [-1.0, 1.0]:
			s.use(Paint.METAL_DARK).rod(at + Vector3(side * 0.16, -0.38, -0.06), at + Vector3(0, 0, -0.06), 0.03, 0.025, 6)
		s.rod(at + Vector3(0, 0, -0.07), at + Vector3(0, 0, 0.05), 0.04, 0.04, 8)
	if n >= 3:
		s.use(Paint.METAL).rod(Vector3(0.6, 0.12, -0.5), Vector3(0.6, 1.0, -0.5), 0.05, 0.05, 8)
		s.use(Color.WHITE, 0.3).ball(Vector3(0.6, 1.04, -0.44), Vector3(0.08, 0.08, 0.04), Vector3.ZERO, 10)
		s.use(Paint.RED).rod(Vector3(0.6, 1.04, -0.41), Vector3(0.64, 1.08, -0.41), 0.01, 0.01, 4)
	if n == 4:
		for x in [-0.72, -0.4]:
			s.use(Paint.WOOD_DARK).rod(Vector3(x, 0, -0.55), Vector3(x, 1.2, -0.55), 0.035, 0.03, 6)
		s.use(Paint.WOOD_DARK).rod(Vector3(-0.72, 0.2, -0.55), Vector3(-0.4, 1.0, -0.55), 0.018)
		s.use(Paint.METAL).rod(Vector3(-0.56, 1.2, -0.55), Vector3(-0.56, 1.7, -0.55), 0.32, 0.32, 14)
		s.use(CYAN, 0.6).rod(Vector3(-0.56, 1.38, -0.55), Vector3(-0.56, 1.5, -0.55), 0.335, 0.335, 14)
		s.use(Paint.BLUE).lathe(Vector3(-0.56, 1.7, -0.55), [Vector2(0.34, 0.0), Vector2(0.0, 0.18)], 14)


## Glass houses with lamps.
static func _glass_houses(s: Sculpt, n: int) -> void:
	Houses._dome(s, Vector3(0.66, 0, -0.45), 0.4, GLASS)
	if n >= 3:
		Houses._dome(s, Vector3(0.02, 0, -0.82), 0.4, GLASS)
	if n == 4:
		Houses._dome(s, Vector3(-0.9, 0, 0.12), 0.32, Color(1.0, 0.75, 0.9))
		Houses._solar(s, Vector3(0.95, 0, 0.05), -0.4, 0.8)
		s.use(Paint.METAL_DARK).rod(Vector3(-0.8, 0, 0.45), Vector3(-0.8, 0.9, 0.45), 0.025, 0.02, 5)
		s.use(Paint.METAL).lathe(Vector3(-0.8, 0.96, 0.45), [Vector2(0.15, 0.0), Vector2(0.0, 0.09)], 10)
	for i in n - 1:
		var at := Vector3(-0.62 + i * 0.3, 0, 0.82)
		s.use(Paint.METAL).rod(at, at + Vector3(0, 0.16, 0), 0.014, 0.014, 5)
		s.use(Paint.BLUE).ball(at + Vector3(0, 0.18, 0), Vector3(0.04, 0.025, 0.04), Vector3.ZERO, 8)


## A bucket wheel on tracks.
static func _digger(s: Sculpt, n: int) -> void:
	var r: float = [0.34, 0.46, 0.6][n - 2]
	var hub := Vector3(0.92, r + 0.14, 0.5)
	s.use(Paint.METAL_DARK).box(Vector3(0.82, 0.09, -0.1), Vector3(0.34, 0.16, 0.8), Vector3.ZERO, 0.06)
	s.use(Paint.GOLD).box(Vector3(0.82, 0.36, -0.28), Vector3(0.36, 0.3 + 0.08 * n, 0.4), Vector3.ZERO, 0.06)
	s.use(Paint.WINDOW, 1.0).box(Vector3(0.82, 0.46, -0.07), Vector3(0.2, 0.13, 0.03), Vector3.ZERO, 0.02)
	for z in [-0.42, -0.1, 0.22]:
		s.use(Paint.METAL).rod(Vector3(0.62, 0.09, z), Vector3(1.02, 0.09, z), 0.085, 0.085, 10)
	s.use(Paint.GOLD.darkened(0.15)).rod(Vector3(0.82, 0.42, -0.2), hub, 0.06, 0.04, 6)
	if n == 4:
		s.use(Paint.METAL_DARK).box(Vector3(-0.2, 0.12, 0.8), Vector3(1.5, 0.06, 0.18), Vector3.ZERO, 0.02)
		s.use(GLOW, 1.0).ball(Vector3(0.82, 0.98, -0.28), Vector3.ONE * 0.07, Vector3.ZERO, 8)


## A glass dome full of lightning between two pylons.
static func _arc_furnace(s: Sculpt, n: int) -> void:
	var r: float = [0.3, 0.42, 0.54][n - 2]
	var at := Vector3(-0.74, 0, 0.42)
	Houses._dome(s, at, r, CYAN)
	s.use(Paint.METAL_DARK).rod(at + Vector3(0, r * 0.1, 0), Vector3(-0.2, 0.12, 0.3), 0.05, 0.05, 8)
	if n >= 3:
		var high: float = 1.25 if n == 3 else 1.6
		for x in [-0.82, 0.82]:
			s.use(Paint.METAL_DARK).rod(Vector3(x, 0, 0.0), Vector3(x, high, 0.0), 0.05, 0.025, 6)
			for k in 3:
				s.use(Paint.PLASTER).lathe(Vector3(x, high - 0.3 + k * 0.09, 0.0), [Vector2(0.075, 0.0), Vector2(0.04, 0.03)], 8)
			s.use(CYAN, 1.0).ball(Vector3(x, high + 0.04, 0.0), Vector3.ONE * 0.09, Vector3.ZERO, 10)


## Masts with a light, then the ring of a shield round the watch.
static func _shield_mast(s: Sculpt, n: int) -> void:
	for i in n - 1:
		var x: float = [0.66, -0.66, 0.0][i]
		var z: float = [-0.2, -0.2, -0.72][i]
		s.use(Paint.METAL).rod(Vector3(x, 0, z), Vector3(x, 1.5 + 0.2 * i, z), 0.04, 0.02, 6)
		s.use(CYAN, 1.0).ball(Vector3(x, 1.55 + 0.2 * i, z), Vector3.ONE * 0.09, Vector3.ZERO, 10)
	for i in n - 1:
		var x: float = [0.66, -0.66, 0.0][i]
		var z: float = [-0.2, -0.2, -0.72][i]
		s.use(Paint.STONE).lathe(Vector3(x, 0, z), [Vector2(0.12, 0.0), Vector2(0.08, 0.14), Vector2(0.0, 0.15)], 8)
		s.use(Paint.BLUE).box(Vector3(x + 0.1, 1.2 + 0.2 * i, z), Vector3(0.18, 0.12, 0.012), Vector3.ZERO, 0.004)


## Arms that fetch the ore, so nobody has to go in.
static func _robot_arms(s: Sculpt, n: int) -> void:
	for i in n - 1:
		var foot: Vector3 = ARMS[i]
		s.use(Paint.METAL_DARK).lathe(foot, [Vector2(0.17, 0.0), Vector2(0.13, 0.12), Vector2(0.0, 0.14)], 10)
		s.use(Paint.GOLD).lathe(foot + Vector3(0, 0.02, 0), [Vector2(0.175, 0.0), Vector2(0.165, 0.035)], 10)


## A tangle of glowing pipes and flasks.
static func _pipe_maze(s: Sculpt, n: int) -> void:
	var green := Color(0.5, 1.0, 0.55)
	for i in n - 1:
		var x: float = [0.76, -0.76, 0.0][i]
		var z: float = [-0.2, -0.2, -0.8][i]
		var high := 0.7 + 0.2 * i
		s.use(green, 0.6).rod(Vector3(x, 0, z), Vector3(x, high, z), 0.17, 0.17, 12)
		s.use(Paint.METAL).ball(Vector3(x, high, z), Vector3(0.18, 0.1, 0.18), Vector3.ZERO, 10)
		s.rod(Vector3(x, high, z), Vector3(x, high + 0.3, z), 0.04, 0.04, 6)
		s.rod(Vector3(x, high + 0.3, z), Vector3(0, high + 0.3, -0.3), 0.04, 0.04, 6)
	for i in n - 1:
		var x: float = [0.76, -0.76, 0.0][i]
		var z: float = [-0.2, -0.2, -0.8][i]
		for h in [0.12, 0.5]:
			s.use(Paint.METAL_DARK).lathe(Vector3(x, h, z), [Vector2(0.185, 0.0), Vector2(0.185, 0.04)], 12)
	if n == 4:
		s.use(Paint.METAL).rod(Vector3(0, 1.2, -0.3), Vector3(0, 1.42, -0.3), 0.04, 0.09, 8)


## White cooling towers.
static func _cooling(s: Sculpt, n: int) -> void:
	for i in n - 1:
		var at: Vector3 = [Vector3(0.78, 0, -0.4), Vector3(-0.78, 0, -0.4), Vector3(0.0, 0, -0.9)][i]
		var high := 0.9 + 0.18 * i
		s.use(Paint.PLASTER).lathe(at, [Vector2(0.3, 0.0), Vector2(0.19, high * 0.65), Vector2(0.23, high),
				Vector2(0.19, high), Vector2(0.15, high * 0.65)], 14)
		s.use(CYAN, 0.5).lathe(at, [Vector2(0.21, high * 0.62), Vector2(0.205, high * 0.7)], 14)


## A bigger camp: more racks, a lookout, at last a horned mast.
static func _lookout(s: Sculpt, n: int) -> void:
	for x in [-0.95, -0.45]:
		s.use(Paint.WOOD).rod(Vector3(x, 0, 0.7), Vector3(x, 0.45, 0.7), 0.025, 0.02, 6)
	s.use(Paint.WOOD_PALE).rod(Vector3(-0.98, 0.42, 0.7), Vector3(-0.42, 0.42, 0.7), 0.016)
	if n >= 3:
		for x in [0.62, 0.92]:
			for z in [-0.6, -0.3]:
				s.use(Paint.WOOD_DARK).rod(Vector3(x, 0, z), Vector3(x, 0.95, z), 0.028, 0.024, 6)
		s.use(Paint.WOOD).box(Vector3(0.77, 0.97, -0.45), Vector3(0.46, 0.06, 0.46), Vector3.ZERO, 0.02)
		s.use(Paint.RED).lathe(Vector3(0.77, 1.3, -0.45), [Vector2(0.34, 0.0), Vector2(0.0, 0.24)], 8)
	if n == 4:
		s.use(Paint.WOOD_DARK).rod(Vector3(-0.85, 0, -0.55), Vector3(-0.85, 1.5, -0.55), 0.04, 0.03, 6)
		for side in [-1.0, 1.0]:
			s.use(Paint.PLASTER).rod(Vector3(-0.85, 1.4, -0.55), Vector3(-0.85 + side * 0.3, 1.66, -0.55), 0.04, 0.005, 6)
		s.use(Paint.WOOD_PALE).rod(Vector3(-0.9, 1.25, -0.55), Vector3(-0.8, 1.25, -0.55), 0.07, 0.07, 8)


# --- What moves -----------------------------------------------------------------

const MASTS := [Vector3(0.82, 0, 0.4), Vector3(-0.82, 0, 0.45), Vector3(0.1, 0, -0.85)]
const WHEELS := [Vector3(0.82, 0.38, 0.45), Vector3(-0.86, 0.38, 0.4), Vector3(0.0, 0.38, -0.82)]
const ARMS := [Vector3(0.82, 0, 0.3), Vector3(-0.82, 0, 0.3), Vector3(0.05, 0, -0.85)]
const PIECES := ["disc", "stalk", "slice", "flywheel", "bucket", "spark_pink", "spark_cyan", "spark_green",
		"spark_gold", "beam", "arc", "ring", "halo_dots", "upper", "fore", "lantern", "pelt"]


static func part(name: String) -> ArrayMesh:
	if not _parts.has(name):
		var s := Sculpt.new()
		_piece(s, name)
		_parts[name] = s.done()
	return _parts[name]


static func _piece(s: Sculpt, name: String) -> void:
	var glow := {"spark_pink": BEAM, "spark_cyan": CYAN, "spark_green": Color(0.5, 1.0, 0.55), "spark_gold": GLOW}
	if glow.has(name):
		s.use(glow[name], 1.0).ball(Vector3.ZERO, Vector3.ONE, Vector3.ZERO, 10)
		return
	match name:
		"disc":
			# A toothed saw blade, facing front.
			s.use(Paint.METAL).rod(Vector3(0, 0, -0.012), Vector3(0, 0, 0.012), 0.17, 0.17, 16)
			for i in 12:
				var a := TAU * i / 12.0
				s.box(Vector3(cos(a), sin(a), 0) * 0.18, Vector3(0.06, 0.035, 0.02), Vector3(0, 0, a + 0.5), 0.005)
			s.use(Paint.METAL_DARK).box(Vector3.ZERO, Vector3(0.2, 0.03, 0.035), Vector3.ZERO, 0.008)
			s.use(Paint.RED).rod(Vector3(0, 0, -0.03), Vector3(0, 0, 0.03), 0.04)
		"stalk":
			# A dried mushroom stalk on its way through the saws.
			Creatures.stalk(s, Vector3(0, 0, 0), 0.22, 0.04)
		"slice":
			s.use(Paint.CAPS[0].darkened(0.2)).ball(Vector3.ZERO, Vector3(0.085, 0.035, 0.085), Vector3.ZERO, 10)
			s.use(Paint.STEM.darkened(0.15)).ball(Vector3(0, 0.025, 0), Vector3(0.045, 0.02, 0.045), Vector3.ZERO, 8)
		"flywheel":
			for k in 14:
				var a := TAU * k / 14.0
				var b := TAU * (k + 1) / 14.0
				s.use(Paint.BLUE).rod(Vector3(cos(a), sin(a), 0) * 0.3, Vector3(cos(b), sin(b), 0) * 0.3, 0.035, 0.035, 5)
			for k in 4:
				var a := TAU * k / 4.0
				s.use(Paint.METAL).rod(Vector3.ZERO, Vector3(cos(a), sin(a), 0) * 0.3, 0.02, 0.02, 4)
		"bucket":
			# The wheel of the digger, one unit across.
			for k in 8:
				var a := TAU * k / 8.0
				var b := TAU * (k + 1) / 8.0
				var rim := Vector3(cos(a), sin(a), 0)
				s.use(Paint.METAL).rod(Vector3.ZERO, rim, 0.045, 0.045, 4)
				s.rod(rim * 0.86, Vector3(cos(b), sin(b), 0) * 0.86, 0.06, 0.06, 4)
				s.use(Paint.METAL_DARK).box(rim, Vector3(0.3, 0.24, 0.26), Vector3(0, 0, a), 0.06)
			s.use(Paint.GOLD).rod(Vector3(0, 0, -0.12), Vector3(0, 0, 0.12), 0.18, 0.18, 10)
		"beam":
			s.use(BEAM, 1.0).rod(Vector3.ZERO, Vector3(0, 1, 0), 0.02, 0.012, 5)
		"arc":
			# A jagged stroke from one pylon to the other.
			var from := Vector3(-0.82, 0, 0)
			for i in 8:
				var to := Vector3(-0.82 + 1.64 * (i + 1) / 8.0, (0.15 if i % 2 == 0 else -0.05) * float(i < 7), 0)
				s.use(CYAN, 1.0).rod(from, to, 0.02, 0.02, 4)
				from = to
		"ring":
			for i in 24:
				var a := TAU * i / 24.0
				var b := TAU * (i + 1) / 24.0
				if i % 6 != 5:
					s.use(CYAN, 0.9).rod(Vector3(cos(a), 0, sin(a)) * 0.82, Vector3(cos(b), 0, sin(b)) * 0.82, 0.024, 0.024, 4)
		"halo_dots":
			for i in 16:
				var a := TAU * i / 16.0
				s.use(CYAN, 1.0).ball(Vector3(cos(a) * 0.55, 0, sin(a) * 0.55), Vector3.ONE * (0.065 if i % 4 == 0 else 0.042),
						Vector3.ZERO, 6)
		"upper":
			# Half of a robot arm, one unit long, with its joint at the far end.
			s.use(Paint.PLASTER).rod(Vector3.ZERO, Vector3(0, 1, 0), 0.06, 0.048, 8)
			s.use(Paint.BLUE).rod(Vector3(0, 0.96, 0), Vector3(0, 1.06, 0), 0.08, 0.08, 10)
		"fore":
			s.use(Paint.PLASTER).rod(Vector3.ZERO, Vector3(0, 1, 0), 0.045, 0.028, 8)
			s.use(Paint.METAL_DARK).rod(Vector3(0, 1, 0), Vector3(0.06, 1.12, 0), 0.014, 0.006, 4)
			s.rod(Vector3(0, 1, 0), Vector3(-0.06, 1.12, 0), 0.014, 0.006, 4)
		"lantern":
			s.use(Paint.METAL_DARK).rod(Vector3.ZERO, Vector3(0, -0.09, 0), 0.006, 0.006, 4)
			s.use(GLOW, 1.0).ball(Vector3(0, -0.15, 0), Vector3(0.06, 0.08, 0.06), Vector3.ZERO, 8)
			s.use(Paint.WOOD_DARK).ball(Vector3(0, -0.075, 0), Vector3(0.05, 0.018, 0.05), Vector3.ZERO, 8)
		"pelt":
			# A striped skin hung up to dry.
			s.use(Color(0.3, 0.72, 0.7)).box(Vector3(0, -0.11, 0), Vector3(0.12, 0.2, 0.016), Vector3.ZERO, 0.05)
			for y in [-0.07, -0.14]:
				s.use(Color(0.55, 0.3, 0.62)).box(Vector3(0, y, 0), Vector3(0.122, 0.025, 0.02), Vector3.ZERO, 0.006)


static func _put(out: Array, name: String, at: Vector3, size := 1.0, basis := Basis.IDENTITY) -> void:
	out.append([name, Transform3D(basis.scaled_local(Vector3.ONE * size), at)])


## A part of length `from`..`to`, for rods that are one unit long along y.
static func _span(out: Array, name: String, from: Vector3, to: Vector3, wide := 1.0) -> void:
	var way := to - from
	var turn := Basis(Quaternion(Vector3.UP, way.normalized()))
	out.append([name, Transform3D(turn.scaled_local(Vector3(wide, way.length(), wide)), from)])


## What of stage `n` moves, at `t` seconds: [[part, transform]]. `run` is how
## far the work has gone on since the start, so it stands still while idle.
static func moving(type: String, n: int, t: float, run: float) -> Array:
	var out := []
	var beat := 1.0 + sin(t * 4.0) * 0.18
	match type:
		"woodcutter":
			var wide: float = [0.5, 0.68, 0.86][n - 2]
			var top: float = [1.5, 1.62, 1.76][n - 2]
			for i in (n - 1) * 2:
				var a := TAU * i / ((n - 1) * 2.0) + 0.5
				var hang := Vector3(-0.05 + cos(a) * wide * 0.86, top - 0.01, -0.1 + sin(a) * wide * 0.86)
				_put(out, "lantern", hang, 1.0, Basis(Vector3.BACK, sin(t * 1.8 + i * 1.3) * 0.22))
		"dryer":
			for i in n - 1:
				var door: Vector3 = [Vector3(0.66, 0.13, 0.04), Vector3(-0.66, 0.13, 0.07), Vector3(0.0, 0.13, -0.3)][i]
				_put(out, "spark_gold", door, 0.035 * (1.0 + sin(t * 9.0 + i * 2.0) * 0.3))
			if n == 4:
				for i in 5:
					var x := fposmod(i * 0.28 + run * 0.25, 1.4) - 0.7
					_put(out, "slice", Vector3(x, 0.16, 0.78))
		"sawmill":
			var long: float = [1.5, 1.8, 2.1][n - 2]
			for i in int(long / 0.42):
				var x := fposmod(i * 0.42 + run * 0.3, long) - long / 2.0
				_put(out, "stalk", Vector3(x, 0.19, 0.72))
			for i in n - 1:
				_put(out, "disc", Vector3(-0.45 + i * 0.45, 0.46, 0.73), 1.0, Basis(Vector3.BACK, -run * (7.0 + i)))
		"quarry":
			var heart := Vector3(0.1, 0.42, 0.1)
			for i in n - 1:
				var tip: Vector3 = MASTS[i] + Vector3(0, 1.0 + 0.1 * i, 0)
				_put(out, "spark_pink", tip, 0.1 * (1.0 + sin(t * 5.0 + i * 2.1) * 0.2))
				_span(out, "beam", tip, heart, 0.7 + 0.5 * absf(sin(t * 11.0 + i)))
			_put(out, "spark_pink", heart, 0.07 * beat)
			if n == 4:
				_put(out, "halo_dots", Vector3(0, 1.48 + sin(t * 1.5) * 0.05, 0), 1.0, Basis(Vector3.UP, t * 0.8))
		"well":
			for i in n - 1:
				_put(out, "flywheel", WHEELS[i], 1.0, Basis(Vector3.BACK, run * (2.4 if i % 2 == 0 else -2.4)))
		"farm":
			if n == 4:
				_put(out, "spark_pink", Vector3(-0.8, 0.91, 0.45), 0.075 * beat)
		"mine":
			var r: float = [0.34, 0.46, 0.6][n - 2]
			_put(out, "bucket", Vector3(0.92, r + 0.14, 0.5), r, Basis(Vector3.BACK, -run * 1.6))
		"smelter":
			var r: float = [0.3, 0.42, 0.54][n - 2]
			var jitter := Vector3(sin(t * 23.0), sin(t * 31.0), sin(t * 17.0)) * r * 0.06
			_put(out, "spark_cyan", Vector3(-0.74, r * 0.62, 0.42 + r * 0.55) + jitter, r * 0.3 * beat)
			# The arc jumps across now and then.
			if n == 4 and fposmod(t * 1.3, 1.0) < 0.55:
				_put(out, "arc", Vector3(0, 1.6, 0), 1.0, Basis(Vector3.RIGHT, PI if fposmod(t * 14.0, 2.0) < 1.0 else 0.0))
		"outpost":
			for i in n - 1:
				var x: float = [0.66, -0.66, 0.0][i]
				var z: float = [-0.2, -0.2, -0.72][i]
				_put(out, "spark_cyan", Vector3(x, 1.55 + 0.2 * i, z), 0.09 * (1.0 + sin(t * 3.0 + i * 2.1) * 0.2))
			if n == 4:
				_put(out, "ring", Vector3(0, 1.0 + sin(t * 1.3) * 0.07, 0), 1.0, Basis(Vector3.UP, t * 0.9))
		"pit":
			for i in n - 1:
				var foot: Vector3 = ARMS[i]
				var reach := 0.5 + 0.5 * sin(run * 1.7 + i * 2.1)
				var elbow := foot * (0.86 - reach * 0.16) + Vector3(0, 0.9 + 0.12 * i + reach * 0.12, 0)
				var hand := foot * (0.18 + reach * 0.32) + Vector3(0, 0.52 + reach * 0.3, 0)
				_span(out, "upper", foot + Vector3(0, 0.1, 0), elbow)
				_span(out, "fore", elbow, hand)
				_put(out, "spark_green", hand + (hand - elbow).normalized() * 0.09, 0.045)
		"enricher":
			for i in n - 1:
				var x: float = [0.76, -0.76, 0.0][i]
				var z: float = [-0.2, -0.2, -0.8][i]
				var high := 0.7 + 0.2 * i
				for k in 3:
					var up := fposmod(run * 0.5 + k * 0.33 + i * 0.2, 1.0)
					_put(out, "spark_green", Vector3(x + sin(t * 3.0 + k * 2.0) * 0.06, up * high, z + 0.17), 0.028)
			if n == 4:
				_put(out, "spark_green", Vector3(0, 1.55, -0.3), 0.14 * beat)
		"hunter":
			for x in [-0.82, -0.6]:
				_put(out, "pelt", Vector3(x, 0.43, 0.7), 1.0, Basis(Vector3.RIGHT, sin(t * 2.2 + x * 9.0) * 0.18))
			if n == 4:
				_put(out, "spark_gold", Vector3(-0.85, 1.55, -0.55), 0.085 * beat)
	return out


## Where something comes out of stage `n`: [[kind, position]], kind "smoke",
## "steam", "spark" or "drop".
static func puffs(type: String, n: int) -> Array:
	var out := []
	match type:
		"woodcutter":
			out.append(["spore", Vector3(-0.05, [1.55, 1.7, 1.95][n - 2], -0.1)])
		"dryer":
			for i in n - 1:
				out.append(["smoke", [Vector3(0.66, 0.95, -0.3), Vector3(-0.66, 1.1, -0.3), Vector3(0.0, 1.25, -0.72)][i]])
		"sawmill":
			for i in n - 1:
				out.append(["spark", Vector3(-0.45 + i * 0.45, 0.3, 0.76)])
			if n >= 3:
				out.append(["smoke", Vector3(-0.72, 1.36, -0.55)])
		"quarry":
			out.append(["spark", Vector3(0.1, 0.42, 0.1)])
		"well":
			for i in n - 1:
				out.append(["drop", WHEELS[i] + Vector3(0, -0.25, 0.05)])
		"farm":
			for i in n - 1:
				out.append(["drop", Vector3(-0.62 + i * 0.3, 0.2, 0.82)])
		"mine":
			out.append(["spark", Vector3(0.92, 0.18, 0.55)])
		"smelter":
			out.append(["spark", Vector3(-0.74, 0.35, 0.6)])
		"reactor":
			for i in n - 1:
				var at: Vector3 = [Vector3(0.78, 0, -0.4), Vector3(-0.78, 0, -0.4), Vector3(0.0, 0, -0.9)][i]
				out.append(["steam", at + Vector3(0, 0.95 + 0.18 * i, 0)])
	return out
