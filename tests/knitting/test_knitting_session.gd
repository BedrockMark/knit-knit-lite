extends TestCase

const CAST_ON := KnittingSession.CAST_ON
const K := StitchTypes.KNIT
const K2TOG := StitchTypes.K2TOG


func test_a_new_session_in_the_round_expects_casting_on() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(4, [])
	assert_eq(session.phase(), KnittingSession.Phase.CASTING_ON)
	assert_eq(session.current_round(), 0)
	assert_eq(session.stitch_position(), 0)
	assert_eq(session.expected_action(), CAST_ON)


func test_each_cast_on_action_adds_one_loop() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(4, [])
	_apply_all(session, [CAST_ON, CAST_ON, CAST_ON])
	assert_eq(session.phase(), KnittingSession.Phase.CASTING_ON)
	assert_eq(session.stitch_position(), 3)
	assert_eq(session.expected_action(), CAST_ON)


func test_apply_all_stops_at_the_first_rejected_action_and_names_it() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(2, [[K, K]])
	assert_eq(session.apply_all([CAST_ON, CAST_ON, K]), -1, "all accepted")
	assert_eq(session.apply_all([K, CAST_ON, K]), 1, "no casting on once knitting")
	assert_eq(session.action_log(), [CAST_ON, CAST_ON, K, K] as Array[StringName], "nothing after the rejected one")


func test_the_round_joins_after_the_last_cast_on_loop() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(4, [[K, K, K, K]])
	_apply_all(session, [CAST_ON, CAST_ON, CAST_ON, CAST_ON])
	assert_eq(session.phase(), KnittingSession.Phase.KNITTING)
	assert_eq(session.current_round(), 1)
	assert_eq(session.stitch_position(), 0)
	assert_eq(session.expected_action(), K)


func test_knitting_every_loop_completes_the_round() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(4, [[K, K, K, K], [K, K, K, K]])
	_cast_on(session, 4)
	_apply_all(session, [K, K, K])
	assert_eq(session.current_round(), 1)
	assert_eq(session.stitch_position(), 3)
	_apply_all(session, [K])
	assert_eq(session.current_round(), 2)
	assert_eq(session.stitch_position(), 0)


func test_k2tog_consumes_two_loops() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(4, [[K2TOG, K2TOG], [K, K]])
	_cast_on(session, 4)
	_apply_all(session, [K2TOG, K2TOG])
	assert_eq(session.current_round(), 2)
	_apply_all(session, [K, K])
	assert_eq(session.current_round(), 3)


func test_k2tog_with_one_loop_left_is_rejected() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(3, [[K, K, K]])
	_cast_on(session, 3)
	_apply_all(session, [K, K])
	assert_eq(session.apply(K2TOG), KnittingSession.Result.REJECTED)
	assert_eq(session.current_round(), 1)
	assert_eq(session.stitch_position(), 2)
	assert_eq(session.action_log().size(), 5)


func test_stitches_are_rejected_before_the_round_joins() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(4, [[K, K, K, K]])
	_cast_on(session, 2)
	assert_eq(session.apply(K), KnittingSession.Result.REJECTED)
	assert_eq(session.phase(), KnittingSession.Phase.CASTING_ON)
	assert_eq(session.stitch_position(), 2)


func test_casting_on_is_rejected_after_the_round_joins() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(2, [[K, K]])
	_cast_on(session, 2)
	assert_eq(session.apply(CAST_ON), KnittingSession.Result.REJECTED)
	assert_eq(session.current_round(), 1)
	assert_eq(session.stitch_position(), 0)


func test_an_unknown_action_is_rejected() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(2, [[K, K]])
	_cast_on(session, 2)
	assert_eq(session.apply(&"cable"), KnittingSession.Result.REJECTED)
	assert_eq(session.stitch_position(), 0)


func test_the_action_log_records_accepted_actions_in_order() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(2, [[K2TOG], [K]])
	session.apply(K)
	_cast_on(session, 2)
	session.apply(CAST_ON)
	_apply_all(session, [K2TOG, K])
	assert_eq(session.action_log(), [CAST_ON, CAST_ON, K2TOG, K])


