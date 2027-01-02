class_name Settlement
extends Node3D
## Bob's people, their houses and the Rauscher, moved every frame. It only
## reads the simulation. The simulation steps ten times a second; remember()
## keeps the state before a step, and everybody is drawn between the two, so
## they walk smoothly at any frame rate.

const U := 0.1  ## models are built in tenths of the planet's radius
const FOOTPRINT := 0.55  ## how far a house reaches from its middle, in model units
const FOLK := 0.72 * U  ## size of a glimmer
const BOB := 0.85 * U
const RUBBLE_TIME := 25.0
const HEAVY := 1.4  ## size of a Rauscher in armour
const BOLT_TIME := 0.2  ## seconds a shot flies
const PUSH := -1.15  ## arms stretched to the handles of a cart
const WARES := ["log", "plank", "stone", "water", "food", "ore", "metal", "uranium", "fuel", "dried"]
const HEARTS := ["wreck", "wreck_patched", "raised"]  ## Bob's ship after each step of its repair
const SMOKE := Color(1.0, 0.98, 1.0, 0.85)
const DUST := Color(0.86, 0.78, 0.62, 0.7)
const SPORES := Color(1.0, 0.88, 0.55)
const GLOOM := Color(0.42, 0.3, 0.6, 0.8)
const SOOT := Color(0.25, 0.22, 0.3, 0.75)

var blueprint := -1  ## the building whose next stage is shown as a picture of light
var effects := Effects.new()
var dusk := 0.5  ## how strongly lamps and crystals shine
var looks := {}  ## building id -> what the view remembers about it, see look_of()
var crowd := Crowd.new()

var landed := true  ## false while the capsule is still on its way down, see scenes/opening.gd
var bob_out := true  ## false until Bob has climbed out of it

var heart := "capsule"  ## what Bob's ship looks like: "wreck" where it has just come down

var style := ""  ## the way the village follows, see restyle()

var _friend: Friend
var _view: PlanetView
var folk: Folk
var teacher: Teacher
var _welcome: Welcome  ## the first glimmers who come to look, null in later levels
var idlers: Idlers  ## those without work, null where nobody is counted
var industry: Industry
var _arsenal: Arsenal  ## cannons and ships at work, null without a war
var _eco: Economy
var _was := {}  ## carrier, builder and enemy positions before the last step
var _faces := {}  ## walker -> the direction it looks, turned softly
var _part := 0.0  ## how far between two steps
var _clock := 0.0
var _delta := 0.0
var _eye := Vector3.ZERO  ## the camera, seen from the planet
var _screen := Basis.IDENTITY  ## its axes, for bars that face the player
var _rauscher := {}  ## enemy id -> {phase, at, hurt, hp}
var _bolts: Array[Dictionary] = []  ## {shot, landed}: which shots have been seen
var _wrecks: Array[Dictionary] = []  ## landed pods, {at: Transform3D, age}
var cheer := 0.0
var _next_firework := 0.0
var _absent := false  ## nobody works in the building that is being drawn


func _init(view: PlanetView) -> void:
	_view = view
	_eco = view.eco
	heart = "wreck" if view.crashed else "capsule"
	add_child(crowd)
	add_child(effects)
	folk = Folk.new(crowd)
	folk.native = view.level != null and view.level.natives
	teacher = Teacher.new(self, view)
	for name in ["pod", "flag"] + Wildlife.PIECES + WARES:
		crowd.add_kind(name, Creatures.mesh(name), Materials.shaded("solid"), true)
	TarFoe.add_kinds(crowd)
	for name in ["flame", "bolt"]:
		crowd.add_kind(name, Creatures.mesh(name), Materials.shaded("solid"), true, false)
	for type in Economy.TYPES:
		crowd.add_kind(type, null, Materials.shaded("solid"), true)
		crowd.dress_later(type, Houses.body.bind(_look_name(type)))
		for part in Houses.parts(type):
			crowd.add_kind(part["name"], Houses.part_mesh(part["name"]), Materials.shaded("solid"), true)
	crowd.add_kind("shroom", Plants.mesh("mushroom0"), Materials.shaded("solid"), true)
	for name in ["scaffold", "rubble", "cloth", "handcart", "spear", "footing", "vacant", "bridge_deck"]:
		crowd.add_kind(name, Houses.part_mesh(name), Materials.shaded("solid"), true)
	for name: String in BuildingSite.PIECES:
		crowd.add_kind(name, BuildingSite.mesh(name), Materials.shaded("solid"), true)
	for name: String in Homestead.PIECES:
		crowd.add_kind(name, Homestead.mesh(name), Materials.shaded("solid"), true)
	for piece: String in StageArt.PIECES:
		crowd.add_kind("moving_" + piece, StageArt.part(piece), Materials.shaded("solid"), true, false)
	for type: String in StageArt.TYPES:
		for n in range(2, Upgrades.TOP + 1):
			# Built when first shown: as a house's stage, or as its blueprint.
			for pair in [["grow", "solid"], ["plan", "ghost"]]:
				var kind := "%s_%s_%d" % [pair[0], type, n]
				crowd.add_kind(kind, null, Materials.shaded(pair[1]), pair[0] == "grow", pair[0] == "grow")
				crowd.dress_later(kind, StageArt.mesh.bind(type, n))
	var patch := PlaneMesh.new()
	patch.size = Vector2.ONE * 2.7
	crowd.add_kind("yard", patch, Materials.shaded("yard"), false, false)
	_friend = Friend.new(view, crowd, folk)
	industry = Industry.new(self, _eco)
	crowd.add_signs()
	if view.level != null and _eco.people != null:
		idlers = Idlers.new(self, view)
	if view.level != null and view.level.number == 1:
		_welcome = Welcome.new(view, folk)
	if view.level != null and view.level.conquest != null:
		_arsenal = Arsenal.new(view, self)
	restyle(view.level.way() if view.level != null else view.menu_way, false)


## Dresses houses and flags in the look of a way (Ideas.WAYS). With a
## `party` everybody sees it happen.
func restyle(way: String, party := true) -> void:
	if way == style:
		return
	style = way
	for type in Economy.TYPES:
		crowd.dress_later(type, Houses.body.bind(_look_name(type), way))
	for part in ["cloth", "pennant", "crane", "barrel"]:
		crowd.dress(part, Houses.part_mesh(part, way))
	for type: String in StageArt.TYPES:
		for n in range(2, Upgrades.TOP + 1):
			crowd.dress_later("grow_%s_%d" % [type, n], StageArt.mesh.bind(type, n, way))
	if not party:
		return
	cheer = 3.0
	for b in _eco.buildings:
		if b["state"] == Economy.State.ACTIVE:
			var look := look_of(b)
			look["pop"] = 0.0
			effects.confetti(look["home"] * Vector3(0, 1.0, 0))
			effects.dust(look["home"].origin, DUST, 8, 0.03, 0.12)


