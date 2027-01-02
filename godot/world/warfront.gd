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
const BLOW := 1.1  ## seconds of one swing of a war engine
const HIT := 0.56  ## share of the swing at which it lands
const RANK := 0.42  ## tiles from one pair of a squad to the next
const FRONT := 4  ## warriors of a squad who fight man to man
const CHIEF := 1.9  ## size of a chieftain
const STAR := Color(1.0, 0.88, 0.45)
const SHOT_BEATS := 0.3  ## share of a beat that an arrow flies
const BRAWL := [0.0, 0.95, -0.95, 1.9]  ## where those stand who take on one Fizzer together, in radians

var effects := Effects.new()

var _view: PlanetView
var _army: Army
var _crowd := Crowd.new()
var _folk: Folk
var _bouts: Bouts
var _raiders: Raiders  ## null where there are no Inkcaps
var _clock := 0.0
var _delta := 0.0
var _eye := Vector3.ZERO
var _screen := Basis.IDENTITY
var _cast := Cast.new()
var _fallen := Fallen.new(effects)
var _front := {}  ## camp id -> how many fight man to man there, as drawn last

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
		_raiders = Raiders.new(view, _crowd, _folk, effects, _fallen)
	_bouts = Bouts.new(view, _crowd, _folk, effects, _fallen)
	_bouts.raiders = _raiders


## After the player was away: who fell meanwhile does not fall again.
func catch_up() -> void:
	_cast = Cast.new()
	_fallen.clear()
	_bouts.catch_up()
	if _raiders != null:
		_raiders.catch_up()


func show_state(delta: float, part: float, eye: Vector3, screen: Basis) -> void:
	_clock = _view.settlement.clock()  # one for all, or blow and parry would not meet
	_delta = delta
	_eye = eye
	_screen = screen
	_folk.clock = _clock
	_folk.age = Upgrades.age(_view.eco)
	_crowd.begin()
	_cast.begin()
	_bouts.begin(_clock, delta, eye, screen)
	if _army != null:
		for camp in _army.camps:
			if Sight.clear(_view.eco, camp["tile"]):
				_camp(camp)
		_front.clear()
		for squad in _army.squads:
			_squad(squad, part)
		for post in _army.posts:
			_post(post, eye)
	if _raiders != null:
		_raiders.show(part, _clock, delta, screen, eye)
	_bouts.show(part)
	for p in _view.eco.patrols.out if _view.eco.patrols != null else []:
		_patrol(p, part)
	var blight := _view.eco.blight
	if blight != null and blight.cleaning != -1:
		_cleaner(blight.cleaning, eye)
	if blight != null:
		for nest: int in blight.nests():
			_nest(nest)
	if _view.eco.ink != null:
		_ink(eye)
	for mind in _cast.fallen():
		_falls(mind)
	_fallen.show(_crowd, _folk, delta, eye)
	_crowd.finish()
	effects.update(delta)


## Where Fizzer or Inkcap `id` is drawn, as a unit vector, or ZERO.
func foe_at(id: int) -> Vector3:
	return _bouts.foe_at(id)


## Which way Fizzer `id` at `up` has to look to face whoever holds it up, or ZERO.
func rival_of(id: int, up: Vector3) -> Vector3:
	var eco := _view.eco
	for w in eco.garrison.walkers if eco.garrison != null else []:
		if w.get("foe", -1) == id:
			return eco.garrison.walker_dir(w) - up
	for squad in _army.squads if _army != null else []:
		if squad.get("foe", -1) == id:
			return _army.squad_dir(squad) - up
	for p in eco.patrols.out if eco.patrols != null else []:
		if p["foe"] == id:
			return eco.patrols.dir_of(p) - up
	return Vector3.ZERO


