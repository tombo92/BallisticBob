class_name Opening
extends Node3D
## The film before level 1: Bob's trip, the shots from Baron Entropie's planet
## and the crash. It plays in the real world of the level, around its planet,
## and its last picture is the first one of the game, so there is no cut.
##
## Everything follows `time`; `music_opening` is composed to the same seconds
## (tools/music/compose.py). A tap on "Überspringen" ends it at any moment.

signal finished

const NEAR := 5.4  ## the flight past the Rauscher planet begins
const FALL := 10.6  ## Bob's capsule falls towards the green planet
const DOWN := 15.0  ## seen from where the player will stand
const CRASH := 17.0
const OUT := 19.6  ## Bob climbs out
const END := 24.0
const HITS := [8.3, 9.0, 9.7]  ## the last one hits
const WORDS := [
	[0.8, 4.9, "Bob wollte nur kurz Milch holen."],
	[5.8, 8.2, "Leider führt der Weg an Baron Entropie vorbei."],
	[11.0, 14.4, "Der Baron mag keinen Besuch."],
	[17.9, 20.0, "Landen kann Bob. Irgendwie."],
]
const FOE_AT := Vector3(-3.4, 2.7, -3.2)
const FOE_SIZE := 1.7
const SIZE := 0.1  ## models are built in tenths of a planet's radius
const FLAME := Color(1.0, 0.62, 0.28)
const SMOKE := Color(0.3, 0.27, 0.36, 0.75)
const RED := Color(1.0, 0.3, 0.3)
## Where the capsule is when: {second: place} up to DOWN.
const WAY := [
	[-2.0, Vector3(-10.6, 3.2, 3.2)], [0.0, Vector3(-9.6, 3.3, 3.2)], [3.0, Vector3(-8.2, 3.5, 3.0)],
	[5.4, Vector3(-6.6, 3.2, 2.2)], [8.0, Vector3(-4.4, 3.1, 1.2)], [9.7, Vector3(-3.0, 3.2, 1.3)],
	[10.6, Vector3(-2.6, 3.3, 2.2)], [13.0, Vector3(-1.75, 2.95, 2.75)], [15.0, Vector3(-1.0, 2.45, 2.55)],
	[16.0, Vector3(-0.7, 2.2, 2.4)],
]

var time := 0.0

var _view: PlanetView
var _camera := Camera3D.new()
var _foe: SkyPlanet
var _crowd := Crowd.new()
var _effects := Effects.new(14.0)
var _shake := 0.0
var _shots := 0  ## how many of HITS were fired
var _bang := 0  ## how many arrived
var _ui := CanvasLayer.new()
var _word: Label
var _title: Control
var _bars: Array[ColorRect] = []
var _over := false


func _init(view: PlanetView) -> void:
	_view = view


func _ready() -> void:
	_foe = FoePlanet.new(FOE_AT)
	_foe.position = FOE_AT
	_foe.scale = Vector3.ONE * FOE_SIZE
	add_child(_foe)
	add_child(_camera)
	_crowd.reach = 14.0
	add_child(_crowd)
	add_child(_effects)
	for name in ["bob", "bob_eyes", "foe_ship"]:
		_crowd.add_kind(name, Creatures.mesh(name), Materials.shaded("solid"), true, false)
	for name in ["flame", "bolt"]:
		_crowd.add_kind(name, Creatures.mesh(name), Materials.shaded("solid"), true, false)
	_crowd.add_kind("capsule", Houses.body("capsule"), Materials.shaded("solid"), true, false)
	_crowd.add_kind("dish", Houses.part_mesh("dish"), Materials.shaded("solid"), true, false)
	_crowd.add_signs()
	_view.paused = true
	_view.settlement.landed = false
	_view.settlement.bob_out = false
	_view.film_with(_camera)
	_build_ui()
	_show(0.0)


func _build_ui() -> void:
	add_child(_ui)
	var root := UiKit.layer_root()
	_ui.add_child(root)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0.015, 0.02, 0.05)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		root.add_child(bar)
		_bars.append(bar)
	_word = UiKit.label("", 25, Palette.TEXT, 550)
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_word.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_word.offset_bottom = -14
	root.add_child(_word)
	var skip := UiKit.button("Überspringen")
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip.offset_right = -12
	skip.offset_top = 10
	skip.pressed.connect(end)
	root.add_child(skip)
	var box := UiKit.column(-8)
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.offset_top = 54
	for line in [["Bob", 84, Palette.ACCENT], ["The Conqueror", 46, Palette.TEXT]]:
		var l := UiKit.label(line[0], line[1], line[2], 700)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 14)
		l.add_theme_color_override("font_outline_color", Color(Palette.INK, 0.85))
		box.add_child(l)
	box.visible = false
	root.add_child(box)
	_title = box


