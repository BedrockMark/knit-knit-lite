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
