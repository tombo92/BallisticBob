class_name Opening
extends Node3D
## The film before level 1, cut like one: eleven shots from Bob's trip to the
## crater his ship tears into the first planet. It plays in the real world of
## the level and its last picture is the first one of the game.
##
## Everything follows `time`; `music_opening` is composed to the same seconds
## (tools/music/compose.py). Every shot has a function of its own that places
## actors and camera, so a cut may move the stage as it likes. A tap on
## "Skip" ends the film at any moment.
##
## At the very start of the game a poster stands before it for a moment, then
## it runs by itself. Browsers keep the sound locked until the first tap; until
## then a hint says so, and the music joins at the right second.
##
## Up to REST the web shows it as a video (FilmVideo), which phones play without
## effort. After a change to a shot before REST run tools/film/make.sh.

signal started  ## the poster is gone, the film runs
signal finished

## Which cut this is; the save keeps the last one seen, see main.gd.
const CUT := 3
const POSTER := 2.4  ## seconds the poster stands
const STALL := 4.0  ## seconds a video may hang before the film goes on without it

## Where the shots begin.
const PILOT := 4.0
const REVEAL := 7.0
const CHASE := 9.6
const SALVO := 12.4
const FACE := 14.6
const FALL := 15.6
const ENTRY := 18.6
const GROUND := 20.8
const REST := 24.2
const OUT := 26.4  ## Bob climbs out
const TITLE := 27.4
const END := 31.0

const ALARM := 5.7
const NEAR_MISSES := [10.6, 11.5]
const ROCK_HIT := 13.0
const POD_HIT := 13.9
const TOUCH := 22.3  ## the ship meets the ground
const STOP := 23.6  ## its tail comes down
const STEEP := 1.15  ## radians its nose points down when it hits
## What one hears, and when. Apart from the shots, so that it also belongs to
## the film as a video, see FilmVideo.
const CUES := [
	[1.7, "whoosh"], [ALARM, "alarm"], [REVEAL + 0.6, "foe_shot"],
	[NEAR_MISSES[0], "boom"], [NEAR_MISSES[1], "boom"],
	[SALVO, "missile"], [SALVO + 0.1, "missile"], [ROCK_HIT, "boom"], [POD_HIT, "explosion"],
	[FACE, "missile"], [FALL, "explosion"], [ENTRY, "whoosh"],
	[ENTRY + 0.6, "boom"], [ENTRY + 1.05, "boom"], [ENTRY + 1.5, "boom"],
	[GROUND + 0.35, "whoosh"], [TOUCH, "crash"], [TOUCH, "explosion"], [STOP, "boom"],
	[OUT, "pop"], [TITLE, "title"],
]
const BURSTS := 1.55  ## bursts of fire a second from each hunter
const WORDS := [
	[0.8, 3.8, "Bob only wanted to get some milk."],
	[7.2, 9.5, "Sadly, the way leads past Baron Entropy."],
	[16.4, 18.6, "The Baron doesn't like visitors."],
	[24.3, 26.1, "Bob can land. Sort of."],
	[26.4, 28.6, "And he is not alone, either."],
]
const START := Vector3(-6.0, 3.0, 3.0)
const COURSE := Vector3(0.988, 0.02, -0.15)
const SPEED := 0.55
const FOE_SIZE := 1.7
const RED := Color(1.0, 0.25, 0.22)
const EMBER := Color(1.0, 0.5, 0.18)

var time := 0.0
var waiting := false  ## the poster is up; set before adding the film to the tree
var cold := false  ## nothing has been drawn yet, see _show_poster(); set it before as well

var _view: PlanetView
var _camera := Camera3D.new()
var _foe: SkyPlanet
var _crowd := Crowd.new()
var _blast := Blast.new(16.0)
var _rocket: Rocket
var _rocks: Array[Transform3D] = []
var _shake := 0.0
var _delta := 0.0
var _pose := Transform3D.IDENTITY  ## of the rocket in this picture
var _was := {}  ## name -> where something was a picture ago, for trails
var _done := {}  ## moments that have happened
var _lost_pod := Transform3D.IDENTITY
var _ui := CanvasLayer.new()
var _word: Label
var _title: Control
var _white: ColorRect
var _bars: Array[ColorRect] = []
var _over := false
var _poster: Control
var _hint: Control
var _drift := 0.0  ## seconds the poster has been up
var _video: FilmVideo  ## the film up to REST, null where it is drawn live
var _from_video := false  ## the video is what one sees now
var _asked := false  ## the video was told to play
var _stalled := 0.0  ## seconds the video has not moved


func _init(view: PlanetView) -> void:
	_view = view


func _ready() -> void:
	_foe = FoePlanet.new(Vector3.ZERO)
	_foe.scale = Vector3.ONE * FOE_SIZE
	add_child(_foe)
	_camera.near = 0.012
	add_child(_camera)
	_crowd.reach = 16.0
	add_child(_crowd)
	add_child(_blast)
	add_child(Backdrop.stars_all_round())
	_rocket = Rocket.new(_crowd)
	_crowd.add_signs()
	_scatter_rocks()
	_view.paused = true
	_view.settlement.landed = false
	_view.show_crater(0.0)
	_view.settlement.bob_out = false
	_view.film_with(_camera)
	_camera.near = 0.012
	_build_ui()
	if waiting:
		_build_poster()
		_show_poster(0.0)
	else:
		_show(0.0)