## A patrol that has met somebody. While it walks it is drawn by Scouting.
func _patrol(p: Dictionary, part: float) -> void:
	var foe := foe_at(p["foe"])
	if foe != Vector3.ZERO:
		_bouts.strike(_view.eco.patrols.dir_of(p, part), foe, JOB[p["man"].get("kind", "guard")], p["foe"])


## Share of the strength that a warrior has left: {hp, kind, rank}, as the simulation keeps him.
static func strength(unit: Dictionary) -> float:
	if unit.get("kind", "guard") == "guard":
		return unit["hp"] / (Garrison.HP * Garrison.RANKS[unit.get("rank", 0)])
	return unit["hp"] / Army.HP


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


func _camp(camp: Dictionary) -> void:
	var up: Vector3 = _view.planet.centers[camp["tile"]]
	var foot: Vector3 = _ground(up)
	var side: Vector3 = Flora.tangent(up)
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
		_guard(camp, i, fight)
	_shot(camp, foot + up * 0.26, _eye)
	if fight:
		var left := 0.0
		for guard in camp["guards"]:
			left += guard["hp"]
		_crowd.bar(foot + up * 0.27, left / Army.full_strength(camp), 0.11, _screen, Palette.HURT)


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
		turn = ((i + 1) / 2) * (0.72 if i % 2 == 0 else -0.72)
	return (up + ahead.rotated(up, turn) * far).normalized()


## Guard `i` of the camp. Those who have somebody before them fight, the others
## wait, or spit at archers whom nobody covers.
func _guard(camp: Dictionary, i: int, fight: bool) -> void:
	var guard: Dictionary = camp["guards"][i]
	var chief: bool = guard.get("chief", false)
	var mind := _cast.of("camp%d" % camp["id"], guard)
	var spot := Cast.glide(mind, _guard_spot(camp, i), _delta)
	var foe := _nearest_squad(camp) if fight else Vector3.ZERO
	var facing: Vector3 = foe - spot if foe != Vector3.ZERO else spot - _view.planet.centers[camp["tile"]]
	var ink := camp.has("ink")
	var size: float = Settlement.FOLK * (1.6 if chief else 1.2) if ink else Settlement.U * 0.85 * (CHIEF if chief else 1.0)
	var frame: Transform3D = Flora.stand(spot, _ground(spot).length() + 0.002, facing, size)
	mind["frame"] = frame
	mind["camp"] = camp
	var id := _fight_of(camp, i)
	var now := Moves.turn(_clock, id)
	var front: int = _front.get(camp["id"], 0)
	var busy := foe != Vector3.ZERO and not Cast.runs(mind)
	var duel := busy and i < front
	var spits := busy and front == 0 and i == 0
	var hit: bool = duel and now["ours"] and now["k"] >= Moves.HIT
	var glare: float = 1.0 + maxf(0.0, 1.0 - (now["k"] - Moves.HIT) * 6.0) * 1.3 if hit else 1.0
	var lit := Color(glare, glare, glare)
	if not duel and not spits:
		_guard_waits(camp, mind, i, frame, foe != Vector3.ZERO)
	elif spits:
		_act(camp, guard, i, frame, Moves.pose("hurl" if not now["ours"] else "stagger", now["k"]), lit)
		_spit(now, frame, foe)
	else:
		var ways := Moves.INK if ink else Moves.TAR
		var parry := "block" if ink and guard["kind"] == "shield" else "stagger"
		_act(camp, guard, i, frame, Moves.fight(now, id, false, ways, parry), lit)
		if not now["ours"]:
			var reach := func(p: PackedFloat32Array) -> Vector3: return Folk.tip(frame, p) if ink else TarFoe.fist(frame, p)
			Moves.trail(_crowd, now, Moves.pick(ways, now["n"], id), reach, Inkcaps.GLOW if ink else Paint.EYE, 0.026, _eye)
	var head := frame.origin + spot * ((0.15 if chief else 0.11) if ink else 0.135 if chief else 0.085)
	if not ink or not _view.eco.ink.peace:
		_crowd.halo(head, TINT[guard["kind"]], 0.05 if chief else 0.035, 1.0, _eye)
	var whole := Army.HP * (Army.CHIEF_HP if chief else 1.0)
	_crowd.health(head + spot * 0.015, guard["hp"] / whole, _screen, Palette.HURT, 0.07 if chief else 0.05)


