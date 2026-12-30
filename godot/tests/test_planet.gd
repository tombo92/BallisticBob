extends TestCase
## The planet grid: tile count, neighbours, terrain.


func test_tile_count_matches_icosphere_formula() -> void:
	for f in [1, 2, 5, 7]:
		var p := Planet.new(f, 1)
		check(p.tile_count() == 10 * f * f + 2, "f=%d: %d tiles" % [f, p.tile_count()])


func test_twelve_pentagons_rest_hexagons() -> void:
	var p := Planet.new(7, 1)
	var fives := 0
	for t in p.tile_count():
		var n := p.neighbours[t].size()
		check(n == 5 or n == 6, "tile %d has %d neighbours" % [t, n])
		if n == 5:
			fives += 1
	check(fives == 12, "%d pentagons" % fives)


func test_neighbours_are_symmetric_and_close() -> void:
	var p := Planet.new(5, 1)
	for t in p.tile_count():
		for n in p.neighbours[t]:
			check(t in p.neighbours[n], "%d-%d not symmetric" % [t, n])
			check(p.centers[t].distance_to(p.centers[n]) < 0.5, "%d-%d too far apart" % [t, n])


func test_centers_on_unit_sphere() -> void:
	var p := Planet.new(4, 1)
	for c in p.centers:
		near(c.length(), 1.0, 1e-5, "radius")


func test_terrain_is_deterministic_and_varied() -> void:
	var a := Planet.new(7, 4)
	var b := Planet.new(7, 4)
	check(a.terrain == b.terrain, "same seed, same terrain")
	var kinds := {}
	for t in a.terrain:
		kinds[t] = true
	check(kinds.size() == Planet.Terrain.size() - 3, "all but what only levels lay out: %s" % [kinds.keys()])
	check(Planet.new(7, 5).terrain != a.terrain, "another seed, another planet")


func test_tiles_within_and_path() -> void:
	var p := Planet.new(5, 1)
	check(p.tiles_within(0, 0) == PackedInt32Array([0]), "radius 0 is the tile itself")
	check(p.tiles_within(0, 1).size() == p.neighbours[0].size() + 1, "radius 1 adds the neighbours")
	var far := 0
	for t in p.tile_count():
		if p.centers[t].dot(p.centers[0]) < p.centers[far].dot(p.centers[0]):
			far = t
	var path := p.tile_path(0, far)
	check(path.size() > 2 and path[0] == 0 and path[-1] == far, "path from one side to the other")
	for i in range(1, path.size()):
		check(p.are_neighbours(path[i - 1], path[i]), "path steps are neighbours")