func _scatter_rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var side := COURSE.cross(Vector3.UP).normalized()
	for i in 46:
		var away := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.4, 2.4)
		var at := START + COURSE * rng.randf_range(4.2, 10.0) + side * away.x + Vector3.UP * away.y
		var turn := Basis(Vector3(rng.randf(), 1.0, rng.randf()).normalized(), rng.randf() * TAU)
		_rocks.append(Transform3D(turn * Basis.from_scale(Vector3.ONE * rng.randf_range(0.02, 0.1)), at))


func _build_ui() -> void:
	add_child(_ui)
	var root := UiKit.layer_root()
	_ui.add_child(root)
	_white = ColorRect.new()
	_white.color = Color(1.0, 0.93, 0.8, 0.0)
	_white.material = CanvasItemMaterial.new()
	_white.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	SafeRoot.bleed(_white)
	root.add_child(_white)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0.015, 0.02, 0.05)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.offset_left = -SafeRoot.BLEED
		bar.offset_right = SafeRoot.BLEED
		bar.offset_bottom = 0.0 if top else SafeRoot.BLEED
		root.add_child(bar)
		_bars.append(bar)
	_word = UiKit.label("", 25, Palette.TEXT, 550)
	_word.add_theme_constant_override("outline_size", 8)
	_word.add_theme_color_override("font_outline_color", Color(Palette.INK, 0.8))
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_word.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_word.offset_bottom = -14
	root.add_child(_word)
	var skip := UiKit.button(Lang.t("Skip"))
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip.offset_right = -12
	skip.offset_top = 10
	skip.pressed.connect(end)
	root.add_child(skip)
	_hint = UiKit.row(8)
	_hint.add_child(Icon.new("mute", 26.0, Palette.TEXT))
	var tip := UiKit.label(Lang.t("Tap for sound"), 19, Palette.TEXT, 550)
	tip.add_theme_constant_override("outline_size", 8)
	tip.add_theme_color_override("font_outline_color", Color(Palette.INK, 0.8))
	_hint.add_child(tip)
	_hint.position = Vector2(18, 16)
	_hint.visible = false
	root.add_child(_hint)
	_title = _name_of_the_game()
	_title.offset_top = 54
	_title.visible = false
	root.add_child(_title)


## For the camera of tools/film/: words, bars and buttons belong to the game.
func only_pictures() -> void:
	for part in _ui.get_child(0).get_children():
		if part != _white:
			(part as CanvasItem).modulate.a = 0.0
			part.visibility_changed.connect(part.hide)
			part.hide()


static func _name_of_the_game() -> Control:
	var box := UiKit.column(-8)
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for line in [["Bob", 84, Palette.ACCENT], ["The Conqueror", 46, Palette.TEXT]]:
		var l := UiKit.label(line[0], line[1], line[2], 700)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 14)
		l.add_theme_color_override("font_outline_color", Color(Palette.INK, 0.85))
		box.add_child(l)
	return box


# --- The poster -------------------------------------------------------------------


func _build_poster() -> void:
	_video = FilmVideo.fetch()
	# A tap anywhere need not wait for it.
	var button := Button.new()
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.pressed.connect(begin)
	var top := _name_of_the_game()
	top.offset_top = 14
	button.add_child(top)
	var root := _ui.get_child(0)
	root.add_child(button)
	root.move_child(button, 0)  # "Skip" stays on top
	button.grab_focus()
	_poster = button


## The rocket on its way, with the dark planet ahead of it.
func _show_poster(delta: float) -> void:
	_drift += delta
	_delta = delta
	_crowd.begin()
	_foe.rotate_y(delta * 0.05)
	var at := START + Vector3(0, 0.012 * sin(_drift * 1.1), 0)
	_fly(at, COURSE + Vector3(0, 0.03 * sin(_drift * 0.8), 0), Vector3.UP, 0.1 * sin(_drift * 0.7))
	_rocket.look = -0.95 + 0.25 * sin(_drift * 0.6)
	_place_foe(START + Vector3(3.4, 0.15, -5.2))
	_see(START + Vector3(0.36, 0.05, 0.6), START + Vector3(0.08, 0.085, 0), 42.0)
	_rocket.draw(_pose, _drift, _camera.position)
	_speed_lines(COURSE, 12.0)
	_crowd.finish()
	_blast.update(delta, _camera.position)
	_view.deepen_sky(1.0)
	if cold:
		# Under the loading page: the village once, so that its shaders are ready
		# when the ship has landed.
		_camera.transform = _view.camera_place
		cold = _drift == 0.0
	if _drift >= POSTER and _is_ready():
		begin()


## The video runs, or it is clear that there will be none.
func _is_ready() -> bool:
	if _video == null or _video.runs():
		return true
	if _video.is_hopeless():
		_video.remove()
		_video = null
		return true
	if not _asked:
		_asked = true
		_video.play()
	return false


## The poster goes, the film comes.
func begin() -> void:
	if not waiting:
		return
	waiting = false
	_poster.queue_free()
	_blast.clear()
	_rocket.look = 0.0
	_place_foe(Vector3.ZERO)  # out of the first shot
	started.emit()
	if _video != null and _video.runs():
		_look_at_video(true)
	else:
		_drop_video()
		_show(0.0)


## While the video runs, the canvas is clear and draws no world.
func _look_at_video(on: bool) -> void:
	_from_video = on
	var root := get_viewport()
	root.transparent_bg = on
	root.disable_3d = on
	_view.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


