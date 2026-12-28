class_name HomePlanet
extends SkyPlanet
## Bob's settlement as it hangs in the sky of the other planet: the same
## ground, woods and houses, only small. update() copies what was built since
## the last visit.

const GIANTS := 2  ## giant mushrooms per forest tile, enough from far away

var _eco: Economy
var _ground: PlanetGround
var _houses := {}  ## building type -> MultiMesh


func _init(eco: Economy, place: Vector3) -> void:
	super(place)
	_eco = eco
	_ground = PlanetGround.new(eco.planet)
	_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ball.add_child(_ground)
	var giants := []
	for t in eco.planet.tile_count():
		if eco.planet.terrain[t] != Planet.Terrain.FOREST:
			continue
		var side := Flora.tangent(eco.planet.centers[t]).rotated(eco.planet.centers[t], t)
		for i in GIANTS:
			var up := (eco.planet.centers[t] + side * (0.04 if i == 0 else -0.04)).normalized()
			giants.append(Flora.stand(up, _ground.height_at(up, t), side, 0.1))
	_field(Plants.mesh("giant0"), giants, "plant")
	for type in Economy.TYPES:
		_houses[type] = _field(Houses.body(type), [])
	_ball.add_child(Stage.air(Color(0.45, 0.7, 1.0), 1.12))
	# The settlement looks at the player.
	_ball.basis = Basis(Quaternion(eco.planet.centers[eco.capsule()["tile"]], Vector3(0.1, 0.25, 1.0).normalized()))
	update()


func update(way := "") -> void:
	var places := {}
	for b in _eco.buildings:
		if b["state"] == Economy.State.DESTROYED:
			continue
		var up := _eco.sites.spot(b["tile"])
		var at := Flora.stand(up, _ground.height_at(up, b["tile"]), _eco.sites.spot(b["flag"]) - up, 0.12)
		places.get_or_add(b["type"], []).append(at)
	for type in _houses:
		var mm: MultiMesh = _houses[type]
		mm.mesh = Houses.body(type, way)
		var list: Array = places.get(type, [])
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
			mm.set_instance_color(i, Color.WHITE)
