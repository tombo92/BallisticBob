class_name Warfront
extends Node3D
## The Fizzer camps on Bob's planet, the squads on their way there and the
## Glimmer who cleans the poisoned ground, drawn every frame. Each kind of warrior has its colour, shown on
## the suit and as a light over the head.

const TINT := {"guard": Color(0.92, 0.34, 0.32), "shield": Color(0.35, 0.65, 1.0),
	"thrower": Color(1.0, 0.82, 0.25), "hopper": Color(1.0, 0.45, 0.75),
	"sword": Color(0.35, 0.65, 1.0), "archer": Color(0.5, 0.9, 0.35),
	"ram": Color(1.0, 0.6, 0.3), "catapult": Color(1.0, 0.82, 0.25)}
const JOB := {"guard": "guard", "sword": "sword", "archer": "archer", "ram": "shieldbearer", "catapult": "thrower"}
const TOWER := 0.14
const MACHINE := 1.55  ## size of the cold machine
const SHOT_FLIES := 0.4  ## seconds a shot of a tower is in the air
const BLOW := 1.1  ## seconds of one swing in close combat
const HIT := 0.56  ## share of the swing at which it lands
const CHARGE := 0.6  ## seconds the front rank takes to close in
const RANK := 0.42  ## tiles from one pair of a squad to the next
const FRONT := 4  ## warriors of a squad who fight man to man
const CHIEF := 1.9  ## size of a chieftain
const STAR := Color(1.0, 0.88, 0.45)

var effects := Effects.new()

var _view: PlanetView
var _army: Army
var _crowd := Crowd.new()
var _folk: Folk
var _bouts: Bouts
var _raiders: Raiders  ## null where there are no Inkcaps
var _clock := 0.0
var _delta := 0.0
var _since := {}  ## squad id -> when its fight began
var _guards := {}  ## camp id -> guards seen last, to notice who falls
var _knocked := {}  ## guard (camp id, index) -> seconds since a blow landed on it

func _init(view: PlanetView) -> void:
	_view = view
	_army = view.level.army
	add_child(_crowd)
	add_child(effects)
	_folk = Folk.new(_crowd)
	_crowd.add_kind("bolt", Creatures.mesh("bolt"), Materials.shaded("solid"), true, false)
	_crowd.add_kind("chief_crown", Creatures.mesh("chief_crown"), Materials.shaded("solid"), true)
	for name in ["foe_tower", "rubble"]:
		var mesh: Mesh = Houses.part_mesh(name) if name == "rubble" else Creatures.mesh(name)
		_crowd.add_kind(name, mesh, Materials.shaded("solid"), true)
	for kind: String in Army.ENGINES:
		_crowd.add_kind("engine_" + kind, Houses.part_mesh("engine_" + kind), Materials.shaded("solid"), true)
	_crowd.add_signs()
	if _army != null and _army.captain != null:
		_crowd.add_kind("banner", Creatures.mesh("banner"), Materials.shaded("solid"), true)
		_crowd.add_kind("cold_tower", Warmth.tower_mesh(), Materials.shaded("solid"), true)
	TarFoe.add_kinds(_crowd)
	if view.eco.ink != null:
		Inkcaps.add_kinds(_crowd)
		Inkcaps.add_houses(_crowd)
		_raiders = Raiders.new(view, _crowd, _folk, effects)
	_bouts = Bouts.new(view, _crowd, _folk, effects)
	_bouts.raiders = _raiders


func show_state(delta: float, part: float, eye: Vector3, screen: Basis) -> void:
	_clock += delta
	_delta = delta
	_folk.clock = _clock
	_folk.age = Upgrades.age(_view.eco)
	_crowd.begin()
	for key in _knocked:
		_knocked[key] += delta
	if _army != null:
		for camp in _army.camps:
			if Sight.clear(_view.eco, camp["tile"]):
				_camp(camp, eye, screen)
		for squad in _army.squads:
			_squad(squad, part, eye)
		for post in _army.posts:
			_post(post, eye)
	if _raiders != null:
		_raiders.show(part, delta, screen, eye)
	_bouts.show(part, delta, eye)
	var blight := _view.eco.blight
	if blight != null and blight.cleaning != -1:
		_cleaner(blight.cleaning, eye)
	if blight != null:
		for nest: int in blight.nests():
			_nest(nest)
	if _view.eco.ink != null:
		_ink(eye)
	_crowd.finish()
	effects.update(delta)


