class_name Music
extends Node
## Background music, one track at a time, crossfaded. main.gd adds one
## instance; Music.play() works from anywhere and is silent without it.
##
## The tracks are not part of the Godot project: godot/music/ has a .gdignore,
## so the first download stays small. On the web they are fetched from next to
## the page once the player has tapped something (browsers keep audio locked
## until then anyway) and played by the page itself, see page/music.js; the
## editor reads them from disk. The iOS build would have to bundle them. With the sound off nothing is fetched.

const LOUD := {"opening": -5.0, "menu": -10.0, "village": -13.0, "battle": -10.0, "foe": -11.0, "moon": -13.0}
const SILENT := -60.0
const FADE := 1.1
const RETRY := [2.0, 6.0, 15.0]  ## seconds before a failed fetch is tried again

static var _self: Music

var wanted := ""  ## the track that should be heard, "" for silence
var _since := 0  ## msec when it was asked for
var _streams := {}
var _loading := {}
var _failed := {}  ## track -> failed attempts
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _playing := ""
var _unlocked := not OS.has_feature("web")
var _duck: Tween
var _on_hidden: JavaScriptObject
var _page: JavaScriptObject  ## the player of the page, null where the engine plays
var _on_failed: JavaScriptObject
var _calls: Array[JavaScriptObject] = []  # must outlive their files
var _hidden := false
var _held := false


static func play(track: String) -> void:
	if is_instance_valid(_self) and _self.wanted != track:
		_self.wanted = track
		_self._since = Time.get_ticks_msec()
		_self._refresh()


## True while the browser keeps all sound back, until the first tap.
static func locked() -> bool:
	return is_instance_valid(_self) and not _self._unlocked


## Fetches a track that will be needed soon.
static func prepare(track: String) -> void:
	if is_instance_valid(_self) and Sfx.on:
		_self._load(track)


## Dips the music under a jingle.
static func duck(seconds: float) -> void:
	if is_instance_valid(_self) and _self._playing != "":
		_self._dip(seconds)


## Stops the music while the game stands still.
static func hold(on: bool) -> void:
	if is_instance_valid(_self):
		_self._held = on
		_self._rest()


## Call after Sfx.on has changed.
static func sound_changed() -> void:
	if is_instance_valid(_self):
		_self._refresh()


func _ready() -> void:
	_self = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	for _i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = SILENT
		add_child(p)
		_players.append(p)
	if OS.has_feature("web"):
		_page = JavaScriptBridge.get_interface("BobMusic")
		_on_failed = JavaScriptBridge.create_callback(_play_here)
		# Web audio plays on in a hidden tab; pause with the page.
		_on_hidden = JavaScriptBridge.create_callback(_visibility)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _on_hidden)


func _exit_tree() -> void:
	if _self == self:
		_self = null


func _input(event: InputEvent) -> void:
	if _unlocked or not event.is_pressed():
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		_unlocked = true
		_refresh()


func _refresh() -> void:
	var track := wanted if Sfx.on else ""
	if track == _playing:
		return
	if track == "" or _streams.has(track):
		_change_to(track)
	else:
		_load(track)


func _change_to(track: String) -> void:
	if _duck != null:
		_duck.kill()
	if _page != null:
		_change_page_to(track)
		return
	var old := _players[_active]
	if old.playing:
		var out := create_tween()
		out.tween_property(old, "volume_db", SILENT, FADE)
		out.tween_callback(old.stop)
	_playing = track
	if track == "":
		return
	_active = 1 - _active
	var p := _players[_active]
	p.stream = _streams[track]
	var from := 0.0
	if track == "opening":
		# The film does not wait for its music; it joins at the right second.
		from = (Time.get_ticks_msec() - _since) / 1000.0
		if from > p.stream.get_length() - 1.0:
			return
	p.volume_db = LOUD[track] if track == "opening" and from < 0.3 else SILENT
	p.play(from)
	create_tween().tween_property(p, "volume_db", LOUD[track], 0.3 if track == "opening" else FADE) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _change_page_to(track: String) -> void:
	_playing = track
	if track == "":
		_page.stop(FADE)
		return
	var film := track == "opening"
	var from := (Time.get_ticks_msec() - _since) / 1000.0 if film else 0.0
	_page.start(track, db_to_linear(LOUD[track]), from, 0.3 if film else FADE, not film, _on_failed)


## The browser cannot unpack our music (older iPhones); the engine can.
func _play_here(_args: Array) -> void:
	_page = null
	_streams.clear()
	_loading.clear()
	_playing = ""
	_refresh()


func _dip(seconds: float) -> void:
	if _page != null:
		_page.dip(db_to_linear(-12.0), seconds)
		return
	if _duck != null:
		_duck.kill()
	var p := _players[_active]
	var loud: float = LOUD[_playing]
	_duck = create_tween()
	_duck.tween_property(p, "volume_db", loud - 12.0, 0.12)
	_duck.tween_interval(seconds)
	_duck.tween_property(p, "volume_db", loud, 0.8)


func _load(track: String) -> void:
	if not _unlocked or _streams.has(track) or _loading.has(track) or _failed.get(track, 0) > RETRY.size():
		return
	if DisplayServer.get_name() == "headless":
		return  # tests and exports have no ears
	if not OS.has_feature("web"):
		var path := ProjectSettings.globalize_path("res://music/%s.ogg" % track)
		if FileAccess.file_exists(path):
			_loaded(track, AudioStreamOggVorbis.load_from_file(path))
		return
	if _page != null:
		_load_page(track)
		return
	var request := HTTPRequest.new()
	add_child(request)
	_loading[track] = true
	request.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		_loading.erase(track)
		request.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			_loaded(track, AudioStreamOggVorbis.load_from_buffer(body))
		else:
			_try_again(track))
	# The page's base address, read without eval(), which the CSP forbids.
	var base := str(JavaScriptBridge.get_interface("document").baseURI).get_base_dir()
	if request.request("%s/music_%s.ogg" % [base, track]) != OK:
		_loading.erase(track)
		request.queue_free()
		_try_again(track)


func _load_page(track: String) -> void:
	_loading[track] = true
	var came := JavaScriptBridge.create_callback(func(args: Array) -> void:
		_loading.erase(track)
		if int(args[0]) == 1:
			_streams[track] = null  # the page has it
			_refresh()
		else:
			_try_again(track))
	_calls.append(came)
	_page.load(track, came)


func _try_again(track: String) -> void:
	var n: int = _failed.get(track, 0)
	_failed[track] = n + 1
	if n < RETRY.size():
		get_tree().create_timer(RETRY[n]).timeout.connect(_load.bind(track))


func _loaded(track: String, stream: AudioStreamOggVorbis) -> void:
	if stream == null:
		_failed[track] = RETRY.size() + 1
		return
	stream.loop = track != "opening"
	_streams[track] = stream
	_refresh()


func _visibility(_args: Array) -> void:
	_hidden = bool(JavaScriptBridge.get_interface("document").hidden)
	_rest()


func _rest() -> void:
	if _page != null:
		_page.hold(_hidden or _held)
	for p in _players:
		p.stream_paused = _hidden or _held
