class_name Pump
extends Workpiece
## The water pump: pipes lead the water from the lake to tank and trough.

const UP := 1
const RIGHT := 2
const DOWN := 4
const LEFT := 8
const SIDE := 122.0
const COLUMNS := 5
const ROWS := 3
const ORIGIN := Vector2(646, 112)
const ROCKS := [3, 7]
const FIXED := {4: DOWN | RIGHT, 9: UP | DOWN, 13: LEFT | RIGHT}
const ENTRY := 10  ## the lake comes in here from the left
const OUTLETS := [4, 14]  ## tank and trough, on the right
const LOOK := {  ## picture and quarter turns
	UP | RIGHT: ["pipe3", 0], DOWN | RIGHT: ["pipe3", 1], DOWN | LEFT: ["pipe3", 2], UP | LEFT: ["pipe3", 3],
	UP | DOWN: ["pipe5", 0], LEFT | RIGHT: ["pipe5", 1], UP | RIGHT | LEFT: ["pipe7", 3],
}
const WAYS := {UP: Vector2(0, -1), RIGHT: Vector2(1, 0), DOWN: Vector2(0, 1), LEFT: Vector2(-1, 0)}

var _fill := [0.0, 0.0]
var _wet := {}
var _leaks: Array = []  ## [cell, side]
var _out := {}


func _init() -> void:
	super()
	folk = ["pumper", "builder"]
	fill_tray([DOWN | RIGHT, UP | RIGHT, DOWN | LEFT, LEFT | RIGHT, UP | RIGHT | LEFT, UP | LEFT], 660, 116)


func solution() -> Dictionary:
	return {5: DOWN | RIGHT, 6: DOWN | LEFT, 10: UP | LEFT, 11: UP | RIGHT, 12: LEFT | RIGHT, 14: UP | RIGHT | LEFT}


func slot_at(i: int) -> Vector2:
	return cell_mid(i, ORIGIN, SIDE, COLUMNS)


func slot_under(at: Vector2) -> int:
	var i := cell_at(at, ORIGIN, SIDE, COLUMNS, ROWS)
	return -1 if i in ROCKS or FIXED.has(i) else i


## The pipe in each cell, 0 where there is none.
func cells() -> Array:
	var out := []
	for i in COLUMNS * ROWS:
		out.append(FIXED.get(i, part_in(i).get("kind", 0)))
	return out


## Lets the water run: which cells are wet, where it leaks and what it reaches.
func flow(pipes: Array) -> void:
	_wet = {}
	_leaks = []
	_out = {}
	if not pipes[ENTRY] & LEFT:
		_leaks.append([ENTRY, LEFT])
		return
	_wet[ENTRY] = true
	var open := [ENTRY]
	while not open.is_empty():
		var i: int = open.pop_back()
		for side: int in WAYS:
			if not pipes[i] & side or (i == ENTRY and side == LEFT):
				continue
			if side == RIGHT and i in OUTLETS:
				_out[i] = true
				continue
			var to := Vector2i(i % COLUMNS, floori(i / float(COLUMNS))) + Vector2i(WAYS[side])
			var next := to.y * COLUMNS + to.x
			var inside := to.x >= 0 and to.x < COLUMNS and to.y >= 0 and to.y < ROWS
			if not inside or not pipes[next] & across(side):
				_leaks.append([i, side])
			elif not _wet.has(next):
				_wet[next] = true
				open.append(next)


func runs() -> bool:
	return _out.size() == OUTLETS.size() and _leaks.is_empty()


static func across(side: int) -> int:
	return side << 2 if side < DOWN else side >> 2


func tick(delta: float) -> void:
	flow(cells())
	for n in 2:
		var gain := (0.8 if _leaks.is_empty() else 0.25) if _out.has(OUTLETS[n]) else -0.3
		_fill[n] = clampf(_fill[n] + gain * delta, 0.0, 1.0 if _leaks.is_empty() else 0.6)
	for leak: Array in _leaks:
		if randf() < 0.5:
			burst(slot_at(leak[0]) + WAYS[leak[1]] * SIDE * 0.55, Color("58c8ff"), 1, 110.0)


func is_won() -> bool:
	return held.is_empty() and runs() and minf(_fill[0], _fill[1]) >= 1.0


func say() -> String:
	if done:
		return Lang.t("It runs! Tank and trough are full.")
	if _wet.is_empty():
		return Lang.t("Drag the pipes onto the wall: from the lake to the tank and to the trough.")
	if _out.size() < 2:
		return Lang.t("The water is coming. Where a rock is in the way, go around it.")
	return Lang.t("Almost tight! Somewhere it still drips.")


func paint_machine() -> void:
	wall()
	tray()
	var pipes := cells()
	for i in COLUMNS * ROWS:
		var r := Rect2(slot_at(i) - Vector2.ONE * SIDE * 0.42, Vector2.ONE * SIDE * 0.84)
		if i in ROCKS:
			brush.spr("boulder0", slot_at(i), SIDE * 0.86)
		elif pipes[i] == 0:
			brush.box(r, 14, Color(0, 0, 0, 0.22), Color(1.0, 0.87, 0.6, 0.45), 3)
	var lake := slot_at(ENTRY) - Vector2(SIDE, 0)
	_pipe(LEFT | RIGHT, lake, SIDE)
	_water(LEFT | RIGHT, lake)
	brush.text(Lang.t("Lake"), lake - Vector2(0, 74), 28)
	for i: int in FIXED:
		_pipe(FIXED[i], slot_at(i), SIDE)
	for p in parts:
		if not is_same(p, held):
			_pipe(p["kind"], place_of(p), SIDE if p["slot"] >= 0 else 96.0)
	for i: int in _wet:
		_water(pipes[i], slot_at(i))
	_tub(Vector2(1322, slot_at(OUTLETS[0]).y), _fill[0], Lang.t("Tank"))
	_tub(Vector2(1322, slot_at(OUTLETS[1]).y), _fill[1], Lang.t("Trough"))
	if not held.is_empty():
		_pipe(held["kind"], finger, SIDE * 1.06)


func _pipe(kind: int, at: Vector2, side: float) -> void:
	brush.spr(LOOK[kind][0], at, side, {"rot": LOOK[kind][1] * PI / 2.0})


func _water(kind: int, at: Vector2) -> void:
	for side: int in WAYS:
		if kind & side:
			var to: Vector2 = at + WAYS[side] * SIDE * 0.5
			brush.line([at, to], Color("2f9bea"), SIDE * 0.2)
			brush.flow(at, to, Color("b9ecff"), SIDE * 0.05, SIDE * 0.34, SIDE * 0.9)


func _tub(at: Vector2, share: float, title: String) -> void:
	brush.box(Rect2(at - Vector2(44, 54), Vector2(88, 104)), 12, Color("e9edf6"))
	brush.box(Rect2(at - Vector2(28, 40), Vector2(56, 76)), 8, Color("26365c"))
	if share > 0.12:
		brush.box(Rect2(at + Vector2(-28, 36 - 76 * share), Vector2(56, 76 * share)), 8, Color("3aa7f2"))
	brush.text(title, at + Vector2(0, 68), 26)