## The number of the fight of guard `i`, the same for him and for who stands before him.
static func _fight_of(camp: Dictionary, i: int) -> int:
	return camp["id"] * 7 + i


## A guard who has nothing to do, or still runs to his place.
func _guard_waits(camp: Dictionary, mind: Dictionary, i: int, frame: Transform3D, alarm: bool) -> void:
	var guard: Dictionary = mind["one"]
	if alarm:
		_act(camp, guard, i, frame, Moves.wait(_clock * 1.4, i * 1.7 + camp["id"]), Color.WHITE)
		return
	if camp.has("ink"):
		var sway := sin(_clock * 1.6 + i * 2.1 + camp["id"]) * 0.15
		var step := _clock * 14.0 if Cast.runs(mind) else 0.0
		var blink := _folk.blink(i * 1.9, Glimmer.EYES)
		Inkcaps.put(_crowd, frame, guard["kind"], blink, Folk.HANG + sway, Folk.HANG - sway, step)
		return
	var hop: float = absf(sin(_clock * (7.0 if Cast.runs(mind) else 2.4) + i * 1.7)) * 0.08
	var at := frame * Transform3D(Basis.IDENTITY, Vector3(0, hop, 0))
	TarFoe.put(_crowd, at, _clock, i * 1.9 + camp["id"], _folk.blink(i * 1.9, 0.25))
	if guard.get("chief", false):
		_crowd.put("chief_crown", at)


func _act(camp: Dictionary, guard: Dictionary, i: int, frame: Transform3D, pose: PackedFloat32Array,
		lit: Color) -> void:
	if camp.has("ink"):
		Inkcaps.act(_crowd, frame, guard["kind"], _folk.blink(i * 1.9, Glimmer.EYES), pose, lit)
		return
	TarFoe.act(_crowd, frame, _clock, i * 1.9 + camp["id"], _folk.blink(i * 1.9, 0.25), pose, lit)
	if guard.get("chief", false):
		_crowd.put("chief_crown", frame * Moves.body(pose))


## A lump of tar on its way to the squad at `foe`.
func _spit(now: Dictionary, frame: Transform3D, foe: Vector3) -> void:
	var k: float = (now["k"] - Moves.HIT) / SHOT_BEATS
	if now["ours"] or k < 0.0 or k > 1.0:
		return
	var to := _ground(foe) + foe * 0.035
	Garde.shot(_crowd, frame * Vector3(0, 0.5, 0.3), to, k, 1, Palette.HURT, _eye)
	if k + _delta / Moves.BEAT / SHOT_BEATS >= 1.0:
		effects.burst("chip", to, Paint.RAUSCHER, 6, 0.008, 0.2, 0.6)
		effects.flash(to, Palette.HURT, 0.1, 0.15)


func _tower_of(camp: Dictionary) -> String:
	if camp.has("ink"):
		return "ink_hall" if camp.get("last", false) else "ink_post"
	return "cold_tower" if camp.has("cold") else "foe_tower"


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