## A spot that has grown into a nest: a wide puddle with swelling bubbles.
func _nest(tile: int) -> void:
	var up: Vector3 = _view.planet.centers[tile]
	var side: Vector3 = Flora.tangent(up)
	var at := Transform3D(Basis(side, up, side.cross(up)).scaled(Vector3.ONE * 0.16), _ground(up))
	_crowd.put("tar_puddle", at * Transform3D(Basis.from_scale(Vector3(2.2, 1.4, 2.2)), Vector3.ZERO))
	for i in 5:
		var k := fposmod(_clock * 0.5 + i * 0.2, 1.0)
		var spot := Vector3(cos(i * 2.4) * 0.3, 0.1 + k * 0.1, sin(i * 2.4) * 0.3)
		_crowd.put("tar_bubble", at * Transform3D(Basis.from_scale(Vector3.ONE * (0.8 + sin(k * PI))), spot))


func _ground(up: Vector3) -> Vector3:
	return up * _view.ground.height_at(up, _view.nearest_tile(up))


func _camp(camp: Dictionary, eye: Vector3, screen: Basis) -> void:
	var up: Vector3 = _view.planet.centers[camp["tile"]]
	var foot: Vector3 = _ground(up)
	var side: Vector3 = Flora.tangent(up)
	_fallen(camp)
	if camp.has("post"):
		return  # a watch post like any other now, drawn with the village
	if camp["razed"]:
		_crowd.put("rubble", Flora.stand(up, foot.length(), side, 0.2))
		return
	var size := TOWER * (MACHINE if camp.get("last", false) else 1.0)
	if camp.has("ink"):
		size = Inkcaps.SIZE
	_crowd.put(_tower_of(camp), Flora.stand(up, foot.length(), side, size))
	var fight: bool = _view.eco.time - camp["hit_at"] < 0.3
	for i in camp["guards"].size():
		_guard(camp, i, fight, eye)
	_shot(camp, foot + up * 0.26, eye)
	if fight:
		var left := 0.0
		for guard in camp["guards"]:
			left += guard["hp"]
		_crowd.bar(foot + up * 0.27, left / Army.full_strength(camp), 0.11, screen, Palette.HURT)


## Where guard `i` of the camp stands.
func _guard_spot(camp: Dictionary, i: int) -> Vector3:
	var up: Vector3 = _view.planet.centers[camp["tile"]]
	var turn := i * TAU / 6.0 + i / 6 * 0.5
	var far := 0.085 + 0.025 * (i / 6)
	# The one in front of the squad is the one it fights.
	var squad := _nearest_squad(camp)
	var ahead := Flora.tangent(up)
	if squad != Vector3.ZERO:
		ahead = (squad - up).slide(up).normalized()
		turn = ((i + 1) / 2) * (0.6 if i % 2 == 0 else -0.6)
	return (up + ahead.rotated(up, turn) * far).normalized()


func _guard(camp: Dictionary, i: int, fight: bool, eye: Vector3) -> void:
	var up: Vector3 = _view.planet.centers[camp["tile"]]
	var guard: Dictionary = camp["guards"][i]
	var chief: bool = guard.get("chief", false)
	var spot := _guard_spot(camp, i)
	var hop: float = absf(sin(_clock * (7.0 if fight else 2.4) + i * 1.7)) * 0.08
	var facing: Vector3 = spot - up
	var lunge := 0.0
	if fight:
		var foe := _nearest_squad(camp)
		if foe != Vector3.ZERO:
			facing = foe - spot
			lunge = Garde.blow(fposmod(_clock / BLOW + i * 0.27 + 0.5, 1.0))
	var since: float = _knocked.get(Vector2i(camp["id"], i), 9.0)
	var knock := maxf(0.0, 1.0 - since * 4.0)
	var size: float = Settlement.U * 0.85 * (CHIEF if chief else 1.0)
	var frame: Transform3D = Flora.stand(spot, _ground(spot).length() + 0.002, facing, size)
	var squash := Basis.from_scale(Vector3(1.0 + knock * 0.3, 1.0 - knock * 0.3, 1.0 + knock * 0.3))
	var pose := Transform3D(Basis(Vector3.RIGHT, -knock * 0.35) * squash, Vector3(0, hop, lunge * 0.4 - knock * 0.35))
	var at := frame * pose
	var glare: float = 1.0 + maxf(0.0, 1.0 - since * 7.0) * 1.6
	if camp.has("ink"):
		_inkcap(camp, guard, i, spot, facing, lunge - knock * 0.35, glare, eye)
		return
	TarFoe.put(_crowd, at, _clock, i * 1.9 + camp["id"], _folk.blink(i * 1.9, 0.25), Color(glare, glare, glare))
	var high := 0.085
	if chief:
		_crowd.put("chief_crown", at)
		high = 0.135
	_crowd.halo(_ground(spot) + spot * high, TINT[guard["kind"]], 0.05 if chief else 0.035, 1.0, eye)


