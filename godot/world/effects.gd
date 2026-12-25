class_name Effects
extends Node3D
## Smoke, dust, sparks, chips and fireworks on the planet. Everything is a
## small dictionary moved here and drawn by a Crowd, so a big battle costs the
## same three draw calls as a quiet morning.

const MOST := 260
const FIREWORK := [Color(1.0, 0.78, 0.35), Color(0.5, 0.9, 1.0), Color(1.0, 0.5, 0.62), Color(0.7, 1.0, 0.6)]

var _crowd := Crowd.new()
var _bits: Array[Dictionary] = []  ## {kind, at, speed, fall, age, life, from, to, color}


func _init(reach := 3.0) -> void:
	_crowd.reach = reach
	add_child(_crowd)
	var quad := QuadMesh.new()
	_crowd.add_kind("puff", quad, Materials.shaded("puff"), true, false)
	_crowd.add_kind("spark", quad, Materials.shaded("halo"), true, false)
	var chip := BoxMesh.new()
	chip.size = Vector3(1.0, 0.35, 0.7)
	_crowd.add_kind("chip", chip, Materials.shaded("solid"), true, false)


func update(delta: float) -> void:
	_crowd.begin()
	var left: Array[Dictionary] = []
	for b in _bits:
		b["age"] += delta
		var k: float = b["age"] / b["life"]
		if k >= 1.0:
			continue
		left.append(b)
		if k < 0.0:
			continue  # its turn comes later
		b["speed"] -= (b["at"] as Vector3).normalized() * b["fall"] * delta
		b["at"] += b["speed"] * delta
		if b["fall"] > 0.0 and (b["at"] as Vector3).length_squared() < 1.0:
			b["at"] = (b["at"] as Vector3).normalized()
			b["speed"] = (b["speed"] as Vector3).bounce(b["at"]) * 0.4
		var out := 1.0 - (1.0 - k) * (1.0 - k)
		var size: float = lerpf(b["from"], b["to"], out)
		var turn := Basis.from_scale(Vector3.ONE * size)
		var color: Color = b["color"]
		if b["kind"] == "chip":
			turn = Basis(Vector3(0.6, 0.64, 0.48), b["age"] * 14.0 + size * 900.0) * turn
		else:
			color.a *= (1.0 - k) * minf(1.0, k * 8.0)
		_crowd.put(b["kind"], Transform3D(turn, b["at"]), color)
	_bits = left
	_crowd.finish()


func add(kind: String, at: Vector3, speed: Vector3, color: Color, from: float, to: float, life: float,
		fall := 0.0, wait := 0.0) -> void:
	if _bits.size() < MOST:
		_bits.append({
			"kind": kind, "at": at, "speed": speed, "fall": fall, "age": -wait, "life": life,
			"from": from, "to": to, "color": color,
		})


## A cloudlet that climbs and spreads (smoke from a chimney).
func smoke(at: Vector3, color: Color, size := 0.02) -> void:
	var up := at.normalized()
	var drift := up.cross(Vector3(0.3, 1.0, 0.2)).normalized()
	add("puff", at, up * 0.05 + drift * randf_range(0.004, 0.02), color, size * 0.6, size * 2.2, randf_range(1.6, 2.3))


## Dust that runs outwards along the ground.
func dust(at: Vector3, color: Color, count: int, size := 0.02, speed := 0.07) -> void:
	var up := at.normalized()
	var side := up.cross(Vector3(0.3, 0.8, 0.5)).normalized()
	for i in count:
		var out := side.rotated(up, TAU * (i + randf() * 0.6) / count)
		add("puff", at + up * size * 0.3, out * speed * randf_range(0.6, 1.1) + up * speed * 0.25, color,
			size * 0.6, size * randf_range(1.3, 2.0), randf_range(0.5, 0.9))


## Bits that fly up and fall back: "chip" for wood and stone, "spark" for light.
func burst(kind: String, at: Vector3, color: Color, count: int, size: float, speed: float, life := 0.7) -> void:
	var up := at.normalized()
	for _i in count:
		var out := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
		out = (out + up * 0.8).normalized()
		add(kind, at, out * speed * randf_range(0.5, 1.1), color, size, size * 0.4, life * randf_range(0.7, 1.2),
			speed * 1.9)


## A flash of light that opens and is gone.
func flash(at: Vector3, color: Color, size: float, life := 0.25) -> void:
	add("spark", at, Vector3.ZERO, color, size * 0.4, size, life)


func confetti(at: Vector3) -> void:
	for color in FIREWORK:
		burst("chip", at, color, 5, 0.007, 0.24, 1.3)


func firework(at: Vector3) -> void:
	var color: Color = FIREWORK[randi() % FIREWORK.size()]
	flash(at, color, 0.34, 0.45)
	for i in 20:
		# Evenly spread over a ball, so the flower is round.
		var y := 1.0 - 2.0 * (i + 0.5) / 20.0
		var out := Vector3(cos(i * 2.4) * sqrt(1.0 - y * y), y, sin(i * 2.4) * sqrt(1.0 - y * y))
		add("spark", at, out * 0.3, color, 0.05, 0.015, randf_range(0.8, 1.2), 0.12)
