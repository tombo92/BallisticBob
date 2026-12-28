class_name Sideways
extends Node
## The game is played on a phone held sideways. Held upright, the page asks to
## turn it (page/shell.html) and this node stops the game until that is done.
## The app needs no asking, the project setting window/handheld/orientation
## turns it.

## When the page asks; the same words as in page/shell.html. A narrow window on
## a computer cannot be turned, so only screens for fingers count.
const UPRIGHT := "(orientation: portrait) and (pointer: coarse)"

var _screen: JavaScriptObject
var _on_turn: JavaScriptObject  # must outlive the page's listener


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		_screen = JavaScriptBridge.get_interface("window").matchMedia(UPRIGHT)
		_on_turn = JavaScriptBridge.create_callback(func(_args: Array) -> void: hold(bool(_screen.matches)))
		_screen.addEventListener("change", _on_turn)
		hold(bool(_screen.matches))


func _exit_tree() -> void:
	if _screen != null:
		_screen.removeEventListener("change", _on_turn)


## Stops everything, or lets it go on where it was.
func hold(on: bool) -> void:
	get_tree().paused = on
	Music.hold(on)
