class_name Workpiece
extends Puzzle
## A machine that is put together at its building site. There is one gesture:
## parts are dragged from the tray to where they belong, and the machine
## answers at once. Nothing can be lost. When it runs, the wall sinks away and
## the village celebrates in front of the house.

const SCENE := Vector2(1600, 740)
const PANEL := Rect2(575, 60, 790, 480)
const TRAY := Rect2(590, 592, 720, 136)
const RUNS := 1.6  ## seconds the finished machine is looked at
const SINKS := 0.7
const REACH := 76.0  ## how far from a part the finger may be
const GOLD := Color("ffcb57")

var entry := {}  ## of Workpieces.ALL
var live := false  ## the real building site is behind it, not a picture
## {kind, slot (-1: in the tray), home}
var parts: Array[Dictionary] = []
var held := {}
var finger := Vector2.ZERO
var folk := ["builder", "mason"]  ## who watches


func _init() -> void:
	board = SCENE


## What Bob says about it just now.
func say() -> String:
	return ""


func status() -> String:
	return say()


## Draws the machine. `paint` adds what is around it.
func paint_machine() -> void:
	pass


## Where slot `i` is on the board.
func slot_at(_i: int) -> Vector2:
	return Vector2.ZERO


## The slot under `at` that takes a part, or -1.
func slot_under(_at: Vector2) -> int:
	return -1


## Slot -> kind of a machine that runs.
func solution() -> Dictionary:
	return {}


func place_of(p: Dictionary) -> Vector2:
	return slot_at(p["slot"]) if p["slot"] >= 0 else p["home"]


func part_in(slot: int) -> Dictionary:
	for p in parts:
		if p["slot"] == slot and not is_same(p, held):
			return p
	return {}


func fill_tray(kinds: Array, first: float, gap: float) -> void:
	for i in kinds.size():
		parts.append({"kind": kinds[i], "slot": -1, "home": Vector2(first + i * gap, TRAY.get_center().y)})


func press(at: Vector2) -> void:
	var far := REACH
	for p in parts:
		var d := place_of(p).distance_to(at)
		if d < far:
			far = d
			held = p
	finger = at
	if not held.is_empty():
		Sfx.play("tap")


func drag(at: Vector2) -> void:
	finger = at


func release(at: Vector2) -> void:
	if held.is_empty():
		return
	var p := held
	held = {}
	_put(p, slot_under(at))


func _put(p: Dictionary, slot: int) -> void:
	if slot >= 0:
		var other := part_in(slot)
		if not other.is_empty() and not is_same(other, p):
			other["slot"] = p["slot"]
		burst(slot_at(slot), GOLD, 8, 90.0)
		Sfx.play("build")
	p["slot"] = slot


## Help puts one right part where it belongs.
func hint() -> bool:
	held = {}
	var want := solution()
	for p in parts:
		if p["slot"] >= 0 and not want.has(p["slot"]):
			p["slot"] = -1
			return true
	for slot: int in want:
		if part_in(slot).get("kind") == want[slot]:
			continue
		for p in parts:
			if p["kind"] == want[slot] and (p["slot"] < 0 or want[p["slot"]] != p["kind"]):
				_put(p, slot)
				return true
	return false


## Seconds since it was finished, -1 before.
func since() -> float:
	return time - _done_at if done else -1.0


func is_open() -> bool:
	return done and since() > RUNS + SINKS


func paint_ground() -> void:
	if not live:
		super()


func paint() -> void:
	var gone := smoothstep(RUNS, RUNS + SINKS, since())
	if gone < 1.0:
		brush.begin(self, to_board().translated_local(Vector2(0, gone * 900.0)), time)
		paint_machine()
		_watch()
		brush.begin(self, to_board(), time)
	if gone > 0.0:
		_celebrate(gone)


func wall() -> void:
	brush.plank(PANEL)


func tray() -> void:
	brush.box(TRAY, 18, Color("1d1236d9"), Color("a5673a"), 7)


func _watch() -> void:
	brush.mascot(folk[0], Vector2(1440, 724), 92, done)
	brush.mascot(folk[1], Vector2(1540, 730), 84, done)


## The glimmers pass on what they have learned: threads of light run through
## the ground from the house.
func _celebrate(share: float) -> void:
	var s := since() - RUNS
	var from := Vector2(330, 590)
	for i in 9:
		var way := Vector2.from_angle(-0.35 + i * 0.13) * Vector2(1.0, 0.42)
		var length := 1150.0 * smoothstep(0.0, 1.0, s / 2.2 - i * 0.03)
		if length < 30.0:
			continue
		var points := PackedVector2Array()
		for n in int(length / 22.0) + 1:
			points.append(_on_thread(from, way, n * 22.0, i))
		if points.size() > 1:
			draw_polyline(points, Color(0.44, 0.91, 0.74, 0.2), 12.0, true)
			draw_polyline(points, Color(0.79, 1.0, 0.91, 0.7), 2.5, true)
		var spark := fposmod(time * 260.0 + i * 170.0, 1150.0)
		if spark < length:
			brush.glow(_on_thread(from, way, spark, i), 22, Color(1.0, 0.91, 0.63, 0.9))
	var crowd: Array[String] = [folk[0], folk[1], "woodcutter", "builder"]
	for i in crowd.size():
		var at := Vector2(860 + i * 155, 716 + (1.0 - share) * 300.0)
		brush.mascot(crowd[i], at, 112, true)
		var idea := smoothstep(0.0, 1.0, s * 2.0 - 1.0 - i * 0.3)
		brush.glow(at - Vector2(0, 205), 50, Color(1.0, 0.9, 0.5, 0.5 * idea))
		brush.spr("bulb_on", at - Vector2(0, 205 - sin(time * 5.0 + i) * 6.0), 46, {"alpha": idea})
	brush.spr("bob_up", Vector2(700, 732 + (1.0 - share) * 300.0 - absf(sin(time * 5.0)) * 14.0), 185, {"bottom": true})


func _on_thread(from: Vector2, way: Vector2, d: float, i: int) -> Vector2:
	return from + way * d + Vector2(0, sin(d / 47.0 + i * 2.0) * 9.0 + sin(d / 19.0 + i) * 3.0)
