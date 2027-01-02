class_name Industry
extends RefCounted
## Work in the houses of world/foundry.gd as the player sees it: carts, fire,
## drills, spinning uranium, and the power of a reactor on its way through the
## village. Settlement calls it for every one of these buildings.

const PULSE := 1.1  ## seconds a pulse of power flies from the reactor to a house
const FIELD := 0.5  ## radius of the force field over the village
const OVER_FOG := 1.2  ## so high uranium shines where thick fog lies, see world/fog.gdshader
const KINDS := ["mail", "twin", "armour"]

var _all: Settlement
var _eco: Economy
var _clock := 0.0
var _delta := 0.0
var _glow := {}  ## building id -> how hot a furnace or a core is, 0..1
var _field := 0.0  ## how much of the force field is up, 0..1
var _veins: Array[int] = []  ## tiles where uranium shines
var _aims := {}  ## watch post -> direction its barrels look, in its own frame


func _init(settlement: Settlement, eco: Economy) -> void:
	_all = settlement
	_eco = eco
	for name in KINDS:
		_all.crowd.add_kind(name, Houses.part_mesh(name), Materials.shaded("solid"), true)
	for t in eco.planet.tile_count():
		if eco.planet.terrain[t] == Planet.Terrain.VEIN:
			_veins.append(t)
	var dome := SphereMesh.new()
	dome.radius = 1.0
	dome.height = 2.0
	_all.crowd.add_kind("field", dome, Materials.shaded("shield"), true, false)


## Parts, workers and sparks of building `b`; `busy` while it makes something.
func show_work(b: Dictionary, look: Dictionary, at: Transform3D, busy: bool, clock: float, delta: float) -> void:
	_clock = clock
	_delta = delta
	match b["type"]:
		"mine":
			_mine(b, look, at, busy)
		"smelter":
			_smelter(b, look, at, busy)
		"pit":
			_pit(b, at, busy)
		"enricher":
			_enricher(b, at, busy)
		"reactor":
			_reactor(b, look, at)


func _part_at(type: String, i: int) -> Vector3:
	return Houses.PARTS[type][i]["at"]


## Warms up and cools down softly.
func _heat(b: Dictionary, on: bool) -> float:
	_glow[b["id"]] = move_toward(_glow.get(b["id"], 0.0), float(on), _delta * 0.7)
	return _glow[b["id"]]


func _mine(b: Dictionary, look: Dictionary, at: Transform3D, busy: bool) -> void:
	var k: float = b["timer"] / Economy.TYPES["mine"]["cycle"] if busy else 0.75
	# Into the dark, a while down there, and out again full.
	var out := 1.0 - smoothstep(0.0, 0.25, k) + smoothstep(0.55, 0.85, k)
	var z := lerpf(-0.24, 0.6, out)
	var rattle := Basis(Vector3.BACK, sin(_clock * 31.0) * 0.02 * float(busy and out > 0.02 and out < 0.98))
	if out > 0.04:
		_all.crowd.put("cart", at * Transform3D(rattle, Vector3(0, 0, z)))
	var turn := _clock * (5.0 if busy else 0.2)
	_all.crowd.put("winder", at * Transform3D(Basis(Vector3.RIGHT, turn), _part_at("mine", 1)))
	var blow := _all._blow(look, 1.0, busy)
	_all._worker(at * Settlement._spot(Vector3(0.42, 0.0, 0.3), PI), "miner", b["id"], 0.0, 0.1, Folk.HANG, blow)
	if _all._struck(look, blow, busy):
		_all.hear("pick")
		_all.effects.burst("chip", at * Vector3(0.44, 0.24, -0.02), Foundry.ORE, 4, 0.007, 0.18)
		_all.effects.flash(at * Vector3(0.44, 0.26, 0.0), Color(1.0, 0.85, 0.5), 0.05, 0.12)