func _follow_video(delta: float) -> void:
	var before := time
	time = clampf(_video.seconds(), before, REST)
	_view.settlement.crowd.dress_next()  # a good moment, the video runs without us
	_stalled = 0.0 if time > before else _stalled + delta
	_words()
	_sounds(before)
	if time >= REST or _video.is_over() or _stalled > STALL:
		# The rest is drawn in the village itself, without a cut into the game.
		time = REST - 0.01
		_look_at_video(false)
		_show(0.02)
		_drop_video()


func _drop_video() -> void:
	if _video == null:
		return
	var old := _video
	_video = null
	if is_inside_tree():
		# Not before the canvas has something to show. The lambda keeps it alive.
		get_tree().create_timer(0.25).timeout.connect(func() -> void: old.remove())
	else:
		old.remove()


func _notification(what: int) -> void:
	if _video != null and what in [NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED]:
		_video.hold(what == NOTIFICATION_PAUSED)


func _exit_tree() -> void:
	if _video != null:
		_video.remove()
		_video = null


func _process(delta: float) -> void:
	_hint.visible = Sfx.on and Music.locked()
	_hint.modulate.a = 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.004)
	if waiting:
		_show_poster(minf(delta, 0.1))
	elif _from_video:
		_follow_video(delta)
	elif not _over:
		_show(minf(delta, 0.1))


## Stops the film and leaves the world as it is after it.
func end() -> void:
	if _over:
		return
	_over = true
	if _from_video:
		_look_at_video(false)
	_drop_video()
	_view.settlement.landed = true
	if not _view.settlement.bob_out:
		_view.settlement.let_bob_out()
	_view.show_crater(1.0)
	_view.film_with(null)
	finished.emit()
	queue_free()


# --- One picture ----------------------------------------------------------------


func _show(delta: float) -> void:
	var before := time
	time += delta
	_delta = delta
	_shake = maxf(0.0, _shake - delta * (0.05 + _shake * 2.5))
	var cut := false
	for t in [PILOT, REVEAL, CHASE, SALVO, FACE, FALL, ENTRY, GROUND, REST]:
		cut = cut or (before < t and time >= t)
	if cut:
		_was.clear()
	if before < ENTRY and time >= ENTRY or before < GROUND and time >= GROUND:
		_blast.clear()
	_crowd.begin()
	_foe.visible = time < ENTRY
	_foe.rotate_y(delta * 0.05)
	_rocket.power = 1.0
	_play()
	_crowd.finish()
	_shake_camera()
	_blast.update(delta, _camera.position)
	_view.deepen_sky(1.0 - smoothstep(ENTRY - 0.8, GROUND, time))
	_words()
	_sounds(before)
	if time >= END:
		end()


func _play() -> void:
	if time < PILOT:
		_shot_flyby()
	elif time < REVEAL:
		_shot_pilot()
	elif time < CHASE:
		_shot_reveal()
	elif time < SALVO:
		_shot_chase()
	elif time < FACE:
		_shot_salvo()
	elif time < FALL:
		_shot_face()
	elif time < ENTRY:
		_shot_fall()
	elif time < GROUND:
		_shot_entry()
	elif time < REST:
		_shot_ground()
	else:
		_shot_rest()


## True once, in the picture in which `moment` comes.
func _once(name: String, moment: float) -> bool:
	if time < moment or _done.has(name):
		return false
	_done[name] = true
	return true


func _see(from: Vector3, at: Vector3, fov := 45.0, tilt := 0.0) -> void:
	_camera.fov = fov
	_camera.h_offset = 0.0
	_camera.transform = Transform3D(Basis.looking_at(at - from, Vector3.UP.rotated((at - from).normalized(),
		tilt)), from)


func _course(t: float) -> Vector3:
	return START + COURSE * SPEED * t


func _fly(at: Vector3, ahead: Vector3, up := Vector3.UP, roll := 0.0) -> void:
	_pose = Rocket.frame(at, ahead, up, roll)


func _draw_rocket() -> void:
	_rocket.draw(_pose, time, _camera.position)


# --- In space --------------------------------------------------------------------


## The rocket comes out of the dark, thunders past and shows its engines.
func _shot_flyby() -> void:
	var at := START + COURSE * (time - 2.35) * 1.25
	var ahead := COURSE + Vector3(0, 0.05 * sin(time * 1.3), 0)
	_fly(at, ahead, Vector3.UP, 0.22 * sin(time * 0.9 + 0.6))
	var eye := START + Vector3(0.12, -0.06, 0.46)
	# The operator is a little late, as with everything that flies past.
	var aim := START + COURSE * (time - 2.35 - 0.05 * smoothstep(1.6, 2.6, time)) * 1.25
	_see(eye, aim + Vector3(0, 0.035, 0), 42.0)
	_shake = maxf(_shake, 0.006 * exp(-pow((time - 2.35) * 2.6, 2.0)))
	_draw_rocket()
	_speed_lines(COURSE * 1.25, 14.0)


## Close to the bubble: Bob hums, until the red lamp goes on.
func _shot_pilot() -> void:
	var t := time - PILOT
	var at := _course(time)
	_fly(at, COURSE, Vector3.UP, 0.05 * sin(time * 1.7))
	var scared := smoothstep(ALARM, ALARM + 0.35, time)
	_rocket.look = lerpf(-0.5 + 0.25 * sin(time * 1.4), 0.2 - 0.9 * smoothstep(ALARM + 0.4, ALARM + 0.7, time), scared)
	_rocket.alarm = scared * (0.5 + 0.5 * sin((time - ALARM) * 14.0))
	_rocket.fear = scared * 0.75
	_rocket.hop = sin(clampf((time - ALARM) / 0.3, 0.0, 1.0) * PI) * 1.2 + absf(sin(time * 3.1)) * 0.25 * (1.0 - scared)
	var near := smoothstep(0.0, 3.0, t)
	var head := _pose * Vector3(0, 0.66, 0.6)
	_see(head + Vector3(0.24, 0.05, 0.27).lerp(Vector3(0.17, 0.035, 0.19), near), head + Vector3(0.012, -0.012, 0), 36.0)
	_place_foe(at + Vector3(-5.0, 1.0, -4.0))
	_draw_rocket()
	_speed_lines(COURSE, 20.0)


