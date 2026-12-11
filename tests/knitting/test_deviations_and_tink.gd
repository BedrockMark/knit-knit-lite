extends TestCase

const CAST_ON := KnittingSession.CAST_ON
const BIND_OFF := KnittingSession.BIND_OFF
const K := StitchTypes.KNIT
const P := StitchTypes.PURL
const K2TOG := StitchTypes.K2TOG
const SSK := StitchTypes.SSK
const YO := StitchTypes.YO
const M1L := StitchTypes.M1L


# --- Increases ---------------------------------------------------------------

func test_a_yarn_over_adds_a_stitch_with_nothing_below() -> void:
	var session: KnittingSession = KnittingSession.flat(2, [[K, YO, K], [P, P, P]])
	_cast_on(session, 2)
	_apply_all(session, [K, YO, K])
	var row: Array[Stitch] = session.stitch_graph().stitches_in_round(1)
	assert_eq(row.size(), 3)
	assert_eq(row[1].type, YO)
	assert_eq(row[1].below, PackedInt32Array())
	assert_eq(session.current_round(), 2)


func test_an_increase_at_the_end_of_a_row_stays_in_that_row() -> void:
	var session: KnittingSession = KnittingSession.flat(2, [[K, K, M1L], [P, P, P]])
	_cast_on(session, 2)
	_apply_all(session, [K, K])
	assert_eq(session.current_round(), 1, "the row is not over while the chart has a cell left")
	assert_eq(session.expected_action(), M1L)
	_apply_all(session, [M1L])
	assert_eq(session.current_round(), 2)
	assert_eq(session.stitch_graph().stitches_in_round(1).size(), 3)


func test_skipping_an_increase_at_the_end_of_a_row_is_a_deviation() -> void:
	var session: KnittingSession = KnittingSession.flat(2, [[K, K, M1L], [P, P, P]])
	_cast_on(session, 2)
	_apply_all(session, [K, K, K])
	assert_eq(session.current_round(), 2, "the next stitch starts the next row")
	assert_eq(session.deviations().size(), 1)
	assert_eq(session.deviations()[0].expected, M1L)
	assert_eq(session.deviations()[0].round_index, 1)


func test_ssk_consumes_two_loops() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(4, [[SSK, K, K]])
	_cast_on(session, 4)
	_apply_all(session, [SSK, K, K])
	assert_eq(session.current_round(), 2)
	assert_eq(session.stitch_graph().get_stitch(4).below, PackedInt32Array([0, 1]))


# --- Deviations --------------------------------------------------------------

func test_a_deviation_remembers_the_chart_cell_it_was_made_at() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(4, [[K, K, K2TOG]])
	_cast_on(session, 4)
	_apply_all(session, [K, P])
	assert_eq(session.deviations()[0].cell, 1)


func test_there_is_a_current_cell_only_on_the_chart() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(2, [[K, K]])
	assert_eq(session.current_cell(), KnittingSession.NO_CELL, "casting on")
	_cast_on(session, 2)
	assert_eq(session.current_cell(), 0)
	_apply_all(session, [K, K])
	assert_eq(session.current_cell(), KnittingSession.NO_CELL, "the chart is knitted")


func test_knitting_the_expected_stitch_records_no_deviation() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(3, [[K, K, K]])
	_cast_on(session, 3)
	_apply_all(session, [K, K, K])
	assert_eq(session.deviations().size(), 0)


func test_a_k2tog_where_a_knit_is_expected_is_a_deviation() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(4, [[K, K, K, K]])
	_cast_on(session, 4)
	_apply_all(session, [K, K2TOG])
	var deviations: Array[Deviation] = session.deviations()
	assert_eq(deviations.size(), 1)
	assert_eq(deviations[0].round_index, 1)
	assert_eq(deviations[0].position, 1)
	assert_eq(deviations[0].expected, K)
	assert_eq(deviations[0].actual, K2TOG)
	assert_eq(deviations[0].stitch_id, 5)


func test_after_a_decrease_too_many_the_chart_stays_aligned_with_the_loops() -> void:
	# k2tog at cell 1 works loops 1-2, so cell 2's loop is gone: next is cell 3.
	var session: KnittingSession = KnittingSession.in_the_round(5, [[K, K, P, K, P]])
	_cast_on(session, 5)
	_apply_all(session, [K, K2TOG])
	assert_eq(session.expected_action(), K)
	_apply_all(session, [K])
	assert_eq(session.expected_action(), P)
	_apply_all(session, [P])
	assert_eq(session.deviations().size(), 1)


