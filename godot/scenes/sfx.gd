class_name Sfx
extends Node
## Sound effects. Short and soft ones are computed from the recipes below; guns,
## hits and engines need more than a formula per sample and come from
## res://sounds/, written by tools/sounds/make.py. main.gd adds one instance;
## Sfx.play() works from anywhere and is silent without it (tests, tools).
## Browsers start audio with the first tap.

const RATE := 22050
const VOICES := 16
## Quieter (or louder) than the rest, in dB: what the village does all day
## must stay below what the player does.
const LOUD := {
	"chop": -13.0, "hammer": -12.0, "pick": -13.0, "saw": -20.0, "ware": -9.0, "splash": -16.0, "talk": -7.0, "open": -5.0,
	"anvil": -14.0, "drill": -21.0, "spin": -22.0, "hum": -20.0, "power": -3.0, "forge": -2.0,
	"stomp": -14.0, "crash": 4.0, "explosion": 3.0, "missile": -6.0, "whoosh": 0.0, "alarm": -6.0,
	"title": 3.0, "boom": -1.0, "wave": 1.0, "cannon": 1.0, "foe_shot": -4.0, "shot": -10.0, "fall": -4.0, "pod": -2.0,
}
## Sounds from files, and how many takes there are of each.
const TAKES := {
	"cannon": 3, "foe_shot": 4, "shot": 4, "boom": 3, "explosion": 2, "crash": 1, "fall": 2, "pod": 2, "missile": 2,
	"whoosh": 1,
}
const VARIED := ["chop", "hammer", "pick", "saw", "shot", "stomp", "talk", "ware", "zap", "boom", "bite", "cannon",
	"splash", "anvil", "drill"]

const FIRST := ["tap", "back", "no", "open", "pop", "title"]  ## computed before the others
const BUDGET := 1500  ## microseconds of each picture for computing
const PIECE := 128  ## samples between two looks at the clock

static var on := true
static var _self: Sfx
static var _book := {}  ## the recipes, see _recipes()

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _turn := {}  ## sound -> the take that was heard last
var _last := {}  ## sound -> msec it last started, for the throttle
var _todo: Array = []  ## sounds that are not computed yet
var _half := {}  ## the one that is being computed: {sound, data, at}


static func play(sound: String, gap_ms := 0) -> void:
	# Sounds sent to a locked browser would all burst out at the first tap.
	if not on or not is_instance_valid(_self) or Music.locked():
		return
	var now := Time.get_ticks_msec()
	if now - int(_self._last.get(sound, -100000)) < gap_ms:
		return
	_self._last[sound] = now
	var p := _self._players[_self._next]
	_self._next = (_self._next + 1) % VOICES
	p.stream = _self._stream(_self._take(sound))
	p.volume_db = -8.0 + LOUD.get(sound, 0.0)
	p.pitch_scale = randf_range(0.9, 1.12) if sound in VARIED else 1.0
	p.play()


func _ready() -> void:
	_self = self
	for _i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_todo = _recipes().keys()
	_todo.sort_custom(func(a: String, b: String) -> bool: return a in FIRST and b not in FIRST)
	for sound: String in TAKES:
		for i in TAKES[sound]:
			_todo.append("%s_%d" % [sound, i])


## Computing them all at once would hold up the start, and a long one the
## picture it falls into.
func _process(_delta: float) -> void:
	var until := Time.get_ticks_usec() + BUDGET
	while Time.get_ticks_usec() < until and not _todo.is_empty():
		var sound: String = _todo[0]
		if _streams.has(sound):
			_todo.pop_front()
		elif _work_on(sound):
			_todo.pop_front()
			if OS.has_feature("web"):
				# Else the browser gets it when it is first heard.
				AudioServer.register_stream_as_sample(_streams[sound])
				return
	if _todo.is_empty():
		set_process(false)


func _exit_tree() -> void:
	if _self == self:
		_self = null


## The file of `sound` to play now, never the same twice in a row.
func _take(sound: String) -> String:
	if not TAKES.has(sound):
		return sound
	_turn[sound] = (_turn.get(sound, 0) + randi_range(1, maxi(1, TAKES[sound] - 1))) % TAKES[sound]
	return "%s_%d" % [sound, _turn[sound]]


func _stream(sound: String) -> AudioStream:
	while not _streams.has(sound):
		_work_on(sound)
	return _streams[sound]


