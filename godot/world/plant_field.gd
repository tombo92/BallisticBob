class_name PlantField
extends MultiMeshInstance3D
## All plants of one kind, sorted by the part of the planet they stand on.
## Only the parts in sight are handed to the graphics chip: most of a planet is
## behind the horizon or beside the screen, and drawing it anyway costs a phone
## more than all it shows.

const ROOM := 48  ## plants the field grows by when it is full
const FLOATS := 20  ## per plant: 12 for the place, 4 for the colour, 4 for wind and poison

var _parts: Array[PackedFloat32Array] = []  ## part of the planet -> its plants
var _part_of := PackedInt32Array()  ## plant -> part
var _slot_of := PackedInt32Array()  ## plant -> its place in that part
var _shown := PackedInt32Array()
var _share := 1.0
var _stale := true


## `parts` says for each of the `places` which of the `count` parts it is in.
func _init(mesh: Mesh, places: Array, parts: PackedInt32Array, count: int, still: bool,
		lives := true) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true  # without it the shader reads black beside custom data
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.instance_count = places.size()
	# Known beforehand, so nobody adds up a thousand plants after each change.
	multimesh.custom_aabb = AABB(Vector3.ONE * -1.5, Vector3.ONE * 3.0)
	_part_of = parts
	_slot_of.resize(places.size())
	_parts.resize(count)
	# Shuffled, so a share of each part is spread all over it.
	var order: Array[Vector2] = []
	for i in places.size():
		order.append(Vector2(fposmod(i * 0.618034, 1.0), i))
	order.sort()
	for entry in order:
		var i := int(entry.y)
		var list := _parts[parts[i]]
		_slot_of[i] = list.size() / FLOATS
		list.append_array(_floats(places[i]))
		list.append_array([1.0, 1.0, 1.0, 1.0,
			fposmod(i * 0.618, 1.0), fposmod(i * 0.414, 1.0), 0.0 if still else 1.0, float(lives)])
		_parts[parts[i]] = list
	for part in count:
		_shown.append(part)
	refresh()


## One more plant at `place` in `part`. Returns its number.
func add(place: Transform3D, part: int) -> int:
	var i := _part_of.size()
	_part_of.append(part)
	var list := _parts[part]
	@warning_ignore("integer_division")
	_slot_of.append(list.size() / FLOATS)
	list.append_array(_floats(place))
	list.append_array([1.0, 1.0, 1.0, 1.0, fposmod(i * 0.618, 1.0), fposmod(i * 0.414, 1.0), 1.0, 1.0])
	_parts[part] = list
	if i >= multimesh.instance_count:
		multimesh.instance_count = i + ROOM  # forgets what it holds: refresh() fills it again
	_stale = true
	return i


## Moves plant `i`; seen after the next refresh().
func move(i: int, to: Transform3D) -> void:
	var list := _parts[_part_of[i]]
	var first := _slot_of[i] * FLOATS
	var floats := _floats(to)
	for k in floats.size():
		list[first + k] = floats[k]
	_parts[_part_of[i]] = list
	_stale = _stale or _part_of[i] in _shown


func place_of(i: int) -> Transform3D:
	var f := _parts[_part_of[i]].slice(_slot_of[i] * FLOATS, _slot_of[i] * FLOATS + 12)
	return Transform3D(Vector3(f[0], f[4], f[8]), Vector3(f[1], f[5], f[9]), Vector3(f[2], f[6], f[10]),
		Vector3(f[3], f[7], f[11]))


## Shows these parts of the planet and hides the others.
func show_parts(parts: PackedInt32Array) -> void:
	_shown = parts
	_stale = true


## Grows only a `share` of the plants, for slow phones.
func thin(share: float) -> void:
	_stale = _stale or share != _share
	_share = share


func refresh() -> void:
	if not _stale:
		return
	_stale = false
	var all := PackedFloat32Array()
	for part in _shown:
		var list := _parts[part]
		all.append_array(list if _share >= 1.0 else list.slice(0, ceili(list.size() / FLOATS * _share) * FLOATS))
	var count := all.size() / FLOATS
	visible = count > 0
	multimesh.visible_instance_count = count
	if count > 0:
		all.resize(multimesh.instance_count * FLOATS)
		multimesh.buffer = all


static func _floats(at: Transform3D) -> PackedFloat32Array:
	var b := at.basis
	return PackedFloat32Array([
		b.x.x, b.y.x, b.z.x, at.origin.x, b.x.y, b.y.y, b.z.y, at.origin.y, b.x.z, b.y.z, b.z.z, at.origin.z])