## From behind and below: the dark planet rises over the little rocket.
func _shot_reveal() -> void:
	var k := (time - REVEAL) / (CHASE - REVEAL)
	var at := _course(time)
	_fly(at, COURSE, Vector3.UP, -0.1 + 0.2 * k)
	_rocket.alarm = 0.5 + 0.5 * sin(time * 14.0)
	_rocket.fear = 0.6
	_rocket.look = -0.3
	var foe := _course(REVEAL) + Vector3(3.6 - 0.7 * k, 0.75 + 0.15 * k, -2.0)
	_place_foe(foe)
	var eye := at + Vector3(-0.62, -0.13, 0.36).lerp(Vector3(-0.78, -0.2, 0.5), k)
	_see(eye, at + Vector3(1.3, 0.24 + 0.1 * k, -0.6), 48.0, -0.06)
	for i in 7:
		var t := time - REVEAL - 0.55 - i * 0.14
		if t <= 0.0:
			continue
		var out := Vector3(-0.75 + 0.17 * (i % 4), 0.35 - 0.19 * (i % 5), 1.2).normalized() * FOE_SIZE
		var goal := at + Vector3(0.75 + 0.2 * (i % 3), 0.12 * (i - 3), -0.5 - 0.1 * i)
		var fly := func(s: float) -> Vector3:
			var c := clampf(s / 2.4, 0.0, 1.0)
			return (foe + out).lerp(goal, c * c) + Vector3(0, 0.5 * sin(c * PI) * (0.4 + 0.2 * (i % 3)), 0.25 * sin(c * PI))
		var here: Vector3 = fly.call(t)
		_fighter("r%d" % i, here, fly.call(t + 0.05) - here, 0.13, sin(time * 3.0 + i) * 0.4)
	_draw_rocket()
	_speed_lines(COURSE, 12.0)


## From the front: Bob before us, three hunters and their fire behind him.
func _shot_chase() -> void:
	var t := time - CHASE
	var dodge := Vector3(0, 0.05 * sin(t * 3.4), 0.09 * sin(t * 2.5))
	var at := _course(time) + dodge
	var ahead := COURSE + Vector3(0, 0.17 * cos(t * 3.4), 0.22 * cos(t * 2.5))
	_fly(at, ahead, Vector3.UP, 0.75 * cos(t * 2.5) + TAU * smoothstep(1.35, 2.05, t))
	_rocket.alarm = 0.5 + 0.5 * sin(time * 14.0)
	_rocket.fear = 0.8
	_rocket.look = 0.5 * sin(t * 4.0)
	_rocket.power = 1.5
	_place_foe(_course(time) + Vector3(-3.7, 0.9, -2.6))
	_draw_rocks()
	var aim := _course(time) + Vector3(-0.12, 0.035, -0.03) + dodge * 0.6
	_see(_course(time) + Vector3(0.5, 0.02 + 0.05 * sin(t), 0.34), aim, 44.0, 0.12 * sin(t * 1.6))
	for i in 3:
		var here := _course(time) + Vector3(-0.62 - 0.16 * i, 0.16 - 0.13 * i, -0.3 + 0.26 * i)
		here += Vector3(0.05 * sin(time * 2.0 + i), 0.04 * sin(time * 2.7 + i * 2.0), 0.05 * cos(time * 2.2 + i))
		_fighter("c%d" % i, here, at - here, 0.15, 0.6 * sin(time * 2.2 + i * 2.0))
		_tracers(i, here, at)
	for i in NEAR_MISSES.size():
		if _once("miss%d" % i, NEAR_MISSES[i]):
			var place := at + Vector3(-0.1 + 0.05 * i, 0.17 if i == 0 else -0.15, -0.16 + 0.05 * i)
			_blast.explode(place, 0.055, COURSE * SPEED * 0.8, 4)
			_shake = 0.012
	_draw_rocket()
	_speed_lines(COURSE * 2.0, 40.0)


