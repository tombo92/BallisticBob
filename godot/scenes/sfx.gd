class_name Sfx
extends Node
## Sound effects, all computed at start (no audio files in the download, as
## in the physics game). main.gd adds one instance; Sfx.play() works from
## anywhere and is silent without it (tests, tools). Browsers start audio
## with the first tap.

const RATE := 22050
const VOICES := 6

static var on := true
static var _self: Sfx

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}  ## sound -> msec it last started, for the throttle


static func play(sound: String, gap_ms := 0) -> void:
	if not on or not is_instance_valid(_self):
		return
	var now := Time.get_ticks_msec()
	if now - int(_self._last.get(sound, -100000)) < gap_ms:
		return
	_self._last[sound] = now
	var p := _self._players[_self._next]
	_self._next = (_self._next + 1) % VOICES
	p.stream = _self._streams[sound]
	p.play()


func _ready() -> void:
	_self = self
	for _i in VOICES:
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_players.append(p)
	_streams["tap"] = _make(0.05, func(t: float) -> float:
		return sin(TAU * (1250.0 - 4000.0 * t) * t) * exp(-t * 70.0) * 0.5)
	_streams["back"] = _make(0.06, func(t: float) -> float:
		return sin(TAU * (700.0 - 1800.0 * t) * t) * exp(-t * 60.0) * 0.45)
	_streams["no"] = _make(0.14, func(t: float) -> float: return _tone(170.0, t) * exp(-t * 22.0) * 0.5)
	_streams["build"] = _make(0.22, func(t: float) -> float:
		var knock := sin(TAU * 190.0 * t) * exp(-t * 40.0)
		var again := sin(TAU * 240.0 * (t - 0.1)) * exp(-(t - 0.1) * 40.0) if t > 0.1 else 0.0
		return (knock + again) * 0.6)
	_streams["done"] = _notes([659.25, 987.77], 0.09, 0.5)
	_streams["star"] = _notes([1046.5, 1567.98], 0.05, 0.4)
	_streams["wave"] = _notes([220.0, 207.65, 220.0], 0.2, 0.8)
	_streams["win"] = _notes([523.25, 659.25, 783.99, 1046.5], 0.09, 0.9)
	_streams["fail"] = _notes([392.0, 311.13, 233.08], 0.16, 0.8)
	_streams["shot"] = _make(0.12, func(t: float) -> float:
		return sin(TAU * (1900.0 - 7000.0 * t) * t) * exp(-t * 32.0) * 0.22)
	_streams["cannon"] = _make(0.45, func(t: float) -> float:
		var crack := randf_range(-1.0, 1.0) * exp(-t * 30.0) * 0.4
		return (sin(TAU * (120.0 - 130.0 * t) * t) * 0.8 + crack) * exp(-t * 9.0) * 0.6)
	_streams["boom"] = _make(0.5, func(t: float) -> float:
		return (sin(TAU * 62.0 * t) * 0.6 + randf_range(-1.0, 1.0) * 0.4) * exp(-t * 8.0) * 0.6)
	_streams["break"] = _notes([1567.98, 1318.51, 1046.5, 783.99, 523.25], 0.05, 0.8)
	_streams["fly"] = _make(0.9, func(t: float) -> float:
		var tone := sin(TAU * (180.0 + 260.0 * t) * t) * 0.16
		return (randf_range(-1.0, 1.0) * 0.12 + tone) * sin(PI * t / 0.9))
	_streams["fall"] = _make(0.6, func(t: float) -> float:
		return (randf_range(-1.0, 1.0) * 0.5 + sin(TAU * 70.0 * t) * 0.5) * exp(-t * 6.0) * 0.7)


func _exit_tree() -> void:
	if _self == self:
		_self = null


## Notes that start one after another and ring out.
func _notes(pitches: Array, gap: float, seconds: float) -> AudioStreamWAV:
	return _make(seconds, func(t: float) -> float:
		var s := 0.0
		for i in pitches.size():
			var u: float = t - i * gap
			if u >= 0.0:
				s += _tone(pitches[i], u) * exp(-u * 7.0) * 0.3
		return s)


## A soft tone with one overtone and no click at the start.
static func _tone(pitch: float, t: float) -> float:
	return (sin(TAU * pitch * t) + 0.3 * sin(TAU * pitch * 2.0 * t)) * minf(t * 300.0, 1.0)


static func _make(seconds: float, wave: Callable) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var fade := minf(1.0, (count - i) / 200.0)
		data.encode_s16(i * 2, int(clampf(wave.call(float(i) / RATE) * fade, -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	return s
