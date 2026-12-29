class_name Wildlife
extends RefCounted
## The skitterlings of the mushroom woods and the hunter who stalks them. They
## live only where mushrooms stand: a felled tile is empty until it grows back.
## Only what is seen, the sim counts the food.

const EVERY := 3  ## one tile of wood in this many has an animal
const SIZE := 1.5
const SHADES := [Color(1.0, 1.0, 1.0), Color(1.0, 0.75, 0.55), Color(0.75, 0.85, 1.0)]
## Shares of one hunt: stalking out, the throw; the rest is the way home.
const OUT := 0.45
const THROW := 0.6
const DOOR := Vector3(0.62, 0.0, 0.8)


static func roam(village: Settlement) -> void:
	var eco := village._eco
	for t in eco.planet.tile_count():
		if t % EVERY != 0 or eco.planet.terrain[t] != Planet.Terrain.FOREST or eco.cleared.has(t) \
				or eco.tile_use(t) != "":
			continue
		var up: Vector3 = eco.planet.centers[t]
		var side: Vector3 = Flora.tangent(up)
		var turn := village._clock * 0.35 + t
		var at: Vector3 = (up + side.rotated(up, turn) * 0.045).normalized()
		var ahead: Vector3 = up.cross(side.rotated(up, turn))
		var hop := absf(sin(village._clock * 5.0 + t)) * 0.05
		var pose := village.home_at(at, ahead) * Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3(0, hop, 0))
		village.crowd.put("skitter", pose, SHADES[t % SHADES.size()])


static func hunt(village: Settlement, b: Dictionary, at: Transform3D, busy: bool) -> void:
	var eco := village._eco
	var tile := Land.game_near(eco, b) if busy else -1
	if tile == -1:
		village._worker(at * village._spot(DOOR, PI), "hunter", b["id"], 0.0, 0.1, Folk.HANG)
		return
	var done: float = b["timer"] / Economy.TYPES["hunter"]["cycle"]
	var from: Vector3 = (at * DOOR).normalized()
	var prey: Vector3 = eco.planet.centers[tile]
	var stand := from.slerp(prey, 0.75)
	var home := done >= THROW
	var walking := done < OUT or home
	var up := from.slerp(stand, clampf(done / OUT, 0.0, 1.0))
	if home:
		up = stand.slerp(from, clampf((done - THROW) / (1.0 - THROW), 0.0, 1.0))
	var there := village.home_at(up, from - prey if home else prey - from)
	var step := village._clock * 8.0
	var waddle := Basis(Vector3.BACK, sin(step) * 0.2) if walking else Basis.IDENTITY
	var pose := there * Transform3D(waddle, Vector3(0, absf(sin(step)) * 0.04 if walking else 0.0, 0))
	var aim := 0.0 if walking else (done - OUT) / (THROW - OUT)
	village._worker(pose, "hunter", b["id"], 0.0, 0.0 if walking else 0.2, -2.2 if home else -0.4 - aim * 2.0)
	if home:
		var carried := Transform3D(Basis.from_scale(Vector3.ONE * 0.9), Vector3(0, 0.66, 0.02))
		village.crowd.put("skitter", pose * carried, SHADES[tile % SHADES.size()])
		return
	# The spear is drawn back, then flies.
	var flight := smoothstep(0.75, 1.0, aim)
	var spear := pose * Transform3D(Basis(Vector3.RIGHT, 1.4), Vector3(0.14, 0.42, -0.12 + flight * 0.9))
	village.crowd.put("spear", spear)