func test_cast_on_loops_are_round_zero_stitches_with_nothing_below() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(3, [[K, K, K]])
	_cast_on(session, 3)
	var graph: StitchGraph = session.stitch_graph()
	assert_eq(graph.size(), 3)
	for id: int in 3:
		var loop: Stitch = graph.get_stitch(id)
		assert_eq(loop.type, CAST_ON, "loop %d type" % id)
		assert_eq(loop.round_index, 0, "loop %d round" % id)
		assert_eq(loop.below, PackedInt32Array(), "loop %d below" % id)
	assert_eq(graph.get_stitch(0).needle_neighbour, Stitch.NONE)
	assert_eq(graph.get_stitch(1).needle_neighbour, 0)
	assert_eq(graph.get_stitch(2).needle_neighbour, 1)


func test_stitches_record_the_loops_they_were_pulled_through() -> void:
	# Cast on loops 0-3, then round 1 is k2tog (4), k (5), k (6); round 2 starts with k (7).
	var session: KnittingSession = KnittingSession.in_the_round(4, [[K2TOG, K, K], [K, K, K]])
	_cast_on(session, 4)
	_apply_all(session, [K2TOG, K, K, K])
	var graph: StitchGraph = session.stitch_graph()
	var decrease: Stitch = graph.get_stitch(4)
	assert_eq(decrease.type, K2TOG)
	assert_eq(decrease.round_index, 1)
	assert_eq(decrease.below, PackedInt32Array([0, 1]))
	assert_eq(graph.get_stitch(5).below, PackedInt32Array([2]))
	assert_eq(graph.get_stitch(6).below, PackedInt32Array([3]))
	assert_eq(graph.get_stitch(7).type, K)
	assert_eq(graph.get_stitch(7).round_index, 2)
	assert_eq(graph.get_stitch(7).below, PackedInt32Array([4]))


func test_each_stitch_neighbours_the_stitch_made_before_it_across_the_join() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(2, [[K, K], [K, K]])
	_cast_on(session, 2)
	_apply_all(session, [K, K, K])
	var graph: StitchGraph = session.stitch_graph()
	assert_eq(graph.get_stitch(2).needle_neighbour, 1, "first stitch of round 1 joins to the last cast-on loop")
	assert_eq(graph.get_stitch(3).needle_neighbour, 2)
	assert_eq(graph.get_stitch(4).needle_neighbour, 3, "first stitch of round 2 follows the last of round 1")


func test_stitches_in_round_lists_one_round_in_working_order() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(4, [[K2TOG, K, K]])
	_cast_on(session, 4)
	_apply_all(session, [K2TOG, K, K])
	var ids: Array[int] = []
	for stitch: Stitch in session.stitch_graph().stitches_in_round(1):
		ids.append(stitch.id)
	assert_eq(ids, [4, 5, 6])
	assert_eq(session.stitch_graph().round_count(), 2)


func test_expected_action_follows_the_chart_through_each_round() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(3, [[K, K2TOG], [K2TOG]])
	_cast_on(session, 3)
	assert_eq(session.expected_action(), K)
	_apply_all(session, [K])
	assert_eq(session.expected_action(), K2TOG)
	_apply_all(session, [K2TOG])
	assert_eq(session.expected_action(), K2TOG)


func test_bind_off_is_expected_once_the_chart_is_knitted() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(2, [[K, K]])
	_cast_on(session, 2)
	_apply_all(session, [K, K])
	assert_eq(session.expected_action(), KnittingSession.BIND_OFF)
	assert_eq(session.apply(K), KnittingSession.Result.ACCEPTED, "knitting past the chart is still physically possible")


func _cast_on(session: KnittingSession, count: int) -> void:
	for i: int in count:
		assert_eq(session.apply(CAST_ON), KnittingSession.Result.ACCEPTED, "cast on loop %d" % i)


func _apply_all(session: KnittingSession, actions: Array[StringName]) -> void:
	for action: StringName in actions:
		assert_eq(session.apply(action), KnittingSession.Result.ACCEPTED, "applying %s" % action)
