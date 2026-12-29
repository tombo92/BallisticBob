class_name Village
extends RefCounted
## What grows around the houses by itself: gardens, solar fields, a glass
## house, cargo, a telescope, a parked rocket. Every finished building brings
## two along on free tiles close to it. It is only here to be seen: nothing is
## blocked, and it makes room the moment the player looks at its tile.

const ROOM := 0.11  ## that near nothing else stands
const LEVEL := 0.12  ## the most the ground may fall under a plot, in model units

var _view: PlanetView
var _crowd: Crowd
var _plots: Array[Dictionary] = []  ## {tile, kind, at, size}
var _kinds: Array = Style.PLOTS[""]
var _served := {}  ## building ids that have theirs


func _init(view: PlanetView, crowd: Crowd) -> void:
	_view = view
	_crowd = crowd
	for name in ["garden", "solar", "greenhouse", "cargo", "scope", "rocket", "market", "camp", "torches", "beacon"]:
		crowd.add_kind(name, Houses.part_mesh(name), Materials.shaded("solid"), true)


## The village follows a way: what is there already makes room for the new.
func restyle(way: String) -> void:
	_kinds = Style.PLOTS[way]
	for i in _plots.size():
		if _plots[i]["kind"] != "rocket":
			_plots[i]["kind"] = _kinds[i % _kinds.size()]
			_plots[i]["size"] = 0.0


func show_plots(delta: float, clock: float) -> void:
	var eco := _view.eco
	for b in eco.buildings:
		if b["state"] == Economy.State.ACTIVE and not _served.has(b["id"]):
			_served[b["id"]] = true
			var heart: bool = b["type"] == "capsule"
			_settle(b, "rocket" if heart and not _view.crashed else _kinds[b["id"] % _kinds.size()])
			_settle(b, "cargo" if heart else _kinds[(b["id"] + 3) % _kinds.size()])
	for plot in _plots.duplicate():
		var up := eco.planet.centers[plot["tile"]]
		var taken: bool = eco.tile_use(plot["tile"]) != "" or eco.sites.reaches(up, ROOM)
		var wanted := 0.0 if taken or _view.marks.is_marked(plot["tile"], ROOM) else 1.0
		plot["size"] = move_toward(plot["size"], wanted, delta * 2.2)
		if taken and plot["size"] <= 0.0:
			_plots.erase(plot)
		if plot["size"] <= 0.0:
			continue
		var grown := smoothstep(0.0, 1.0, plot["size"])
		var sway := Basis(Vector3.UP, sin(clock * 0.4) * 0.5) if plot["kind"] == "scope" else Basis.IDENTITY
		_crowd.put(plot["kind"], plot["at"] * Transform3D(sway * Basis.from_scale(Vector3.ONE * grown), Vector3.ZERO))
		if plot["kind"] != "garden":
			_crowd.put("yard", plot["at"] * Transform3D(Basis.from_scale(Vector3.ONE * 0.7 * grown), Vector3(0, 0.035, 0)))


func _settle(b: Dictionary, kind: String) -> void:
	var eco := _view.eco
	for tile in eco.planet.tiles_within(b["tile"], 2):
		if eco.tile_use(tile) != "" or not Land.is_open(eco, tile) \
				or eco.sites.reaches(eco.planet.centers[tile], ROOM):
			continue
		if _plots.any(func(plot: Dictionary) -> bool: return plot["tile"] == tile):
			continue
		var up := eco.planet.centers[tile]
		var ahead := up - eco.planet.centers[b["tile"]]
		var at := Flora.stand(up, _view.ground.height_at(up, tile), ahead, Settlement.U)
		# Beds and fences do not lie across a hillside.
		if _view.settlement.seated(at)["drop"] > LEVEL:
			continue
		_plots.append({
			"tile": tile, "kind": kind, "size": 0.0,
			"at": at,
		})
		_view.flora.clear(tile)
		return
