class_name Lang
extends RefCounted
## The language of the game. English is written in the code and the level files
## and is what everybody sees first; German is an option in the menu. Its words
## are in game/german.json, English text -> German text.
##
## Whole texts are translated by the labels and buttons that show them. Only
## where a text is put together ("%d planks") do the parts go through t().

const GERMAN := "res://game/german.json"
const ALL := ["en", "de"]
const NAMES := {"en": "English", "de": "Deutsch"}

static var _german: Translation


static func use(code: String) -> void:
	if _german == null:
		_german = Translation.new()
		_german.locale = "de"
		var words: Dictionary = (load(GERMAN) as JSON).data
		for text: String in words:
			_german.add_message(text, words[text])
		TranslationServer.add_translation(_german)
	# Always said out loud: a German browser alone does not switch the game.
	TranslationServer.set_locale(code if code in ALL else ALL[0])


static func now() -> String:
	return "de" if TranslationServer.get_locale().begins_with("de") else "en"


static func other() -> String:
	return "en" if now() == "de" else "de"


static func t(text: String) -> String:
	return TranslationServer.translate(text)
