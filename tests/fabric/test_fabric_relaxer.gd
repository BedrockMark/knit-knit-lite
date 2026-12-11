extends TestCase
## Seam 2: relax graphs knitted through the core and assert shape properties.

const STITCH_SIZE := Vector2(0.5, 0.4)


func test_a_plain_tube_stays_cylindrical_with_circumference_from_its_stitch_count() -> void:
	var graph: StitchGraph = Knitted.tube(30, 8)
	var relaxer: FabricRelaxer = FabricRelaxer.relaxed(graph, STITCH_SIZE)
	var expected: float = 30 * STITCH_SIZE.x
	for round_index: int in graph.round_count():
		var ring: PackedVector3Array = _round_positions(graph, relaxer, round_index)
		var radii: PackedFloat32Array = _radii(ring)
		var mean_radius: float = _mean(radii)
		assert_true(absf(TAU * mean_radius - expected) < expected * 0.1,
			"round %d circumference %.3f vs %.3f" % [round_index, TAU * mean_radius, expected])
		assert_true(_max_deviation(radii, mean_radius) < mean_radius * 0.05, "round %d is circular" % round_index)


func test_crown_decreases_close_the_top_of_a_beanie() -> void:
	var graph: StitchGraph = Knitted.beanie()
	var relaxer: FabricRelaxer = FabricRelaxer.relaxed(graph, STITCH_SIZE)
	var body: float = _circumference(graph, relaxer, 3)
	var top: float = _circumference(graph, relaxer, graph.round_count() - 1)
	assert_true(top < body * 0.2, "top opening %.3f vs body %.3f" % [top, body])
	assert_true(_top_height(graph, relaxer) > _height_of_round(graph, relaxer, 6),
		"the crown rises above the body")


func test_relaxing_the_same_graph_twice_gives_identical_frames() -> void:
	var graph: StitchGraph = Knitted.beanie()
	var first: FabricRelaxer = FabricRelaxer.relaxed(graph, STITCH_SIZE)
	var second: FabricRelaxer = FabricRelaxer.relaxed(graph, STITCH_SIZE)
	assert_eq(second.size(), graph.size())
	for id: int in graph.size():
		if not first.frame(id).equals(second.frame(id)):
			fail("frame %d differs" % id)
			return


func test_relaxing_after_every_stitch_also_closes_the_crown() -> void:
	var session: KnittingSession = Knitted.beanie_session()
	var relaxer: FabricRelaxer = FabricRelaxer.new(STITCH_SIZE)
	for action: StringName in Knitted.beanie_actions():
		session.apply(action)
		relaxer.relax_incrementally(session.stitch_graph())
	var graph: StitchGraph = session.stitch_graph()
	assert_eq(relaxer.size(), graph.size())
	var body: float = _circumference(graph, relaxer, 3)
	assert_true(absf(body - 40 * STITCH_SIZE.x) < 40 * STITCH_SIZE.x * 0.1, "body circumference %.3f" % body)
	var top: float = _circumference(graph, relaxer, graph.round_count() - 1)
	assert_true(top < body * 0.2, "top opening %.3f vs body %.3f" % [top, body])


func test_frames_face_out_of_the_tube_and_run_along_the_round() -> void:
	var graph: StitchGraph = Knitted.tube(20, 4)
	var relaxer: FabricRelaxer = FabricRelaxer.relaxed(graph, STITCH_SIZE)
	var ring: Array[Stitch] = graph.stitches_in_round(2)
	var centre: Vector3 = Vector3.ZERO
	for stitch: Stitch in ring:
		centre += relaxer.frame(stitch.id).position
	centre /= ring.size()
	for i: int in ring.size():
		var frame: StitchFrame = relaxer.frame(ring[i].id)
		var outward: Vector3 = frame.position - centre
		assert_true(frame.normal.dot(outward.normalized()) > 0.9, "stitch %d faces out" % ring[i].id)
		var next: Vector3 = relaxer.frame(ring[(i + 1) % ring.size()].id).position
		assert_true(frame.tangent.dot((next - frame.position).normalized()) > 0.9, "stitch %d tangent" % ring[i].id)
		assert_true(frame.up().dot(Vector3.UP) > 0.9, "stitch %d up" % ring[i].id)


func _circumference(graph: StitchGraph, relaxer: FabricRelaxer, round_index: int) -> float:
	return TAU * _mean(_radii(_round_positions(graph, relaxer, round_index)))


func _height_of_round(graph: StitchGraph, relaxer: FabricRelaxer, round_index: int) -> float:
	var total: float = 0.0
	var positions: PackedVector3Array = _round_positions(graph, relaxer, round_index)
	for p: Vector3 in positions:
		total += p.y
	return total / positions.size()