## Where the player looks from, in the planet's frame.
func eye() -> Vector3:
	return _eye


## The ship as far as it is rebuilt, and glimmers at work on the next step.
func _mend_ship() -> void:
	var ship := _view.level.ship if _view.level != null else null
	if ship == null:
		return
	var now: String = "capsule" if ship.is_whole() else HEARTS[ship.done]
	var at: Transform3D = look_of(_eco.capsule())["home"]
	if now != heart:
		heart = now
		crowd.dress("capsule", Houses.body(heart, style))
		look_of(_eco.capsule())["pop"] = 0.0
		cheer = 3.0
		for i in 3:
			effects.confetti(at * Vector3(i * 0.6 - 0.6, 1.4, 0.2))
			effects.dust(at * Vector3(i * 0.8 - 0.8, 0.1, 0.4), DUST, 9, 0.035, 0.14)
		effects.flash(at * Vector3(0, 1.0, 0), Color(1.0, 0.9, 0.6), 0.5, 0.5)
	if not ship.working:
		return
	var tall := Basis.from_scale(Vector3(1.75, 1.5, 1.5))
	crowd.put("scaffold", at * Transform3D(tall, Vector3(0, 0, -0.1)))
	for i in 4:
		var side: float = [-1.0, 1.0][i % 2]
		var blow := _blow({"home": at.translated(Vector3(i * 0.37, 0, 0))}, 0.66 + 0.05 * i, true)
		var spot := Vector3(side * (0.95 - 0.35 * (i / 2)), 0.98 * (i / 2), 0.78)
		_worker(at * _spot(spot, PI), "builder", i, 0.0, 0.1, Folk.HANG, blow)
		if blow < 0.05 and randf() < 0.12:
			effects.burst("spark", at * (spot + Vector3(0, 0.35, -0.3)), Color(1.0, 0.8, 0.4), 3, 0.014, 0.16, 0.35)
			hear("hammer")


func _look_name(type: String) -> String:
	return heart if type == "capsule" else type


## Call right before every step of the simulation.
func remember() -> void:
	_was.clear()
	for p in _eco.porters:
		_was["c%d" % p["id"]] = [p["leg"], p["pos"]]
	for w in _eco.builders:
		_was["w%d" % w["building"]] = w["pos"]
	if _view.level != null:
		for e in _view.level.combat.enemies:
			_was["e%d" % e["id"]] = _view.level.combat.enemy_dir(e)


## Draws the settlement; `part` (0..1) is how far the next step is away.
func show_state(delta: float, part: float, eye: Vector3, screen: Basis) -> void:
	_delta = delta
	_clock += delta
	folk.clock = _clock
	folk.age = Upgrades.age(_eco)
	_part = part
	_eye = eye
	_screen = screen
	cheer = maxf(0.0, cheer - delta)
	crowd.begin()
	_mend_ship()
	teacher.look_around()
	for b in _eco.buildings:
		if landed or b["id"] != _eco.capsule_id:
			_building(b)
	for tile in _eco.flags:
		if landed:
			_flag(tile)
	if _welcome != null:
		_welcome.show_all(delta, _clock, eye, landed)
	for tile: int in _eco.bridged:
		_bridge(tile)
	for p in _eco.porters:
		_carrier(p)
	for i in mini(Idlers.walkers(_eco), _eco.roads.size() * 2):
		_stroller(i)
	if idlers != null and landed and (_welcome == null or not _eco.roads.is_empty()):
		idlers.show_all(delta, _welcome == null, eye)
	for w in _eco.builders:
		_builder_on_the_way(w)
	Wildlife.roam(self)
	if _view.level != null:
		_enemies()
		_friend.draw(_clock, _delta, effects)
		var shots: Array[Dictionary] = _view.level.combat.shots
		_bolts = _bolts.filter(func(known: Dictionary) -> bool:
			return shots.any(func(shot: Dictionary) -> bool: return is_same(shot, known["shot"])))
		for shot in shots:
			_shot(shot)
	if _arsenal != null:
		_arsenal.show_flights(delta, part)
	if bob_out and _eco.capsule_id >= 0 and not _eco.lost:
		teacher.draw(delta, _clock, eye)
	industry.show_light(delta, _clock)
	_celebrate()
	crowd.finish()
	effects.update(delta)


## Bob climbs out and is glad to be alive.
func let_bob_out() -> void:
	bob_out = true
	cheer = 2.4
	effects.dust(look_of(_eco.capsule())["home"] * Vector3(-0.34, 0.1, 0.98), DUST, 7, 0.02, 0.08)


# --- Buildings --------------------------------------------------------------------


## Where a building stands: its door looks at its flag.
func home(tile: int, flag: int) -> Transform3D:
	return home_at(_eco.sites.spot(tile), _eco.sites.spot(flag) - _eco.sites.spot(tile))


## The same for a house at `up` whose door looks to `ahead`.
func home_at(up: Vector3, ahead: Vector3) -> Transform3D:
	return Flora.stand(up, _view.ground.height_at(up, _view.nearest_tile(up)), ahead, U)


## A house on a slope must neither hang in the air nor sink into the hill: it
## stands near the highest ground under it, on a foundation that reaches down
## to the lowest. {at, drop}, the drop in model units.
func seated(at: Transform3D) -> Dictionary:
	var up := at.origin.normalized()
	var side := at.basis.x.normalized()
	var ahead := at.basis.z.normalized()
	var low := at.origin.length()
	var high := low
	for i in 8:
		var turn := TAU * i / 8.0
		var dir := (up + (side * cos(turn) + ahead * sin(turn)) * FOOTPRINT * U).normalized()
		var h := _view.ground.height_at(dir, _view.nearest_tile(dir))
		low = minf(low, h)
		high = maxf(high, h)
	var stand := high - (high - low) * 0.15
	return {"at": Transform3D(at.basis, up * stand), "drop": (stand - low) / U}


func look_of(b: Dictionary) -> Dictionary:
	if not looks.has(b["id"]):
		var done: bool = b["state"] == Economy.State.ACTIVE
		var seat := seated(home(b["tile"], b["flag"]) if b["door"] == Vector3.ZERO \
				else home_at(_eco.sites.spot(b["tile"]), b["door"]))
		looks[b["id"]] = {
			"home": seat["at"], "drop": seat["drop"], "pop": 1.0 if done else 0.0, "site": null, "shake": 0.0,
			"hit_at": b["hit_at"], "smoke": randf(), "strike": 0, "gone": 0.0, "lift": 0.0 if done else 0.35,
			"path": _view.roads.add(PackedInt32Array([b["tile"], b["flag"]]), not done, 0.42, -1.0, 0),
		}
	return looks[b["id"]]


