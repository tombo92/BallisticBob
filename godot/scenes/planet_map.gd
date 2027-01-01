class_name PlanetMap
extends Control
## The whole planet as a flat disc with the ship in the middle: what nobody has
## seen yet is fog. A tap picks the place. Equal areas stay equal (Lambert), so
## the disc shows honestly how much is still unknown.

signal picked(tile: int)

const FOG := Color(0.24, 0.215, 0.4)
const FOG_LIGHT := Color(0.33, 0.3, 0.52)
const WATER := Color(0.25, 0.52, 0.86)
const SNOW := Color(0.86, 0.91, 0.98)
const TAR := Color(0.2, 0.15, 0.24)
const INKWOOD := Color(0.36, 0.3, 0.46)
const FOE := Color(1.0, 0.36, 0.34)
const FRIEND := Color(0.5, 0.85, 1.0)
const LAST := -0.985  ## cells right behind the planet would be torn apart
const BEAT := 0.1  ## seconds between two looks at who moves

var _level: Level
var _view: PlanetView
var _frame: Basis  ## rows: right, up on the map, towards the ship
var _flat: PackedVector2Array  ## corners of all cells, -1..1
var _owner := PackedInt32Array()  ## point -> its tile
var _colors := PackedColorArray()
var _order := PackedInt32Array()
var _line := PackedVector2Array()
var _key := ""
var _wait := 0.0


func _init(level: Level, view: PlanetView, side: float) -> void:
	_level = level
	_view = view
	custom_minimum_size = Vector2(side, side)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var up := level.eco.planet.centers[level.eco.capsule()["tile"]]
	var right := Flora.tangent(up)
	_frame = Basis(right, up.cross(right), up)
	_cut()


## Where the direction `dir` lies on the disc, -1..1.
func flat(dir: Vector3) -> Vector2:
	var at := dir.normalized() * _frame  # its parts along the three
	return Vector2(at.x, -at.y) / sqrt(2.0 * maxf(1.0 + at.z, 1e-4))


## The direction that lies at `point` on the disc, ZERO outside.
func direction(point: Vector2) -> Vector3:
	var far := point.length_squared()
	if far > 1.0:
		return Vector3.ZERO
	var wide := 2.0 * sqrt(1.0 - far)
	return _frame * Vector3(point.x * wide, -point.y * wide, 1.0 - 2.0 * far)


func place(dir: Vector3) -> Vector2:
	return size / 2.0 + flat(dir) * _radius()


func _radius() -> float:
	return minf(size.x, size.y) / 2.0 - 3.0


## One cell for each tile: a fan around it through the middles of its triangles.
func _cut() -> void:
	var planet := _level.eco.planet
	var middles := {}  # tile -> middles of the triangles around it
	for first in range(0, planet.triangles.size(), 3):
		var sum := Vector3.ZERO
		for k in 3:
			sum += planet.centers[planet.triangles[first + k]]
		for k in 3:
			middles.get_or_add(planet.triangles[first + k], []).append(sum.normalized())
	for t: int in middles:
		var up := planet.centers[t]
		if up.dot(_frame.z) < LAST:
			continue
		var side := Flora.tangent(up)
		var around: Array = middles[t]
		around.sort_custom(func(a: Vector3, b: Vector3) -> bool:
			return side.signed_angle_to(a.slide(up), up) < side.signed_angle_to(b.slide(up), up))
		var centre := _flat.size()
		_flat.append(flat(up))
		_owner.append(t)
		for i in around.size():
			_flat.append(flat(around[i]))
			_owner.append(t)
			_order.append_array([centre, centre + 1 + i, centre + 1 + (i + 1) % around.size()])
	_colors.resize(_flat.size())


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and is_visible_in_tree():
		_wait = BEAT
		_paint()
		queue_redraw()


## Colours of the land, only when something has changed.
func _paint() -> void:
	var eco := _level.eco
	var key := "%d %d %d" % [eco.sight.changes, eco.border.tiles().size(), eco.border.tiles().keys().hash()]
	if eco.frost != null:
		key += " %d" % eco.frost.tiles().size()
	if eco.ink != null:
		key += " %d" % eco.ink.land().size()
	if eco.blight != null:
		key += " %d" % eco.blight.tiles().size()
	if key == _key:
		return
	_key = key
	var tar := eco.blight.tiles() if eco.blight != null else {}
	var ink := eco.ink.land() if eco.ink != null else {}
	var tones := PackedColorArray()
	for t in eco.planet.tile_count():
		tones.append(_tone(t, tar, ink))
	for i in _flat.size():
		_colors[i] = tones[_owner[i]]
	_line = _edge()


