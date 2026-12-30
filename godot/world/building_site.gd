class_name BuildingSite
extends RefCounted
## A house grows step by step: the ground is cleared and staked out, posts go
## up, rafters are set on them, and the walls and the roof fill the frame.

const PIECES := ["site_cleared", "site_posts", "site_rafters", "site_lumber"]
const CLEARED := 0.12  ## share of the work after which the posts go up
const FRAMED := 0.35  ## after which the rafters follow
const WALLS := 0.5  ## after which the walls fill the frame
const DONE := 0.9  ## the roof hides the frame
const PLAIN := ["bridge", "wall"]  ## have no frame of this kind
const TOWERS := ["outpost", "cannon", "mine", "pit"]  ## have no gable
const HALF := Vector2(0.44, 0.38)  ## the frame, half as wide and half as deep

static var _meshes := {}


## How high the house stands inside its frame, 0 before the walls go up.
static func revealed(type: String, progress: float, tall: float) -> float:
	if type in PLAIN:
		return tall * progress
	return tall * clampf((progress - WALLS) / (1.0 - WALLS), 0.0, 1.0)


## Puts the frame of a site into the crowd.
static func put(crowd: Crowd, type: String, at: Transform3D, progress: float) -> void:
	if type in PLAIN:
		crowd.put("scaffold", at)
		return
	crowd.put("site_cleared", at)
	if progress < 0.8:
		crowd.put("site_lumber", at * Transform3D(Basis.from_scale(Vector3(1.0, 1.0 - progress, 1.0)), Vector3.ZERO))
	if progress < CLEARED or progress >= DONE:
		return
	var high := 1.0 if type in TOWERS else 0.64
	var up := clampf((progress - CLEARED) / (FRAMED - CLEARED), 0.05, 1.0)
	crowd.put("site_posts", at * Transform3D(Basis.from_scale(Vector3(1.0, high * up, 1.0)), Vector3.ZERO))
	if progress >= FRAMED and type not in TOWERS:
		var set_up := clampf((progress - FRAMED) / (WALLS - FRAMED), 0.05, 1.0)
		var roof := Basis.from_scale(Vector3(1.0, set_up, 1.0))
		crowd.put("site_rafters", at * Transform3D(roof, Vector3(0, high, 0)))


static func mesh(name: String) -> ArrayMesh:
	if not _meshes.has(name):
		var s := Sculpt.new()
		match name:
			"site_cleared":
				_cleared(s)
			"site_posts":
				_posts(s)
			"site_rafters":
				_rafters(s)
			"site_lumber":
				_lumber(s)
		_meshes[name] = s.done()
	return _meshes[name]


