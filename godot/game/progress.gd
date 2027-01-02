class_name Progress
extends RefCounted
## Local save (decision 001): a small versioned JSON file in user://, no
## account and no server. Holds the highest unlocked level, best times, stars
## sound, language and what has been introduced.

const VERSION := 1
const DEFAULT_PATH := "user://progress.json"

var path := DEFAULT_PATH
var unlocked := 1
var best := {}  ## "level number" -> seconds
var stars := {}  ## "level number" -> most stars in one run
var sound := true
var language := "en"  ## see game/lang.gd
var ideas := {}  ## "level number" -> idea chosen there (game/ideas.gd)
var answers := {}  ## "level number" -> answer given there (game/meetings.gd)
var researched: Array = []  ## building types (and "drone") whose puzzle was solved
var seen: Array = []  ## ids of game/novelties.gd that were introduced
var best_wave := 0  ## the last wave of the best run in the open world
var sent_wave := 0  ## the best one the arcade has on its leaderboard
var film := 0  ## which cut of the opening film has been seen to its end, see Opening.CUT


static func open(file_path := DEFAULT_PATH) -> Progress:
	var p := Progress.new()
	p.path = file_path
	if not FileAccess.file_exists(file_path):
		return p
	var f := FileAccess.open(file_path, FileAccess.READ)
	if f == null:
		return p
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary and int(data.get("version", 0)) == VERSION:
		p.unlocked = clampi(int(data.get("unlocked", 1)), 1, Level.COUNT)
		var b = data.get("best", {})
		if b is Dictionary:
			p.best = b
			# A save from before a new level existed: the last win opens it.
			for level: String in b:
				p.unlocked = clampi(maxi(p.unlocked, int(level) + 1), 1, Level.COUNT)
		var st = data.get("stars", {})
		if st is Dictionary:
			p.stars = st
		p.sound = bool(data.get("sound", true))
		var chosen = data.get("ideas", {})
		if chosen is Dictionary:
			for level: String in chosen:
				if Ideas.ALL.has(chosen[level]):
					p.ideas[level] = chosen[level]
		var given = data.get("answers", {})
		if given is Dictionary:
			for level: String in given:
				p.answers[level] = str(given[level])
		p.language = "de" if data.get("language") == "de" else "en"
		p.film = int(data.get("film", 0))
		p.best_wave = maxi(0, int(data.get("best_wave", 0)))
		p.sent_wave = maxi(0, int(data.get("sent_wave", 0)))
		var met = data.get("seen", [])
		if met is Array:
			p.seen = met.map(func(t: Variant) -> String: return str(t))
		var known = data.get("researched", [])
		if known is Array:
			p.researched = known.map(func(t: Variant) -> String: return str(t))
	return p


## What works in level `number`, for Level.load_level(): the rewards of all
## levels that were won, and the ideas chosen in the levels before it. The open
## world comes after all of them.
func perks(number := 1) -> Array:
	if number == Level.OPEN:
		number = Level.COUNT + 1
	var out := []
	for n in Level.COUNT:
		if best.has(str(n + 1)):
			var json: JSON = load(Level.path_for(n + 1))
			if json.data.has("reward"):
				out.append(json.data["reward"]["id"])
	if "drone" in researched:
		out.append("drone")
	return out + chosen_before(number)


## A run in the open world has come as far as `wave`.
func record_wave(wave: int) -> void:
	if wave > best_wave:
		best_wave = wave
		save()


func chosen_before(number: int) -> Array:
	var out := []
	for n in range(1, number):
		if ideas.has(str(n)):
			out.append(ideas[str(n)])
		if answers.get(str(n), "") in Meetings.LASTING:
			out.append(answers[str(n)])
	return out


func record_win(level: int, seconds: float, star_count := 1, idea := "", answer := "") -> void:
	if idea != "":
		ideas[str(level)] = idea
	if answer != "":
		answers[str(level)] = answer
	unlocked = clampi(maxi(unlocked, level + 1), 1, Level.COUNT)
	var key := str(level)
	if not best.has(key) or seconds < float(best[key]):
		best[key] = snappedf(seconds, 0.1)
	stars[key] = maxi(int(stars.get(key, 0)), star_count)
	save()


func save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Progress: cannot write %s" % path)
		return
	f.store_string(JSON.stringify({
		"version": VERSION, "unlocked": unlocked, "best": best, "stars": stars, "sound": sound,
		"film": film, "language": language, "ideas": ideas, "answers": answers,
		"researched": researched, "seen": seen, "best_wave": best_wave, "sent_wave": sent_wave,
	}))
