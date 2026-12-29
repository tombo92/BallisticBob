class_name StageArt
extends RefCounted
## What a building grows with each age, added on top of its body: stage 2, 3
## and 4, each in the style chosen for that building. The mesh of a stage holds
## everything up to it. Same frame as Houses.

const GLASS := Color(0.6, 0.92, 0.95)
const BEAM := Color(1.0, 0.45, 0.85)
const GLOW := Color(1.0, 0.72, 0.3)
const CYAN := Color(0.5, 0.92, 1.0)

## The houses that have stages to show.
const TYPES := ["woodcutter", "dryer", "sawmill", "quarry", "well", "farm", "mine", "smelter", "outpost", "pit",
		"enricher", "reactor", "hunter"]

static var _meshes := {}


static func mesh(type: String, stage: int) -> ArrayMesh:
	var key := "%s%d" % [type, stage]
	if not _meshes.has(key):
		var s := Sculpt.new()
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


## The house turns into a giant mushroom.
static func _mushroom_house(s: Sculpt, n: int) -> void:
	var wide: float = [0.55, 0.78, 1.02][n - 2]
	var top: float = [1.05, 1.18, 1.34][n - 2]
	s.use(Paint.PLASTER).rod(Vector3(-0.05, 0.7, -0.1), Vector3(-0.05, top, -0.1), 0.2 + n * 0.03, 0.16, 10)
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
	if n == 4:
		for i in 6:
			var a := TAU * i / 6.0
			var hang := Vector3(-0.05 + cos(a) * wide * 0.85, top - 0.12, -0.1 + sin(a) * wide * 0.85)
			s.use(GLOW, 1.0).ball(hang, Vector3(0.055, 0.075, 0.055), Vector3.ZERO, 8)


## Brick kilns with chimneys, at last a belt that feeds them.
static func _kiln(s: Sculpt, n: int) -> void:
	for i in n - 1:
		var x: float = [0.66, -0.66, 0.0][i]
		var z: float = [-0.3, -0.3, -0.72][i]
		var big := 1.0 + 0.12 * i
		s.use(Paint.RED.darkened(0.2)).lathe(Vector3(x, 0, z), [Vector2(0.3, 0.0) * big, Vector2(0.27, 0.3) * big,
				Vector2(0.14, 0.48) * big, Vector2(0.0, 0.52) * big], 12)
		s.use(Paint.STONE_DARK).rod(Vector3(x, 0.4, z), Vector3(x, 0.9 + 0.14 * i, z), 0.09, 0.07, 8)
		s.use(GLOW, 1.0).box(Vector3(x, 0.14, z + 0.29 * big), Vector3(0.18, 0.16, 0.05), Vector3.ZERO, 0.04)
	if n == 4:
		s.use(Paint.METAL_DARK).box(Vector3(0, 0.1, 0.78), Vector3(1.4, 0.07, 0.2), Vector3.ZERO, 0.02)
		for i in 5:
			s.use(Paint.RED).ball(Vector3(-0.56 + i * 0.28, 0.19, 0.78), Vector3(0.08, 0.05, 0.08), Vector3.ZERO, 8)


## A belt under more and more saw blades.
static func _band_mill(s: Sculpt, n: int) -> void:
	var long: float = [1.5, 1.8, 2.1][n - 2]
	s.use(Paint.METAL_DARK).box(Vector3(0, 0.14, 0.72), Vector3(long, 0.08, 0.24), Vector3.ZERO, 0.02)
	for i in int(long / 0.3):
		s.use(Paint.WOOD_PALE).box(Vector3(-long / 2.0 + 0.2 + i * 0.3, 0.21, 0.72), Vector3(0.2, 0.05, 0.14),
				Vector3.ZERO, 0.01)
	for i in n - 1:
		var x := -0.45 + i * 0.45
		s.use(Paint.METAL).rod(Vector3(x, 0.46, 0.68), Vector3(x, 0.46, 0.74), 0.19, 0.19, 14)
		s.use(Paint.METAL_DARK).rod(Vector3(x, 0.46, 0.6), Vector3(x, 0.46, 0.78), 0.04, 0.04, 8)
		s.rod(Vector3(x, 0.14, 0.6), Vector3(x, 0.46, 0.6), 0.025, 0.025, 5)
	if n >= 3:
		s.use(Paint.STONE_DARK).rod(Vector3(-0.72, 0, -0.55), Vector3(-0.72, 1.3, -0.55), 0.11, 0.08, 8)
	if n == 4:
		for x in [-1.0, 1.0]:
			s.use(Paint.WOOD).rod(Vector3(x, 0, 0.72), Vector3(x, 0.95, 0.72), 0.04, 0.035, 6)
		s.use(Paint.BLUE).box(Vector3(0, 0.98, 0.72), Vector3(2.15, 0.07, 0.42), Vector3.ZERO, 0.02)


