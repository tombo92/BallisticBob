class_name Cast
extends RefCounted
## Remembers fighters between two pictures. The simulation keeps them in lists
## and takes out whoever falls, so the others move up by one. Here each is known
## by himself: he glides to his new place instead of jumping there, and whoever
## is gone with no strength left has fallen.

const JUMP := 0.02  ## further than this in one picture nobody walks
const GLIDE := 5.0

var _minds := {}  ## group -> Array of {one, up, goal, off, seen, ...}
var _picture := 0


## Call before the first of() of a picture.
func begin() -> void:
	_picture += 1


## What is remembered about `one`, a dictionary of the simulation, in `group`.
func of(group: String, one: Dictionary) -> Dictionary:
	var list: Array = _minds.get_or_add(group, [])
	for mind: Dictionary in list:
		if is_same(mind["one"], one):
			mind["seen"] = _picture
			return mind
	var mind := {"one": one, "up": Vector3.ZERO, "goal": Vector3.ZERO, "off": Vector3.ZERO, "seen": _picture}
	list.append(mind)
	return mind


## Moves him to `goal` (unit vector) and returns where he is.
static func glide(mind: Dictionary, goal: Vector3, delta: float) -> Vector3:
	if mind["goal"] != Vector3.ZERO and goal.distance_to(mind["goal"]) > JUMP:
		mind["off"] = mind["up"] - goal
	mind["goal"] = goal
	mind["off"] *= exp(-GLIDE * delta)
	mind["up"] = (goal + mind["off"]).normalized()
	return mind["up"]


## Whether he is still on his way to his place.
static func runs(mind: Dictionary) -> bool:
	return (mind["off"] as Vector3).length_squared() > 1e-4


## Forgets whoever was not asked for in this picture, and returns those of them who fell.
func fallen() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for group: String in _minds.keys():
		var stay := []
		for mind: Dictionary in _minds[group]:
			if mind["seen"] == _picture:
				stay.append(mind)
			elif mind["one"]["hp"] <= 0.0 and mind.has("frame"):
				out.append(mind)
		if stay.is_empty():
			_minds.erase(group)
		else:
			_minds[group] = stay
	return out