func _building(b: Dictionary) -> void:
	var look := look_of(b)
	var at: Transform3D = look["home"]
	if b["state"] == Economy.State.DESTROYED:
		# A finished bridge has not fallen: it is part of the land now.
		if b["type"] != "bridge" or b["hp"] <= 0.0:
			_ruin(b, look, at)
		return
	crowd.put("yard", at * Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0.05)))
	if look["drop"] > 0.05:
		var deep := Basis.from_scale(Vector3(1.0, look["drop"] + 0.1, 1.0))
		crowd.put("footing", at * Transform3D(deep, Vector3(0, 0.02, 0)))
	if b["state"] == Economy.State.CONSTRUCTION:
		_site(b, look, at)
		return
	if look["site"] != null:
		look["site"].queue_free()
		look["site"] = null
		cheer = 2.2
		var top := at * Vector3(0, 1.1, 0)
		effects.confetti(top)
		effects.dust(at.origin, DUST, 9, 0.03, 0.12)
		effects.flash(top, Color(1.0, 0.9, 0.6), 0.3, 0.4)
	look["pop"] = minf(1.0, look["pop"] + _delta * 1.7)
	var body := at
	# Springs up with a little too much swing, then settles.
	var spring: float = exp(-4.0 * look["pop"]) * sin(look["pop"] * 15.0) * (1.0 - look["pop"])
	var breath := sin(_clock * 1.7 + b["id"]) * 0.006
	var wide := 1.0 - spring * 0.3
	body.basis = body.basis * Basis.from_scale(Vector3(wide, 1.0 + spring * 0.5 + breath, wide))
	if b["hit_at"] > look["hit_at"]:
		look["hit_at"] = b["hit_at"]
		look["shake"] = 0.3
	look["shake"] = maxf(0.0, look["shake"] - _delta)
	body = body * Transform3D(Basis(Vector3.BACK, sin(_clock * 55.0) * 0.12 * look["shake"] / 0.3), Vector3.ZERO)
	var glare: float = 1.0 + look["shake"] * 1.6
	if People.needs_somebody(b):
		glare *= 0.55  # dark windows: nobody is in
		_vacant(b, at)
	elif b.get("dry", false):
		_vacant(b, at)
	crowd.put(b["type"], body, Color(glare, glare, glare))
	_stages(b, body, Color(glare, glare, glare))
	Homestead.put(crowd, b, at)
	_piles(b, at)
	_parts(b, look, body)
	_lights(b, body)
	_damage(b, look, at)


## What the house has grown, the scaffold while it grows on, and the blueprint
## of its next stage while somebody looks at it.
func _stages(b: Dictionary, body: Transform3D, tint: Color) -> void:
	if not b["type"] in StageArt.TYPES:
		return
	if Upgrades.stage(b) > 1:
		crowd.put("grow_%s_%d" % [b["type"], Upgrades.stage(b)], body, tint)
		_stage_life(b, body, tint)
	if Upgrades.is_growing(b):
		crowd.put("scaffold", body * Transform3D(Basis.from_scale(Vector3(1.0, 0.8, 1.0)), Vector3(0, 0, -0.1)))
		if randf() < 0.04:
			effects.dust(body.origin, DUST, 3, 0.02, 0.07)
	elif b["id"] == blueprint and Upgrades.next(b) != 0:
		var swell := 1.0 + sin(_clock * 4.0) * 0.015
		crowd.put("plan_%s_%d" % [b["type"], Upgrades.next(b)], body * Transform3D(Basis.from_scale(Vector3.ONE * swell)))


## The moving parts of a grown house, and what comes out of it while it works.
func _stage_life(b: Dictionary, body: Transform3D, tint: Color) -> void:
	var look := look_of(b)
	var works: bool = Craft.is_manned(_eco, b) and not Upgrades.is_growing(b) and not b.get("paused", false)
	look["run"] = look.get("run", float(b["id"])) + (_delta if works else 0.0)
	for piece: Array in StageArt.moving(b["type"], Upgrades.stage(b), _clock + b["id"], look["run"]):
		crowd.put("moving_" + piece[0], body * (piece[1] as Transform3D), tint)
	if not works:
		return
	for puff: Array in StageArt.puffs(b["type"], Upgrades.stage(b)):
		if randf() >= _delta * 2.0:
			continue
		var at: Vector3 = body * (puff[1] as Vector3)
		match puff[0]:
			"smoke":
				effects.smoke(at, SMOKE, 0.014)
			"steam":
				effects.smoke(at, Color(0.95, 0.97, 1.0), 0.026)
			"spark":
				effects.burst("chip", at, Color(1.0, 0.85, 0.5), 3, 0.005, 0.16)
			"drop":
				effects.burst("chip", at, Color(0.55, 0.85, 1.0), 2, 0.006, 0.08, 0.45)
			"spore":
				effects.burst("chip", at, Color(1.0, 0.8, 0.9), 2, 0.007, 0.05)


## Out of order: a sign that hops and swings over a house nobody works in, or that has nothing left to fetch.
func _vacant(b: Dictionary, at: Transform3D) -> void:
	var beat: float = _clock * 3.0 + b["id"]
	var swing := Basis(Vector3.BACK, sin(beat) * 0.3)
	var lift := 1.7 + absf(sin(beat * 0.7)) * 0.14
	crowd.put("vacant", at * Transform3D(swing.scaled(Vector3.ONE * 0.6), Vector3(0, lift, 0)))


## Goods that lie here waiting: what a workshop has not used yet beside its
## door, and the village's stores round Bob's ship.
func _piles(b: Dictionary, at: Transform3D) -> void:
	var heart: bool = b["type"] == "capsule"
	var row := 0
	for ware: int in b["stock"]:
		var count: int = b["stock"][ware]
		if count <= 0 or (not heart and ware != Economy.TYPES[b["type"]]["input"]):
			continue
		var turn := Basis(Vector3.UP, 0.75 * row - 1.9 if heart else -0.9)
		var far := 0.95 if heart else 0.62
		@warning_ignore("integer_division")
		var shown := mini(6, (count + 3) / 4) if heart else mini(3, count)
		for i in shown:
			@warning_ignore("integer_division")
			var spot := Vector3((i % 2) * 0.14 - 0.07, 0.04 + (i / 2) * 0.1, far)
			crowd.put(WARES[ware], at * Transform3D(turn, turn * spot))
		row += 1