## Masts whose beams cut the rock, in the end under a ring of light.
static func _cutter_beams(s: Sculpt, n: int) -> void:
	var heart := Vector3(0.1, 0.42, 0.1)
	for i in n - 1:
		var foot: Vector3 = [Vector3(0.82, 0, 0.4), Vector3(-0.82, 0, 0.45), Vector3(0.1, 0, -0.85)][i]
		var tip := foot + Vector3(0, 1.0 + 0.1 * i, 0)
		s.use(Paint.METAL).rod(foot, tip, 0.05, 0.035, 6)
		s.use(BEAM, 0.9).ball(tip, Vector3.ONE * 0.1, Vector3.ZERO, 10)
		s.rod(tip, heart, 0.016, 0.012, 4)
	if n == 4:
		for i in 16:
			var a := TAU * i / 16.0
			s.use(CYAN, 1.0).ball(Vector3(cos(a) * 0.55, 1.45, sin(a) * 0.55), Vector3.ONE * 0.05, Vector3.ZERO, 6)


## Pipes and flywheels, then a tank high above.
static func _pump_works(s: Sculpt, n: int) -> void:
	s.use(Paint.METAL).rod(Vector3(-0.8, 0.12, 0.5), Vector3(0.8, 0.12, 0.5), 0.06, 0.06, 8)
	for i in n - 1:
		var x: float = [0.82, -0.86, 0.0][i]
		var z: float = [0.45, 0.4, -0.82][i]
		for k in 12:
			var a := TAU * k / 12.0
			var b := TAU * (k + 1) / 12.0
			s.use(Paint.BLUE).rod(Vector3(x + cos(a) * 0.3, 0.38 + sin(a) * 0.3, z),
					Vector3(x + cos(b) * 0.3, 0.38 + sin(b) * 0.3, z), 0.035, 0.035, 5)
			if k % 3 == 0:
				s.use(Paint.METAL).rod(Vector3(x, 0.38, z), Vector3(x + cos(a) * 0.3, 0.38 + sin(a) * 0.3, z), 0.018, 0.018, 4)
		s.use(Paint.METAL_DARK).rod(Vector3(x, 0, z), Vector3(x, 0.34, z), 0.035, 0.035, 6)
	if n >= 3:
		s.use(Paint.METAL).rod(Vector3(0.6, 0.12, -0.5), Vector3(0.6, 1.0, -0.5), 0.05, 0.05, 8)
	if n == 4:
		for x in [-0.72, -0.4]:
			s.use(Paint.WOOD_DARK).rod(Vector3(x, 0, -0.55), Vector3(x, 1.2, -0.55), 0.035, 0.03, 6)
		s.use(Paint.METAL).rod(Vector3(-0.56, 1.2, -0.55), Vector3(-0.56, 1.7, -0.55), 0.32, 0.32, 14)
		s.use(CYAN, 0.6).rod(Vector3(-0.56, 1.38, -0.55), Vector3(-0.56, 1.5, -0.55), 0.335, 0.335, 14)


## Glass houses with lamps.
static func _glass_houses(s: Sculpt, n: int) -> void:
	Houses._dome(s, Vector3(0.62, 0, -0.45), 0.42, GLASS)
	if n >= 3:
		Houses._dome(s, Vector3(-0.66, 0, -0.5), 0.5, GLASS)
	if n == 4:
		Houses._dome(s, Vector3(0.05, 0.02, -0.7), 0.66, Color(1.0, 0.75, 0.9))
		Houses._solar(s, Vector3(0.85, 0, 0.45), -0.4, 0.8)
		s.use(Paint.METAL_DARK).rod(Vector3(-0.8, 0, 0.45), Vector3(-0.8, 0.9, 0.45), 0.025, 0.02, 5)
		s.use(BEAM, 1.0).ball(Vector3(-0.8, 0.94, 0.45), Vector3.ONE * 0.09, Vector3.ZERO, 10)


