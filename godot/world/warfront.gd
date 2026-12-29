class_name Warfront
extends Node3D
## The Fizzer camps on Bob's planet, the squads on their way there and the
## Glimmer who cleans the poisoned ground, drawn every frame. Each kind of warrior has its colour, shown on
## the suit and as a light over the head.

const TINT := {"shield": Color(0.35, 0.65, 1.0), "thrower": Color(1.0, 0.82, 0.25), "hopper": Color(1.0, 0.45, 0.75),
	"raider": Color(1.0, 0.45, 0.75), "ram": Color(0.35, 0.65, 1.0), "catapult": Color(1.0, 0.82, 0.25)}
const JOB := {"raider": "hopper", "ram": "shieldbearer", "catapult": "thrower"}
const ENGINES := ["ram", "catapult"]  ## pushed ahead by their Glimmer
const TOWER := 0.14
const SHOT_FLIES := 0.4  ## seconds a shot of a tower is in the air

var _view: PlanetView
var _army: Army
var _crowd := Crowd.new()
var _folk: Folk
var _clock := 0.0


func _init(view: PlanetView) -> void:
	_view = view
	_army = view.level.army
	add_child(_crowd)
	_folk = Folk.new(_crowd)
	for name in ["foe_tower", "rauscher", "rauscher_eye", "rubble"]:
		var mesh: Mesh = Houses.part_mesh(name) if name == "rubble" else Creatures.mesh(name)
		_crowd.add_kind(name, mesh, Materials.shaded("solid"), true)
	for kind: String in ENGINES:
		_crowd.add_kind("engine_" + kind, Houses.part_mesh("engine_" + kind), Materials.shaded("solid"), true)
	_crowd.add_signs()


func show_state(delta: float, part: float, eye: Vector3, screen: Basis) -> void:
	_clock += delta
	_folk.clock = _clock
	_crowd.begin()
	if _army != null:
		for camp in _army.camps:
			_camp(camp, eye, screen)
		for squad in _army.squads:
			_squad(squad, part, eye)
		for post in _army.posts:
			_post(post, eye)
	var blight := _view.eco.blight
	if blight != null and blight.cleaning != -1:
		_cleaner(blight.cleaning, eye)
	_crowd.finish()


func _ground(up: Vector3) -> Vector3:
	return up * _view.ground.height_at(up, _view.nearest_tile(up))


func _camp(camp: Dictionary, eye: Vector3, screen: Basis) -> void:
	var up: Vector3 = _view.planet.centers[camp["tile"]]
	var foot: Vector3 = _ground(up)
	var side: Vector3 = Flora.tangent(up)
	if camp["razed"]:
		_crowd.put("rubble", Flora.stand(up, foot.length(), side, 0.2))
		return
	_crowd.put("foe_tower", Flora.stand(up, foot.length(), side, TOWER))
	var fight: bool = _view.eco.time - camp["hit_at"] < 0.3
	for i in camp["guards"].size():
		var spot: Vector3 = (up + side.rotated(up, i * TAU / 6.0 + i / 6 * 0.5) * (0.085 + 0.025 * (i / 6))).normalized()
		var hop: float = absf(sin(_clock * (7.0 if fight else 2.4) + i * 1.7)) * 0.08
		var facing: Vector3 = spot - up
		var lunge := 0.0
		if fight:
			var foe := _nearest_squad(camp)
			if foe != Vector3.ZERO:
				facing = foe - spot
				lunge = maxf(0.0, sin(_clock * 9.0 + i * 2.0)) * 0.3
		var frame: Transform3D = Flora.stand(spot, _ground(spot).length() + 0.002, facing, Settlement.U * 0.85)
		var at := frame * Transform3D(Basis.IDENTITY, Vector3(0, hop, lunge))
		_crowd.put("rauscher", at)
		_crowd.put("rauscher_eye", at * _folk.blink(i * 1.9, 0.25))
		var kind: String = camp["guards"][i]["kind"]
		_crowd.halo(_ground(spot) + spot * 0.085, TINT[kind], 0.035, 1.0, eye)
	_shot(camp, foot + up * 0.26, eye)
	if fight:
		var left := 0.0
		for guard in camp["guards"]:
			left += guard["hp"]
		_crowd.bar(foot + up * 0.27, left / (camp["guards"].size() * Army.HP), 0.11, screen, Palette.HURT)


func _nearest_squad(camp: Dictionary) -> Vector3:
	for squad in _army.squads:
		if squad["fighting"] and squad["camp"] == camp["id"]:
			return _army.squad_dir(squad)
	return Vector3.ZERO


