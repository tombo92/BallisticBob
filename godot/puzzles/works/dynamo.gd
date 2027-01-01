extends Masterpiece
## The steam dynamo: mirrors heat a boiler, its steam drives a turbine and
## gears carry the turning to the dynamo of a lamp.

const BULB := Vector2(640, 480)


func _init() -> void:
	super()
	folk = ["chemist", "smith"]
	fluid = Color("c9d6e6")
	foam = Color("ffffff")
	lamp = Vector2(625, 180)
	mirrors = [Vector2(760, 180), Vector2(935, 112)]
	angles = [1.3, 2.3]
	goal = Vector2(1308, 160)
	rock = Vector2(1020, 196)
	origin = Vector2(1172, 232)
	side = 92.0
	columns = 2
	entry_at = [1, Pump.UP]
	fixed = {4: Pump.LEFT | Pump.RIGHT, 5: Pump.UP | Pump.LEFT}
	outlets = [{"cell": 4, "side": Pump.LEFT}]
	motor = Vector2(1105, 455)
	targets = [{"at": Vector2(714.4, 354.2), "way": -1}]
	pegs = [Vector2(1012.8, 369.1), Vector2(935.4, 298.2), Vector2(839.8, 341.6), Vector2(964.6, 411.6),
		Vector2(818.2, 425.6)]
	right = {1: Pump.UP | Pump.LEFT, 0: Pump.DOWN | Pump.RIGHT, 2: Pump.UP | Pump.RIGHT, 3: Pump.DOWN | Pump.LEFT,
		PEGS: 1.5, PEGS + 1: 1.0, PEGS + 2: 1.5}
	lay_out([Pump.UP | Pump.LEFT, Pump.UP | Pump.RIGHT, Pump.DOWN | Pump.LEFT, Pump.DOWN | Pump.RIGHT],
			[1.5, 2.0, 1.0, 1.5])


func paint_back() -> void:
	# The boiler.
	brush.glow(goal, 60.0 + 50.0 * heat, Color(1.0, 0.6, 0.25, 0.7 * heat))
	brush.box(Rect2(goal - Vector2(50, 58), Vector2(100, 116)), 26, Color("c7835a"), Color("5a2c22"), 4)
	brush.box(Rect2(goal + Vector2(-16, 52), Vector2(32, 22)), 4, Color("8b97b3"))
	brush.circle(goal, 25, Color("3a2a30"), Color("ffe6a8"), 4)
	brush.line([goal, goal + Vector2.from_angle(-PI * (1.0 - heat)) * 18.0], Color("ff6a4a"), 4)
	if heat >= 1.0:
		for i in 3:
			var up := fposmod(time * 0.7 + i / 3.0, 1.0)
			brush.circle(goal + Vector2(-20 + i * 20, -54 - up * 26), 7 + up * 7, Color(1, 1, 1, 0.5 * (1.0 - up)))
	if _out.has(0) and heat >= 1.0:
		_jet(slot_at(4) - Vector2(side * 0.5, 0), slot_at(4) - Vector2(side * 0.72, 0))


func paint_work() -> void:
	brush.text(Lang.t("Turbine"), motor + Vector2(0, 76), 22)
	var at: Vector2 = targets[0]["at"]
	brush.text(Lang.t("Dynamo"), at + Vector2(0, -78), 22)
	brush.line([at + Vector2(-20, 50), BULB + Vector2(0, 46)], Color("3a2a30"), 7)
	brush.glow(BULB, 90 + 130 * gauge, Color(1.0, 0.88, 0.5, 0.9 * gauge))
	brush.spr("bulb_off", BULB, 78)
	brush.spr("bulb_on", BULB, 78, {"alpha": gauge})
