class_name FilmVideo
extends RefCounted
## The opening film as a video, made from the film itself (tools/film/): up to
## the moment the ship lies still. A phone plays a video without effort, while
## the same pictures drawn live made it stutter.
##
## The browser plays it in a <video> behind the canvas, which is clear while it
## runs (project setting per_pixel_transparency), so words and buttons are still
## the game's own. The slim engine needs no decoder. It is silent: Opening plays
## the sounds, and only a silent video may start by itself.
##
## It is only an offer: whoever saves data, has no codec for it, a line that is
## too slow or a phone that saves power sees the film drawn live as before.

const NAME := "film_opening"
const PATIENCE := 6.0  ## seconds until it has to run
const REFUSED := 0.7  ## seconds after which a video that is still paused will not come

var _video: JavaScriptObject
var _on_no: JavaScriptObject  # must outlive the promise
var _asked := 0  # msec when it was told to play


## The video, already on its way here, or null where there is none.
static func fetch() -> FilmVideo:
	if not OS.has_feature("web"):
		return null
	var line = JavaScriptBridge.get_interface("navigator").connection
	if line != null and bool(line.saveData):
		return null
	var page := JavaScriptBridge.get_interface("document")
	var v = page.createElement("video")
	var kind := ""
	if str(v.canPlayType("video/mp4; codecs=\"avc1.640020\"")) != "":
		kind = ".mp4"
	elif str(v.canPlayType("video/webm; codecs=\"vp9\"")) != "":
		kind = ".webm"
	if kind == "":
		return null
	var out := FilmVideo.new()
	out._video = v
	out._on_no = JavaScriptBridge.create_callback(func(_args: Array) -> void: pass)
	v.id = "film"  # its place is in page/shell.html
	v.muted = true
	v.playsInline = true
	v.disableRemotePlayback = true
	v.preload = "auto"
	v.setAttribute("aria-hidden", "true")
	v.src = NAME + kind
	page.body.insertBefore(v, page.body.firstChild)
	v.load()
	return out


func play() -> void:
	_asked = Time.get_ticks_msec()
	_video.play().catch(_on_no)


## Stops it while the game stands still.
func hold(on: bool) -> void:
	if _asked == 0:
		return
	if on:
		_video.pause()
	else:
		play()


## True once pictures come. Some phones do not load anything before play().
func runs() -> bool:
	return _asked > 0 and float(_video.currentTime) > 0.0


## True when there is no point in waiting any longer.
func is_hopeless() -> bool:
	if _video.error != null:
		return true
	if _asked == 0:
		return false
	var waited := (Time.get_ticks_msec() - _asked) / 1000.0
	return waited > PATIENCE or (waited > REFUSED and bool(_video.paused))


func seconds() -> float:
	return float(_video.currentTime)


func is_over() -> bool:
	return bool(_video.ended) or _video.error != null


func remove() -> void:
	if _video != null:
		_video.pause()
		_video.remove()
		_video = null