## The tower's ball of red light on its way to the squad, and where it bursts.
func _shot(camp: Dictionary, from: Vector3, eye: Vector3) -> void:
	var age: float = (_view.eco.time - camp["shot_at"]) / SHOT_FLIES
	if age < 0.0 or age > 1.6:
		return
	var aim: Vector3 = camp["shot_to"]
	var to := _ground(aim) + aim * 0.05
	# Out of the side of the tower that looks at them, or the walls hide it.
	from += (to - from).slide(from.normalized()).normalized() * 0.11
	if age > 1.0:
		_crowd.halo(to, Palette.HURT, 0.1 + 0.18 * (age - 1.0), (1.6 - age) * 2.0, eye)
		return
	for k in 5:
		var along := maxf(0.0, age - k * 0.07)
		var at := from.lerp(to, along) + from.normalized() * sin(along * PI) * 0.08
		_crowd.halo(at, Palette.HURT, 0.11 - k * 0.015, 1.6 - k * 0.25, eye)


## A Glimmer sweeping the tar away, with sparks of clean light.
func _cleaner(tile: int, eye: Vector3) -> void:
	var up: Vector3 = _view.planet.centers[tile]
	var side: Vector3 = Flora.tangent(up)
	var spot: Vector3 = (up + side * sin(_clock * 1.6) * 0.03).normalized()
	var sweep := sin(_clock * 6.0)
	var frame: Transform3D = Flora.stand(spot, _ground(spot).length() + 0.002,
		side.rotated(up, sweep * 0.5), Settlement.FOLK * 1.15)
	_folk.put(frame, "gardener", tile, sweep * 0.9, sweep * 0.9, _clock * 6.0)
	for k in 4:
		var p := fmod(_clock * 0.6 + k * 0.25, 1.0)
		var at: Vector3 = (up + side.rotated(up, k * TAU / 4.0 + _clock) * 0.05).normalized()
		_crowd.halo(_ground(at) + at * (0.02 + p * 0.12), Color(0.6, 1.0, 0.85), 0.025, 1.0 - p, eye)


## A warrior lying in wait: ducked among the mushrooms, or tall on its rock.
func _post(post: Dictionary, eye: Vector3) -> void:
	var up: Vector3 = _view.planet.centers[post["tile"]]
	var woods: bool = _view.planet.terrain[post["tile"]] == Planet.Terrain.FOREST
	var high := -0.012 if woods else 0.045
	var look: Vector3 = Flora.tangent(up).rotated(up, sin(_clock * 0.8 + post["id"]) * 1.4)
	var kind: String = post["kind"]
	var frame := Flora.stand(up, _ground(up).length() + high, look, Settlement.FOLK * 1.15)
	_folk.put(frame, JOB[kind], post["id"], -0.5, -0.5)
	_crowd.halo(_ground(up) + up * (high + 0.085), TINT[kind], 0.035, 1.0, eye)


func _squad(squad: Dictionary, part: float, eye: Vector3) -> void:
	var way: Vector3 = _army.squad_dir(squad, part)
	var goal: Vector3 = _view.planet.centers[_army.camps[squad["camp"]]["tile"]]
	var ahead: Vector3 = (goal - way).slide(way).normalized()
	for row in squad["units"].size():
		var kind: String = squad["units"][row]["kind"]
		var side: Vector3 = way.cross(ahead) * ((row % 4) - 1.5) * 0.045
		var up: Vector3 = (way + side - ahead * (row / 4) * 0.05).normalized()
		var at := _ground(up)
		var frame: Transform3D = Flora.stand(up, at.length() + 0.002, ahead, Settlement.FOLK * 1.15)
		var step: float = _clock * 12.0 + row * 2.0
		if squad["fighting"]:
			var blow: float = maxf(0.0, sin(_clock * 9.0 + row)) * 0.35
			_folk.put(frame * Transform3D(Basis.IDENTITY, Vector3(0, blow * 0.3, blow)), JOB[kind], row, -1.6, -1.6)
		else:
			_folk.put(frame, JOB[kind], row, sin(step) * 0.6, -sin(step) * 0.6, step)
		if kind in ENGINES:
			var swing: float = maxf(0.0, sin(_clock * 4.0 + row)) if squad["fighting"] else 0.0
			var shift := Vector3(0, 0, 0.62 + (swing * 0.3 if kind == "ram" else 0.0))
			_crowd.put("engine_" + kind, frame * Transform3D(Basis.IDENTITY, shift))
			if kind == "catapult" and swing > 0.6:
				_crowd.halo(at + up * (0.06 + swing * 0.06) + ahead * 0.05, TINT[kind], 0.03, 1.4, eye)
		_crowd.halo(at + up * 0.085, TINT[kind], 0.035, 1.0, eye)