## Moving parts, and whoever works there.
func _parts(b: Dictionary, look: Dictionary, at: Transform3D) -> void:
	var busy := is_working(b)
	var spin: float = _clock * (7.0 if busy else 0.6)
	folk.skilled = true
	_absent = idlers != null and idlers.newcomers.awaits(b)
	if not Craft.is_manned(_eco, b):
		_learner(b, at)
		busy = false
	match b["type"]:
		"capsule":
			var mast := Vector3(-0.7, 0.86, 0.74) if heart.begins_with("wreck") else Houses.PARTS["capsule"][0]["at"] as Vector3
			crowd.put("dish", at * Transform3D(Basis(Vector3.UP, sin(_clock * 0.5) * 1.4), mast))
			if heart == "wreck":
				_smoulder(look, at)
		"woodcutter":
			Timber.fell(self, b, look, at, busy)
		"dryer":
			Timber.dry(self, b, at, busy)
		"sawmill":
			var saw := Vector3(0.6, 0.3, 0.05)
			var fed: float = b["timer"] / Economy.TYPES["sawmill"]["cycle"]
			crowd.put("blade", at * Transform3D(Basis(Vector3.RIGHT, spin * 2.0), saw))
			if busy:
				crowd.put("trunk", at * Transform3D(Basis.IDENTITY, saw + Vector3(0, 0, 0.36 - 0.6 * fed)))
				if fposmod(b["timer"], 1.3) < _delta:
					hear("saw", 900)
				if randf() < _delta * 14.0:
					effects.burst("chip", at * (saw + Vector3(0, 0.05, 0.08)), Color(0.97, 0.85, 0.6), 1, 0.005, 0.14, 0.5)
			_worker(at * _spot(Vector3(0.62, 0.0, 0.92 - 0.25 * (fed if busy else 0.0)), PI), "sawyer", b["id"],
				absf(sin(_clock * 6.0)) * 0.03 if busy else 0.0, 0.2 if busy else 0.0, -1.35 if busy else Folk.HANG)
		"quarry":
			var swing := sin(_clock * 0.9) * 0.7 if busy else 0.0
			crowd.put("crane", at * Transform3D(Basis(Vector3.UP, swing), Vector3(0.42, 0.0, -0.2)))
			Timber.quarry(self, b, look, at, busy)
		"well":
			var turn: float = _clock * (2.2 if busy else 0.25)
			crowd.put("wheel", at * Transform3D(Basis(Vector3.RIGHT, -turn), Houses.PARTS["well"][0]["at"]))
			var pull := sin(_clock * 4.4) * (1.0 if busy else 0.0)
			crowd.put("lever", at * Transform3D(Basis(Vector3.BACK, pull * 0.3), Houses.PARTS["well"][1]["at"]))
			_worker(at * _spot(Vector3(-0.72, 0.0, 0.42), PI / 2.0), "pumper", b["id"], 0.0, 0.08 + 0.1 * pull,
					-1.35 + 0.35 * pull)
			if busy and randf() < _delta * 9.0:
				effects.burst("chip", at * Vector3(0.36, 0.3, 0.62), Color(0.55, 0.85, 1.0), 2, 0.006, 0.12, 0.45)
				if fposmod(_clock, 1.42) < 0.3:
					hear("splash", 1300)
		"grower":
			Nursery.tend(self, b, look, at)
		"hunter":
			Wildlife.hunt(self, b, at, busy)
		"farm":
			var grown: float = b["timer"] / Economy.TYPES["farm"]["cycle"] if busy else 0.25
			var size := Vector3(1.0, 0.35 + 0.65 * smoothstep(0.0, 0.9, grown), 1.0)
			crowd.put("crop", at * Transform3D(Basis.from_scale(size), Houses.PARTS["farm"][0]["at"]))
			var stroll := sin(_clock * 0.5 + b["id"]) * 0.42
			var hoe := _blow(look, 1.3, busy)
			_worker(at * _spot(Vector3(0.18 + stroll, 0.02, 0.86), PI), "gardener", b["id"], 0.0, 0.1, Folk.HANG, hoe)
			if _struck(look, hoe, busy):
				effects.burst("chip", at * Vector3(0.2 + stroll, 0.08, 0.6), Color(0.45, 0.32, 0.2), 3, 0.006, 0.12)
		"mine", "smelter", "pit", "enricher", "reactor":
			industry.show_work(b, look, at, busy, _clock, _delta)
		"outpost":
			if b["fitting"] != "":
				industry.show_fitting(b, at, _aim_of(b))
			var hover := Vector3(0, 2.02 + sin(_clock * 2.0) * 0.05, 0)
			# Crystal and watchman only where somebody is on duty.
			if Craft.is_manned(_eco, b):
				crowd.put("crystal", at * Transform3D(Basis(Vector3.UP, _clock * 1.3), hover))
			crowd.put("pennant", at * Transform3D(Basis(Vector3.UP, sin(_clock * 2.3) * 0.5), Vector3(0.33, 1.22, 0.0)))
			Sentry.watch(self, b, look, at, _aim_of(b))
		"cannon", "shipyard":
			if _arsenal != null:
				_arsenal.show_parts(b, at, _clock)
			var beside := Vector3(0.66, 0.0, 0.5) if b["type"] == "cannon" else Vector3(0.0, 0.0, 0.82)
			_worker(at * _spot(beside, PI * 0.8), "gunner" if b["type"] == "cannon" else "builder", b["id"],
				absf(sin(_clock * 4.0 + b["id"])) * 0.015, 0.0, Folk.HANG)
	_absent = false
	folk.skilled = false
	if busy and not b["type"] in ["well", "mine", "smelter", "pit"]:
		look["smoke"] -= _delta
		if look["smoke"] <= 0.0:
			look["smoke"] = randf_range(0.35, 0.6)
			effects.smoke(at * Houses.chimney(b["type"]), SMOKE, 0.016)


## Where the last shot of watch post `b` goes, zero if it is not shooting.
func _aim_of(b: Dictionary) -> Vector3:
	for shot in _view.level.combat.shots if _view.level != null else []:
		if (shot["from"] as Vector3).is_equal_approx(_eco.sites.spot(b["tile"])):
			return shot["to"]
	return Vector3.ZERO


## Whoever has just got this job tries it out; a bar shows how far.
func _learner(b: Dictionary, at: Transform3D) -> void:
	if b["skill"] < 0.0:
		_absent = true
		return
	folk.skilled = false
	crowd.bar(at * Vector3(0, 1.65, 0), b["skill"], 0.06, _screen, Color(1.0, 0.82, 0.35))