## Loads a sound, or computes the next piece of it. True when it is done.
func _work_on(sound: String) -> bool:
	var path := "res://sounds/%s.ogg" % sound
	if FileAccess.file_exists(path):
		_streams[sound] = AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(path))
		return true
	if _book.is_empty():
		_book = _recipes()
	var recipe: Array = _book[sound]
	var seconds: float = recipe[2] if recipe[0] is Array else recipe[0]
	var wave: Callable = _notes(recipe[0], recipe[1]) if recipe[0] is Array else recipe[1]
	var count := int(seconds * RATE)
	if _half.get("sound", "") != sound:
		var empty := PackedByteArray()
		empty.resize(count * 2)
		_half = {"sound": sound, "data": empty, "at": 0}
	var data: PackedByteArray = _half["data"]
	var from: int = _half["at"]
	var to := mini(from + PIECE, count)
	for i in range(from, to):
		var fade := minf(1.0, (count - i) / 200.0)
		data.encode_s16(i * 2, int(clampf(wave.call(float(i) / RATE) * fade, -1.0, 1.0) * 32000.0))
	_half["at"] = to
	_half["data"] = data
	if to < count:
		return false
	_half = {}
	_streams[sound] = _recorded(data)
	return true


## sound -> [seconds, wave(t)] or [pitches, gap, seconds] for a few notes.
static func _recipes() -> Dictionary:
	var out := {
		"done": [[659.25, 987.77], 0.09, 0.5], "star": [[1046.5, 1567.98], 0.05, 0.4],
		"wave": [[220.0, 207.65, 220.0, 293.66], 0.2, 1.1], "win": [[523.25, 659.25, 783.99, 1046.5], 0.09, 0.9],
		"fail": [[392.0, 311.13, 233.08], 0.16, 0.8], "break": [[1567.98, 1318.51, 1046.5, 783.99, 523.25], 0.05, 0.8],
		"step": [[587.33, 739.99, 880.0], 0.06, 0.45], "ware": [[880.0], 0.0, 0.16],
		"title": [[293.66, 440.0, 587.33, 739.99, 880.0], 0.05, 1.4], "bonus": [[783.99, 987.77, 1174.66], 0.05, 0.5],
	}
	out.merge(_small())
	out.merge(_work())
	out.merge(_war())
	return out


## What the player's own taps sound like.
static func _small() -> Dictionary:
	return {
		"tap": [0.05, func(t: float) -> float: return sin(TAU * (1250.0 - 4000.0 * t) * t) * exp(-t * 70.0) * 0.5],
		"back": [0.06, func(t: float) -> float: return sin(TAU * (700.0 - 1800.0 * t) * t) * exp(-t * 60.0) * 0.45],
		"no": [0.14, func(t: float) -> float: return _tone(170.0, t) * exp(-t * 22.0) * 0.5],
		"open": [0.12, func(t: float) -> float:
			return sin(TAU * (420.0 + 2600.0 * t) * t) * sin(PI * t / 0.12) * 0.3 + _noise() * exp(-t * 60.0) * 0.08],
		"pop": [0.16, func(t: float) -> float: return sin(TAU * (260.0 + 2400.0 * t) * t) * exp(-t * 22.0) * 0.6],
		# Bob speaks: a squeaky vowel that bends.
		"talk": [0.09, func(t: float) -> float:
			var pitch := 430.0 + 110.0 * sin(t * 34.0)
			var voice := sin(TAU * pitch * t) + 0.5 * sin(TAU * pitch * 2.0 * t) + 0.35 * sin(TAU * pitch * 3.0 * t)
			return voice * sin(PI * t / 0.09) * 0.26],
		"fly": [0.9, func(t: float) -> float:
			var tone := sin(TAU * (180.0 + 260.0 * t) * t) * 0.16
			return (_noise() * 0.12 + tone) * sin(PI * t / 0.9)],
	}