## Somebody of a camp, a squad or a hide-out has fallen; a chieftain goes with a bang.
func _falls(mind: Dictionary) -> void:
	var one: Dictionary = mind["one"]
	var frame: Transform3D = mind["frame"]
	if not mind.has("camp"):
		var engine: String = "engine_" + one["kind"] if one["kind"] in Army.ENGINES else ""
		_fallen.folk(frame, JOB[one["kind"]], hash(frame.origin) % 1000, engine)
		return
	var chief: bool = one.get("chief", false)
	var ink: bool = mind["camp"].has("ink")
	if ink:
		_fallen.ink(frame, 0, one["kind"])
	else:
		_fallen.tar(frame, hash(frame.origin) % 1000, "chief_crown" if chief else "")
	if not chief:
		return
	var spot := frame.origin.normalized()
	var heart := frame.origin + spot * 0.03
	effects.flash(heart, Inkcaps.SKY if ink else Color(0.75, 0.55, 1.0), 0.45, 0.35)
	effects.burst("chip", heart, Inkcaps.INK if ink else Paint.RAUSCHER, 24, 0.016, 0.34, 0.9)
	effects.confetti(heart + spot * 0.08)
	effects.firework(heart + spot * 0.25)
	Sfx.play("break")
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
	_cast.of("posts", post)["frame"] = frame
	_folk.act(frame, JOB[kind], post["id"], Moves.wait(_clock * 0.7, post["id"]))
	_crowd.health(_ground(up) + up * (high + 0.068), strength(post), _screen, Palette.HEALTHY)
	_crowd.halo(_ground(up) + up * (high + 0.085), TINT[kind], 0.035, 1.0, eye)


func _squad(squad: Dictionary, part: float) -> void:
	var camp: Dictionary = _army.camps[squad["camp"]]
	var goal: Vector3 = _view.planet.centers[camp["tile"]]
	var fight: bool = squad["fighting"] and not camp["guards"].is_empty()
	var foe := foe_at(squad.get("foe", -1))
	if _army.captain != null and _army.captain.squad == squad["id"]:
		_captain(squad, part, goal, fight, _eye)
	var units: Array = _line_up(squad["units"], camp["guards"][0]["kind"]) if fight else squad["units"]
	var front := 0
	for row in units.size():
		# Two abreast, each pair a little behind the one before, along the way.
		var march := _march(squad, part, row)
		if march.is_empty():
			continue  # not out of the ship yet
		var unit: Dictionary = units[row]
		var melee: bool = not unit["kind"] in Army.SHOOTERS
		var mind := _cast.of("squad%d" % squad["id"], unit)
		if fight and melee and row < FRONT:
			_duel(camp, row, mind, march[0])
			front = row + 1
		elif foe != Vector3.ZERO and row < BRAWL.size():
			_brawl(squad["foe"], row, mind, march[0], foe)
		else:
			_follow(squad, camp, row, mind, march, fight)
	if fight:
		_front[camp["id"]] = maxi(front, _front.get(camp["id"], 0))


## In a fight whoever has stepped up is in front, and the archers stand behind.
static func _line_up(units: Array, guard: String) -> Array:
	var first := Army._champion(units, guard)
	var out := [first]
	for shooters: bool in [false, true]:
		for u: Dictionary in units:
			if not is_same(u, first) and (u["kind"] in Army.SHOOTERS) == shooters:
				out.append(u)
	return out


## Draws what hangs over a warrior and remembers where he stands.
func _mark(mind: Dictionary, frame: Transform3D) -> void:
	mind["frame"] = frame
	var unit: Dictionary = mind["one"]
	_crowd.halo(frame.origin + frame.origin.normalized() * 0.083, TINT[unit["kind"]], 0.035, 1.0, _eye)
	_bouts.health(frame.origin, strength(unit))