func _tower_of(camp: Dictionary) -> String:
	if camp.has("ink"):
		return "ink_hall" if camp.get("last", false) else "ink_post"
	return "cold_tower" if camp.has("cold") else "foe_tower"


## A guard of the Inkcaps; the eldest is taller than the others.
func _inkcap(camp: Dictionary, guard: Dictionary, i: int, spot: Vector3, facing: Vector3, lunge: float, glare: float,
		eye: Vector3) -> void:
	var chief: bool = guard.get("chief", false)
	var size := Settlement.FOLK * (1.6 if chief else 1.2)
	var frame := Flora.stand(spot, _ground(spot).length() + 0.002, facing, size)
	var at := frame * Transform3D(Basis(Vector3.RIGHT, lunge * 0.5), Vector3(0, 0, lunge * 0.4))
	var sway := sin(_clock * 1.6 + i * 2.1 + camp["id"]) * 0.15
	Inkcaps.put(_crowd, at, guard["kind"], _folk.blink(i * 1.9, Glimmer.EYES), Folk.HANG + sway,
			-1.5 - lunge if lunge > 0.0 else Folk.HANG - sway, 0.0, Color(glare, glare, glare))
	if not _view.eco.ink.peace:
		_crowd.halo(_ground(spot) + spot * (0.15 if chief else 0.11), TINT[guard["kind"]], 0.045 if chief else 0.03, 1.0, eye)


## Puddles where Inkcaps melted away, with a small cap that comes out of them,
## and the ink that runs over a blinded post.
func _ink(eye: Vector3) -> void:
	var ink := _view.eco.ink
	for tile: int in ink.spots:
		var up: Vector3 = _view.planet.centers[tile]
		var grown: float = clampf((_view.eco.time - ink.spots[tile]) / Inkfolk.SPROUT, 0.0, 1.0)
		var at := Flora.stand(up, _ground(up).length() + 0.001, Flora.tangent(up), 0.1)
		var wide := Basis.from_scale(Vector3(2.0, 1.0, 2.0) * (1.2 - grown * 0.6))
		_crowd.put("tar_puddle", at * Transform3D(wide, Vector3.ZERO), Inkcaps.INK * 3.0)
		_crowd.halo(_ground(up) + up * 0.02, Inkcaps.GLOW, 0.03 + 0.04 * grown, 0.5 + 0.3 * sin(_clock * 2.0 + tile), eye)
	for b in _view.eco.buildings:
		if b.get("blind", 0.0) <= 0.0 or b["state"] != Economy.State.ACTIVE:
			continue
		var up: Vector3 = _view.eco.sites.spot(b["tile"])
		for i in 5:
			var k := fposmod(_clock * 0.35 + i * 0.2, 1.0)
			var side := Flora.tangent(up).rotated(up, i * TAU / 5.0)
			var at := Flora.stand((up + side * 0.045).normalized(), _ground(up).length() + 0.17 - 0.1 * k, side, 0.1)
			_crowd.put("tar_bubble", at * Transform3D(Basis.from_scale(Vector3(1.6, 2.4, 1.6)), Vector3.ZERO), Inkcaps.INK * 3.0)