## Seen from the side: two missiles. The first finds a rock, the second Bob.
func _shot_salvo() -> void:
	var t := time - SALVO
	var at := _course(time) + Vector3(0, 0.06 * sin(t * 2.8), 0)
	_fly(at, COURSE + Vector3(0, 0.17 * cos(t * 2.8), 0), Vector3.UP, 0.5 * sin(t * 3.6))
	_rocket.alarm = 0.5 + 0.5 * sin(time * 14.0)
	_rocket.fear = 0.9
	_rocket.power = 1.5
	var after := maxf(0.0, time - POD_HIT)
	_place_foe(_course(time) + Vector3(-4.0, 1.1, -3.4))
	_draw_rocks()
	_see(_course(time) + Vector3(0.1 - 0.12 * smoothstep(0.0, 1.5, t), 0.08, 0.95 - 0.3 * smoothstep(0.9, 1.6, t)),
		_course(time) + Vector3(-0.17 + 0.12 * smoothstep(0.7, 1.5, t), 0.02, 0), 42.0, 0.04)
	var rock := _course(ROCK_HIT) + Vector3(-0.42, 0.13, -0.06)
	if time < ROCK_HIT:
		_crowd.put("rock", Transform3D(Basis(Vector3.UP, time).scaled(Vector3.ONE * 0.06), rock))
	_missile(0, SALVO - 0.2, ROCK_HIT, func(k: float) -> Vector3:
		var from := _course(SALVO) + Vector3(-1.3, 0.5, -0.4)
		return from.bezier_interpolate(from + Vector3(0.5, 0.2, 0.2), rock + Vector3(-0.4, 0.2, 0.1), rock, k))
	_missile(1, SALVO + 0.1, POD_HIT, func(k: float) -> Vector3:
		var from := _course(SALVO) + Vector3(-1.2, -0.35, 0.25)
		var goal := _pose * Vector3(Rocket.POD, -0.1, 0)
		return from.bezier_interpolate(from + Vector3(0.6, -0.25, 0.1), goal + Vector3(-0.5, -0.22, 0.15), goal, k))
	if _once("rock", ROCK_HIT):
		_blast.explode(rock, 0.075, COURSE * SPEED * 0.25, 0)
		for _i in 14:
			_blast.add("clod", rock, randf_range(0.008, 0.022), {
				"v": COURSE * 0.2 + Blast.any() * randf_range(0.15, 0.5), "life": 1.6, "color": Color(0.42, 0.38, 0.48)})
		_shake = 0.01
	if _once("pod", POD_HIT):
		_lost_pod = _pose * Transform3D(Basis.IDENTITY, Vector3(Rocket.POD, 0, 0))
		_rocket.pods[1] = false
		_blast.explode(_lost_pod.origin, 0.1, COURSE * SPEED * 0.8, 9)
		_shake = 0.03
		_flash(0.5)
	if after > 0.0:
		# The torn off engine tumbles away and burns.
		var spin := Basis(Vector3(0.3, 0.8, 0.5).normalized(), after * 9.0)
		var here := _lost_pod.origin + (COURSE * SPEED * 0.45 + Vector3(0.05, -0.32, 0.3)) * after
		_crowd.put("pod_engine", Transform3D(spin * _lost_pod.basis, here))
		_smoke_from("lost", here, 0.05, 1.0, 0.03)
		_smoke_from("wound", _pose * Vector3(0.55, -0.1, 0), 0.045, 0.9, 0.025)
	_draw_rocket()
	_speed_lines(COURSE * 1.6, 34.0)


## Bob looks round, and wishes he had not.
func _shot_face() -> void:
	var t := time - FACE
	var at := _course(time)
	_fly(at, COURSE + Vector3(0, 0.05 * sin(time * 23.0), 0), Vector3.UP, 0.12 * sin(time * 17.0))
	_rocket.alarm = 0.5 + 0.5 * sin(time * 20.0)
	_rocket.fear = 1.0
	_rocket.look = lerpf(-0.35, -1.0, smoothstep(0.25, 0.5, t))
	_rocket.hop = 0.6 * absf(sin(time * 15.0))
	_place_foe(at + Vector3(-4.4, 0.8, -3.4))
	var head := _pose * Vector3(0, 0.62, 0.62)
	_see(head + Vector3(0.17, 0.035, 0.13), head + Vector3(-0.03, 0.004, -0.02), 40.0, 0.1)
	_shake = maxf(_shake, 0.0022)
	_smoke_from("wound", _pose * Vector3(-0.5, -0.4, 0.2), 0.05, 0.9, 0.02)
	_smoke_from("wound2", _pose * Vector3(0.5, -0.4, 0.0), 0.05, 0.9, 0.02)
	if randf() < 0.4:
		_blast.sparks(_pose * Vector3(-0.2, 0.0, 0.5), 3, 0.5, 0.004, COURSE * 0.4)
	_missile(2, FACE - 0.6, FALL, func(k: float) -> Vector3:
		return (at + Vector3(-2.2, 0.32, -0.9)).lerp(_pose * Vector3(0, -0.5, 0), k))
	_draw_rocket()
	if t > FALL - FACE - 0.07:
		_flash(1.0)


## The last hit takes the tail. What is left falls towards the green planet.
func _shot_fall() -> void:
	var t := time - FALL
	var from := _course(FALL)
	var goal := Vector3(-1.55, 1.75, 1.35)
	var place := func(s: float) -> Vector3:
		var k := clampf(s / (ENTRY - FALL), 0.0, 1.0)
		return from.bezier_interpolate(from + COURSE * 1.3, goal + Vector3(-1.4, 0.7, 0.8), goal, 0.35 * k + 0.65 * k * k)
	var at: Vector3 = place.call(t)
	var before := minf(t, ENTRY - FALL - 0.05)  # at the very end there is nothing ahead
	var ahead: Vector3 = ((place.call(before + 0.05) as Vector3) - (place.call(before) as Vector3)).normalized()
	_wreck()
	_fly(at, ahead.rotated(Vector3(0.4, 0.2, 0.9).normalized(), t * 3.3), Vector3.UP, t * 2.4)
	if _once("tail", FALL):
		_blast.explode(at, 0.17, COURSE * SPEED * 0.7, 18)
		_shake = 0.05
	_place_foe(from + Vector3(-3.6, 1.2, -4.2))
	var back := smoothstep(0.2, 1.6, t)
	var follow := from.lerp(at, 0.35 + 0.65 * back)
	var eye := follow + Vector3(-0.35, 0.18, 0.95).lerp(Vector3(-0.62, 0.42, 0.62), back)
	_see(eye, follow.lerp(at, 0.9) + ahead * 0.3 * back, 46.0, 0.12 * sin(t * 1.3))
	_burn(at, 0.07, 0.9)
	_draw_rocket()
	_speed_lines(ahead * 2.0, 22.0)