## The engine of the wreck still smokes, and the fire crackles.
func _smoulder(look: Dictionary, at: Transform3D) -> void:
	look["smoke"] -= _delta
	if look["smoke"] <= 0.0:
		look["smoke"] = randf_range(0.18, 0.34)
		effects.smoke(at * Wreck.lying() * Wreck.TAIL, SOOT if randf() < 0.6 else SMOKE, 0.022)
	if randf() < _delta * 3.0:
		var fire := at * Vector3(0.12, 0.16, 1.12)
		effects.add("spark", fire, fire.normalized() * 0.08, Color(1.0, 0.55, 0.2), 0.03, 0.01, 0.6)


## Work is only heard near by: far out in space it is quiet.
func hear(sound: String, gap_ms := 170) -> void:
	if _eye.length() < 2.9:
		Sfx.play(sound, gap_ms)


## A blow every `beat` seconds: the tool goes up slowly and down fast (1..0).
func _blow(look: Dictionary, beat: float, busy: bool) -> float:
	if not busy:
		return 0.12
	var k := fposmod(_clock + look["home"].origin.x * 9.0, beat) / beat
	return smoothstep(0.0, 0.62, k) * (1.0 - smoothstep(0.7, 0.8, k))


## True in the one frame when the tool lands.
func _struck(look: Dictionary, blow: float, busy: bool) -> bool:
	if blow > 0.9:
		look["strike"] = 1
	elif blow < 0.1 and look["strike"] == 1:
		look["strike"] = 0
		return busy
	return false


func _lights(b: Dictionary, at: Transform3D) -> void:
	var lamps := Houses.lights(_look_name(b["type"]))
	for i in lamps.size():
		var lamp: Dictionary = lamps[i]
		var flicker := 0.85 + 0.15 * sin(_clock * 3.1 + b["id"] * 1.7 + i * 2.0)
		_halo(at * (lamp["at"] as Vector3), lamp["color"], lamp["size"] * U, dusk * flicker)


func _halo(at: Vector3, color: Color, size: float, strength: float) -> void:
	crowd.halo(at, color, size, strength, _eye)


## Smoke, flames and a bar over a hurt building.
func _damage(b: Dictionary, look: Dictionary, at: Transform3D) -> void:
	var share := Combat.health(b)
	if share > 0.999:
		return
	_bar(at * Vector3(0, 2.35 if b["type"] in ["capsule", "outpost"] else 1.65, 0), share, 0.085)
	if share < 0.7 and randf() < _delta * (6.0 - share * 6.0):
		var where := at * Vector3(randf_range(-0.4, 0.4), 0.7, randf_range(-0.2, 0.4))
		effects.smoke(where, SOOT, 0.02)
		if share < 0.5:
			effects.add("spark", where, where.normalized() * 0.07, Color(1.0, 0.55, 0.2), 0.07, 0.02, 0.5)
	if look["shake"] > 0.27:
		effects.burst("chip", at * Vector3(randf_range(-0.4, 0.4), 0.4, 0.4), Paint.STONE, 3, 0.008, 0.2)


func _bar(at: Vector3, share: float, wide: float) -> void:
	crowd.bar(at, share, wide, _screen, Palette.HURT.lerp(Palette.HEALTHY, share))


## The frame going up, delivered wares, the house growing inside, the builder.
func _site(b: Dictionary, look: Dictionary, at: Transform3D) -> void:
	var tall := Houses.body(b["type"], style).get_aabb().end.y
	if look["site"] == null:
		var node := MeshInstance3D.new()
		node.mesh = Houses.body(b["type"], style)
		node.transform = at
		var m := ShaderMaterial.new()
		m.shader = preload("res://world/rising.gdshader")
		node.material_override = m
		add_child(node)
		look["site"] = node
		effects.dust(at.origin, DUST, 7, 0.025, 0.09)
	(look["site"].material_override as ShaderMaterial).set_shader_parameter("reveal",
			BuildingSite.revealed(b["type"], b["progress"], tall))
	look["lift"] = minf(1.0, look["lift"] + _delta * 2.5)
	var risen := Basis.from_scale(Vector3(1.0, look["lift"], 1.0))
	BuildingSite.put(crowd, b["type"], at * Transform3D(risen, Vector3.ZERO), b["progress"])
	var pile := 0
	for ware in b["delivered"]:
		var left := roundi(b["delivered"][ware] * (1.0 - b["progress"]))
		for i in left:
			var spot := Vector3(-0.72 + 0.1 * (pile % 2), 0.05 + 0.1 * (pile / 2), 0.5 - 0.12 * (pile % 2))
			crowd.put(WARES[ware], at * Transform3D(Basis(Vector3.UP, 0.4 + pile), spot))
			pile += 1
	if not b["builder_here"] or teacher.shows(b["id"]):
		return
	var busy: bool = b["progress"] > 0.0
	var blow := _blow(look, 0.62, busy)
	# He works his way round the house, a quarter of the time on each side.
	var side := floorf(b["progress"] * 3.99) * PI / 2.0
	var stand := Transform3D(Basis(Vector3.UP, side), Vector3.ZERO) * _spot(Vector3(0.1, 0.03, 0.86), PI)
	_worker(at * stand, "builder", b["id"], 0.0, 0.1, Folk.HANG, blow)
	if _struck(look, blow, busy):
		hear("hammer")
		var nail := at * (Transform3D(Basis(Vector3.UP, side), Vector3.ZERO) * Vector3(0.05, 0.3, 0.6))
		effects.flash(nail, Color(1.0, 0.9, 0.6), 0.06, 0.14)
		effects.burst("spark", nail, Color(1.0, 0.8, 0.4), 3, 0.014, 0.16, 0.35)


func _ruin(b: Dictionary, look: Dictionary, at: Transform3D) -> void:
	if look["gone"] == 0.0:
		if look["site"] != null:
			look["site"].queue_free()
		look["path"].queue_free()
		for i in 3:
			effects.dust(at * Vector3(0, 0.2 + i * 0.4, 0), DUST, 8, 0.035, 0.12)
		effects.burst("chip", at * Vector3(0, 0.5, 0), Paint.STONE, 12, 0.012, 0.3, 1.0)
		effects.burst("chip", at * Vector3(0, 0.6, 0), Paint.WOOD, 10, 0.011, 0.3, 1.0)
	look["gone"] += _delta
	var left := clampf((RUBBLE_TIME - look["gone"]) / 3.0, 0.0, 1.0)
	if left > 0.0 and _eco.tile_use(b["tile"]) == "":
		crowd.put("rubble", at * Transform3D(Basis.from_scale(Vector3(1.0, left, 1.0)), Vector3.ZERO))


static func is_working(b: Dictionary) -> bool:
	var spec: Dictionary = Economy.TYPES[b["type"]]
	return b["state"] == Economy.State.ACTIVE and spec["output"] != -1 and b["timer"] > 0.0


