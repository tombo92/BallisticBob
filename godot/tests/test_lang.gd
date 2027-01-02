extends TestCase
## The two languages: every English text has its German one with the same
## numbers and names in it, and a new player starts in English.

const SOURCES := ["res://game", "res://scenes", "res://sim", "res://world", "res://puzzles", "res://puzzles/kinds",
	"res://puzzles/works"]
var shown := [Names, Ideas, Meetings, InkPanel, Endings, People,
	Tutorial, FirstGuide, Novelties, Opening, Level, Puzzles, Workpieces,
	KnowledgeMap, Notes, Upgrades, Overview, BuildFilter]
const NOT_SHOWN := ["icon", "way", "id", "KINDS", "BANK", "unlocks", "backdrop"]  ## keys whose texts are ids


func _words() -> Dictionary:
	return (load(Lang.GERMAN) as JSON).data


## Every text in `what` that a player can read: ids are one word in lower case.
func _texts(what: Variant, out: Dictionary) -> void:
	if what is String:
		if what != what.to_lower() or " " in what:
			out[what] = true
	elif what is Array:
		for part in what:
			_texts(part, out)
	elif what is Dictionary:
		for key in what:
			if not key in NOT_SHOWN:
				_texts(what[key], out)


func _all_texts() -> Dictionary:
	var out := {}
	for script: Script in shown:
		_texts(script.get_script_constant_map().values().filter(func(v: Variant) -> bool:
			return v is Array or v is Dictionary), out)
	# Also those that wait for their last chapter and cannot be chosen yet.
	for file in DirAccess.get_files_at("res://levels"):
		var json: JSON = load("res://levels".path_join(file))
		_texts(json.data, out)
	_texts((load(Level.path_for(Level.OPEN)) as JSON).data, out)
	var call := RegEx.create_from_string("Lang\\.t\\(\"((?:[^\"\\\\]|\\\\.)*)\"")
	for folder: String in SOURCES:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				for found in call.search_all(FileAccess.get_file_as_string(folder.path_join(file))):
					out[found.get_string(1)] = true
	return out


func test_every_text_is_there_in_german() -> void:
	var words := _words()
	var texts := _all_texts()
	check(texts.size() > 200, "the texts are found (%d)" % texts.size())
	for text: String in texts:
		check(words.has(text), "German for \"%s\"" % text)


func test_no_german_word_is_left_over() -> void:
	var texts := _all_texts()
	for ware in Names.WARE_ONE + Names.WARE_MANY:
		texts[ware] = true
	for text: String in _words():
		check(texts.has(text), "\"%s\" is still used" % text)


func test_both_languages_fill_in_the_same() -> void:
	var gap := RegEx.create_from_string("%[sd]")
	var words := _words()
	for text: String in words:
		var pair := [text, words[text]].map(func(t: String) -> Array:
			return gap.search_all(t).map(func(m: RegExMatch) -> String: return m.get_string()))
		check(pair[0] == pair[1], "\"%s\" takes %s, in German %s" % [text, pair[0], pair[1]])


func test_english_first_german_on_request() -> void:
	var path := "user://test_language.json"
	DirAccess.remove_absolute(path)
	var progress := Progress.open(path)
	check(progress.language == "en", "a new player starts in English")
	TranslationServer.set_locale("de_DE")  # as in a German browser
	Lang.use(progress.language)
	check(Names.cost_text("sawmill") == "2 planks, 2 stones", "whatever the browser speaks")
	progress.language = "de"
	progress.save()
	Lang.use(Progress.open(path).language)
	check(Names.cost_text("sawmill") == "2 Platten, 2 Steine", "the choice is kept: %s" % Names.cost_text("sawmill"))
	Lang.use("xx")
	check(Lang.now() == "en", "an unknown language is English")
	DirAccess.remove_absolute(path)


func test_the_menu_switches() -> void:
	var main := preload("res://scenes/main.gd").new()
	main.progress = Progress.new()
	main.progress.path = "user://test_language.json"
	main.starts_with_film = false
	tree.root.add_child(main)
	await tree.process_frame
	var button: Button = main.ui.find_child("Language", true, false)
	check(button.text == "Deutsch", "German is offered")
	button.pressed.emit()
	await tree.process_frame
	check(Lang.now() == "de" and main.progress.language == "de", "a tap switches")
	Lang.use("en")
	main.queue_free()
	DirAccess.remove_absolute("user://test_language.json")
	await tree.process_frame


func test_the_font_has_every_letter() -> void:
	var font: FontFile = load("res://assets/fonts/Fredoka.ttf")
	var words := _words()
	var texts := words.keys() + words.values()
	# What is put together in the code is not in the word list.
	var quoted := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for folder: String in SOURCES:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				for line in FileAccess.get_file_as_string(folder.path_join(file)).split("\n"):
					if not line.strip_edges().begins_with("#"):
						for found in quoted.search_all(line):
							texts.append(found.get_string(1))
	var missing := {}
	for text: String in texts:
		for i in text.length():
			if text.unicode_at(i) > 126 and not font.has_char(text.unicode_at(i)):
				missing[text[i]] = text
	check(missing.is_empty(), "no boxes instead of letters: %s" % missing)
