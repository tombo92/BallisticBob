class_name Secrets
extends RefCounted
## Small hidden things for curious fingers: tapping the same one often enough
## makes something happen, once per visit.

const WITHIN := 2500  ## ms between two taps that still belong together
const ALL := {
	"glimmer": {"taps": 5, "icon": "glimmer"},
	"capsule": {"taps": 7, "icon": "capsule"},
	"moon": {"taps": 3, "icon": "check"},
}

var found: Array[String] = []
var _key := ""
var _count := 0
var _last := 0


## One tap on `key` at `now` ms. True when this one uncovers its secret.
func tap(key: String, now: int) -> bool:
	_count = _count + 1 if key == _key and now - _last <= WITHIN else 1
	_key = key
	_last = now
	if key in found or _count < int(ALL[key]["taps"]):
		return false
	found.append(key)
	return true


## What to tell about the secret just found.
func line(key: String) -> String:
	var text := Lang.t("The moon hops, as if somebody had tickled it.")
	if key == "glimmer":
		text = Lang.t("The Glimmer does a little dance for you. The others pretend they have not seen it.")
	elif key == "capsule":
		text = Lang.t("Bob's old radio crackles: a faraway song, then silence. Somebody out there still listens.")
	return "%s %s" % [text, Lang.t("Secret %d of %d.") % [found.size(), ALL.size()]]