## Bursts what was a guard a moment ago; the chieftain goes with a bang.
func _fallen(camp: Dictionary) -> void:
	var now: int = camp["guards"].size()
	var before: int = _guards.get(camp["id"], now)
	_guards[camp["id"]] = now
	if now >= before:
		return
	var spot := _guard_spot(camp, 0)
	var heart := _ground(spot) + spot * 0.03
	var chief := now == 0
	var ink := camp.has("ink")
	effects.flash(heart, Inkcaps.SKY if ink else Color(0.75, 0.55, 1.0), 0.45 if chief else 0.22, 0.35)
	effects.burst("chip", heart, Inkcaps.INK if ink else Paint.RAUSCHER, 24 if chief else 9,
			0.016 if chief else 0.01, 0.34, 0.9)
	Sfx.play("break" if chief else "fall", 200)
	if chief:
		effects.confetti(heart + spot * 0.08)
		effects.firework(heart + spot * 0.25)
		_view.shake(0.012)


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
	var camp: Dictionary = _army.camps[squad["camp"]]
	var goal: Vector3 = _view.planet.centers[camp["tile"]]
	var to_camp: Vector3 = (goal - way).slide(way).normalized()
	var fight: bool = squad["fighting"] and not camp["guards"].is_empty()
	var charged := 0.0
	if fight:
		if not _since.has(squad["id"]):
			_since[squad["id"]] = _clock
		charged = smoothstep(0.0, CHARGE, _clock - _since[squad["id"]])
	else:
		_since.erase(squad["id"])
	if _army.captain != null and _army.captain.squad == squad["id"]:
		_captain(squad, part, goal, fight, eye)
	for row in squad["units"].size():
		var ahead := to_camp
		var kind: String = squad["units"][row]["kind"]
		# Two abreast, each pair a little behind the one before, along the way.
		var march := _march(squad, part, row)
		if march.is_empty():
			continue  # not out of the ship yet
		var up: Vector3 = march[0]
		if not fight:
			ahead = march[1]
		if fight and row < FRONT and not kind in Army.SHOOTERS:
			_duel(camp, row, kind, up, charged, eye)
			continue
		var at := _ground(up)
		var frame: Transform3D = Flora.stand(up, at.length() + 0.002, ahead, Settlement.FOLK * 1.15)
		var step: float = _clock * 12.0 + row * 2.0
		if fight and kind == "archer":
			_shooting(camp, row, frame, at, up, eye)
		elif fight:
			var cheer := absf(sin(_clock * 5.0 + row * 1.3))
			var jump := frame * Transform3D(Basis.IDENTITY, Vector3(0, cheer * 0.12, 0))
			_folk.put(jump, JOB[kind], row, -2.6 * cheer, -2.6 * cheer)
		else:
			_folk.put(frame, JOB[kind], row, -sin(step) * 0.6, sin(step) * 0.6, step)
		if kind in Army.ENGINES:
			_engine(camp, kind, row, frame, at, up, fight, eye)
		_crowd.halo(at + up * 0.085, TINT[kind], 0.035, 1.0, eye)


## The captain with the banner: ahead of them on the way, behind the front rank
## in the fight. One sees on him what was ordered.
func _captain(squad: Dictionary, part: float, goal: Vector3, fight: bool, eye: Vector3) -> void:
	var march := _march(squad, part, 3 if fight else -2)
	if march.is_empty():
		march = _march(squad, part, 0)
	if march.is_empty():
		return
	var up: Vector3 = march[0]
	var ahead: Vector3 = (goal - up).slide(up).normalized() if fight else march[1]
	var order := _army.captain.order
	var foot := _ground(up)
	var step := 0.0 if fight or order == "hold" else _clock * (18.0 if order == "storm" else 12.0)
	var frame: Transform3D = Flora.stand(up, foot.length() + 0.002, ahead, Settlement.FOLK * 1.35)
	var wave := sin(_clock * (9.0 if order == "storm" else 3.0))
	var lift := -2.5 if order == "storm" else -1.5
	_folk.put(frame, "guard", 40, -1.9 if order == "hold" else sin(step) * 0.5, lift, step)
	var lean := Basis(Vector3.RIGHT, 0.5 if order == "storm" else 0.0) * Basis(Vector3.BACK, wave * 0.1)
	_crowd.put("banner", frame * Transform3D(lean.scaled(Vector3.ONE * 0.85), Vector3(0.19, 0.04, 0.05)))
	_crowd.halo(foot + up * 0.15, STAR, 0.05, 1.0, eye)
	if order == "":
		return
	var tint := STAR if order == "storm" else TINT["shield"]
	for i in 8:
		var k := fposmod(_clock * 1.4 + i / 8.0, 1.0) if order == "storm" else 0.5
		var out := Flora.tangent(up).rotated(up, i * TAU / 8.0 + _clock * (0.0 if order == "storm" else 0.8))
		_crowd.halo(foot + out * (0.03 + 0.08 * k) + up * 0.015, tint, 0.035, 1.2 * (1.0 - absf(k - 0.5)), eye)


## Where warrior `row` of the squad walks and where he looks: [up, ahead], or
## empty while he has not set off.
func _march(squad: Dictionary, part: float, row: int) -> Array:
	var path: PackedInt32Array = squad["path"]
	var home: bool = squad.get("home", false)
	@warning_ignore("integer_division")
	var lag := (row / 2) * RANK
	var at: float = lerpf(squad["before"], squad["pos"], part) + (lag if home else -lag)
	if at < 0.0 or at > path.size() - 1.0:
		return []
	var here := _on_way(path, at)
	var ahead := (_on_way(path, at + 0.35) - _on_way(path, at - 0.35)).slide(here).normalized()
	if home:
		ahead = -ahead
	var side := here.cross(ahead) * (0.024 if row % 2 == 0 else -0.024)
	return [(here + side).normalized(), ahead]


