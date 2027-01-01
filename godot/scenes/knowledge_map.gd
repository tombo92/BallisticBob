class_name KnowledgeMap
extends Puzzle
## What the village knows, as the threads of a mushroom under it: one layer of
## earth is one age. Light creeps along the threads to whatever was learned.

signal picked(type: String)

const AGES := [["Mushroom age", "They always knew"], ["Craft age", "Level 1"], ["Metal age", "Level 2"],
	["Power age", "From level 3"]]
const ROW: Array[float] = [132.0, 300.0, 468.0, 636.0]
const NODE := 48.0
const MEDAL := Vector2(64, -76)  ## of an age, from the start of its row
const MEDALS := {2: "gear15", 3: "h_smelter", 4: "bulb_on"}
const ALWAYS := "The Glimmers have always known how to do this."
const LATER := "Its puzzle waits in the build menu of its level."
const SITE := "You put its machine together right at the building site."
## type: [age, x, what it grows from, what there is to say, puzzle of the workshop]
const NODES := {
	"house": [0, 330, [], ALWAYS, ""],
	"woodcutter": [0, 560, [], ALWAYS, "trees"],
	"dryer": [0, 790, [], ALWAYS, ""],
	"hunter": [0, 1020, [], ALWAYS, ""],
	"well": [1, 330, ["house"], SITE, ""],
	"sawmill": [1, 560, ["woodcutter", "dryer"], SITE, ""],
	"quarry": [1, 790, ["dryer"], SITE, ""],
	"outpost": [1, 1020, ["hunter"], SITE, ""],
	"farm": [2, 330, ["well"], LATER, "garden"],
	"smelter": [2, 560, ["sawmill"], LATER, "molecule"],
	"mine": [2, 790, ["quarry"], LATER, "sonar"],
	"barracks": [2, 1020, ["outpost"], LATER, "light"],
	"reactor": [3, 290, ["farm"], LATER, "reactor"],
	"enricher": [3, 480, ["smelter"], LATER, "rotor"],
	"shipyard": [3, 670, ["smelter"], LATER, "circuit"],
	"drone": [3, 860, ["mine"], LATER, "drone"],
	"cannon": [3, 1050, ["barracks"], LATER, "cannon"],
}

var known: Array = []  ## types the village knows
var chosen := ""
var fresh := ""  ## just learned: the light still creeps there


func _init(researched: Array, just_learned := "") -> void:
	board = Workpiece.SCENE
	fresh = just_learned
	chosen = just_learned
	for type: String in NODES:
		if NODES[type][0] == 0 or type in researched:
			known.append(type)
	for age: int in Puzzles.AGES:
		if Puzzles.AGES[age] in researched:
			known.append(Puzzles.AGES[age])


static func name_of(type: String) -> String:
	return Lang.t("Builder Drone") if type == "drone" else Lang.t(Names.BUILDINGS[type])


## Everything it grows from is known.
func is_next(type: String) -> bool:
	return not type in known and NODES[type][2].all(func(t: String) -> bool: return t in known)


## The age that `key` opens (Puzzles.AGES), 0 for a building.
static func age_of(key: String) -> int:
	return Puzzles.AGES.find_key(key) if key in Puzzles.AGES.values() else 0


static func medal_at(age: int) -> Vector2:
	return Vector2(0, ROW[age - 1]) + MEDAL


func press(at: Vector2) -> void:
	for age: int in Puzzles.AGES:
		if medal_at(age).distance_to(at) < NODE * 1.4:
			chosen = Puzzles.AGES[age]
			Sfx.play("tap")
			picked.emit(chosen)
			return
	for type: String in NODES:
		if _at(type).distance_to(at) < NODE * 1.6:
			chosen = type
			Sfx.play("tap")
			picked.emit(type)
			return


static func _at(type: String) -> Vector2:
	return Vector2(NODES[type][1], ROW[NODES[type][0]])


func _lit(type: String) -> float:
	if not type in known:
		return 0.0
	return smoothstep(0.4, 2.0, time) if type == fresh else 1.0


func paint_ground() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("2a160e"))
	# Evening sky above the meadow, stones in the earth below.
	var ground := to_board() * Vector2(0, 58)
	draw_rect(Rect2(0, 0, size.x, ground.y), Color("4a2f6e"))
	draw_rect(Rect2(0, ground.y, size.x, 10), Color("79a944"))
	for i in 70:
		var at := Vector2(fposmod(i * 0.377, 1.0), 0.16 + 0.84 * fposmod(i * 0.619, 1.0)) * size
		draw_circle(at, 3.0 + i % 5 * 2.0, Color(0.45, 0.3, 0.22, 0.28) if i % 3 else Color(0.1, 0.05, 0.05, 0.35))