func test_a_missed_decrease_is_one_deviation_and_leaves_an_extra_stitch() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(4, [[K2TOG, K, K], [K, K, K]])
	_cast_on(session, 4)
	_apply_all(session, [K])
	assert_eq(session.expected_action(), &"", "the k2tog's second loop has no chart cell of its own")
	_apply_all(session, [K, K, K])
	assert_eq(session.current_round(), 2)
	_apply_all(session, [K, K, K])
	assert_eq(session.expected_action(), &"", "the extra loop is not charted")
	_apply_all(session, [K])
	assert_eq(session.deviations().size(), 1)
	assert_eq(session.stitch_graph().stitches_in_round(2).size(), 4)


func test_an_extra_yarn_over_is_a_deviation_that_adds_a_stitch() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(3, [[K, K, K]])
	_cast_on(session, 3)
	_apply_all(session, [K, YO])
	assert_eq(session.deviations().size(), 1)
	assert_eq(session.deviations()[0].expected, K)
	_apply_all(session, [K, K])
	assert_eq(session.current_round(), 2)
	assert_eq(session.stitch_graph().stitches_in_round(1).size(), 4)
	assert_eq(session.deviations().size(), 1)


func test_an_extra_yarn_over_leaves_the_charted_stitch_still_expected() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(3, [[K, P, K]])
	_cast_on(session, 3)
	_apply_all(session, [K, YO])
	assert_eq(session.expected_action(), P, "the yarn over used no loop, so the purl is still due")
	_apply_all(session, [K])
	assert_eq(session.deviations().size(), 2, "the knit where the purl was charted is flagged too")


func test_a_skipped_yarn_over_is_one_deviation_and_the_chart_carries_on() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(2, [[K, YO, P]])
	_cast_on(session, 2)
	_apply_all(session, [K, P])
	assert_eq(session.deviations().size(), 1)
	assert_eq(session.deviations()[0].expected, YO)
	assert_eq(session.current_round(), 2)


func test_a_round_short_of_loops_does_not_wait_for_a_cell_it_cannot_work() -> void:
	# An extra decrease in round 1 leaves round 2 one loop short of its chart.
	var session: KnittingSession = KnittingSession.in_the_round(4, [[K, K, K, K], [K, K, K, K]])
	_cast_on(session, 4)
	_apply_all(session, [K2TOG, K, K, K, K])
	assert_eq(session.current_round(), 2)
	assert_eq(session.stitch_position(), 2)
	_apply_all(session, [K])
	assert_eq(session.current_round(), 3, "the round ends when its loops run out")
	assert_eq(session.expected_action(), BIND_OFF)
	_apply_all(session, [BIND_OFF, BIND_OFF, BIND_OFF])
	assert_eq(session.deviations().size(), 1, "only the extra decrease")


func test_deviations_on_a_wrong_side_row_compare_physical_actions() -> void:
	var session: KnittingSession = KnittingSession.flat(2, [[K, K], [K, K]])
	_cast_on(session, 2)
	_apply_all(session, [K, K, K])
	assert_eq(session.deviations().size(), 1, "a knit where the wrong side calls for purl")
	assert_eq(session.deviations()[0].expected, P)


func test_binding_off_early_is_a_deviation() -> void:
	var session: KnittingSession = KnittingSession.flat(2, [[K, K], [P, P]])
	_cast_on(session, 2)
	_apply_all(session, [K, K, BIND_OFF, BIND_OFF])
	assert_eq(session.phase(), KnittingSession.Phase.FINISHED)
	assert_eq(session.deviations().size(), 1)
	assert_eq(session.deviations()[0].actual, BIND_OFF)


# --- Tink --------------------------------------------------------------------

func test_tinking_a_deviation_restores_the_state_before_it() -> void:
	var tinked: KnittingSession = KnittingSession.in_the_round(4, [[K, K, K, K]])
	_cast_on(tinked, 4)
	_apply_all(tinked, [K, K2TOG])
	assert_eq(tinked.tink(), KnittingSession.Result.ACCEPTED)
	var never: KnittingSession = KnittingSession.in_the_round(4, [[K, K, K, K]])
	_cast_on(never, 4)
	_apply_all(never, [K])
	_assert_same_state(tinked, never)
	assert_eq(tinked.deviations().size(), 0)


func test_tinking_crosses_round_boundaries_and_bind_off() -> void:
	var tinked: KnittingSession = KnittingSession.flat(2, [[K, K], [P, P]])
	_cast_on(tinked, 2)
	_apply_all(tinked, [K, K, K, K, BIND_OFF, BIND_OFF])
	assert_eq(tinked.phase(), KnittingSession.Phase.FINISHED)
	for i: int in 3:
		tinked.tink()
	var never: KnittingSession = KnittingSession.flat(2, [[K, K], [P, P]])
	_cast_on(never, 2)
	_apply_all(never, [K, K, K])
	_assert_same_state(tinked, never)
	assert_true(tinked.is_wrong_side())


