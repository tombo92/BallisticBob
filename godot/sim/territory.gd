class_name Territory
extends RefCounted
## The land that is yours, as in Die Siedler: houses may only stand inside the
## border. Bob's ship holds a circle of land, and every watch post with a guard
## in it holds more. A post that falls gives its land up again; what stands
## there already stays.

const POST_RADIUS := 4  ## tiles a watch post holds around itself

var home_radius := 0
var _eco: Economy
var _held := {}  ## tile -> true
var _posts := PackedInt32Array()  ## tiles of the posts `_held` was counted with
var _counted := false


func _init(eco: Economy, radius: int) -> void:
	_eco = eco
	home_radius = radius


func holds(tile: int) -> bool:
	return tiles().has(tile)


## All tiles inside the border, as tile -> true.
func tiles() -> Dictionary:
	var posts := PackedInt32Array()
	for b in _eco.buildings:
		if b["type"] == "outpost" and _manned(b):
			posts.append(b["tile"])
	if not _counted or posts != _posts:
		_counted = true
		_posts = posts
		# A new dictionary, so who draws the border sees that it moved.
		_held = {}
		_claim(_eco.capsule()["tile"], home_radius)
		for tile in posts:
			_claim(tile, POST_RADIUS)
	return _held


func _manned(b: Dictionary) -> bool:
	return b["state"] == Economy.State.ACTIVE and (_eco.people == null or b["skill"] >= 0.0)


func _claim(center: int, radius: int) -> void:
	_held[center] = true
	for t in _eco.planet.tiles_within(center, radius):
		_held[t] = true
