class_name Homestead
extends RefCounted
## What makes a village look lived in: crates, fences, woodpiles and tables
## behind the houses, a palisade behind the military ones, stones and logs
## round the fires.

const PIECES := ["home_crates", "home_fence", "home_woodpile", "home_table", "home_palisade"]
const BARE := ["capsule", "bridge", "wall", "farm", "cannon", "shipyard"]  ## get nothing
const GUARDED := ["outpost", "barracks"]  ## get the palisade

static var _meshes := {}


## What stands round a house, the same for this house every time.
static func around(type: String, id: int) -> Array:
	if type in BARE:
		return []
	if type in GUARDED:
		return ["home_palisade", "home_crates"] if id % 2 == 0 else ["home_palisade"]
	var sets := [["home_crates", "home_fence"], ["home_woodpile"], ["home_table", "home_fence"],
			["home_fence", "home_woodpile"]]
	return sets[id % sets.size()]


static func put(crowd: Crowd, b: Dictionary, at: Transform3D) -> void:
	for piece: String in around(b["type"], b["id"]):
		crowd.put(piece, at)


## The door looks towards +z, so all of this stands at the sides and behind.
static func mesh(name: String) -> ArrayMesh:
	if not _meshes.has(name):
		var s := Sculpt.new()
		match name:
			"home_crates":
				_crates(s)
			"home_fence":
				_fence(s)
			"home_woodpile":
				_woodpile(s)
			"home_table":
				_table(s)
			"home_palisade":
				_palisade(s)
			"fire_ring":
				_fire_ring(s)
		_meshes[name] = s.done()
	return _meshes[name]


static func _crates(s: Sculpt) -> void:
	Houses.crate(s, Vector3(-0.78, 0, -0.16), 0.16, 0.3)
	Houses.crate(s, Vector3(-0.74, 0, -0.34), 0.13, -0.5)
	Houses.crate(s, Vector3(-0.76, 0.16, -0.18), 0.11, 0.9)
	Houses.barrel(s, Vector3(-0.66, 0, -0.5))
	s.use(Paint.WOOD_PALE).ball(Vector3(-0.62, 0.05, 0.04), Vector3(0.07, 0.06, 0.07), Vector3.ZERO, 8)


static func _fence(s: Sculpt) -> void:
	Houses.fence(s, [Vector3(0.82, 0, 0.1), Vector3(0.74, 0, -0.42), Vector3(0.36, 0, -0.76),
			Vector3(-0.14, 0, -0.82)])
	Houses.lantern(s, Vector3(0.84, 0, 0.22))


static func _woodpile(s: Sculpt) -> void:
	Houses.pile(s, Vector3(0.1, 0, -0.72), 0.46)
	s.use(Paint.STEM).rod(Vector3(0.52, 0, -0.62), Vector3(0.52, 0.09, -0.62), 0.085, 0.075, 9)
	s.use(Paint.WOOD_DARK).rod(Vector3(0.5, 0.09, -0.62), Vector3(0.62, 0.26, -0.58), 0.016)
	s.use(Paint.METAL_DARK).box(Vector3(0.5, 0.11, -0.62), Vector3(0.09, 0.06, 0.02), Vector3(0, 0.3, 0.6), 0.006)


static func _table(s: Sculpt) -> void:
	var at := Vector3(-0.3, 0, -0.78)
	s.use(Paint.WOOD_PALE).box(at + Vector3(0, 0.16, 0), Vector3(0.36, 0.03, 0.2), Vector3.ZERO, 0.01)
	for x in [-0.14, 0.14]:
		s.use(Paint.WOOD_DARK).rod(at + Vector3(x, 0, 0), at + Vector3(x, 0.15, 0), 0.02)
	for z in [-0.17, 0.17]:
		s.use(Paint.WOOD).box(at + Vector3(0, 0.08, z), Vector3(0.36, 0.025, 0.07), Vector3.ZERO, 0.008)
	s.use(Paint.ROOF).ball(at + Vector3(-0.08, 0.2, 0), Vector3(0.05, 0.025, 0.05), Vector3.ZERO, 8)
	s.use(Paint.WOOD).rod(at + Vector3(0.09, 0.17, 0.03), at + Vector3(0.09, 0.24, 0.03), 0.026, 0.03, 8)


## Sharpened trunks in an arc behind the house, with two shields on them.
static func _palisade(s: Sculpt) -> void:
	for i in 17:
		var a := lerpf(PI * 1.14, PI * 1.86, i / 16.0)
		var foot := Vector3(cos(a) * 0.86, 0, sin(a) * 0.86)
		var high := 0.34 + 0.05 * (i % 3)
		s.use(Paint.WOOD if i % 2 == 0 else Paint.WOOD_DARK)
		s.rod(foot, foot + Vector3(0, high, 0), 0.052, 0.046, 7)
		s.use(Paint.WOOD_PALE).rod(foot + Vector3(0, high, 0), foot + Vector3(0, high + 0.09, 0), 0.046, 0.002, 7)
	for a in [PI * 1.3, PI * 1.7]:
		var spot := Vector3(cos(a) * 0.93, 0.24, sin(a) * 0.93)
		s.use(Paint.BLUE).ball(spot, Vector3(0.085, 0.1, 0.035), Vector3(0, PI / 2.0 - a, 0), 10)
		s.use(Paint.GOLD).ball(spot * Vector3(1.035, 1.0, 1.035), Vector3.ONE * 0.026, Vector3.ZERO, 8)


## Stones in a ring, logs leaning into the fire and two to sit on.
static func _fire_ring(s: Sculpt) -> void:
	for i in 9:
		var a := TAU * i / 9.0
		s.use(Paint.STONE if i % 2 == 0 else Paint.STONE_DARK)
		s.stone(Vector3(cos(a) * 0.19, 0.035, sin(a) * 0.19), Vector3(0.065, 0.05, 0.06), i + 3)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		s.use(Paint.WOOD_DARK).rod(Vector3(cos(a) * 0.16, 0.02, sin(a) * 0.16), Vector3(0, 0.15, 0), 0.032)
	for side in [-1.0, 1.0]:
		s.use(Paint.WOOD).rod(Vector3(side * 0.42, 0.06, -0.2), Vector3(side * 0.42, 0.06, 0.2), 0.06, 0.06, 9)