func _tone(t: int, tar: Dictionary, ink: Dictionary) -> Color:
	var eco := _level.eco
	if not eco.sight.knows(t):
		return FOG.lerp(FOG_LIGHT, fposmod(sin(t * 12.99) * 43758.5, 1.0) * 0.5)
	var kind := eco.planet.terrain[t]
	var paint: Array = PlanetGround.PAINT[kind]
	var tone: Color = paint[0].lerp(paint[1], 0.6)
	if kind in [Planet.Terrain.LAKE, Planet.Terrain.FORD]:
		tone = WATER.lerp(SNOW, 0.6) if eco.planet.frozen.has(t) else WATER
	elif eco.frost != null and not eco.frost.warm(t):
		tone = tone.lerp(SNOW, 0.75)
	if tar.has(t):
		tone = tone.lerp(TAR, 0.75)
	elif ink.has(t):
		tone = tone.lerp(INKWOOD, 0.6)
	return tone.lightened(0.1) if eco.border.tiles().has(t) else tone.darkened(0.3)


## The border of the village as pairs of points.
func _edge() -> PackedVector2Array:
	var held := _level.eco.border.tiles()
	var planet := _level.eco.planet
	var out := PackedVector2Array()
	for first in range(0, planet.triangles.size(), 3):
		var ids := [planet.triangles[first], planet.triangles[first + 1], planet.triangles[first + 2]]
		var mid := Vector3.ZERO
		for t: int in ids:
			mid += planet.centers[t]
		for k in 3:
			var a: int = ids[k]
			var b: int = ids[(k + 1) % 3]
			if held.has(a) != held.has(b) and planet.centers[a].dot(_frame.z) > LAST:
				out.append_array([flat(mid), flat(planet.centers[a] + planet.centers[b])])
	return out


func _draw() -> void:
	var r := _radius()
	var c := size / 2.0
	draw_circle(c, r, FOG, true, -1.0, true)
	if _colors.is_empty() or _key == "":
		return
	var at := Transform2D(0.0, Vector2(r, r), 0.0, c)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _order, at * _flat, _colors)
	if not _line.is_empty():
		draw_multiline(at * _line, Palette.ACCENT, maxf(1.5, r * 0.014))
	draw_arc(c, r, 0.0, TAU, 72, Color(Palette.EDGE_LIGHT, 0.5), 2.0, true)
	_draw_places(r)
	_draw_folk(r)
	# What the player looks at.
	var eye := _view.point_at(_view.get_viewport().get_visible_rect().size / 2.0)
	if eye != Vector3.ZERO:
		draw_arc(place(eye), r * 0.15, 0.0, TAU, 32, Color(1, 1, 1, 0.75), 1.5, true)


func _draw_places(r: float) -> void:
	var eco := _level.eco
	for b in eco.buildings:
		if b["state"] == Economy.State.DESTROYED or b["type"] == "capsule":
			continue
		var at := place(eco.planet.centers[b["tile"]])
		if b["type"] == "outpost":
			IconArt.draw(self, "tower", at, r * 0.055)
		else:
			draw_circle(at, r * 0.018, Palette.TEXT, true, -1.0, true)
	if _level.finds != null:
		for spot: Dictionary in _level.finds.spots:
			if not spot["found"]:
				draw_circle(place(eco.planet.centers[spot["tile"]]), r * 0.03, Ruins.CALL, true, -1.0, true)
	if _level.army != null:
		for camp in _level.army.camps:
			if not camp["razed"] and eco.sight.knows(camp["tile"]):
				var at := place(eco.planet.centers[camp["tile"]])
				draw_circle(at, r * 0.075, Color(FOE, 0.85), true, -1.0, true)
				IconArt.draw(self, "foe", at, r * 0.06)
	IconArt.draw(self, "capsule", place(_frame.z), r * 0.085)


func _draw_folk(r: float) -> void:
	var eco := _level.eco
	for e in _level.combat.enemies:
		if eco.sight.knows(e["tile"]):
			draw_circle(place(_level.combat.enemy_dir(e)), r * 0.024, FOE, true, -1.0, true)
	var ours := eco.patrols.out.map(func(p: Dictionary) -> Vector3: return eco.patrols.dir_of(p))
	if _level.army != null:
		ours.append_array(_level.army.squads.map(func(s: Dictionary) -> Vector3: return _level.army.squad_dir(s)))
		ours.append_array(_level.army.posts.map(func(p: Dictionary) -> Vector3: return eco.planet.centers[p["tile"]]))
	for dir: Vector3 in ours:
		draw_circle(place(dir), r * 0.036, Palette.INK, true, -1.0, true)
		draw_circle(place(dir), r * 0.026, FRIEND, true, -1.0, true)


func _gui_input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if tap == null or not tap.pressed or tap.button_index != MOUSE_BUTTON_LEFT:
		return
	var dir := direction((tap.position - size / 2.0) / _radius())
	if dir != Vector3.ZERO:
		accept_event()
		picked.emit(_view.nearest_tile(dir))