func _smelter(b: Dictionary, look: Dictionary, at: Transform3D, busy: bool) -> void:
	var hot := _heat(b, busy)
	var breath := 0.5 + 0.5 * sin(_clock * 3.4)
	var press := lerpf(0.75, lerpf(0.45, 1.0, breath), hot)
	var spot := Transform3D(Basis.from_scale(Vector3(1.0, press, 1.0)), _part_at("smelter", 0))
	_all.crowd.put("bellows", at * spot)
	var fire := at * (Foundry.MOUTH + Vector3(0, 0, 0.12))
	_all._halo(fire, Foundry.HOT, (0.06 + 0.035 * breath) * (0.4 + hot), 0.25 + 0.75 * hot)
	_all._halo(at * Vector3(-0.26, 1.55, -0.14), Foundry.HOT, 0.05, hot * (0.6 + 0.3 * breath))
	var blow := _all._blow(look, 0.8, busy)
	_all._worker(at * Settlement._spot(Vector3(0.52, 0.0, 0.46), PI), "smith", b["id"], 0.0, 0.1, Folk.HANG, blow)
	if _all._struck(look, blow, busy):
		_all.hear("anvil", 500)
		var iron := at * Vector3(0.52, 0.27, 0.18)
		_all.effects.flash(iron, Color(1.0, 0.8, 0.4), 0.09, 0.16)
		_all.effects.burst("spark", iron, Color(1.0, 0.7, 0.3), 6, 0.016, 0.24, 0.45)
	if not busy:
		return
	if randf() < _delta * 5.0:
		var up := fire.normalized()
		_all.effects.add("spark", at * (Foundry.MOUTH + Vector3(randf_range(-0.1, 0.1), 0, 0.1)), up * 0.12,
			Foundry.HOT, 0.03, 0.006, 0.7)
	if randf() < _delta * 2.4:
		_all.effects.smoke(at * Vector3(-0.26, 1.58, -0.14), Settlement.SOOT, 0.022)


func _pit(b: Dictionary, at: Transform3D, busy: bool) -> void:
	var dip := 0.16 * sin(_clock * 1.6) if busy else 0.12
	var turn := _clock * (9.0 if busy else 0.0)
	_all.crowd.put("drill", at * Transform3D(Basis(Vector3.UP, turn), _part_at("pit", 0) + Vector3(0, dip, 0)))
	_all._halo(at * Vector3(-0.05, 0.2, 0.02), Foundry.RAYS, 0.06, 0.5 + 0.2 * sin(_clock * 2.0))
	_all._worker(at * Settlement._spot(Vector3(0.36, 0.0, 0.3), PI * 1.2), "digger", b["id"],
		absf(sin(_clock * 5.0)) * 0.012 * float(busy), 0.12, -1.2 + 0.25 * sin(_clock * 3.0) * float(busy))
	if not busy:
		return
	if fposmod(_clock, 0.9) < _delta:
		_all.hear("drill", 800)
	if randf() < _delta * 9.0:
		_all.effects.burst("chip", at * Vector3(-0.05, 0.14, 0.04), Foundry.RAYS, 1, 0.007, 0.2, 0.6)
	if randf() < _delta * 2.0:
		_all.effects.dust(at * Vector3(0.1, 0.08, 0.2), Settlement.DUST, 1, 0.016, 0.05)


func _enricher(b: Dictionary, at: Transform3D, busy: bool) -> void:
	var hot := _heat(b, busy)
	for i in Foundry.ROTORS.size():
		var speed := 13.0 + 3.0 * i
		var turn := _clock * speed if busy else float(i)
		_all.crowd.put("rotor", at * Transform3D(Basis(Vector3.UP, turn), Foundry.ROTORS[i]))
		var pulse := 0.3 + 0.7 * hot * (0.75 + 0.25 * sin(_clock * 6.0 + i * 2.1))
		_all._halo(at * (Foundry.ROTORS[i] + Vector3(0, 0.4, 0.14)), Foundry.RAYS, 0.06, pulse)
	_all._worker(at * Settlement._spot(Vector3(0.2, 0.1, 0.76), PI), "chemist", b["id"], 0.0, 0.05,
		-1.2 + 0.2 * sin(_clock * 2.3) * float(busy))
	if busy and fposmod(_clock, 1.7) < _delta:
		_all.hear("spin", 1500)