## Trodden earth, stakes with a rope round them, what was dug out and the
## stumps of the mushrooms that stood here.
static func _cleared(s: Sculpt) -> void:
	var earth := Color(0.55, 0.4, 0.28)
	s.use(earth).lathe(Vector3(0, 0.005, 0), [Vector2(0.62, 0.0), Vector2(0.56, 0.035), Vector2(0.0, 0.04)], 18)
	var corners := [Vector3(-0.6, 0, -0.52), Vector3(0.6, 0, -0.52), Vector3(0.6, 0, 0.52), Vector3(-0.6, 0, 0.52)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		s.use(Paint.WOOD_DARK).rod(a, a + Vector3(0, 0.2, 0), 0.025, 0.018, 5)
		s.use(Paint.RED).ball(a + Vector3(0, 0.21, 0), Vector3.ONE * 0.028, Vector3.ZERO, 6)
		s.use(Paint.WOOD_PALE).rod(a + Vector3(0, 0.15, 0), b + Vector3(0, 0.15, 0), 0.007, 0.007, 4)
	for heap in [Vector3(0.62, 0, 0.2), Vector3(-0.3, 0, -0.62)]:
		s.use(earth).lathe(heap, [Vector2(0.17, 0.0), Vector2(0.1, 0.1), Vector2(0.0, 0.14)], 9)
		s.use(Paint.STONE_DARK).stone(heap + Vector3(0.1, 0.05, 0.1), Vector3(0.07, 0.06, 0.06), 31)
	for spot in [Vector3(-0.64, 0, 0.18), Vector3(0.26, 0, -0.64)]:
		s.use(Paint.STEM).rod(spot, spot + Vector3(0, 0.11, 0), 0.075, 0.062, 9)
		s.use(Paint.WOOD_PALE).rod(spot + Vector3(0, 0.11, 0), spot + Vector3(0, 0.115, 0), 0.062, 0.05, 9)
	# A shovel stuck in the biggest heap.
	s.use(Paint.WOOD).rod(Vector3(0.62, 0.1, 0.2), Vector3(0.74, 0.42, 0.14), 0.016)
	s.use(Paint.METAL_DARK).box(Vector3(0.61, 0.09, 0.205), Vector3(0.1, 0.13, 0.025), Vector3(0, 0.4, -0.36), 0.01)


## One unit high: corner and middle posts on their stones.
static func _posts(s: Sculpt) -> void:
	for x in [-HALF.x, 0.0, HALF.x]:
		for z in [-HALF.y, HALF.y]:
			s.use(Paint.STONE).box(Vector3(x, 0.05, z), Vector3(0.13, 0.1, 0.13), Vector3.ZERO, 0.025)
			s.use(Paint.WOOD).box(Vector3(x, 0.5, z), Vector3(0.07, 1.0, 0.07), Vector3.ZERO, 0.014)
	for x in [-HALF.x, HALF.x]:
		s.use(Paint.WOOD_DARK).rod(Vector3(x, 0.08, -HALF.y), Vector3(x, 0.92, HALF.y), 0.022)
		s.use(Paint.WOOD_PALE).box(Vector3(x, 0.1, 0), Vector3(0.06, 0.08, HALF.y * 2.0), Vector3.ZERO, 0.012)
	s.use(Paint.WOOD_PALE).box(Vector3(0, 0.1, -HALF.y), Vector3(HALF.x * 2.0, 0.08, 0.06), Vector3.ZERO, 0.012)


## Stands on the posts: the ring of beams, three pairs of rafters and the ridge.
static func _rafters(s: Sculpt) -> void:
	const RISE := 0.42
	for z in [-HALF.y, HALF.y]:
		s.use(Paint.WOOD_PALE).box(Vector3(0, 0, z), Vector3(HALF.x * 2.2, 0.07, 0.075), Vector3.ZERO, 0.014)
	for x in [-HALF.x, 0.0, HALF.x]:
		s.use(Paint.WOOD).box(Vector3(x, 0.02, 0), Vector3(0.055, 0.055, HALF.y * 2.0), Vector3.ZERO, 0.012)
		s.use(Paint.WOOD_DARK).rod(Vector3(x, 0.03, 0), Vector3(x, RISE, 0), 0.02)
		for side in [-1.0, 1.0]:
			s.use(Paint.WOOD_PALE).rod(Vector3(x, -0.02, side * (HALF.y + 0.1)), Vector3(x, RISE, 0), 0.03)
	s.use(Paint.WOOD).rod(Vector3(-HALF.x * 1.15, RISE, 0), Vector3(HALF.x * 1.15, RISE, 0), 0.034)


## Timber and tiles waiting beside the site.
static func _lumber(s: Sculpt) -> void:
	for i in 6:
		@warning_ignore("integer_division")
		var row := i / 3
		var y := 0.045 + row * 0.075
		var x := -0.7 + (i % 3) * 0.085 + row * 0.04
		s.use(Paint.WOOD_PALE if i % 2 == 0 else Paint.WOOD)
		s.box(Vector3(x, y, -0.22), Vector3(0.07, 0.07, 0.56), Vector3.ZERO, 0.012)
	for i in 4:
		s.use(Paint.ROOF).box(Vector3(-0.66, 0.02 + i * 0.035, 0.34), Vector3(0.2, 0.028, 0.16),
				Vector3(0, 0.2 * (i % 2), 0), 0.008)