## A bucket wheel on tracks.
static func _digger(s: Sculpt, n: int) -> void:
	var r: float = [0.34, 0.46, 0.6][n - 2]
	var hub := Vector3(0.92, r + 0.14, 0.5)
	s.use(Paint.METAL_DARK).box(Vector3(0.82, 0.09, -0.1), Vector3(0.34, 0.16, 0.8), Vector3.ZERO, 0.06)
	s.use(Paint.GOLD).box(Vector3(0.82, 0.36, -0.28), Vector3(0.36, 0.3 + 0.08 * n, 0.4), Vector3.ZERO, 0.06)
	for k in 8:
		var a := TAU * k / 8.0
		var rim := hub + Vector3(cos(a), sin(a), 0) * r
		s.use(Paint.METAL).rod(hub, rim, 0.022, 0.022, 4)
		s.use(Paint.METAL_DARK).box(rim, Vector3(0.14, 0.12, 0.12), Vector3(0, 0, a), 0.03)
	if n == 4:
		s.use(Paint.METAL_DARK).box(Vector3(-0.2, 0.12, 0.8), Vector3(1.5, 0.06, 0.18), Vector3.ZERO, 0.02)
		s.use(GLOW, 1.0).ball(Vector3(0.82, 0.98, -0.28), Vector3.ONE * 0.07, Vector3.ZERO, 8)


## A glass dome full of lightning between two pylons.
static func _arc_furnace(s: Sculpt, n: int) -> void:
	var r: float = [0.3, 0.42, 0.54][n - 2]
	var at := Vector3(-0.74, 0, 0.42)
	Houses._dome(s, at, r, CYAN)
	s.use(CYAN, 1.0).ball(at + Vector3(0, r * 0.62, r * 0.55), Vector3.ONE * r * 0.32, Vector3.ZERO, 10)
	if n >= 3:
		var high: float = 1.25 if n == 3 else 1.6
		for x in [-0.82, 0.82]:
			s.use(Paint.METAL_DARK).rod(Vector3(x, 0, 0.0), Vector3(x, high, 0.0), 0.05, 0.025, 6)
			s.use(CYAN, 1.0).ball(Vector3(x, high + 0.04, 0.0), Vector3.ONE * 0.09, Vector3.ZERO, 10)
		if n == 4:
			var from := Vector3(-0.82, high, 0.0)
			for i in 8:
				var to := Vector3(-0.82 + 1.64 * (i + 1) / 8.0, high + (0.14 if i % 2 == 0 else -0.04) * float(i < 7), 0.0)
				s.use(CYAN, 1.0).rod(from, to, 0.018, 0.018, 4)
				from = to


## Masts with a light, then the ring of a shield round the watch.
static func _shield_mast(s: Sculpt, n: int) -> void:
	for i in n - 1:
		var x: float = [0.66, -0.66, 0.0][i]
		var z: float = [-0.2, -0.2, -0.72][i]
		s.use(Paint.METAL).rod(Vector3(x, 0, z), Vector3(x, 1.5 + 0.2 * i, z), 0.04, 0.02, 6)
		s.use(CYAN, 1.0).ball(Vector3(x, 1.55 + 0.2 * i, z), Vector3.ONE * 0.09, Vector3.ZERO, 10)
	if n == 4:
		for i in 24:
			var a := TAU * i / 24.0
			var b := TAU * (i + 1) / 24.0
			s.use(CYAN, 0.9).rod(Vector3(cos(a), 0, sin(a)) * 0.82 + Vector3(0, 1.0, 0),
					Vector3(cos(b), 0, sin(b)) * 0.82 + Vector3(0, 1.0, 0), 0.022, 0.022, 4)


## Arms that fetch the ore, so nobody has to go in.
static func _robot_arms(s: Sculpt, n: int) -> void:
	for i in n - 1:
		var foot: Vector3 = [Vector3(0.82, 0, 0.3), Vector3(-0.82, 0, 0.3), Vector3(0.05, 0, -0.85)][i]
		var elbow := foot * 0.8 + Vector3(0, 0.95 + 0.12 * i, 0)
		var hand := foot * 0.28 + Vector3(0, 0.66, 0)
		s.use(Paint.METAL_DARK).lathe(foot, [Vector2(0.17, 0.0), Vector2(0.13, 0.12), Vector2(0.0, 0.14)], 10)
		s.use(Paint.PLASTER).rod(foot + Vector3(0, 0.1, 0), elbow, 0.055, 0.045, 8)
		s.rod(elbow, hand, 0.045, 0.03, 8)
		s.use(Paint.BLUE).ball(elbow, Vector3.ONE * 0.08, Vector3.ZERO, 10)
		s.use(Color(0.5, 1.0, 0.45), 1.0).ball(hand, Vector3.ONE * 0.06, Vector3.ZERO, 8)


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
	if n == 4:
		s.use(green, 1.0).ball(Vector3(0, 1.55, -0.3), Vector3.ONE * 0.14, Vector3.ZERO, 12)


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
		s.use(GLOW, 1.0).ball(Vector3(-0.85, 1.52, -0.55), Vector3.ONE * 0.08, Vector3.ZERO, 8)