## The village at work.
static func _work() -> Dictionary:
	return {
		"build": [0.22, func(t: float) -> float:
			var again := sin(TAU * 240.0 * (t - 0.1)) * exp(-(t - 0.1) * 40.0) if t > 0.1 else 0.0
			return (sin(TAU * 190.0 * t) * exp(-t * 40.0) + again) * 0.6],
		"chop": [0.12, func(t: float) -> float:
			return sin(TAU * 260.0 * t) * exp(-t * 48.0) * 0.7 + _noise() * exp(-t * 90.0) * 0.4],
		"hammer": [0.12, func(t: float) -> float:
			return sin(TAU * 520.0 * t) * exp(-t * 60.0) * 0.5 + sin(TAU * 210.0 * t) * exp(-t * 45.0) * 0.5],
		"pick": [0.2, func(t: float) -> float:
			var ring := sin(TAU * 1980.0 * t) + 0.6 * sin(TAU * 3170.0 * t)
			return ring * exp(-t * 32.0) * 0.3 + _noise() * exp(-t * 120.0) * 0.3],
		"saw": [0.4, func(t: float) -> float:
			var teeth := 0.6 + 0.4 * signf(sin(TAU * 62.0 * t))
			return (_noise() * 0.35 + sin(TAU * 880.0 * t) * 0.15) * teeth * sin(PI * t / 0.4)],
		"splash": [0.34, func(t: float) -> float:
			var drop := sin(TAU * (520.0 + 900.0 * t) * t) * exp(-t * 16.0) * 0.4
			return drop + _noise() * exp(-t * 13.0) * smoothstep(0.0, 0.03, t) * 0.22],
		"anvil": [0.5, func(t: float) -> float:
			var ring := sin(TAU * 1480.0 * t) + 0.7 * sin(TAU * 2230.0 * t) + 0.4 * sin(TAU * 3790.0 * t)
			return ring * exp(-t * 11.0) * 0.26 + sin(TAU * 240.0 * t) * exp(-t * 60.0) * 0.4],
		"drill": [0.7, func(t: float) -> float:
			var teeth := signf(sin(TAU * 38.0 * t)) * 0.3 + sin(TAU * 141.0 * t) * 0.35
			return (teeth + _noise() * 0.25) * sin(PI * t / 0.7)],
		"spin": [1.4, func(t: float) -> float:
			var pitch := 330.0 + 18.0 * sin(t * 9.0)
			return (sin(TAU * pitch * t) + 0.5 * sin(TAU * pitch * 1.5 * t)) * 0.3 * sin(PI * t / 1.4)],
		"hum": [2.0, func(t: float) -> float:
			var body := sin(TAU * 98.0 * t) + 0.6 * sin(TAU * 147.0 * t) + 0.3 * sin(TAU * 294.5 * t)
			return body * 0.3 * sin(PI * t / 2.0)],
		"power": [0.7, func(t: float) -> float:
			return sin(TAU * (160.0 + 620.0 * t) * t) * 0.35 * sin(PI * t / 0.7) \
				+ _tone(1174.66, maxf(t - 0.35, 0.0)) * exp(-maxf(t - 0.35, 0.0) * 9.0) * 0.25 * float(t > 0.35)],
		"forge": [0.9, func(t: float) -> float:
			var again := t - 0.28
			var ring := sin(TAU * 1480.0 * t) * exp(-t * 10.0)
			if again > 0.0:
				ring += (sin(TAU * 1760.0 * again) + 0.5 * sin(TAU * 2640.0 * again)) * exp(-again * 7.0)
			return ring * 0.35],
	}


static func _war() -> Dictionary:
	return {
		"zap": [0.3, func(t: float) -> float:  # a Rauscher bursts
			return (sin(TAU * (640.0 - 1500.0 * t) * t) * 0.4 + _noise() * exp(-t * 26.0) * 0.4) * exp(-t * 9.0)],
		"bite": [0.16, func(t: float) -> float:
			return (sin(TAU * 120.0 * t) * 0.6 + _noise() * 0.4) * exp(-t * 26.0) * 0.6],
		"stomp": [0.14, func(t: float) -> float: return sin(TAU * (95.0 - 200.0 * t) * t) * exp(-t * 24.0) * 0.8],
		"alarm": [1.2, func(t: float) -> float:
			var pitch := 880.0 if fposmod(t, 0.4) < 0.2 else 660.0
			return (sin(TAU * pitch * t) + 0.4 * sin(TAU * pitch * 2.0 * t)) * 0.3 * minf(1.0, (1.2 - t) * 8.0)],
	}


static func _noise() -> float:
	return randf_range(-1.0, 1.0)


## Notes that start one after another and ring out.
static func _notes(pitches: Array, gap: float) -> Callable:
	return func(t: float) -> float:
		var s := 0.0
		for i in pitches.size():
			var u: float = t - i * gap
			if u >= 0.0:
				s += _tone(pitches[i], u) * exp(-u * 7.0) * 0.3
		return s


## A soft tone with one overtone and no click at the start.
static func _tone(pitch: float, t: float) -> float:
	return (sin(TAU * pitch * t) + 0.3 * sin(TAU * pitch * 2.0 * t)) * minf(t * 300.0, 1.0)


static func _recorded(data: PackedByteArray) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	return s
