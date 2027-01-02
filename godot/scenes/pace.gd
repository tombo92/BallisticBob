class_name Pace
extends Node
## How many pictures a second the game draws, to spare the battery: as many as
## the screen shows while the player touches it or the camera moves, CALM when
## nobody does. Under the pause card, which dims the planet, almost none, and
## under a puzzle, which covers it, no planet at all.

const CALM := 30  ## pictures a second
const AWAKE := 3.0  ## seconds after a touch that are drawn in full
const BEAT := 1.0  ## seconds between two pictures of the pause
## The engine waits for the first picture of the screen after its own clock has
## struck. If both strike together, some pictures come late and some early, and
## walking figures stutter. One shorter wait puts its clock a little ahead.
const AHEAD := 34
const EARLY := 0.8  ## a gap below this share of 1 / CALM is a stutter,
const LATE := 1.25  ## and so is one above this

static var calm := false  ## fewer pictures on purpose; they say nothing about the device

var covered := false  ## nothing of the planet can be seen
var still := false  ## it can, but it stands still

var _main: Node
var _left := AWAKE  ## seconds of full pace
var _beat := 0.0
var _last := 0  ## usec of the picture before


func _init(main: Node) -> void:
	_main = main
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1  # before the planet, which asks whether it rests


func _ready() -> void:
	get_viewport().size_changed.connect(wake)


func _exit_tree() -> void:
	calm = false
	if covered:
		get_viewport().disable_3d = false
	if _drives():
		Engine.max_fps = 0
		RenderingServer.render_loop_enabled = true


func _input(_event: InputEvent) -> void:
	wake()


func wake() -> void:
	_left = AWAKE


func _process(delta: float) -> void:
	var globe := _globe()
	if _main.film != null or _main.iris.visible or (globe != null and globe.moving and not _main.is_covered()):
		wake()
	_left = maxf(0.0, _left - delta)
	calm = _left <= 0.0
	_rest(globe)
	_beat = _beat + delta if still else 0.0
	var draws := not still or _beat >= BEAT
	if draws:
		_beat = 0.0
	var now := Time.get_ticks_usec()
	if _drives():
		Engine.max_fps = pictures(calm, (now - _last) / 1e6)
		RenderingServer.render_loop_enabled = draws
	_last = now


## The limit for the engine, `gap` seconds after the picture before; 0 is none.
static func pictures(slow: bool, gap: float) -> int:
	if not slow:
		return 0
	var share := gap * CALM
	return CALM if share > EARLY and share < LATE else AHEAD


## Stops what the player does not see move. The opening film sees to itself.
func _rest(globe: Globe) -> void:
	if _main.film != null:
		covered = false
		still = false
		return
	var hides: bool = _main.is_covered()
	if hides != covered:
		covered = hides
		get_viewport().disable_3d = covered
	still = calm and not covered and _main.is_paused()
	if globe != null:
		globe.resting = covered or still


## The planet that is shown.
func _globe() -> Globe:
	if _main.view == null or _main.view.active:
		return _main.view
	return (_main.ui as GameUI).foe_view


## Tests have no screen, and tools that take pictures need all of them.
func _drives() -> bool:
	return DisplayServer.get_name() != "headless" and not Stage.fixed