func _top_height(graph: StitchGraph, relaxer: FabricRelaxer) -> float:
	return _height_of_round(graph, relaxer, graph.round_count() - 1)


func _round_positions(graph: StitchGraph, relaxer: FabricRelaxer, round_index: int) -> PackedVector3Array:
	var positions: PackedVector3Array = PackedVector3Array()
	for stitch: Stitch in graph.stitches_in_round(round_index):
		positions.append(relaxer.frame(stitch.id).position)
	return positions


## Distance of each point from the ring's centroid.
func _radii(ring: PackedVector3Array) -> PackedFloat32Array:
	var centre: Vector3 = Vector3.ZERO
	for p: Vector3 in ring:
		centre += p
	centre /= ring.size()
	var radii: PackedFloat32Array = PackedFloat32Array()
	for p: Vector3 in ring:
		radii.append(p.distance_to(centre))
	return radii


func _mean(values: PackedFloat32Array) -> float:
	var total: float = 0.0
	for v: float in values:
		total += v
	return total / values.size()


func _max_deviation(values: PackedFloat32Array, mean: float) -> float:
	var worst: float = 0.0
	for v: float in values:
		worst = maxf(worst, absf(v - mean))
	return worst


func test_a_flat_swatch_lies_in_a_plane_sized_by_its_gauge() -> void:
	var size: Vector2 = Yarn.new(Color.WHITE, Yarn.Weight.WORSTED).stitch_size()
	var graph: StitchGraph = Knitted.swatch(20, 16)
	var relaxer: FabricRelaxer = FabricRelaxer.relaxed(graph, size)
	var bounds: AABB = _bounds(graph, relaxer)
	# Stitch centres span one stitch less than the fabric in each direction.
	var width: float = bounds.size.x + size.x
	var height: float = bounds.size.y + size.y
	assert_true(absf(width - 20 * size.x) < 20 * size.x * 0.1, "width %.4f vs %.4f" % [width, 20 * size.x])
	# Cast-on row + 16 rows + bind-off row.
	assert_true(absf(height - 18 * size.y) < 18 * size.y * 0.1, "height %.4f vs %.4f" % [height, 18 * size.y])
	assert_true(bounds.size.z < size.x * 0.1, "flat (depth %.4f)" % bounds.size.z)


func test_bulkier_yarn_knits_a_larger_swatch() -> void:
	var graph: StitchGraph = Knitted.swatch(12, 10, true)
	var worsted: AABB = _bounds(graph, FabricRelaxer.relaxed(graph, Yarn.new(Color.WHITE, Yarn.Weight.WORSTED).stitch_size()))
	var bulky: AABB = _bounds(graph, FabricRelaxer.relaxed(graph, Yarn.new(Color.WHITE, Yarn.Weight.BULKY).stitch_size()))
	assert_true(bulky.size.x > worsted.size.x * 1.3, "wider")
	assert_true(bulky.size.y > worsted.size.y * 1.3, "taller")


func test_every_row_of_flat_work_faces_the_same_right_side() -> void:
	var graph: StitchGraph = Knitted.swatch(6, 4, true)
	var relaxer: FabricRelaxer = FabricRelaxer.relaxed(graph, STITCH_SIZE)
	var right_side: Vector3 = relaxer.frame(graph.stitches_in_round(1)[0].id).normal
	for id: int in graph.size():
		var frame: StitchFrame = relaxer.frame(id)
		assert_true(frame.normal.dot(right_side) > 0.95, "stitch %d faces the right side" % id)
		assert_true(frame.up().dot(Vector3.UP) > 0.95, "stitch %d up" % id)


func _bounds(graph: StitchGraph, relaxer: FabricRelaxer) -> AABB:
	var bounds: AABB = AABB(relaxer.frame(0).position, Vector3.ZERO)
	for id: int in graph.size():
		bounds = bounds.expand(relaxer.frame(id).position)
	return bounds


func test_a_missed_crown_decrease_leaves_a_measurably_wider_top() -> void:
	var correct: StitchGraph = Knitted.follow_chart(Knitted.beanie_session())
	var missed: StitchGraph = Knitted.beanie_with_missed_decrease()
	var correct_top: float = _last_knitted_round_circumference(correct)
	var missed_top: float = _last_knitted_round_circumference(missed)
	assert_true(missed_top > correct_top * 1.15, "missed %.3f vs correct %.3f" % [missed_top, correct_top])


