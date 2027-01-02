class_name Fallen
extends RefCounted
## Whoever has just been beaten, until nothing is left. A Glimmer staggers,
## falls on the back and goes up in lights; a Fizzer swells, bursts and runs out
## into a puddle that dries; an Inkcap sinks to the knees and melts away.

const MOST := 24
const LASTS := {"folk": 3.0, "tar": 2.6, "ink": 2.2}
const LIGHT := Color(0.8, 1.0, 0.9)
const LIES := 0.75  ## seconds until a Glimmer lies on the ground
const BURSTS := 0.32  ## and until a Fizzer bursts

var _effects: Effects
var _all: Array[Dictionary] = []  ## {kind, at, age, own, job, extra, native, turn}


func _init(effects: Effects) -> void:
	_effects = effects


## A Glimmer at `at` (feet on the ground, facing the foe). `engine` is the war
## engine that breaks with him, if any. With a wall behind him he falls `aside`.
func folk(at: Transform3D, job: String, own: int, engine := "", native := false, aside := false) -> void:
	var turn: float = [0.0, 0.5, -0.5][own % 3] if not aside else 1.5 if own % 2 == 0 else -1.5
	_add({"kind": "folk", "at": at, "own": own, "job": job, "extra": engine, "native": native, "turn": turn})
	Sfx.play("fall", 200)


## A Fizzer; `wears` is its crown or armour, if any.
func tar(at: Transform3D, own: int, wears := "") -> void:
	_add({"kind": "tar", "at": at, "own": own, "extra": wears})


func ink(at: Transform3D, own: int, kind: String) -> void:
	_add({"kind": "ink", "at": at, "own": own, "job": kind})
	Sfx.play("zap", 60)


func _add(one: Dictionary) -> void:
	one["age"] = 0.0
	_all.append(one)
	if _all.size() > MOST:
		_all.pop_front()


func count() -> int:
	return _all.size()


func clear() -> void:
	_all.clear()


## Draws them into the crowd of `folk`.
func show(crowd: Crowd, folk: Folk, delta: float, eye: Vector3) -> void:
	for one in _all.duplicate():
		var before: float = one["age"]
		one["age"] += delta
		if one["age"] >= LASTS[one["kind"]]:
			_all.erase(one)
			continue
		match one["kind"]:
			"folk":
				_glimmer(crowd, folk, one, before, eye)
			"tar":
				_fizzer(crowd, one, before)
			"ink":
				_inkcap(crowd, one, before)


static func _passes(one: Dictionary, before: float, moment: float) -> bool:
	return before < moment and one["age"] >= moment


func _glimmer(crowd: Crowd, folk: Folk, one: Dictionary, before: float, eye: Vector3) -> void:
	var t: float = one["age"]
	var at: Transform3D = one["at"]
	var drop := clampf((t - 0.25) / (LIES - 0.25), 0.0, 1.0)
	drop = drop * drop
	var bounce := sin(clampf((t - LIES) / 0.25, 0.0, 1.0) * PI) * 0.1
	var gone := smoothstep(1.7, LASTS["folk"], t)
	# Over the heels onto the back, the thick of the body on the ground.
	var tilt := Basis(Vector3.UP, one["turn"] * drop) * Basis(Vector3.RIGHT, -(PI / 2.0 - 0.12) * drop + bounce)
	var place := Transform3D(tilt, Vector3(0, 0.075 * drop - 0.16 * gone, -0.12 * minf(1.0, t * 3.0)))
	var pose := Moves.pose("stagger", lerpf(Moves.HIT, 0.62, minf(1.0, t / 0.25))).duplicate()
	pose[Moves.P.RIGHT] = lerpf(pose[Moves.P.RIGHT], -2.5, drop)
	pose[Moves.P.LEFT] = lerpf(pose[Moves.P.LEFT], -2.1, drop)
	pose[Moves.P.PITCH] *= 1.0 - drop
	pose[Moves.P.AHEAD] = 0.0
	var was := folk.native
	folk.native = one["native"]
	folk.act(at * place * Transform3D(Basis.from_scale(Vector3.ONE * (1.0 - 0.6 * gone)), Vector3.ZERO), one["job"],
			one["own"], pose, 1.0 + 1.5 * maxf(0.0, 1.0 - t * 5.0), t > 0.5)
	folk.native = was
	if one["extra"] != "":
		var lean := Basis(Vector3.BACK, 0.5 * drop) * Basis(Vector3.RIGHT, 0.2 * drop)
		crowd.put(one["extra"], at * Transform3D(lean, Vector3(0, -0.5 * gone, 0.62)))
	var foot := at.origin
	var up := foot.normalized()
	if _passes(one, before, LIES):
		_effects.dust(foot, Settlement.DUST, 8, 0.016, 0.07)
		if one["extra"] != "":
			_effects.burst("chip", foot + up * 0.03, Paint.WOOD_PALE, 12, 0.012, 0.25, 1.0)
	if t > 1.5:
		var k := clampf((t - 1.5) / 1.5, 0.0, 1.0)
		crowd.halo(foot + up * (0.02 + 0.13 * k), LIGHT, 0.045, 1.3 * sin(k * PI), eye)
		if int(t * 9.0) != int(before * 9.0):
			var out := Flora.tangent(up).rotated(up, t * 31.0)
			_effects.add("spark", foot + out * 0.02, up * 0.07 + out * 0.012, LIGHT, 0.02, 0.008, 1.1)