func paint() -> void:
	for s: Array in [[250, "shroom0", 54], [455, "shroom1", 72], [690, "shroom2", 42], [905, "shroom0", 62],
			[1130, "shroom1", 60]]:
		brush.spr(s[1], Vector2(s[0], 62), s[2] * 0.72, {"bottom": true})
	for i in AGES.size():
		_words(Lang.t(AGES[i][0]), Vector2(24, ROW[i] - 6), 27, Color("ffdf9a"))
		_words(Lang.t(AGES[i][1]), Vector2(24, ROW[i] + 24), 21, Color("d9c3b4"))
	for age: int in Puzzles.AGES:
		_medal(age)
	var seed_of := 0.0
	for type: String in NODES:
		for from: String in NODES[type][2]:
			_thread(_at(from), _at(type), _lit(type) if from in known else 0.0, seed_of)
			seed_of += 1.7
	for type: String in NODES:
		_node(type)


## Whether the village has opened this age with its masterpiece.
func _medal(age: int) -> void:
	var at := medal_at(age)
	var lit := _lit(Puzzles.AGES[age])
	if lit > 0.0:
		brush.glow(at, 74, Color(1.0, 0.8, 0.35, 0.55 * lit))
	brush.circle(at, 33, Color("5a4320") if lit > 0.5 else Color("2b1a20"),
			Workpiece.GOLD if lit > 0.5 else Color(0.55, 0.42, 0.35, 0.6), 5)
	if chosen == Puzzles.AGES[age]:
		brush.circle(at, 41, Brush.NONE, Workpiece.GOLD, 4)
	brush.spr(MEDALS[age], at, 44, {"alpha": 1.0 if lit > 0.5 else 0.35})


func _words(value: String, at: Vector2, points: int, color: Color) -> void:
	draw_string(UiKit.font(600), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)


func _node(type: String) -> void:
	var at := _at(type)
	var lit := _lit(type)
	var next := is_next(type)
	if lit > 0.0:
		brush.glow(at, 105, Color(0.48, 0.94, 0.77, 0.5 * lit))
	var rim := Color("9df5d4") if lit > 0.5 else Color(1.0, 0.8, 0.34, 0.7) if next else Color(0.55, 0.42, 0.35, 0.5)
	brush.circle(at, NODE, Color("31564f") if lit > 0.5 else Color("2b1a20"), rim, 6)
	if chosen == type:
		brush.circle(at, NODE + 12, Brush.NONE, Workpiece.GOLD, 5)
	var pic := "drone" if type == "drone" else "h_" + type
	var tall := Brush.pic(pic).get_size()
	var alpha := 1.0 if lit > 0.5 else 0.7 if next else 0.3
	brush.spr(pic, at - Vector2(0, 4), 80.0 * tall.x / maxf(tall.x, tall.y), {"alpha": alpha})
	brush.text(name_of(type), at + Vector2(0, NODE + 20), 23, Color("eafff6") if lit > 0.5 else Color("c9b3a8"))


## One thread of the mushroom; `grown` is how far the light has crept.
func _thread(a: Vector2, b: Vector2, grown: float, turn: float) -> void:
	var points := PackedVector2Array()
	for i in 27:
		var k := i / 26.0
		var bend := sin(k * PI)
		points.append(Vector2(lerpf(a.x, b.x, smoothstep(0.0, 1.0, k)) + sin(k * 11.0 + turn) * 11.0 * bend,
				lerpf(a.y + 30.0, b.y, k) + cos(k * 8.0 + turn) * 5.0 * bend))
	draw_polyline(points, Color(0.75, 0.58, 0.46, 0.6), 4.0, true)
	for i in range(4, 26, 3):
		var side := 1.0 if (i + int(turn)) % 2 else -1.0
		var tint := Color(0.62, 0.96, 0.83, 0.4) if i / 26.0 < grown else Color(0.75, 0.58, 0.46, 0.35)
		draw_line(points[i], points[i] + Vector2(side * (26.0 + i % 5 * 6.0), 20.0), tint, 2.0, true)
	var reach := roundi(26.0 * grown)
	if reach < 1:
		return
	var bright := points.slice(0, reach + 1)
	draw_polyline(bright, Color(0.37, 0.88, 0.7, 0.25), 14.0, true)
	draw_polyline(bright, Color(0.78, 1.0, 0.91, 0.9), 4.0, true)
	if grown >= 1.0:
		brush.glow(points[int(fposmod(time * 9.0 + turn * 5.0, 26.0))], 20, Color(1.0, 0.91, 0.63, 0.9))