func test_increases_relax_into_place_without_artefacts() -> void:
	# An eyelet row (k1, yo, k2tog repeats) and make-one increases at both edges.
	var k: StringName = StitchTypes.KNIT
	var p: StringName = StitchTypes.PURL
	var eyelets: Array[StringName] = [k]
	eyelets.append_array(Knitted.repeat([StitchTypes.YO, StitchTypes.K2TOG], 4))
	eyelets.append(k)
	var widen: Array[StringName] = [k, StitchTypes.M1R]
	widen.append_array(Knitted.repeat([k], 8))
	widen.append_array([StitchTypes.M1L, k])
	var chart: Array[Array] = [Knitted.repeat([k], 10), Knitted.repeat([p], 10), eyelets,
		Knitted.repeat([p], 10), widen, Knitted.repeat([p], 12)]
	var graph: StitchGraph = Knitted.follow_chart(KnittingSession.flat(10, chart))
	_assert_rows_lie_flat_in_working_order(graph, FabricRelaxer.relaxed(graph, STITCH_SIZE))


func test_increases_stacked_at_the_edges_relax_into_place_without_artefacts() -> void:
	var graph: StitchGraph = Knitted.follow_chart(KnittingSession.flat(10, _stacked_edge_increases_chart()))
	_assert_rows_lie_flat_in_working_order(graph, FabricRelaxer.relaxed(graph, STITCH_SIZE))


func test_stacked_increases_relaxed_after_every_stitch_also_settle_without_artefacts() -> void:
	var session: KnittingSession = KnittingSession.flat(10, _stacked_edge_increases_chart())
	var relaxer: FabricRelaxer = FabricRelaxer.new(STITCH_SIZE)
	while session.phase() != KnittingSession.Phase.FINISHED:
		session.apply(session.expected_action())
		relaxer.relax_incrementally(session.stitch_graph())
	_assert_rows_lie_flat_in_working_order(session.stitch_graph(), relaxer)


func _stacked_edge_increases_chart() -> Array[Array]:
	# Three widening rows in a row (k1, m1R, k to the last stitch, m1L, k1), each
	# followed by a plain wrong-side row: the increases sit in the same columns.
	var k: StringName = StitchTypes.KNIT
	var p: StringName = StitchTypes.PURL
	var width: int = 10
	var chart: Array[Array] = [Knitted.repeat([k], width), Knitted.repeat([p], width)]
	for i: int in 3:
		var widen: Array[StringName] = [k, StitchTypes.M1R]
		widen.append_array(Knitted.repeat([k], width - 2))
		widen.append_array([StitchTypes.M1L, k])
		chart.append(widen)
		width += 2
		chart.append(Knitted.repeat([p], width))
	return chart


## A flat piece relaxes flat, each row's stitches side by side in working order
## and each stitch above the loops it was pulled through.
func _assert_rows_lie_flat_in_working_order(graph: StitchGraph, relaxer: FabricRelaxer) -> void:
	var bounds: AABB = _bounds(graph, relaxer)
	assert_true(bounds.size.z < STITCH_SIZE.x * 0.1, "flat (depth %.4f)" % bounds.size.z)
	for round_index: int in graph.round_count():
		var row: Array[Stitch] = graph.stitches_in_round(round_index)
		# Flat rows are worked right to left (-x) on odd rows, left to right on even ones.
		var direction: Vector3 = Vector3.LEFT if round_index % 2 == 1 else Vector3.RIGHT
		for i: int in range(1, row.size()):
			var step: Vector3 = relaxer.frame(row[i].id).position - relaxer.frame(row[i - 1].id).position
			assert_true(step.dot(direction) > STITCH_SIZE.x * 0.3,
				"row %d stitches %d-%d stay in working order (%.3f)" % [round_index, row[i - 1].id, row[i].id, step.dot(direction)])
			assert_true(step.length() < STITCH_SIZE.x * 1.5, "row %d stitches %d-%d stay together" % [round_index, row[i - 1].id, row[i].id])
		for stitch: Stitch in row:
			for loop: int in stitch.below:
				var rise: float = relaxer.frame(stitch.id).position.y - relaxer.frame(loop).position.y
				assert_true(rise > STITCH_SIZE.y * 0.4, "stitch %d sits above loop %d (%.3f)" % [stitch.id, loop, rise])


func _last_knitted_round_circumference(graph: StitchGraph) -> float:
	var relaxer: FabricRelaxer = FabricRelaxer.relaxed(graph, STITCH_SIZE)
	# The last round is the bind-off; measure the round it sits on.
	return _circumference(graph, relaxer, graph.round_count() - 2)