func _fizzer(crowd: Crowd, one: Dictionary, before: float) -> void:
	var t: float = one["age"]
	var at: Transform3D = one["at"]
	var up := at.origin.normalized()
	var big := at.basis.y.length() / Settlement.U
	var swell := smoothstep(0.0, BURSTS, t)
	var melt := smoothstep(BURSTS, 1.1, t)
	var dry := smoothstep(1.5, LASTS["tar"], t)
	if melt < 1.0:
		# It shakes and blows itself up, then runs out from the top.
		var shake := sin(t * 70.0) * 0.06 * swell * (1.0 - melt)
		var tall := lerpf(1.0 + 0.22 * swell, 0.05, melt)
		var wide := lerpf(1.0 + 0.16 * swell, 1.45, melt)
		var soft := at * Transform3D(Basis(Vector3.BACK, shake) * Basis(Vector3.RIGHT, -0.2 * swell * (1.0 - melt))
				* Basis.from_scale(Vector3(wide, tall, wide)), Vector3.ZERO)
		var glare := 1.0 + 1.3 * swell * (1.0 - melt)
		crowd.put("rauscher", soft, Color(glare, glare, glare))
		crowd.put("rauscher_eye", soft * Transform3D(Basis.from_scale(Vector3(1.0, maxf(0.05, 1.0 - melt * 1.6), 1.0)),
				Vector3(0, 0.25 * minf(0.95, melt * 1.6), 0)))
	var pool := (1.0 + 0.9 * melt) * (1.0 - dry)
	crowd.put("tar_puddle", at * Transform3D(Basis.from_scale(Vector3(pool, 1.0 + melt, pool)), Vector3.ZERO))
	for i in 4 if melt > 0.3 else 0:
		var k := fposmod(t * 1.6 + i * 0.27, 1.0)
		var spot := Vector3(cos(i * 2.4 + one["own"]), 0, sin(i * 2.4 + one["own"])) * 0.26 * pool
		crowd.put("tar_bubble", at * Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.01, sin(k * PI) * (1.0 - dry))), spot))
	if one["extra"] != "":
		# What it wore drops into the puddle and sinks.
		var sink := Vector3(0.1 * melt, -0.3 * melt * melt - 0.35 * dry, 0.12 * melt)
		crowd.put(one["extra"], at * Transform3D(Basis(Vector3.BACK, -0.5 * melt), sink))
	if _passes(one, before, BURSTS):
		Sfx.play("zap", 60)
		var heart := at.origin + up * 0.035 * big
		_effects.flash(heart, Color(0.75, 0.55, 1.0), 0.24 * big, 0.3)
		_effects.dust(heart, Settlement.GLOOM, 7, 0.025, 0.1)
		_effects.burst("chip", heart, Paint.RAUSCHER, 14, 0.011 * big, 0.3, 1.0)
		_effects.burst("spark", heart, Paint.EYE, 5, 0.025, 0.24, 0.5)


func _inkcap(crowd: Crowd, one: Dictionary, before: float) -> void:
	var t: float = one["age"]
	var at: Transform3D = one["at"]
	var kneel := smoothstep(0.1, 0.5, t)
	var melt := smoothstep(0.5, 1.35, t)
	var dry := smoothstep(1.4, LASTS["ink"], t)
	var glare := 1.0 + 1.6 * maxf(0.0, 1.0 - t * 5.0)
	if melt < 1.0:
		var wide := 1.0 + 0.5 * melt
		var soft := Transform3D(Basis(Vector3.RIGHT, 0.35 * kneel) * Basis.from_scale(Vector3(wide, 1.0 - 0.96 * melt, wide)),
				Vector3(0, -0.07 * kneel * (1.0 - melt), -0.1 * minf(1.0, t * 4.0)))
		var pose := Moves.pose("stagger", lerpf(Moves.HIT, 0.7, minf(1.0, t / 0.3))).duplicate()
		pose[Moves.P.RIGHT] = lerpf(pose[Moves.P.RIGHT], 0.1, kneel)
		pose[Moves.P.LEFT] = lerpf(pose[Moves.P.LEFT], 0.1, kneel)
		var lids := 0.9 * kneel
		var shut := Transform3D(Basis.from_scale(Vector3(1.0, 1.0 - lids, 1.0)), Vector3(0, Glimmer.EYES * lids, 0))
		Inkcaps.act(crowd, at * soft, one["job"], shut, pose, Color(glare, glare, glare))
	var pool := 0.9 * melt * (1.0 - dry)
	if pool > 0.0:
		crowd.put("tar_puddle", at * Transform3D(Basis.from_scale(Vector3(pool, 1.0, pool)), Vector3.ZERO), Inkcaps.INK * 3.0)
	if _passes(one, before, 0.6):
		var heart := at.origin + at.origin.normalized() * 0.03
		_effects.burst("chip", heart, Inkcaps.INK, 12, 0.011, 0.26, 0.9)
		_effects.burst("spark", heart, Inkcaps.GLOW, 6, 0.022, 0.2, 0.6)