## One who marches, runs to his place, shoots or waits for his turn.
func _follow(squad: Dictionary, camp: Dictionary, row: int, mind: Dictionary, march: Array, fight: bool) -> void:
	var kind: String = mind["one"]["kind"]
	var up := Cast.glide(mind, march[0], _delta)
	var ahead: Vector3 = (_view.planet.centers[camp["tile"]] - up).slide(up).normalized() if fight else march[1]
	var at := _ground(up)
	var frame: Transform3D = Flora.stand(up, at.length() + 0.002, ahead, Settlement.FOLK * 1.15)
	_mark(mind, frame)
	if fight and not Cast.runs(mind):
		if kind == "archer":
			_shooting(camp, row, frame)
		else:
			_folk.act(frame, JOB[kind], row, Moves.wait(_clock, row * 1.3))
	elif squad.get("foe", -1) != -1:
		_folk.act(frame, JOB[kind], row, Moves.wait(_clock, row * 1.3))
	else:
		var step: float = _clock * 12.0 + row * 2.0
		_folk.put(frame, JOB[kind], row, -sin(step) * 0.6, sin(step) * 0.6, step)
	if kind in Army.ENGINES:
		_engine(camp, kind, row, frame, at, up, fight, _eye)


## Some of them round a Fizzer that they have met on the way, one after the other.
func _brawl(id: int, row: int, mind: Dictionary, from: Vector3, foe: Vector3) -> void:
	var out := (from - foe).slide(foe).normalized().rotated(foe, BRAWL[row])
	var up := Cast.glide(mind, (foe + out * Bouts.AHEAD).normalized(), _delta)
	_mark(mind, _bouts.strike(up, foe, JOB[mind["one"]["kind"]], id))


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
func _shooting(camp: Dictionary, row: int, frame: Transform3D) -> void:
	var beat := _clock / (Moves.BEAT * 1.35) + row * 0.29
	var k := beat - floorf(beat)
	var pose := Moves.pose("draw", k)
	_folk.act(frame, JOB["archer"], row, pose)
	var bow := frame * Moves.body(pose) * Vector3(-0.05, 0.27, 0.18)
	var mark := _guard_spot(camp, row % camp["guards"].size())
	var to := _ground(mark) + mark * 0.03
	if k < Moves.HIT:
		if k > 0.12 and _folk.age < 4:  # on the string
			var back := frame.basis.z * 0.1 * smoothstep(0.16, 0.42, k)
			Garde.arrow(_crowd, bow - back, bow - back + (to - bow) * 0.01, 0.5, _folk.age, TINT["archer"], _eye)
		return
	var fly := (k - Moves.HIT) / SHOT_BEATS
	if fly <= 1.0:
		Garde.arrow(_crowd, bow, to, fly, _folk.age, TINT["archer"], _eye)
		if fly + _delta / (Moves.BEAT * 1.35) / SHOT_BEATS > 1.0:
			effects.burst("spark", to, TINT["archer"], 5, 0.016, 0.2, 0.3)
			effects.burst("chip", to, Paint.RAUSCHER, 3, 0.006, 0.18, 0.5)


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


## One of the front rank against the guard before him, blow for blow.
func _duel(camp: Dictionary, row: int, mind: Dictionary, from: Vector3) -> void:
	var guards: Array = camp["guards"]
	var i: int = row % guards.size()
	var mark := _guard_spot(camp, i)
	var big: float = CHIEF if guards[i].get("chief", false) else 1.0
	@warning_ignore("integer_division")
	var out := (from - mark).slide(mark).normalized().rotated(mark, (row / guards.size()) * 0.9)
	var up := Cast.glide(mind, (mark + out * Bouts.AHEAD * (0.5 + 0.5 * big)).normalized(), _delta)
	var job: String = JOB[mind["one"]["kind"]]
	if Cast.runs(mind):
		var frame := Flora.stand(up, _ground(up).length() + 0.002, (mark - up).slide(up), Bouts.SIZE)
		var step := _clock * 16.0
		_folk.put(frame, job, row, -1.1, -2.6, step)
		_mark(mind, frame)
	else:
		_mark(mind, _bouts.strike(up, mark, job, _fight_of(camp, i), big))
	if mind["one"]["kind"] == "ram":
		var push := Garde.blow(fposmod(_clock / BLOW + i * 0.27, 1.0))
		var hull := Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.3 + push * 0.5))
		_crowd.put("engine_ram", (mind["frame"] as Transform3D) * hull)