# --- Bob's people -------------------------------------------------------------------


## The mushroom a cutter is felling, on top of what grows there anyway.
func _shroom(at: Transform3D) -> void:
	crowd.put("shroom", at)


## A place inside a building's frame, turned by `turn`.
static func _spot(at: Vector3, turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), at)


## Somebody at work in `at` (a frame in model units). Both arms hang at
## `arms`; with a `blow` of 0..1 the right one swings a hammer instead.
func _worker(at: Transform3D, job: String, own: float, hop: float, lean: float, arms: float, blow := -1.0,
		size := 0.72) -> void:
	if _absent:
		return
	var breath := 1.0 + sin(_clock * 2.6 + own * 1.3) * 0.02
	var pose := at * Transform3D(Basis(Vector3.RIGHT, lean)
		* Basis.from_scale(Vector3(size / breath, size * breath, size)), Vector3(0, hop, 0))
	if blow < 0.0:
		folk.put(pose, job, own, arms, arms)
	else:
		folk.put(pose, job, own, arms, Folk.hammer_arm(blow))
		folk.put_hammer(pose, blow)


## Turns `who` softly towards `ahead`, so nobody snaps round.
func face(who: String, up: Vector3, ahead: Vector3) -> Vector3:
	var want := (ahead - up * ahead.dot(up)).normalized()
	var now: Vector3 = _faces.get(who, want)
	now = now.lerp(want, 1.0 - exp(-_delta * 11.0))
	now -= up * now.dot(up)
	if now.length_squared() < 1e-4:
		now = up.cross(want)  # exactly behind: turn over one side
	_faces[who] = now.normalized()
	return _faces[who]


## Walks along a path with even steps, leaning forward a little.
func _walk(who: String, path: PackedInt32Array, before: float, now: float, own: float, job: String,
		loaded := false, aside := 0.0) -> Transform3D:
	var pos := lerpf(before, now, _part)
	var at := _view.roads.on_ground(path, pos)
	if aside != 0.0:
		var way := _view.roads.at(path, pos + 0.1) - _view.roads.at(path, pos - 0.1)
		at += way.cross(at).normalized() * aside
	var up := at.normalized()
	var walking := absf(now - before) > 0.001 and not _view.paused
	var ahead := _eye - at
	if walking:
		ahead = (_view.roads.at(path, pos + 0.1) - _view.roads.at(path, pos - 0.1)) * signf(now - before)
	var frame := Flora.stand(up, at.length() + 0.002, face(who, up, ahead), FOLK)
	var step := _clock * 6.0 + own * 2.0
	var hop := absf(cos(step)) * 0.008
	var rock := Basis(Vector3.BACK, sin(step) * 0.05) * Basis(Vector3.UP, sin(step) * 0.06)
	var pose := Transform3D(rock * Basis(Vector3.RIGHT, 0.08), Vector3(0, hop, 0))
	var left := -0.5 * sin(step)
	var right := -left
	if walking:
		if randf() < _delta * 1.6:
			effects.add("puff", at, up * 0.015, DUST, 0.008, 0.022, 0.5)
	else:
		# Waiting: breathes, and greets somebody now and then.
		var glad := fposmod(_clock + own * 2.3, 7.0) < 1.05
		step = 0.0
		left = Folk.HANG
		right = -2.6 + sin(_clock * 9.0) * 0.25 if glad else Folk.HANG
		var squash := 1.0 + sin(_clock * 2.6 + own) * 0.03
		pose = Transform3D(Basis.from_scale(Vector3(1.0 / squash, squash, 1.0)), Vector3.ZERO)
	if loaded:  # both hands on the cart
		left = PUSH
		right = PUSH
	var quirk := {} if loaded else Quirks.now(_clock, own)
	if not quirk.is_empty():
		var odd := _odd(frame, up, quirk, walking, own)
		pose = odd["pose"]
		left = odd["left"]
		right = odd["right"]
		step = odd["step"]
	folk.put(frame * pose, job, own, left, right, step)
	return frame * pose


## The odd thing a Glimmer is up to, with what flies off it.
func _odd(frame: Transform3D, up: Vector3, quirk: Dictionary, walking: bool, own: float) -> Dictionary:
	var kind: String = quirk["kind"]
	var t: float = quirk["t"]
	if kind == "nap" and walking:
		kind = "spin"  # nobody falls asleep on the march
	var out := Quirks.act(kind, t, _clock + own)
	if kind == "sneeze" and t > 0.62 and t < 0.68:
		effects.add("puff", frame * Vector3(0, 0.35, 0.2), up * 0.02, DUST, 0.02, 0.06, 0.6)
	elif kind == "nap" and randf() < _delta * 2.0:
		effects.add("spark", frame * Vector3(0.1, 0.45, 0), up * 0.06, Color(0.75, 0.85, 1.0), 0.008, 0.02, 1.0)
	elif kind == "spores" and t > 0.15 and t < 0.85 and randf() < _delta * 30.0:
		var rim := Vector3(0.16, 0.38, 0).rotated(Vector3.UP, randf() * TAU)
		effects.add("spark", frame * rim, up * 0.03, SPORES, 0.006, 0.014, 1.6)
	return out


func _carrier(p: Dictionary) -> void:
	if Porters.is_home(_eco, p) and p["pos"] >= p["route"].size() - 1:
		return  # sits by the fire, see Idlers
	var who := "c%d" % p["id"]
	var was: Array = _was.get(who, [-1, 0.0])
	var loaded: bool = p["ware"] != -1 and _eco.wares.has(p["ware"])
	# On a new way the last place counts on the old one: start where this one does.
	var at := _walk(who, p["route"], was[1] if was[0] == p["leg"] else p["pos"], p["pos"], p["id"], "carrier", loaded)
	if loaded:
		var cart := at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.42))
		crowd.put("handcart", cart)
		var jolt := Vector3(0, 0.19 + absf(sin(_clock * 17.0 + p["id"])) * 0.012, 0)
		var load_of := Transform3D(Basis.from_scale(Vector3.ONE * 1.7), jolt)
		crowd.put(WARES[_eco.wares[p["ware"]]["type"]], cart * load_of)


## Villagers walk up and down the paths, on the side of them, so they never
## block a carrier. They are only here to be seen.
func _stroller(i: int) -> void:
	var road := _eco.roads[(i * 3) % _eco.roads.size()]
	if road["gone"]:
		return
	var path: PackedInt32Array = road["path"]
	var long := path.size() - 1.0
	var way := _clock * (0.24 + 0.03 * (i % 4)) + i * 2.7
	var pos := pingpong(way, long)
	var before := pingpong(way - 0.012, long)
	var aside := 0.011 if i % 2 == 0 else -0.011
	_walk("s%d" % i, path, lerpf(pos, before, 0.5), pos, i + 0.5, "villager%d" % (i % 3), false, aside)


