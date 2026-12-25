class_name Blast
extends Node3D
## Explosions, trails and debris for the opening film: billows that burn and
## turn to smoke, sparks drawn as streaks, tumbling scraps that smoke
## themselves. Heavier than Effects, which has to serve a whole battle.

const MOST := 520
const HOT := Color(1.0, 0.72, 0.35)

var lines: Array = []  ## [head, along, wide, color] of shots, drawn once by the next update()

var ground := 1.003  ## how far from the planet's middle falling things come to rest

var _crowd := Crowd.new()
var _bits: Array[Dictionary] = []


func _init(reach: float) -> void:
	_crowd.reach = reach
	add_child(_crowd)
	var quad := QuadMesh.new()
	# Drawn in this order: smoke first, light on top of it.
	for look in [["steam", Color(0.86, 0.88, 0.95)], ["dirt", Color(0.72, 0.58, 0.42)], ["fire", Color(0.27, 0.24, 0.29)]]:
		var m := ShaderMaterial.new()
		m.shader = preload("res://world/fire.gdshader")
		m.set_shader_parameter("base", look[1])
		m.render_priority = 1  # over the paths and patches on the ground
		_crowd.add_kind(look[0], quad, m, true, false)
	_crowd.add_kind("glow", quad, Materials.shaded("halo"), true, false)
	_crowd.add_kind("wave", quad, Materials.shaded("wave"), true, false)
	_crowd.add_kind("streak", quad, Materials.shaded("streak"), true, false)
	for name in ["scrap", "scrap_long"]:
		_crowd.add_kind(name, Rocket.mesh(name), Materials.shaded("solid"), true, false)
	var clod := Sculpt.new()
	clod.use(Color.WHITE).stone(Vector3.ZERO, Vector3.ONE, 5)
	_crowd.add_kind("clod", clod.done(), Materials.shaded("solid"), true, false)


func clear() -> void:
	_bits.clear()


## `spec` may set: v (speed), to (size at the end), life, heat, dense, drag,
## pull (towards the planet), color, wait, smoke (leaves a trail).
func add(kind: String, at: Vector3, size: float, spec: Dictionary) -> void:
	if _bits.size() >= MOST:
		return
	_bits.append({
		"kind": kind, "at": at, "v": spec.get("v", Vector3.ZERO), "from": size, "to": spec.get("to", size),
		"life": spec.get("life", 1.0), "age": -float(spec.get("wait", 0.0)), "heat": spec.get("heat", 0.0),
		"dense": spec.get("dense", 1.0), "drag": spec.get("drag", 0.0), "pull": spec.get("pull", 0.0),
		"color": spec.get("color", Color.WHITE), "smoke": spec.get("smoke", 0.0), "own": randf(), "puff": 0.0,
	})


static func any() -> Vector3:
	return Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()


## The whole thing: flash, ball of fire, shock wave, sparks and scraps.
## `drift` is what it keeps of the speed of whatever blew up.
func explode(at: Vector3, size: float, drift := Vector3.ZERO, scraps := 0) -> void:
	add("glow", at, size * 3.0, {"to": size * 7.0, "life": 0.22, "color": Color(1.0, 0.95, 0.85), "v": drift})
	add("glow", at, size * 4.0, {"to": size * 2.4, "life": 0.9, "color": Color(1.0, 0.45, 0.16, 0.75), "v": drift})
	add("wave", at, size * 0.8, {"to": size * 9.0, "life": 0.4, "color": Color(1.0, 0.8, 0.6, 0.3), "v": drift})
	for i in 16:
		var out := any()
		var far := randf_range(0.2, 1.0)
		add("fire", at + out * size * 0.25 * far, size * randf_range(0.5, 0.8), {
			"v": drift + out * size * 3.4 * far, "to": size * randf_range(1.3, 2.1), "drag": 2.6,
			"life": randf_range(0.8, 1.7), "heat": randf_range(0.85, 1.25), "wait": randf_range(0.0, 0.1)})
	sparks(at, 26, size * 9.0, size * 0.05, drift)
	for i in scraps:
		var out := any()
		add("scrap" if i % 2 else "scrap_long", at + out * size * 0.3, size * randf_range(0.12, 0.34), {
			"v": drift + out * size * randf_range(1.8, 4.2), "life": randf_range(1.6, 2.8),
			"smoke": 1.0 if i % 3 != 2 else 0.0})


