extends TestCase
## Flat construction: rows worked back and forth, wrong-side rows read in
## reverse and worked as the opposite physical action, then bind off.

const CAST_ON := KnittingSession.CAST_ON
const BIND_OFF := KnittingSession.BIND_OFF
const K := StitchTypes.KNIT
const P := StitchTypes.PURL
const K2TOG := StitchTypes.K2TOG
const P2TOG := StitchTypes.P2TOG


func test_row_one_is_a_right_side_row_worked_as_charted() -> void:
	var session: KnittingSession = KnittingSession.flat(3, [[K, P, K2TOG]])
	_cast_on(session, 3)
	assert_eq(session.phase(), KnittingSession.Phase.KNITTING)
	assert_eq(session.current_round(), 1)
	assert_false(session.is_wrong_side())
	assert_eq(session.expected_action(), K)
	_apply_all(session, [K])
	assert_eq(session.expected_action(), P)


func test_a_wrong_side_row_is_read_in_reverse_as_the_opposite_actions() -> void:
	# Row 2 is charted (right side up, in right-side working order) as k, k, p, k2tog.
	var session: KnittingSession = KnittingSession.flat(5, [[K, K, K, K, K], [K, K, P, K2TOG]])
	_cast_on(session, 5)
	_apply_all(session, [K, K, K, K, K])
	assert_true(session.is_wrong_side())
	var expected: Array[StringName] = []
	for i: int in 4:
		var action: StringName = session.expected_action()
		expected.append(action)
		assert_eq(session.apply(action), KnittingSession.Result.ACCEPTED, "applying %s" % action)
	assert_eq(expected, [P2TOG, K, P, P])


func test_garter_is_knit_on_every_row_from_a_chart_of_alternating_knit_and_purl_rows() -> void:
	var session: KnittingSession = KnittingSession.flat(2, [[K, K], [P, P], [K, K], [P, P]])
	_cast_on(session, 2)
	for i: int in 8:
		assert_eq(session.expected_action(), K, "stitch %d" % i)
		session.apply(K)


func test_the_work_turns_so_each_row_starts_above_the_last_stitch_of_the_row_before() -> void:
	# Cast on 0-2; row 1 makes 3, 4, 5 through loops 2, 1, 0; row 2 starts through 5.
	var session: KnittingSession = KnittingSession.flat(3, [[K, K, K], [P, P, P]])
	_cast_on(session, 3)
	_apply_all(session, [K, K, K, K])
	var graph: StitchGraph = session.stitch_graph()
	assert_eq(graph.get_stitch(3).below, PackedInt32Array([2]))
	assert_eq(graph.get_stitch(5).below, PackedInt32Array([0]))
	assert_eq(graph.get_stitch(6).below, PackedInt32Array([5]))


func test_stitches_record_the_side_they_were_worked_from() -> void:
	var session: KnittingSession = KnittingSession.flat(2, [[K, K], [P, P]])
	_cast_on(session, 2)
	_apply_all(session, [K, K, K])
	var graph: StitchGraph = session.stitch_graph()
	assert_false(graph.get_stitch(2).wrong_side)
	assert_true(graph.get_stitch(4).wrong_side)
	assert_false(graph.is_in_the_round())


func test_work_in_the_round_is_always_right_side() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(2, [[K, K], [K, K]])
	_cast_on(session, 2)
	_apply_all(session, [K, K, K])
	assert_false(session.is_wrong_side())
	assert_false(session.stitch_graph().get_stitch(4).wrong_side)
	assert_true(session.stitch_graph().is_in_the_round())


func test_binding_off_is_expected_once_the_chart_is_knitted() -> void:
	var session: KnittingSession = KnittingSession.flat(2, [[K, K]])
	_cast_on(session, 2)
	_apply_all(session, [K])
	assert_eq(session.apply(BIND_OFF), KnittingSession.Result.REJECTED, "not mid-row")
	_apply_all(session, [K])
	assert_eq(session.expected_action(), BIND_OFF)


func test_binding_off_every_loop_finishes_the_piece() -> void:
	var session: KnittingSession = KnittingSession.flat(3, [[K, K, K]])
	_cast_on(session, 3)
	_apply_all(session, [K, K, K, BIND_OFF])
	assert_eq(session.phase(), KnittingSession.Phase.BINDING_OFF)
	assert_eq(session.stitch_position(), 1)
	assert_eq(session.apply(K), KnittingSession.Result.REJECTED, "no stitches while binding off")
	_apply_all(session, [BIND_OFF, BIND_OFF])
	assert_eq(session.phase(), KnittingSession.Phase.FINISHED)
	assert_eq(session.expected_action(), &"")
	assert_eq(session.apply(BIND_OFF), KnittingSession.Result.REJECTED)
	var bound_off: Array[Stitch] = session.stitch_graph().stitches_in_round(2)
	assert_eq(bound_off.size(), 3)
	assert_eq(bound_off[0].type, BIND_OFF)
	assert_eq(bound_off[0].below, PackedInt32Array([5]), "binding off starts at the end of the last row")


func test_work_in_the_round_binds_off_too() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(2, [[K, K]])
	_cast_on(session, 2)
	_apply_all(session, [K, K, BIND_OFF, BIND_OFF])
	assert_eq(session.phase(), KnittingSession.Phase.FINISHED)


func _cast_on(session: KnittingSession, count: int) -> void:
	for i: int in count:
		assert_eq(session.apply(CAST_ON), KnittingSession.Result.ACCEPTED, "cast on loop %d" % i)


func _apply_all(session: KnittingSession, actions: Array[StringName]) -> void:
	for action: StringName in actions:
		assert_eq(session.apply(action), KnittingSession.Result.ACCEPTED, "applying %s" % action)