func _builder_on_the_way(w: Dictionary) -> void:
	if teacher.shows(w["building"]):
		return  # Bob goes himself
	var who := "w%d" % w["building"]
	_walk(who, w["route"], _was.get(who, w["pos"]), w["pos"], w["building"], "builder")


## The planks and rails over `tile`, from one bank to the other.
func _bridge(tile: int) -> void:
	var planet := _eco.planet
	var up := planet.centers[tile]
	var along := Vector3.ZERO
	var far := 0.0
	for a in planet.neighbours[tile]:
		for b in planet.neighbours[tile]:
			if planet.is_walkable(a) and planet.is_walkable(b):
				var gap := planet.centers[a].distance_squared_to(planet.centers[b])
				if gap > far:
					far = gap
					along = (planet.centers[b] - planet.centers[a]).normalized()
	along = (along - up * along.dot(up)).normalized()
	var frame := Flora.stand(up, Roads.DECK, along, 1.0)
	frame.basis.z *= 1.25  # the water laps a little over its tile
	crowd.put("bridge_deck", frame)


## The pole stands beside the crossing, the wares lie around it.
func _flag(tile: int) -> void:
	var up := _eco.sites.spot(tile)
	var at := Flora.stand(up, _view.ground.height_at(up, tile), Flora.tangent(up), U)
	var pole := at * Transform3D(Basis.IDENTITY, Vector3(0.26, 0, 0.0))
	crowd.put("flag", pole)
	crowd.put("yard", at * Transform3D(Basis.from_scale(Vector3.ONE * 0.5), Vector3(0, 0.035, 0)))
	var wind := _clock * 3.2 + tile
	var cloth := Basis(Vector3.UP, sin(wind) * 0.4) * Basis(Vector3.BACK, sin(wind * 1.4 + 1.0) * 0.12)
	crowd.put("cloth", pole * Transform3D(cloth, Vector3(0, 0.52, 0)))
	var waiting: Array = _eco.flags[tile]
	for i in waiting.size():
		if not _eco.wares.has(waiting[i]):
			continue
		var spot := Vector3(0.34 if i % 4 < 2 else -0.32, 0.03 + 0.15 * (i / 4), 0.24 if i % 2 == 0 else -0.24)
		var big := Basis(Vector3.UP, i * 1.1) * Basis.from_scale(Vector3.ONE * 1.5)
		crowd.put(WARES[_eco.wares[waiting[i]]["type"]], at * Transform3D(big, spot))


func _celebrate() -> void:
	if _view.level == null or _view.level.result != "won":
		return
	_next_firework -= _delta
	if _next_firework <= 0.0:
		_next_firework = randf_range(0.25, 0.6)
		var up := _eco.planet.centers[_eco.capsule()["tile"]]
		var side := Flora.tangent(up).rotated(up, randf() * TAU) * randf_range(0.1, 0.5)
		effects.firework((up + side).normalized() * randf_range(1.25, 1.5))


# --- Rauscher ---------------------------------------------------------------------------


func _enemies() -> void:
	var combat := _view.level.combat
	var here := {}
	var crowded := {}  ## "house:tile" -> Fizzers who stand there already
	for e in combat.enemies:
		if e.has("ink"):
			continue  # Raiders
		here[e["id"]] = true
		var now := combat.enemy_dir(e)
		var before: Vector3 = _was.get("e%d" % e["id"], now)
		var up := before.lerp(now, _part).normalized()
		if e["phase"] == Combat.Phase.ATTACKING and e["target"] >= 0 and _rauscher.has(e["id"]):
			var key := Vector2i(e["target"], e["tile"])
			var place: int = crowded.get(key, 0)
			crowded[key] = place + 1
			var goal := Bouts.stand_by(_eco.sites.spot(_eco.buildings[e["target"]]["tile"]), up, place, e.get("duel", 0) >= 0)
			var was: Vector3 = (_rauscher[e["id"]]["at"] as Vector3).normalized()
			up = was.slerp(goal, 1.0 - exp(-5.0 * _delta)).normalized()
		var at := up * _view.ground.height_at(up, _view.nearest_tile(up))
		if not _rauscher.has(e["id"]):
			_rauscher[e["id"]] = {"phase": e["phase"], "at": at, "hp": e["hp"], "hurt": 0.0, "out": 0.0, "dying": 0.0}
			if e["phase"] == Combat.Phase.LANDING:
				_view.launch()
		var mind: Dictionary = _rauscher[e["id"]]
		mind["at"] = at
		if e["hp"] < mind["hp"]:
			mind["hp"] = e["hp"]
			mind["hurt"] = 0.35 + BOLT_TIME
		mind["hurt"] = maxf(0.0, mind["hurt"] - _delta)
		if e["phase"] == Combat.Phase.LANDING:
			_falling(e, at, up)
			continue
		if mind["phase"] == Combat.Phase.LANDING:
			_touchdown(at, up)
		mind["phase"] = e["phase"]
		mind["out"] = minf(1.0, mind["out"] + _delta * 1.8)
		if _view.knows(e["tile"]):
			_stomp(e, mind, at, up, now - before)
	for id in _rauscher.keys():
		if here.has(id):
			continue
		# The simulation takes it away when the shot is fired; it stays until
		# the bolt arrives.
		var mind: Dictionary = _rauscher[id]
		mind["dying"] += _delta
		if mind["dying"] < BOLT_TIME and mind.has("pose"):
			TarFoe.put(crowd, mind["pose"], _clock, id, Transform3D.IDENTITY)
			if mind.has("armour"):
				crowd.put("armour", mind["pose"])
		else:
			_burst(mind["at"])
			_rauscher.erase(id)
	for wreck in _wrecks.duplicate():
		wreck["age"] += _delta
		var sink := clampf(wreck["age"] - 4.0, 0.0, 1.0)
		crowd.put("pod", wreck["at"] * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, -0.15 - sink * 1.4, 0)))
		if sink >= 1.0:
			_wrecks.erase(wreck)


## Where Fizzer `id` is drawn, as a unit vector, or ZERO if it is not.
func foe_at(id: int) -> Vector3:
	return (_rauscher[id]["at"] as Vector3).normalized() if _rauscher.has(id) else Vector3.ZERO