func sparks(at: Vector3, count: int, speed: float, wide: float, drift := Vector3.ZERO, pull := 0.0,
	color := HOT) -> void:
	for _i in count:
		add("streak", at, wide * randf_range(0.6, 1.4), {
			"v": drift + any() * speed * randf_range(0.25, 1.0), "life": randf_range(0.3, 0.95), "drag": 1.6,
			"pull": pull, "color": color})


## Smoke along a stretch of flight, one billow every `gap`.
func trail(from: Vector3, to: Vector3, size: float, heat: float, gap: float, life := 1.2, kind := "fire") -> void:
	var count := mini(8, int(ceilf(from.distance_to(to) / gap)))
	for i in count:
		add(kind, from.lerp(to, (i + randf()) / count) + any() * size * 0.18, size * randf_range(0.5, 0.75), {
			"to": size * randf_range(1.5, 2.3), "life": life * randf_range(0.75, 1.25), "heat": heat * randf_range(0.7, 1.2),
			"v": any() * size * 0.35, "dense": 0.9})


func update(delta: float, eye: Vector3) -> void:
	_crowd.begin()
	var left: Array[Dictionary] = []
	var clouds: Array[Dictionary] = []
	for b in _bits:
		b["age"] += delta
		if b["age"] >= b["life"]:
			continue
		left.append(b)
		if b["age"] < 0.0:
			continue
		_move(b, delta)
		if b["heat"] > 0.0 or b["kind"] in ["steam", "dirt", "fire"]:
			clouds.append(b)
		else:
			_draw(b, eye)
	_bits = left
	for line in lines:
		_streak(line[0], line[1], line[2], line[3], eye)
	lines.clear()
	# Far ones first, or a near cloud would be cut out by one behind it.
	for b in clouds:
		b["far"] = eye.distance_squared_to(b["at"])
	clouds.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["far"] > b["far"])
	for b in clouds:
		var k: float = b["age"] / b["life"]
		var size: float = lerpf(b["from"], b["to"], 1.0 - pow(1.0 - k, 2.2))
		var state := Color(k, b["own"], b["heat"], b["dense"])
		_crowd.put(b["kind"], Transform3D(Basis.from_scale(Vector3.ONE * size), b["at"]), state)
	_crowd.finish()


func _move(b: Dictionary, delta: float) -> void:
	b["v"] *= maxf(0.0, 1.0 - b["drag"] * delta)
	if b["pull"] > 0.0:
		b["v"] -= (b["at"] as Vector3).normalized() * b["pull"] * delta
	b["at"] += b["v"] * delta
	if b["pull"] > 0.0 and (b["at"] as Vector3).length() < ground:
		var up := (b["at"] as Vector3).normalized()
		b["at"] = up * ground
		b["v"] = (b["v"] as Vector3).bounce(up) * 0.35
	if b["smoke"] > 0.0:
		b["puff"] -= delta
		if b["puff"] <= 0.0:
			b["puff"] = 0.045
			var k: float = 1.0 - b["age"] / b["life"]
			add("fire", b["at"], b["from"] * 0.7, {"to": b["from"] * 2.0, "life": 0.6, "heat": k * 0.8, "dense": 0.75 * k})


func _draw(b: Dictionary, eye: Vector3) -> void:
	var k: float = b["age"] / b["life"]
	var size: float = lerpf(b["from"], b["to"], 1.0 - pow(1.0 - k, 2.0))
	var color: Color = b["color"]
	var at: Vector3 = b["at"]
	match b["kind"]:
		"glow", "wave":
			color.a *= (1.0 - k) * (1.0 - k)
			_crowd.put(b["kind"], Transform3D(Basis.from_scale(Vector3.ONE * size), at), color)
		"streak":
			color.a *= 1.0 - k
			_streak(at, (b["v"] as Vector3) * 0.07, size, color, eye)
		_:
			var axis: Vector3 = (Vector3(0.3, 0.5, 0.8) + Vector3.ONE * b["own"]).normalized()
			var turn := Basis(axis, b["age"] * (4.0 + 9.0 * b["own"]))
			size *= minf(1.0, (1.0 - k) * 5.0)
			_crowd.put(b["kind"], Transform3D(turn * Basis.from_scale(Vector3.ONE * size), at), color)


## One line of light that ends at `head`.
func _streak(head: Vector3, along: Vector3, wide: float, color: Color, eye: Vector3) -> void:
	var side := along.cross(eye - head)
	if side.length_squared() < 1e-14:
		return
	side = side.normalized()
	var out := side.cross(along).normalized()
	_crowd.put("streak", Transform3D(Basis(side * wide * 2.0, along, out), head - along * 0.5), color)