# --- Down on the planet --------------------------------------------------------------


## Through the air: the nose glows, pieces come off.
func _shot_entry() -> void:
	var t := time - ENTRY
	var k := t / (GROUND - ENTRY)
	var place := func(s: float) -> Vector3:
		var a := deg_to_rad(lerpf(152.0, 104.0, s))
		return Vector3(cos(a), sin(a), 0.42).normalized() * lerpf(1.75, 1.2, pow(s, 0.8))
	var at: Vector3 = place.call(k)
	var ahead: Vector3 = ((place.call(k + 0.01) as Vector3) - at).normalized()
	var up := at.normalized()
	_wreck()
	_fly(at, ahead + up * 0.1 * sin(time * 11.0), up, 0.35 * sin(time * 7.0))
	_see(at + ahead * 0.16 + up * 0.13 + Vector3(0, 0, 0.62 - 0.12 * k), at + ahead * 0.08 - up * 0.05, 48.0, -0.16)
	var heat := smoothstep(0.0, 0.35, k)
	var nose := _pose * Vector3(0, 1.75, 0)
	_crowd.halo(nose, Color(1.0, 0.5, 0.2), 0.16 + 0.02 * sin(time * 50.0), heat, _camera.position)
	_crowd.halo(nose, Color(1.0, 0.85, 0.6), 0.07, heat, _camera.position)
	for _i in 3:
		# Glowing air that is torn round the hull and drawn out behind it.
		var rim := (up * randf_range(-1, 1) + ahead.cross(up) * randf_range(-1, 1)).normalized()
		_blast.add("streak", nose + rim * 0.03, randf_range(0.006, 0.014), {
			"v": -ahead * randf_range(2.2, 3.4) + rim * 0.42, "life": randf_range(0.12, 0.28), "color": Color(EMBER, heat)})
	_burn(at, 0.065, 1.2)
	_shake = maxf(_shake, 0.004 * heat)
	for i in 3:
		if _once("bit%d" % i, ENTRY + 0.6 + i * 0.45):
			_blast.sparks(at, 14, 1.4, 0.007, -ahead * 0.8)
			_blast.add("scrap" if i % 2 else "scrap_long", at, 0.032, {"v": -ahead * 0.7 + up * 0.35, "life": 1.6,
				"smoke": 1.0})
			_shake = 0.014
	_draw_rocket()


## From the meadow: the ship falls out of the sky and tears a crater into the
## planet, a wall of earth rises, and its tail comes down last.
func _shot_ground() -> void:
	var home := _home()
	var up := home.origin.normalized()
	var lies := _lies()
	var heading := (lies.basis.y - up * lies.basis.y.dot(up)).normalized()
	var side := heading.cross(up).normalized()
	var fallen := time - TOUCH
	_wreck()
	if fallen < 0.0:
		# Straight in, so that the nose arrives where it will stay.
		var ahead := (heading * cos(STEEP) - up * sin(STEEP)).normalized()
		var at := lies.origin + up * 0.03 - ahead * 0.62 * -fallen * (1.0 - 0.2 * -fallen)
		var roll := 0.5 * sin(time * 3.0) * minf(1.0, -fallen * 2.0)
		_fly(at, ahead + side * 0.03 * sin(time * 21.0), side.cross(ahead), roll)
		_pose.basis = _pose.basis.scaled(Vector3.ONE * Wreck.BIG)
		_burn(at, 0.075, 1.3)
	else:
		# It stands on its nose for a moment, groans and topples.
		var drop := clampf((time - STOP + 0.75) / 0.75, 0.0, 1.0)
		var tilt := (STEEP - Wreck.PITCH) * (1.0 - drop * drop)
		var bump := 0.05 * sin(clampf((time - STOP) / 0.25, 0.0, 1.0) * PI)
		tilt += bump + 0.02 * sin(time * 40.0) * exp(-fallen * 5.0)
		var nose := lies * Vector3(0, 1.3, 0)
		var turn := Basis(lies.basis.x.normalized(), -tilt)
		_pose = Transform3D(turn * lies.basis, nose + turn * (lies.origin - nose))
		_smoke_from("tail", _pose * Wreck.TAIL, 0.05, 0.9, 0.02)
	# The ground gives way in a blink, a little too deep, and comes to rest.
	var depth := 1.0 + 0.35 * exp(-fallen * 7.0) * cos(fallen * 22.0) - exp(-fallen * 26.0) * 1.35
	_view.show_crater(0.0 if fallen <= 0.0 else depth)
	var calm := smoothstep(TOUCH - 0.1, STOP, time)
	var toward := (home.basis.z - up * home.basis.z.dot(up)).normalized()
	var foot := (up + toward * lerpf(0.7, 0.58, calm) + side * 0.12).normalized()
	var eye := foot * lerpf(1.3, 1.4, calm)
	var aim := lies.origin + up * lerpf(0.2, 0.04, calm)
	_camera.fov = lerpf(62.0, 50.0, calm)
	_camera.h_offset = 0.0
	_camera.transform = Transform3D(Basis.looking_at(aim - eye, up), eye)
	_ground_effects(home.origin, up, heading)
	_draw_rocket()


