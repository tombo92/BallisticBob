class_name Hand
extends Node3D
## The player's finger while it does not turn the planet: it moves the house that
## is about to be built, turns it by the knob on its ring, or draws a road. A
## child of the planet, so what it shows turns with it.
##
## The house glides along with the finger and keeps the nearest place where it
## has room (Sites.settle). Lines to its neighbours show who gains and who loses.

signal moved  ## the house has another place or looks another way
signal drawn(line: PackedVector3Array)  ## a road was drawn to its end

const GRIP := 0.095  ## so near the house a finger takes hold of it
const KNOB := 0.16  ## from the house to the knob that turns it
const KNOB_GRIP := 0.05
const TURN := deg_to_rad(30.0)  ## one press of the turn button
const LINE_STEP := 0.02  ## between two points of a drawn road
const LINE_ROOM := 0.09  ## how near its start a road begins
const DOTS := 90
const LIFT := 1.014

var type := ""  ## what is about to be built, "" for nothing
var site := {}  ## {tile, at} where it would stand, {} if there is no room
var wish := Vector3.ZERO  ## where the player wants it
var door := Vector3.ZERO  ## where its door looks, ZERO: wherever a road is

var _view: PlanetView
var _grab := ""  ## "house", "knob", "line" or ""
var _offset := Vector3.ZERO
var _starts: Array[Vector3] = []  ## a road may begin at these places; empty: no road is drawn
var _line := PackedVector3Array()
var _knob: MeshInstance3D
var _good: MultiMeshInstance3D
var _bad: MultiMeshInstance3D
var _chalk: MultiMeshInstance3D


func _init(view: PlanetView) -> void:
	_view = view
	var ball := SphereMesh.new()
	ball.radius = 0.023
	ball.height = 0.046
	ball.radial_segments = 16
	ball.rings = 8
	_knob = MeshInstance3D.new()
	_knob.mesh = ball
	_knob.material_override = _flat(Palette.ACCENT)
	_knob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_knob.visible = false
	add_child(_knob)
	_good = _dots(Palette.GOOD)
	_bad = _dots(Palette.SHORT)
	_chalk = _dots(Palette.ROAD_MARK)


# --- A house --------------------------------------------------------------------------


## The player wants a `wanted` at `at`, or wherever it is now.
func hold(wanted: String, at := Vector3.ZERO) -> void:
	if at != Vector3.ZERO:
		wish = at
	type = wanted
	_settle()


func let_go() -> void:
	type = ""
	site = {}
	door = Vector3.ZERO
	_grab = ""
	_show_house()


## Turns the house a step further.
func turn() -> void:
	if site.is_empty():
		return
	door = facing().rotated(site["at"], -TURN)
	_settle()


## Where the door looks: as the player wants, or at the flag it would get.
func facing() -> Vector3:
	var at: Vector3 = site["at"]
	var ahead := door
	if ahead == Vector3.ZERO:
		var flag := _view.eco.flag_for(type, site["tile"])
		ahead = _view.eco.sites.spot(flag if flag != -1 else _view.planet.neighbours[site["tile"]][0]) - at
	return (ahead - at * ahead.dot(at)).normalized()


## Something else was built or fell: is there still room?
func look_again() -> void:
	if type != "" and _grab == "":
		_settle()


func _settle() -> void:
	site = _view.eco.sites.settle(type, wish)
	_show_house()
	moved.emit()


func _show_house() -> void:
	var there := type != "" and not site.is_empty()
	_knob.visible = there
	if not there:
		_view.marks.show_ghost("")
		_put(_good, PackedVector3Array())
		_put(_bad, PackedVector3Array())
		return
	var at: Vector3 = site["at"]
	_view.marks.show_ghost(type, _view.settlement.seated(_view.settlement.home_at(at, facing()))["at"])
	_knob.position = _on_ground(at + facing() * KNOB, 1.02)
	var good := PackedVector3Array()
	var bad := PackedVector3Array()
	for n in _view.eco.sites.neighbours_of(type, at) + _view.eco.sites.effect_on(type, at):
		var line := good if n["gain"] > 0.0 else bad
		var steps := maxi(2, roundi(at.distance_to(n["at"]) / 0.028))
		for i in range(1, steps):
			line.append(at.slerp(n["at"], float(i) / steps))
		# Packed arrays are values, so the longer one goes back.
		if n["gain"] > 0.0:
			good = line
		else:
			bad = line
	_put(_good, good)
	_put(_bad, bad)


# --- A road ---------------------------------------------------------------------------


## From now on a finger that comes down near one of `starts` draws a road.
func take_chalk(starts: Array[Vector3]) -> void:
	_starts = starts
	_line.clear()
	_put(_chalk, _line)


func drop_chalk() -> void:
	take_chalk([])


# --- The finger ------------------------------------------------------------------------


## Globe asks this when a finger comes down at `at`. True: the planet stays still
## and drag() and release() follow.
func press(at: Vector3) -> bool:
	_grab = ""
	if at == Vector3.ZERO:
		return false
	if not _starts.is_empty():
		if _starts.any(func(s: Vector3) -> bool: return s.distance_to(at) < LINE_ROOM):
			_grab = "line"
			_line = PackedVector3Array([at])
	elif type != "" and not site.is_empty():
		if (site["at"] + facing() * KNOB).normalized().distance_to(at) < KNOB_GRIP:
			_grab = "knob"
		elif at.distance_to(site["at"]) < GRIP:
			_grab = "house"
			_offset = site["at"] - at
	return _grab != ""


func drag(at: Vector3) -> void:
	if at == Vector3.ZERO:
		return  # beside the planet: everything stays where it was
	match _grab:
		"house":
			wish = (at + _offset).normalized()
			var next := _view.eco.sites.settle(type, wish)
			if not next.is_empty():
				site = next
				_show_house()
				moved.emit()
		"knob":
			var up: Vector3 = site["at"]
			var ahead := at - up * at.dot(up)
			if ahead.length() > 0.02:
				door = ahead.normalized()
				_show_house()
				moved.emit()
		"line":
			if _line[-1].distance_to(at) >= LINE_STEP:
				_line.append(at)
				_put(_chalk, _line)


## The finger is gone. `kept` is false if a second one came down: then it was
## meant for the zoom.
func release(kept := true) -> void:
	var was := _grab
	_grab = ""
	if was == "house":
		wish = site["at"]
	if was != "line":
		return
	var line := _line.duplicate()
	_line.clear()
	_put(_chalk, _line)
	if kept and line.size() >= 3:
		drawn.emit(line)


# --- Looks ------------------------------------------------------------------------------


func _on_ground(at: Vector3, lift := LIFT) -> Vector3:
	var up := at.normalized()
	return up * _view.ground.height_at(up, _view.nearest_tile(up)) * lift


func _put(node: MultiMeshInstance3D, places: PackedVector3Array) -> void:
	var mm := node.multimesh
	mm.visible_instance_count = mini(places.size(), DOTS)
	node.visible = not places.is_empty()
	for i in mm.visible_instance_count:
		# A long line shows its newest part.
		var at := places[maxi(0, places.size() - DOTS) + i]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, _on_ground(at)))


func _dots(color: Color) -> MultiMeshInstance3D:
	var dot := SphereMesh.new()
	dot.radius = 0.0075
	dot.height = 0.015
	dot.radial_segments = 8
	dot.rings = 4
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = dot
	mm.instance_count = DOTS
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _flat(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Its dots move after the box around them was measured.
	node.custom_aabb = AABB(Vector3.ONE * -1.2, Vector3.ONE * 2.4)
	node.visible = false
	add_child(node)
	return node


static func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	return m