func _process(delta: float) -> void:
	if not _over:
		_show(minf(delta, 0.1))


## Stops the film and leaves the world as it is after it.
func end() -> void:
	if _over:
		return
	_over = true
	if not _view.settlement.landed:
		_view.settlement.landed = true
	if not _view.settlement.bob_out:
		_view.settlement.let_bob_out()
	_view.film_with(null)
	finished.emit()
	queue_free()


# --- One picture ----------------------------------------------------------------


func _show(delta: float) -> void:
	var before := time
	time += delta
	_shake = maxf(0.0, _shake - delta * 0.12)
	_crowd.begin()
	if time < CRASH:
		_capsule(delta)
	if time > NEAR - 0.5 and time < FALL + 1.0:
		_attack()
	_foe.visible = time < DOWN
	_foe.rotate_y(delta * 0.06)
	if before < CRASH and time >= CRASH:
		_view.settlement.crash()
		_shake = 0.075
		Sfx.play("crash")
	if before < OUT and time >= OUT:
		_view.settlement.let_bob_out()
		Sfx.play("pop")
	_crowd.finish()
	_place_camera()
	_star_dust(delta)
	_effects.update(delta)
	_view.deepen_sky(1.0 - smoothstep(FALL, DOWN, time))
	_words()
	if time >= END:
		end()


## Where the capsule is at a given second.
func place(t: float) -> Vector3:
	if t < DOWN:
		return _along(WAY, t)
	# The dive: from the upper left of the player's view onto the meadow.
	var goal := _home().origin
	var from := goal + _view.camera_place.basis * Vector3(-0.8, 0.5, 0.15)
	var k := clampf((t - DOWN) / (CRASH - DOWN), 0.0, 1.0)
	return from.lerp(goal, k * k * 0.75 + k * 0.25)


func _home() -> Transform3D:
	var b := _view.eco.capsule()
	return _view.in_world(_view.settlement.home(b["tile"], b["flag"]))


## Smooth way through [second, place] pairs.
static func _along(keys: Array, t: float) -> Vector3:
	var i := 1
	while i < keys.size() - 3 and keys[i + 1][0] <= t:
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var pre: Array = keys[i - 1]
	var post: Array = keys[i + 2]
	var k := clampf(inverse_lerp(a[0], b[0], t), 0.0, 1.0)
	return (a[1] as Vector3).cubic_interpolate_in_time(b[1], pre[1], post[1], k,
		b[0] - a[0], pre[0] - a[0], post[0] - a[0])


func _capsule(delta: float) -> void:
	var at := place(time)
	var ahead := (place(time + 0.05) - at).normalized()
	var hit := _bang == HITS.size()
	var up := Vector3(0.35, 1.0, 0.15).normalized()
	var turn := sin(time * 1.1) * 0.12
	if hit:
		# It tumbles, but comes down on its feet.
		var wild := 1.0 - smoothstep(DOWN - 0.8, DOWN + 0.3, time)
		turn = (time - HITS[-1]) * 3.4 * wild + sin(time * 9.0) * 0.12
		up = (-ahead).lerp(_home().basis.y.normalized(), smoothstep(DOWN, CRASH, time)).normalized()
	var side := up.cross(Vector3.BACK).normalized()
	var body := Basis(side, up, side.cross(up)) * Basis(Vector3.BACK, turn) * Basis(Vector3.UP, 0.5 + time * 0.12)
	var pose := Transform3D(body * Basis.from_scale(Vector3.ONE * SIZE), at)
	_crowd.put("capsule", pose)
	_crowd.put("dish", pose * Transform3D(Basis(Vector3.UP, time), Vector3(0, 1.62, 0)))
	_crowd.halo(pose * Vector3(0, 0.95, 0.46), Paint.WINDOW, 0.07, 0.8, _camera.position)
	if not hit:
		_calm_flight(pose, delta)
	else:
		_burning(pose, at, ahead, delta)