func _ground_effects(at: Vector3, up: Vector3, heading: Vector3) -> void:
	if _once("touch", TOUCH):
		_blast.explode(at + up * 0.03, 0.15, up * 0.1, 16)
		_blast.ground = 0.945
		_wall_of_earth(at, up, heading)
		_shake = 0.05
		_flash(1.0)
	if _once("tail_down", STOP):
		var tail := _lies() * Wreck.TAIL
		_blast.explode(tail, 0.05, up * 0.15, 6)
		for i in 16:
			var out := heading.rotated(up, TAU * i / 16.0)
			_blast.add("dirt", tail - up * 0.05, 0.05, {
				"v": out * randf_range(0.15, 0.35) + up * 0.08, "to": 0.14, "life": randf_range(0.8, 1.5), "drag": 2.0,
					"dense": 0.7})
		_shake = 0.025


## What the crater was before flies out of it: a ring of earth, sods and stones
## that stands like a crown, falls back and rolls away as dust.
func _wall_of_earth(at: Vector3, up: Vector3, heading: Vector3) -> void:
	for i in 110:
		var out := heading.rotated(up, i * 2.4)
		var fast := randf_range(0.35, 1.0)
		_blast.add("clod", at + out * 0.08, randf_range(0.006, 0.026), {
			"v": out * fast * 0.75 + up * randf_range(0.5, 1.15), "pull": 1.5, "life": randf_range(1.5, 2.6),
			"color": [Color(0.36, 0.25, 0.17), Color(0.5, 0.36, 0.23), Color(0.31, 0.36, 0.17)][i % 3],
			"smoke": 0.0})
	for i in 40:
		var out := heading.rotated(up, TAU * i / 40.0)
		_blast.add("dirt", at + out * 0.14, 0.06, {
			"v": out * randf_range(0.5, 0.75) + up * randf_range(0.5, 0.95), "to": randf_range(0.14, 0.22), "pull": 0.9,
			"life": randf_range(0.8, 1.4), "drag": 1.4, "dense": 0.85})
	for i in 36:
		var out := heading.rotated(up, TAU * i / 36.0)
		_blast.add("dirt", at + out * 0.3 + up * 0.02, 0.06, {
			"v": out * randf_range(0.7, 1.0) + up * 0.05, "to": randf_range(0.16, 0.24), "life": randf_range(1.0, 1.7),
			"drag": 2.2, "dense": 0.6, "wait": 0.08})
	_blast.add("wave", at + up * 0.04, 0.2, {"to": 2.6, "life": 0.6, "color": Color(1.0, 0.85, 0.7, 0.35)})


## The dust settles over the place where the game will begin.
func _shot_rest() -> void:
	var home := _home()
	var up := home.origin.normalized()
	_wreck()
	if _once("landed", REST):
		_view.show_crater(1.0)
		_view.settlement.landed = true
		for i in 16:
			var out := home.basis.x.normalized().rotated(up, i * 2.4) * randf_range(0.1, 0.3)
			_blast.add("dirt", home.origin + out + up * randf_range(0.01, 0.05), 0.13, {
				"v": out * 0.6 + up * 0.03, "to": 0.22, "life": randf_range(0.5, 1.5), "drag": 1.0, "dense": 0.5})
	if time < END - 1.2 and randf() < _delta * 13.0:
		_blast.add("fire", _lies() * Wreck.TAIL, 0.03, {
			"v": up * 0.16 + home.basis.x * 0.25, "to": 0.1, "life": 1.7,
			"dense": 0.6 * (1.0 - smoothstep(OUT, END - 1.0, time))})
	if time < OUT:
		# Still in his seat: he shakes his head and looks where he is.
		_rocket.fear = 0.5
		_rocket.look = 0.7 * sin(time * 5.0)
		_rocket.draw_pilot(_lies(), time)
	if _once("out", OUT):
		_view.settlement.let_bob_out()
	var there := _view.camera_place
	var near := smoothstep(REST, REST + 0.01, time) * (1.0 - smoothstep(OUT + 1.2, END - 0.2, time))
	_camera.fov = 45.0
	_camera.h_offset = 0.0
	_camera.transform = there
	_camera.position = there.origin.lerp(home.origin, (0.44 - 0.05 * (time - REST) / (END - REST)) * near)


## Where the wreck lies in the village, as a place for the rocket.
func _lies() -> Transform3D:
	return _home() * Wreck.lying()


func _home() -> Transform3D:
	var b := _view.eco.capsule()
	return _view.in_world(_view.settlement.home(b["tile"], b["flag"]))


# --- Actors ----------------------------------------------------------------------


func _wreck() -> void:
	_rocket.burnt = true
	_rocket.pods = [false, false]
	_rocket.fear = 1.0
	_rocket.alarm = 0.4 + 0.4 * sin(time * 20.0)
	_rocket.look = 0.4 * sin(time * 9.0)


func _place_foe(at: Vector3) -> void:
	_foe.position = at


func _draw_rocks() -> void:
	for i in _rocks.size():
		_crowd.put("rock", _rocks[i] * Transform3D(Basis(Vector3.UP, time * (0.3 + 0.1 * (i % 5))), Vector3.ZERO))


func _fighter(name: String, at: Vector3, ahead: Vector3, size: float, roll: float) -> void:
	var turn := Basis.looking_at(-ahead, Vector3.UP) * Basis(Vector3.BACK, roll)
	_crowd.put("foe_fighter", Transform3D(turn * Basis.from_scale(Vector3.ONE * size), at))
	for side in [-0.17, 0.17]:
		_crowd.halo(at + turn * Vector3(side, 0, -0.72) * size, RED, size * 0.45, 0.9, _camera.position)
	var from: Vector3 = _was.get(name, at)
	_was[name] = at
	if _delta > 0.0 and from != at:
		var way := ahead.normalized() * size
		_blast.lines.append([at - way * 0.6, way * 2.4, size * 0.1, Color(RED, 0.8)])


