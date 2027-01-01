class_name Timers
extends Node3D
## A ring above every house that is being built or is making something: how
## far it is, with the seconds left inside.

const HIGH := 0.17  ## above the ground, in planet radii
const WIDE := 0.048

var _view: Globe
var _rings := {}  ## building id -> {node, ring, text}
var _mesh := QuadMesh.new()


func _init(view: Globe) -> void:
	_view = view
	_mesh.size = Vector2.ONE * WIDE


func show_state(eco: Economy) -> void:
	var seen := {}
	for b in eco.buildings:
		if b["state"] == Economy.State.DESTROYED:
			continue
		var growing: bool = Upgrades.is_growing(b)
		var drilling: bool = b.get("training", "") != "" and b["state"] == Economy.State.ACTIVE
		var left: float = b["upgrade_left"] / eco.vigor / eco.grow_speed if growing else SidePanel.seconds_left(eco, b)
		if drilling and not growing:
			left = (Army.DRILL - b["drilled"]) / eco.vigor / _view.level.army.drill_speed
		var riddle := SidePanel.is_riddle(eco, b)
		if left < 0.0 and not riddle:
			continue
		var spec: Dictionary = Economy.TYPES[b["type"]]
		var site: bool = b["state"] == Economy.State.CONSTRUCTION
		var share: float = b["progress"] if site else b["timer"] / maxf(spec["cycle"], 1.0)
		if riddle:
			share = 1.0 - b.get("tinker", 0.0) / Craft.TINKER
		if growing:
			share = 1.0 - b["upgrade_left"] / Upgrades.takes(Upgrades.stage(b) + 1)
		elif drilling:
			share = b["drilled"] / Army.DRILL
		var ring := _ring_of(eco, b)
		(ring["ring"] as ShaderMaterial).set_shader_parameter("share", clampf(share, 0.0, 1.0))
		(ring["ring"] as ShaderMaterial).set_shader_parameter("tint",
				Palette.ACCENT if site or growing else Palette.CRYSTAL)
		# A question mark that breathes: here the player can help.
		var words := "?" if riddle else str(ceili(left / Economy.PACE))
		ring["node"].scale = Vector3.ONE * (2.1 + 0.2 * sin(eco.time * 4.0) if riddle else 1.0)
		if (ring["text"] as Label3D).text != words:
			ring["text"].text = words
		ring["node"].visible = true
		seen[b["id"]] = true
	for id: int in _rings:
		if not seen.has(id):
			_rings[id]["node"].visible = false


func _ring_of(eco: Economy, b: Dictionary) -> Dictionary:
	if _rings.has(b["id"]):
		return _rings[b["id"]]
	var node := Node3D.new()
	var dir := eco.sites.spot(b["tile"])
	node.position = dir * (_view.ground.height_at(dir, b["tile"]) + HIGH)
	var disc := MeshInstance3D.new()
	disc.mesh = _mesh
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/timer.gdshader")
	material.render_priority = 2
	disc.material_override = material
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(disc)
	var text := Label3D.new()
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.pixel_size = WIDE / 110.0
	text.font_size = 44
	text.outline_size = 10
	text.render_priority = 4
	text.outline_render_priority = 3
	node.add_child(text)
	add_child(node)
	_rings[b["id"]] = {"node": node, "ring": material, "text": text}
	return _rings[b["id"]]