## The way with its corners rounded off.
func _on_way(path: PackedInt32Array, at: float) -> Vector3:
	var sum := Vector3.ZERO
	for off: float in [-0.5, 0.0, 0.5]:
		var pos := clampf(at + off, 0.0, path.size() - 1.0)
		var i := mini(int(pos), path.size() - 2)
		sum += _view.planet.centers[path[i]].slerp(_view.planet.centers[path[i + 1]], pos - i)
	return sum.normalized()


## An archer draws the bow and lets an arrow fly over the heads of the others.
func _shooting(camp: Dictionary, row: int, frame: Transform3D, at: Vector3, up: Vector3, eye: Vector3) -> void:
	var k := fposmod(_clock / (BLOW * 1.3) + row * 0.29, 1.0)
	var drawn := smoothstep(0.1, HIT, k) if k < HIT else 0.0
	_folk.put(frame, JOB["archer"], row, -1.55, -1.2 + 0.5 * drawn)
	if k < HIT or k > HIT + 0.3:
		return
	var spot := _guard_spot(camp, row % camp["guards"].size())
	Garde.arrow(_crowd, at + up * 0.06, _ground(spot) + spot * 0.03, (k - HIT) / 0.3, _folk.age, TINT["archer"], eye)


## A ram beside its Glimmer swings, a catapult throws.
func _engine(camp: Dictionary, kind: String, row: int, frame: Transform3D, at: Vector3, up: Vector3, fight: bool,
		eye: Vector3) -> void:
	var k := fposmod(_clock / (BLOW * 1.6) + row * 0.21, 1.0)
	var swing := Garde.blow(k) if fight else 0.0
	var shift := Vector3(0, 0, 0.62 + (swing * 0.4 if kind == "ram" else 0.0))
	_crowd.put("engine_" + kind, frame * Transform3D(Basis.IDENTITY, shift))
	if kind != "catapult" or not fight or k < HIT or k > HIT + 0.3:
		return
	var spot := _guard_spot(camp, 0)
	Garde.shot(_crowd, at + up * 0.075, _ground(spot) + spot * 0.03, (k - HIT) / 0.3, _folk.age, TINT[kind], eye)


## One of the front rank against a guard: draws back, strikes, and the guard
## flies back in a star of sparks.
func _duel(camp: Dictionary, row: int, kind: String, from: Vector3, charged: float, eye: Vector3) -> void:
	var i: int = row % camp["guards"].size()
	var mark := _guard_spot(camp, i)
	var big: float = CHIEF if camp["guards"][i].get("chief", false) else 1.0
	var out := (from - mark).slide(mark).normalized()
	out = out.rotated(mark, (row / camp["guards"].size()) * 0.9)
	var close := (mark + out * 0.03 * (0.6 + 0.4 * big)).normalized()
	var up := from.slerp(close, charged).normalized()
	var at := _ground(up)
	var k := fposmod(_clock / BLOW + i * 0.27 + row * 0.05, 1.0)
	var push := Garde.blow(k) * charged
	var frame: Transform3D = Flora.stand(up, at.length() + 0.002, (mark - up).slide(up), Settlement.FOLK * 1.15)
	var lean := Transform3D(Basis(Vector3.RIGHT, push * 0.55), Vector3(0, maxf(0.0, push) * 0.12, push * 0.45))
	var arm := -2.9 if push < 0.0 else lerpf(-2.9, -0.7, clampf(push / 0.55, 0.0, 1.0))
	var step := _clock * 16.0 if charged < 1.0 else 0.0
	_folk.put(frame * lean, JOB[kind], row, -1.3, arm, step)
	_crowd.halo(at + up * 0.085, TINT[kind], 0.035, 1.0, eye)
	if kind == "ram":
		_crowd.put("engine_ram", frame * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.3 + push * 0.5)))
	if charged < 1.0 or k < HIT or k - _delta / BLOW >= HIT:
		return
	_knocked[Vector2i(camp["id"], i)] = 0.0
	var contact := _ground(mark.slerp(up, 0.4)) + mark * 0.035 * big
	effects.flash(contact, STAR, 0.14 * big, 0.16)
	effects.burst("spark", contact, STAR, 8, 0.022, 0.3, 0.3)
	effects.dust(_ground(mark), Settlement.DUST, 3, 0.014, 0.08)
	Sfx.play("bite", 180)