## Counts the bursts of hunter `i`; a new one starts at every whole number.
static func _burst(at: float, i: int) -> float:
	return at * BURSTS + i * 0.37


## Bursts of fire that rush past the rocket, now and then one hits.
func _tracers(i: int, from: Vector3, at: Vector3) -> void:
	for shot in 5:
		var t := fposmod(_burst(time, i), 1.0) - shot * 0.075
		if t <= 0.0 or t > 0.62:
			continue
		var burst := floorf(_burst(time, i))
		var miss := Vector3(0, sin(burst * 7.0 + i) * 0.1, cos(burst * 5.0 + i * 2.0) * 0.11)
		if miss.length() < 0.06:
			miss = Vector3(0, 0.09, 0.05)
		var way := (at + miss - from)
		var head := from + way.normalized() * t * 4.4
		_blast.lines.append([head, way.normalized() * 0.17, 0.007, Color(1.0, 0.32, 0.25, 1.0)])
		if t < 0.05:
			_crowd.halo(from + way.normalized() * 0.07, RED, 0.06, 1.0, _camera.position)
	var beat := int(_burst(time, i))
	if _was.get("beat%d" % i, beat) != beat:
		if beat % 2 == i % 2:
			var hit := at + Vector3(randf_range(-0.05, 0.08), randf_range(-0.02, 0.05), 0.03)
			_blast.sparks(hit, 12, 0.9, 0.005, COURSE * SPEED)
			_blast.add("glow", hit, 0.03, {"to": 0.12, "life": 0.18, "color": Color(1.0, 0.6, 0.4)})
			_shake = maxf(_shake, 0.005)
	_was["beat%d" % i] = beat


func _missile(i: int, start: float, arrive: float, way: Callable) -> void:
	if time < start or time >= arrive:
		return
	var k := clampf((time - start) / (arrive - start), 0.0, 1.0)
	k = lerpf(k, k * k, 0.45)
	var here: Vector3 = way.call(k)
	var ahead: Vector3 = (way.call(minf(k + 0.02, 1.0)) as Vector3) - (way.call(maxf(k - 0.02, 0.0)) as Vector3)
	var turn := Basis.looking_at(-ahead, Vector3.UP) * Basis(Vector3.BACK, time * 9.0)
	_crowd.put("missile", Transform3D(turn * Basis.from_scale(Vector3.ONE * 0.05), here))
	var tail := here - ahead.normalized() * 0.03
	_crowd.halo(tail, Color(1.0, 0.75, 0.45), 0.07, 1.0, _camera.position)
	_smoke_from("missile%d" % i, tail, 0.024, 0.8, 0.008, "steam")


## Smoke from a moving place; `gap` is how dense the trail gets.
func _smoke_from(name: String, at: Vector3, size: float, heat: float, gap: float, kind := "fire") -> void:
	if _was.has(name) and _delta > 0.0:
		_blast.trail(_was[name], at, size, heat if kind == "fire" else heat * 0.35, gap, 1.1, kind)
	_was[name] = at


func _burn(at: Vector3, size: float, heat: float) -> void:
	_smoke_from("burn", _pose * Vector3(0, -0.55, 0), size, heat, size * 0.3)
	_crowd.halo(_pose * Vector3(0, -0.5, 0), EMBER, size * 2.6 + 0.02 * sin(time * 37.0), 0.8, _camera.position)
	if randf() < 0.7:
		_blast.sparks(at, 2, 0.5, 0.005)


## Dust in space that rushes past the camera, so flying has a speed.
func _speed_lines(speed: Vector3, many: float) -> void:
	var count := int(many * _delta) + (1 if randf() < fposmod(many * _delta, 1.0) else 0)
	for _i in count:
		var ahead := _camera.basis * Vector3(randf_range(-1.1, 1.1), randf_range(-0.7, 0.7), -randf_range(0.35, 1.9))
		_blast.add("streak", _camera.position + ahead + speed * 0.2, randf_range(0.0015, 0.004), {
			"v": -speed * randf_range(0.7, 1.4), "life": 0.7, "color": Color(0.6, 0.75, 1.0, 0.7)})


func _flash(strength: float) -> void:
	_white.color.a = maxf(_white.color.a, strength)


func _shake_camera() -> void:
	_camera.position += _camera.basis * Vector3(sin(time * 71.0), sin(time * 83.0 + 1.0), 0) * _shake
	_camera.basis = _camera.basis * Basis(Vector3.BACK, sin(time * 59.0) * _shake * 0.8)
	_white.color.a = maxf(0.0, _white.color.a - _delta * 3.2)


## The sounds between two pictures.
func _sounds(before: float) -> void:
	for cue in CUES:
		if before < cue[0] and time >= cue[0]:
			Sfx.play(cue[1])
	if time > CHASE and time < SALVO:
		for i in 3:
			if int(_burst(before, i)) != int(_burst(time, i)):
				Sfx.play("foe_shot", 90)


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
	if time > TITLE and not _title.visible:
		_title.visible = true
		UiKit.arrive(_title, 0, 1.6)
	if _title.visible and time > END - 0.6:
		_title.modulate.a = clampf((END - time) / 0.6, 0.0, 1.0)