func _reactor(b: Dictionary, look: Dictionary, at: Transform3D) -> void:
	var on := Power.is_burning(b)
	var hot := _heat(b, on)
	var lift := Vector3(0, 0.02 + 0.12 * hot + 0.012 * sin(_clock * 2.0) * hot, 0)
	_all.crowd.put("core", at * Transform3D(Basis(Vector3.UP, _clock * 0.5 * hot), Foundry.CORE + lift))
	var beat := 0.8 + 0.2 * sin(_clock * 4.2)
	_all._halo(at * (Foundry.CORE + Vector3(0, 0.25, 0.1)), Foundry.RAYS, 0.05 + 0.09 * hot * beat, 0.2 + 0.8 * hot)
	_all._halo(at * (Foundry.CORE + Vector3(0, 0.96, 0)), Paint.CRYSTAL, 0.07 * beat, hot)
	_all._worker(at * Settlement._spot(Vector3(-0.3, 0.07, 0.78), PI), "chemist", b["id"], 0.0, 0.05,
		-1.1 + 0.15 * sin(_clock * 1.8) * hot)
	if not on:
		return
	look["steam"] = look.get("steam", 0.0) - _delta
	if look["steam"] <= 0.0:
		look["steam"] = randf_range(0.16, 0.3)
		var over := Foundry.TOWER + Vector3(randf_range(-0.12, 0.12), 1.56, randf_range(-0.12, 0.12))
		_all.effects.smoke(at * over, Settlement.SMOKE, 0.034)
	if fposmod(_clock, 2.4) < _delta:
		_all.hear("hum", 2200)
	_send_power(b, at * (Foundry.CORE + Vector3(0, 1.2, 0)))


## Pulses of light fly from the reactor to whoever gets its power.
func _send_power(b: Dictionary, from: Vector3) -> void:
	var use := Power.use_of(b)
	if use == "field":
		return
	for other in _eco.buildings:
		if other["state"] != Economy.State.ACTIVE:
			continue
		var wants: bool = other["type"] == "cannon" if use == "cannons" else Economy.TYPES[other["type"]]["output"] != -1
		if not wants:
			continue
		var to := (_all.look_of(other)["home"] as Transform3D) * Vector3(0, 0.9, 0)
		var k := fposmod(_clock / PULSE + other["id"] * 0.37, 2.0)
		if k < 1.0:
			var here := from.slerp(to, k)
			here += here.normalized() * 0.07 * sin(k * PI)
			_all._halo(here, Paint.CRYSTAL, 0.045, 0.95)
			if randf() < _delta * 26.0:
				_all.effects.add("spark", here, Vector3.ZERO, Paint.CRYSTAL, 0.028, 0.006, 0.35)
		elif k < 1.15:
			_all._halo(to, Paint.CRYSTAL, 0.12 * (1.15 - k) / 0.15, 0.9)


## What shines without a building: uranium in the rock, and the force field
## over the village while a reactor feeds it.
func show_light(delta: float, clock: float) -> void:
	for t in _veins:
		# Over the fog as well: it is all one knows of a place nobody has been to.
		var high := 1.09 if Sight.clear(_eco, t) else OVER_FOG
		_all._halo(_eco.planet.centers[t] * high, Foundry.RAYS, 0.13 + 0.025 * sin(clock * 1.7), 0.55)
	_field = move_toward(_field, float(_eco.screen < 1.0), delta * 1.2)
	if _field <= 0.0:
		return
	var foot := _eco.planet.centers[_eco.capsule()["tile"]] * 0.97
	var spring := 1.0 + 0.06 * sin(_field * 14.0) * (1.0 - _field)
	var hit := 0.0
	for b in _eco.buildings:
		hit = maxf(hit, 1.0 - (_eco.time - b["hit_at"]) * 2.5)
	var tint := Color(0.45, 0.85, 1.0).lerp(Color.WHITE, 0.5 * maxf(hit, 0.0))
	_all.crowd.put("field", Transform3D(Basis.from_scale(Vector3.ONE * FIELD * _field * spring), foot),
		Color(tint, (0.4 + 0.4 * maxf(hit, 0.0)) * _field))


## Steel plates or two barrels on a watch post; the barrels follow whoever it
## shoots at.
func show_fitting(b: Dictionary, at: Transform3D, foe: Vector3) -> void:
	if b["fitting"] == "plate":
		_all.crowd.put("mail", at)
		return
	var ahead := Vector3(sin(_clock * 0.5 + b["id"]), 0.0, cos(_clock * 0.5 + b["id"]))
	if foe != Vector3.ZERO:
		ahead = at.affine_inverse() * foe - Vector3(0, 1.5, 0)
		ahead = ahead.normalized()
	var now: Vector3 = (_aims.get(b["id"], ahead) as Vector3).lerp(ahead, 1.0 - exp(-_delta * 9.0))
	if now.length_squared() < 0.01 or absf(now.normalized().y) > 0.97:
		now = ahead
	_aims[b["id"]] = now.normalized()
	var turn := Basis.looking_at(-now.normalized(), Vector3.UP)
	# They sit on the roof, under the crystal.
	_all.crowd.put("twin", at * Transform3D(turn, Vector3(0, 1.84, 0)))