func _falling(e: Dictionary, at: Vector3, up: Vector3) -> void:
	var left := clampf((e["timer"] - _part * Economy.TICK) / Combat.LANDING_TIME, 0.0, 1.0)
	var frame := Flora.stand(up, at.length() + left * left * 1.1, Flora.tangent(up).rotated(up, _clock * 1.5), U)
	crowd.put("pod", frame * Transform3D(Basis(Vector3.BACK, sin(_clock * 3.0) * 0.08), Vector3.ZERO))
	var burn := 0.8 + 0.25 * sin(_clock * 45.0) + 0.6 * left
	crowd.put("flame", frame * Transform3D(Basis.from_scale(Vector3(1.0, burn, 1.0)), Vector3(0, 0.02, 0)))
	_halo(frame * Vector3(0, -0.2, 0), Color(1.0, 0.55, 0.25), 0.2, 0.9)
	if randf() < _delta * 22.0:
		effects.add("puff", frame.origin + up * 0.06, up * 0.03, GLOOM, 0.02, 0.055, 1.1)


func _touchdown(at: Vector3, up: Vector3) -> void:
	Sfx.play("pod", 120)
	effects.dust(at, DUST, 14, 0.045, 0.2)
	effects.flash(at + up * 0.03, Color(1.0, 0.7, 0.4), 0.45, 0.35)
	effects.burst("chip", at, Color(0.55, 0.45, 0.4), 9, 0.011, 0.34, 1.0)
	_view.shake(0.012)
	_wrecks.append({"at": Flora.stand(up, at.length(), Flora.tangent(up).rotated(up, at.x * 20.0), U), "age": 0.0})


func _stomp(e: Dictionary, mind: Dictionary, at: Vector3, up: Vector3, moved: Vector3) -> void:
	var own: float = e["id"]
	var ahead := moved
	if e["phase"] == Combat.Phase.ATTACKING and e["target"] >= 0:
		ahead = _eco.sites.spot(_eco.buildings[e["target"]]["tile"]) - up
	if ahead.length_squared() < 1e-9:
		ahead = _faces.get("e%d" % e["id"], _eye - at)
	var face := face("e%d" % e["id"], up, ahead)
	var frame := Flora.stand(up, at.length() + 0.002, face, U * (0.4 + 0.6 * smoothstep(0.0, 1.0, mind["out"])))
	var beat := _clock * 7.5 + own * 1.9
	var hop := absf(sin(beat))
	var flat := 1.0 - 0.22 * pow(1.0 - hop, 3.0)
	var push := 0.0
	var lean := 0.12
	if (e["phase"] == Combat.Phase.ATTACKING and e.get("duel", 0) >= 0) or e.has("held"):
		# Draws back, then throws itself against the wall.
		var k := fposmod(_clock * 1.4 + own * 0.3, 1.0)
		push = -0.16 * smoothstep(0.0, 0.55, k) + 0.5 * smoothstep(0.55, 0.68, k) - 0.34 * smoothstep(0.72, 1.0, k)
		lean = push * 0.7
		hop = 0.2 * smoothstep(0.5, 0.62, k) * (1.0 - smoothstep(0.62, 0.75, k))
		flat = 1.0
		if k > 0.66 and k - _delta * 1.4 <= 0.66:
			hear("bite")
			effects.burst("spark", frame * Vector3(0, 0.3, 0.7), Color(1.0, 0.6, 0.35), 5, 0.02, 0.2, 0.35)
	elif hop < 0.12 and randf() < 0.25:
		hear("stomp", 260)
		effects.dust(at, DUST, 2, 0.013, 0.05)
	var pose := Transform3D(Basis(Vector3.BACK, sin(beat) * 0.1) * Basis(Vector3.RIGHT, lean)
		* Basis.from_scale(Vector3(2.0 - flat, flat, 2.0 - flat)), Vector3(0, hop * 0.14, push))
	var glare := 1.0
	if mind["hurt"] < 0.35:
		glare += mind["hurt"] * 6.0
	if e["heavy"]:
		pose = pose * Transform3D(Basis.from_scale(Vector3.ONE * HEAVY), Vector3.ZERO)
		mind["armour"] = true
		crowd.put("armour", frame * pose, Color(glare, glare, glare))
	mind["pose"] = frame * pose
	TarFoe.put(crowd, frame * pose, _clock, own, folk.blink(own * 1.9, 0.25), Color(glare, glare, glare))
	_halo(frame * pose * Vector3(0, 0.25, 0.2), Paint.EYE, 0.055, 0.55 + 0.2 * sin(_clock * 5.0 + own))
	var whole: float = Combat.ENEMY_HP * (Combat.HEAVY["hp"] if e["heavy"] else 1.0)
	if e["hp"] < whole:
		_bar(frame * Vector3(0, 1.1 if e["heavy"] else 0.85, 0), e["hp"] / whole, 0.05)


func _burst(at: Vector3) -> void:
	Sfx.play("zap", 60)
	var up := at.normalized()
	var heart := at + up * 0.03
	effects.flash(heart, Color(0.75, 0.55, 1.0), 0.26, 0.3)
	effects.dust(heart, GLOOM, 8, 0.03, 0.1)
	effects.burst("chip", heart, Paint.RAUSCHER, 9, 0.01, 0.3, 0.9)
	effects.burst("spark", heart, Paint.EYE, 6, 0.03, 0.24, 0.5)


## A bolt of light from the crystal to its target, with a tail.
func _shot(shot: Dictionary) -> void:
	var k := clampf((shot["age"] + _part * Economy.TICK) / Combat.SHOT_LIFE, 0.0, 1.0)
	var from: Vector3 = shot["from"] * 1.2
	var to: Vector3 = shot["to"] * 1.03
	var fly := clampf(k / 0.6, 0.0, 1.0)
	var at := from.lerp(to, fly) + from.normalized() * sin(fly * PI) * (0.07 if folk.age < 3 else 0.0)
	var seen := {}
	for known in _bolts:
		if is_same(known["shot"], shot):
			seen = known
	if seen.is_empty():
		seen = {"shot": shot, "landed": false}
		_bolts.append(seen)
		effects.flash(from, Paint.CRYSTAL, 0.2, 0.25)
	if fly < 1.0 and folk.age >= 4:
		Garde.shot(crowd, from, to, fly, folk.age, Paint.CRYSTAL, _eye)
	elif fly < 1.0:
		var ahead := (to - from).normalized()
		var side := ahead.cross(at).normalized()
		crowd.put("bolt", Transform3D(Basis(side * U, ahead.cross(side) * -U, ahead * U * 1.6), at))
		_halo(at, Paint.CRYSTAL, 0.07, 1.0)
		effects.add("spark", at, Vector3.ZERO, Paint.CRYSTAL, 0.04, 0.01, 0.3)
	elif not seen["landed"]:
		seen["landed"] = true
		effects.flash(to, Paint.CRYSTAL, 0.17, 0.25)
		effects.burst("spark", to, Paint.CRYSTAL, 6, 0.025, 0.22, 0.4)