## Specks of light the camera flies past, so the trip has speed.
func _star_dust(delta: float) -> void:
	if time > DOWN or randf() > delta * 34.0:
		return
	var ahead := _camera.basis * Vector3(randf_range(-1.6, 1.6), randf_range(-0.9, 0.9), -randf_range(0.6, 2.6))
	var glint := Color(0.75, 0.85, 1.0, 0.8)
	_effects.add("spark", _camera.position + ahead, Vector3(-0.35, 0.0, 0.0), glint, 0.012, 0.006, 1.6)


## An easy trip: a small flame, and Bob on the roof enjoys the view.
func _calm_flight(pose: Transform3D, delta: float) -> void:
	var burn := 0.55 + 0.12 * sin(time * 40.0)
	_crowd.put("flame", pose * Transform3D(Basis.from_scale(Vector3(0.8, burn, 0.8)), Vector3(0, 0.05, 0)))
	_crowd.halo(pose * Vector3(0, -0.2, 0), FLAME, 0.16, 0.8, _camera.position)
	if randf() < delta * 16.0:
		_effects.add("puff", pose * Vector3(0, -0.4, 0), -pose.basis.y * 1.2, Color(0.8, 0.85, 1.0, 0.35), 0.012, 0.05, 1.3)
	var inside := smoothstep(HITS[0] - 0.2, HITS[0] + 0.15, time)
	if inside >= 1.0:
		return
	var glad := absf(sin(time * 3.2)) * 0.12
	var look := Basis(Vector3.UP, sin(time * 0.9) * 0.5 - 0.5)
	var seat := Vector3(0.0, 1.5 + glad - inside * 0.9, 0.12)
	var bob := pose * Transform3D(look * Basis.from_scale(Vector3.ONE * 0.85), seat)
	_crowd.put("bob", bob)
	var shut := 0.1 if fposmod(time, 2.3) < 0.13 else 1.0
	var lid := Transform3D(Basis.from_scale(Vector3(1.0, shut, 1.0)), Vector3(0, 0.36 * (1.0 - shut), 0))
	_crowd.put("bob_eyes", bob * lid)


func _burning(pose: Transform3D, at: Vector3, ahead: Vector3, delta: float) -> void:
	var heat := smoothstep(FALL + 0.6, DOWN - 0.4, time)
	for _i in 3:
		if randf() < delta * 40.0:
			var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.05
			_effects.add("puff", at + off - ahead * 0.08, -ahead * 0.25 + off, SMOKE, 0.04, 0.17, 1.5)
		if randf() < delta * (12.0 + 45.0 * heat):
			var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.07
			_effects.add("spark", at + off, -ahead * randf_range(0.4, 0.9) + off, FLAME, 0.07 + 0.05 * heat, 0.02, 0.6)
	_crowd.halo(at + ahead * 0.08, Color(1.0, 0.45, 0.2), 0.22 + 0.04 * sin(time * 30.0), heat * 0.7, _camera.position)
	_crowd.halo(pose * Vector3(0, 0.6, 0), FLAME, 0.22, 0.5 + 0.5 * heat, _camera.position)
	_shake = maxf(_shake, 0.012 * heat)


## Three ships set out from the dark planet and shoot; the third shot hits.
func _attack() -> void:
	var at := place(time)
	for i in 3:
		var t := time - NEAR - 0.6 - i * 0.35
		if t <= 0.0:
			continue
		var start := FOE_AT + Vector3(0.6 + i * 0.35, -0.4, 1.4)
		var k := 1.0 - exp(-t * 0.8)
		var goal := at + Vector3(-0.85 - i * 0.12, (i - 1) * 0.42 + 0.1, -0.7)
		var here := start.lerp(goal, k) + Vector3(0, sin(time * 2.3 + i * 2.0) * 0.05, 0)
		if time > HITS[-1]:
			here += Vector3(-1.4, 1.2 - i * 0.6, -1.6) * pow(time - HITS[-1], 2.0)
		var way := (at - here).normalized()
		_crowd.put("foe_ship", Transform3D(Basis.looking_at(-way, Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.22), here))
		_crowd.halo(here - way * 0.08, RED, 0.12, 0.8, _camera.position)
		_shoot(i, here, at)


