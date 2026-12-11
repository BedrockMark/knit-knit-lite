extends TestCase
## Gallery display stands: each Product Template's product posed on its stand
## (beanie on a mannequin head, scarf over a rail, dishcloth laid flat) rests
## on it without passing through it, and the whole display stands on the floor
## (y = 0) about the turntable's axis.

const SIZE := Vector2(0.0056, 0.0042)


func test_a_beanie_sits_on_the_mannequin_head_with_its_crown_resting_on_top() -> void:
	var graph: StitchGraph = Knitted.beanie()
	var stand: DisplayStand = _posed(ProductTemplates.BEANIE, graph)
	assert_true(stand is MannequinHead)
	_assert_rests_on_without_passing_through(stand)
	var nearest: int = 0
	for id: int in graph.size():
		if stand.distance_from(stand.frames.frame(id).position) < stand.distance_from(stand.frames.frame(nearest).position):
			nearest = id
	assert_true(graph.get_stitch(nearest).round_index >= graph.round_count() / 2, "the crown rests on the head")
	assert_true(stand.distance_from(stand.frames.frame(nearest).position) < SIZE.x, "touching it")
	_assert_on_the_floor_about_the_axis(stand)


func test_a_long_beanie_brim_is_folded_up_into_a_cuff() -> void:
	var stand: DisplayStand = _posed(ProductTemplates.BEANIE, Knitted.tube(40, 30))
	var cast_on: Vector3 = stand.frames.frame(0).position
	var lowest: float = stand.frames.bounds().position.y
	assert_true(cast_on.y > lowest + 5.0 * SIZE.y, "the cast-on edge is turned up")
	var inside: float = INF
	for id: int in stand.frames.size():
		var p: Vector3 = stand.frames.frame(id).position
		if absf(p.y - cast_on.y) < SIZE.y:
			inside = minf(inside, Vector2(p.x, p.z).length())
	assert_true(Vector2(cast_on.x, cast_on.z).length() > inside + SIZE.x * 0.5, "outside the hat")


func test_a_scarf_hangs_over_the_rail_from_its_middle() -> void:
	var graph: StitchGraph = Knitted.swatch(8, 60)
	var relaxed: FabricRelaxer = FabricRelaxer.relaxed(graph, SIZE)
	var stand: DisplayStand = DisplayStand.for_product(ProductTemplates.SCARF, relaxed, SIZE)
	assert_true(stand is DisplayRail)
	_assert_rests_on_without_passing_through(stand)
	var top: StitchFrame = _highest(stand.frames)
	var middle_row: int = 30
	var top_row: int = graph.get_stitch(_highest_id(stand.frames)).round_index
	assert_true(absi(top_row - middle_row) <= 1, "the middle rows go over the rail (row %d)" % top_row)
	assert_true(stand.distance_from(top.position) < SIZE.x, "resting on it")
	var cast_on_y: float = stand.frames.frame(0).position.y
	var last_y: float = stand.frames.frame(graph.size() - 1).position.y
	var drop: float = 25 * SIZE.y
	assert_true(top.position.y - cast_on_y > drop and top.position.y - last_y > drop, "both ends hang down")
	assert_true(absf(cast_on_y - last_y) < 3.0 * SIZE.y, "about level with each other")
	_assert_not_stretched(graph, relaxed, stand.frames)
	_assert_on_the_floor_about_the_axis(stand)


func test_a_dishcloth_lies_flat_on_its_surface_right_side_up() -> void:
	var stand: DisplayStand = _posed(ProductTemplates.DISHCLOTH, Knitted.swatch(10, 12, true))
	assert_true(stand is DisplayTable)
	_assert_rests_on_without_passing_through(stand)
	for id: int in stand.frames.size():
		var frame: StitchFrame = stand.frames.frame(id)
		assert_true(stand.distance_from(frame.position) < SIZE.x, "stitch %d lies on the surface" % id)
		assert_true(frame.normal.dot(Vector3.UP) > 0.9, "stitch %d right side up" % id)
		if not get_failures().is_empty():
			break
	_assert_on_the_floor_about_the_axis(stand)


func _posed(template: StringName, graph: StitchGraph) -> DisplayStand:
	return DisplayStand.for_product(template, FabricRelaxer.relaxed(graph, SIZE), SIZE)


## No stitch is inside the stand (a stitch is drawn about half its depth thick).
func _assert_rests_on_without_passing_through(stand: DisplayStand) -> void:
	var half_depth: float = SIZE.x * FabricRenderer.DEPTH_FACTOR * 0.5
	for id: int in stand.frames.size():
		var distance: float = stand.distance_from(stand.frames.frame(id).position)
		if distance < half_depth * 0.9:
			fail("stitch %d is %.4f m from the stand, inside it" % [id, distance])
			return


func _assert_on_the_floor_about_the_axis(stand: DisplayStand) -> void:
	var bounds: AABB = stand.bounds()
	assert_true(absf(bounds.position.y) < 1e-4, "stands on the floor (lowest point %.4f)" % bounds.position.y)
	var centre: Vector3 = bounds.get_center()
	var reach: float = maxf(bounds.size.x, bounds.size.z)
	assert_true(Vector2(centre.x, centre.z).length() < reach * 0.1, "centred on the turntable: %s" % centre)


## Neighbouring stitches in a row stay as far apart as when relaxed.
func _assert_not_stretched(graph: StitchGraph, relaxed: StitchFrames, posed: StitchFrames) -> void:
	for id: int in range(1, graph.size()):
		if graph.get_stitch(id).round_index != graph.get_stitch(id - 1).round_index:
			continue
		var before: float = relaxed.frame(id).position.distance_to(relaxed.frame(id - 1).position)
		var after: float = posed.frame(id).position.distance_to(posed.frame(id - 1).position)
		if absf(after - before) > before * 0.1:
			fail("stitches %d and %d moved from %.4f to %.4f apart" % [id - 1, id, before, after])
			return


func _highest(frames: StitchFrames) -> StitchFrame:
	return frames.frame(_highest_id(frames))


func _highest_id(frames: StitchFrames) -> int:
	var highest: int = 0
	for id: int in frames.size():
		if frames.frame(id).position.y > frames.frame(highest).position.y:
			highest = id
	return highest