func test_tinking_everything_leaves_an_empty_needle() -> void:
	var session: KnittingSession = KnittingSession.in_the_round(3, [[K, K, K]])
	_cast_on(session, 3)
	_apply_all(session, [K, K])
	for i: int in 5:
		assert_eq(session.tink(), KnittingSession.Result.ACCEPTED, "tink %d" % i)
	assert_eq(session.phase(), KnittingSession.Phase.CASTING_ON)
	assert_eq(session.stitch_graph().size(), 0)
	assert_eq(session.action_log().size(), 0)
	assert_eq(session.tink(), KnittingSession.Result.REJECTED, "nothing left to tink")


func test_tinking_back_action_by_action_always_matches_never_having_made_them() -> void:
	var chart: Array[Array] = [[K, K, K, M1L], [P, P, P, P], [K2TOG, K, K], [P, P, P], [K, K, K]]
	var tinked: KnittingSession = KnittingSession.flat(3, chart)
	_cast_on(tinked, 3)
	# An extra yarn over, a skipped trailing increase, a missed decrease, a purl
	# on a knit row, then binding off early.
	_apply_all(tinked, [K, YO, K, K, P, P, P, P, P, K, K, K, K, K, P, P, BIND_OFF, BIND_OFF, BIND_OFF, BIND_OFF])
	assert_eq(tinked.phase(), KnittingSession.Phase.FINISHED)
	assert_true(tinked.deviations().size() >= 4, "the piece has deviations")
	_assert_tinking_back_matches_replays(tinked, func() -> KnittingSession: return KnittingSession.flat(3, chart))


func test_tinking_back_in_the_round_through_the_join_matches_never_having_made_them() -> void:
	var chart: Array[Array] = [[K, K, K, K2TOG], [K, K, K], [K2TOG, K]]
	var tinked: KnittingSession = KnittingSession.in_the_round(5, chart)
	_cast_on(tinked, 5)
	# A missed decrease, an extra yarn over, a decrease where a knit is charted.
	_apply_all(tinked, [K, K, K, K, K, YO, K, K, K, K, K, K2TOG, K2TOG, K, K])
	assert_true(tinked.deviations().size() >= 3, "the piece has deviations")
	_assert_tinking_back_matches_replays(tinked, func() -> KnittingSession: return KnittingSession.in_the_round(5, chart))


## Tinks `tinked` back to an empty needle, checking after every tink that it
## matches a fresh session (from `new_session`) given the remaining actions.
func _assert_tinking_back_matches_replays(tinked: KnittingSession, new_session: Callable) -> void:
	var log: Array[StringName] = tinked.action_log()
	for remaining: int in range(log.size() - 1, -1, -1):
		tinked.tink()
		var never: KnittingSession = new_session.call()
		_apply_all(never, log.slice(0, remaining))
		_assert_same_state(tinked, never)
		if not get_failures().is_empty():
			fail("diverged after tinking back to %d actions" % remaining)
			return


func _assert_same_state(actual: KnittingSession, expected: KnittingSession) -> void:
	assert_eq(actual.phase(), expected.phase(), "phase")
	assert_eq(actual.current_round(), expected.current_round(), "round")
	assert_eq(actual.stitch_position(), expected.stitch_position(), "position")
	assert_eq(actual.expected_action(), expected.expected_action(), "expected action")
	assert_eq(actual.action_log(), expected.action_log(), "action log")
	assert_eq(actual.loops_left(), expected.loops_left(), "loops left")
	assert_eq(actual.current_cell(), expected.current_cell(), "current cell")
	assert_eq(actual.deviations().size(), expected.deviations().size(), "deviations")
	for i: int in mini(actual.deviations().size(), expected.deviations().size()):
		var a: Deviation = actual.deviations()[i]
		var e: Deviation = expected.deviations()[i]
		assert_eq([a.stitch_id, a.round_index, a.position, a.cell, a.expected, a.actual],
			[e.stitch_id, e.round_index, e.position, e.cell, e.expected, e.actual], "deviation %d" % i)
	assert_true(actual.stitch_graph().equals(expected.stitch_graph()), "stitch graphs match")


func _cast_on(session: KnittingSession, count: int) -> void:
	for i: int in count:
		assert_eq(session.apply(CAST_ON), KnittingSession.Result.ACCEPTED, "cast on loop %d" % i)


func _apply_all(session: KnittingSession, actions: Array[StringName]) -> void:
	for action: StringName in actions:
		assert_eq(session.apply(action), KnittingSession.Result.ACCEPTED, "applying %s" % action)