func _shoot(i: int, from: Vector3, at: Vector3) -> void:
	var age: float = time - (HITS[i] - 0.45)
	if age < 0.0 or _bang > i:
		return
	if _shots == i:
		_shots += 1
		Sfx.play("foe_shot")
		_effects.flash(from, RED, 0.25)
	var last: bool = i == HITS.size() - 1
	var miss := Vector3.ZERO if last else Vector3(0.1, 0.32 - i * 0.62, 0.1)
	var goal := at + miss
	var k := age / 0.45
	var here := from.lerp(goal, k)
	var way := (goal - from).normalized()
	var side := way.cross(Vector3.BACK).normalized()
	var long := Basis(side, way.cross(side), way * 1.8) * Basis.from_scale(Vector3.ONE * 0.13)
	_crowd.put("bolt", Transform3D(long, here), RED)
	_crowd.halo(here, RED, 0.16, 1.0, _camera.position)
	if k < 1.0:
		return
	_bang = i + 1
	_shake = 0.05 if last else 0.012
	_effects.flash(goal, Color(1.0, 0.75, 0.5) if last else RED, 0.9 if last else 0.4, 0.35)
	if last:
		Sfx.play("boom")
		for color in [FLAME, RED, Color(0.8, 0.85, 1.0)]:
			for _n in 9:
				var out := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
				_effects.add("spark", goal, out * randf_range(0.3, 0.9), color, 0.07, 0.01, randf_range(0.5, 1.1))


# --- Camera and words --------------------------------------------------------------


func _place_camera() -> void:
	var at := place(time)
	var from: Vector3
	var look: Vector3
	if time < NEAR:
		# Slowly round the capsule, near enough to see Bob.
		var k := smoothstep(0.0, NEAR, time)
		from = at + Vector3(lerpf(0.42, -0.12, k), lerpf(0.06, 0.2, k), lerpf(0.42, 0.78, k))
		look = at + Vector3(0.03 + 0.1 * k, 0.1, 0)
	elif time < FALL:
		# Far back: the dark planet fills half of the sky.
		var k := smoothstep(NEAR, FALL, time)
		from = at + Vector3(lerpf(1.1, 0.35, k), lerpf(-0.25, 0.1, k), lerpf(2.5, 1.25, k))
		look = at.lerp(FOE_AT, lerpf(0.34, 0.04, k))
	elif time < DOWN:
		# Behind it, the green planet comes closer.
		var k := (time - FALL) / (DOWN - FALL)
		from = at + Vector3(lerpf(-0.75, -0.35, k), lerpf(0.55, 0.42, k), lerpf(1.35, 0.95, k))
		look = at.lerp(Vector3(0, 0.55, 0.3), lerpf(0.42, 0.3, k))
	else:
		var there := _view.camera_place
		var k := smoothstep(DOWN, END - 0.6, time)
		var near := smoothstep(CRASH + 0.6, OUT, time) * (1.0 - smoothstep(OUT + 1.6, END - 0.2, time))
		_camera.transform = there
		_camera.h_offset = 0.0
		var home := _home().origin
		_camera.position = there.origin.lerp(home, 0.52 * near) + there.basis.z * 0.25 * (1.0 - k)
		_shake_camera()
		return
	_camera.transform = Transform3D(Basis.looking_at(look - from, Vector3.UP), from)
	_shake_camera()


func _shake_camera() -> void:
	_camera.position += _camera.basis * Vector3(sin(time * 71.0), sin(time * 83.0 + 1.0), 0) * _shake


func _words() -> void:
	var text := ""
	var alpha := 0.0
	for w in WORDS:
		if time >= w[0] and time < w[1]:
			text = w[2]
			alpha = minf(1.0, minf(time - w[0], w[1] - time) * 3.5)
	_word.text = text
	_word.modulate.a = alpha
	var high := 62.0 * smoothstep(0.0, 0.8, time) * (1.0 - smoothstep(OUT + 0.6, OUT + 1.6, time))
	_bars[0].offset_bottom = high * 0.6
	_bars[1].offset_top = -high
	if time > OUT + 0.9 and not _title.visible:
		_title.visible = true
		UiKit.arrive(_title, 0, 1.6)
		Sfx.play("title")
	if _title.visible and time > END - 0.6:
		_title.modulate.a = clampf((END - time) / 0.6, 0.0, 1.0)
