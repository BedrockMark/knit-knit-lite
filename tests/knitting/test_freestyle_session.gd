extends TestCase
## Seam 1, Freestyle: a Knitting Session with no pattern accepts any stitch the
## needles can take, never reports a Deviation and never expects a stitch type.

const CAST_ON := KnittingSession.CAST_ON
const BIND_OFF := KnittingSession.BIND_OFF
const K := StitchTypes.KNIT
const P := StitchTypes.PURL


func test_any_mix_of_stitch_types_is_knitted_with_no_deviations() -> void:
	var session: KnittingSession = KnittingSession.freestyle(false, 6)
	var actions: Array[StringName] = _cast_on(6)
	# Row 1: k, p, k2tog, yo, m1L, ssk (6 loops -> 6 stitches). Row 2: anything on the wrong side.
	actions.append_array([K, P, StitchTypes.K2TOG, StitchTypes.YO, StitchTypes.M1L, StitchTypes.SSK] as Array[StringName])
	actions.append_array([P, P, K, StitchTypes.P2TOG, StitchTypes.M1RP, K] as Array[StringName])
	assert_eq(session.apply_all(actions), -1, "every action accepted")
	assert_eq(session.deviations().size(), 0)
	assert_eq(session.current_round(), 3)
	assert_eq(session.loops_left(), 6)


func test_only_the_cast_on_and_bind_off_are_expected_never_a_stitch_type() -> void:
	var session: KnittingSession = KnittingSession.freestyle(true, 4)
	assert_eq(session.expected_action(), CAST_ON)
	session.apply_all(_cast_on(4))
	assert_eq(session.expected_action(), &"", "round 1 start")
	session.apply_all([K, K] as Array[StringName])
	assert_eq(session.expected_action(), &"", "mid-round")
	session.apply_all([K, K, BIND_OFF] as Array[StringName])
	assert_eq(session.expected_action(), BIND_OFF, "binding off continues to the end")
	assert_eq(session.current_cell(), KnittingSession.NO_CELL)


func test_actions_the_needles_cannot_take_are_still_rejected() -> void:
	var session: KnittingSession = KnittingSession.freestyle(false, 3)
	assert_eq(session.apply(K), KnittingSession.Result.REJECTED, "no stitch before casting on")
	assert_eq(session.apply(BIND_OFF), KnittingSession.Result.REJECTED, "nothing to bind off")
	session.apply_all(_cast_on(3))
	assert_eq(session.apply(CAST_ON), KnittingSession.Result.REJECTED, "cast on once knitting")
	assert_eq(session.apply(&"cable"), KnittingSession.Result.REJECTED, "unknown stitch type")
	session.apply_all([K, K] as Array[StringName])
	assert_eq(session.apply(StitchTypes.K2TOG), KnittingSession.Result.REJECTED, "k2tog with one loop left")
	assert_eq(session.apply(BIND_OFF), KnittingSession.Result.REJECTED, "binding off mid-row")
	assert_eq(session.action_log().size(), 5, "rejected actions change nothing")


func test_binding_off_starts_at_a_row_start() -> void:
	var session: KnittingSession = KnittingSession.freestyle(false, 3)
	session.apply_all(_cast_on(3))
	session.apply_all([K, K, K] as Array[StringName])
	assert_eq(session.apply_all([BIND_OFF, BIND_OFF, BIND_OFF] as Array[StringName]), -1)
	assert_eq(session.phase(), KnittingSession.Phase.FINISHED)
	assert_eq(session.deviations().size(), 0)


func test_binding_off_straight_from_the_cast_on_is_possible() -> void:
	var session: KnittingSession = KnittingSession.freestyle(false, 3)
	session.apply_all(_cast_on(3))
	assert_eq(session.apply_all([BIND_OFF, BIND_OFF, BIND_OFF] as Array[StringName]), -1)
	assert_eq(session.phase(), KnittingSession.Phase.FINISHED)


func test_tink_and_replay_work_as_for_a_pattern() -> void:
	var session: KnittingSession = KnittingSession.freestyle(true, 4)
	session.apply_all(_cast_on(4))
	session.apply_all([K, StitchTypes.YO, P, StitchTypes.SSK, K, K] as Array[StringName])
	for i: int in 3:
		session.tink()
	assert_eq(session.current_round(), 1, "tinked back across the round end")
	assert_eq(session.stitch_position(), 3, "k, yo, p")
	var replayed: KnittingSession = KnittingSession.freestyle(true, 4)
	assert_eq(replayed.apply_all(session.action_log()), -1)
	assert_true(replayed.stitch_graph().equals(session.stitch_graph()), "same Stitch Graph")


func _cast_on(count: int) -> Array[StringName]:
	var actions: Array[StringName] = []
	for i: int in count:
		actions.append(CAST_ON)
	return actions
