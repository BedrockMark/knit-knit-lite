extends TestCase
## The Pattern and everything derived from it.

const K := StitchTypes.KNIT
const P := StitchTypes.PURL
const K2TOG := StitchTypes.K2TOG
const YO := StitchTypes.YO
const NONE := Pattern.NO_STITCH


func test_stitch_counts_follow_each_rows_increases_and_decreases() -> void:
	var pattern: Pattern = _flat(4, [[K, K, K, K], [K, K2TOG, K, NONE], [K, YO, K, K]])
	assert_eq(pattern.row_stitch_counts(), PackedInt32Array([4, 3, 4]))


func test_a_pattern_whose_loops_add_up_is_valid() -> void:
	var check: PatternCheck = _flat(4, [[K, K, K, K], [K, K2TOG, K, NONE], [K, K, K, NONE]]).check()
	assert_true(check.is_valid())
	assert_eq(check.row, 0)


func test_validation_names_the_first_row_that_does_not_add_up() -> void:
	var pattern: Pattern = _flat(4, [[K, K, K, K], [K, K2TOG, K, NONE], [K, K, K, K], [K, K, K, K]])
	var check: PatternCheck = pattern.check()
	assert_false(check.is_valid())
	assert_eq(check.row, 3)
	assert_eq(check.reason, "row 3 works 4 stitches, but row 2 leaves 3")


func test_validation_compares_row_one_with_the_cast_on() -> void:
	var check: PatternCheck = _flat(5, [[K, K, K, K]]).check()
	assert_eq(check.row, 1)
	assert_eq(check.reason, "row 1 works 4 stitches, but the cast-on makes 5")


func test_rounds_are_named_rounds_in_validation() -> void:
	var pattern: Pattern = Pattern.new(&"beanie", true, 3, [[K, K]], Yarn.Weight.WORSTED)
	assert_eq(pattern.check().reason, "round 1 works 2 stitches, but the cast-on makes 3")


func test_an_empty_chart_or_unknown_stitch_is_invalid() -> void:
	assert_eq(_flat(2, []).check().reason, "the chart has no rows")
	assert_eq(_flat(2, [[K, &"cable"]]).check().reason, "row 1 has an unknown stitch: cable")


func test_finished_size_comes_from_stitch_counts_and_gauge() -> void:
	# Worsted: 18 stitches and 24 rows per 10 cm.
	var pattern: Pattern = _flat(36, _rows(36, 48))
	assert_true(pattern.finished_size_cm().is_equal_approx(Vector2(20.0, 20.0)), str(pattern.finished_size_cm()))
	pattern.yarn_weight = Yarn.Weight.BULKY
	assert_true(pattern.finished_size_cm().is_equal_approx(Vector2(30.0, 30.0)), str(pattern.finished_size_cm()))


func test_finished_width_is_the_widest_row() -> void:
	var pattern: Pattern = _flat(18, [_row(18), _row(18).duplicate()])
	pattern.chart[1] = [K, YO]
	pattern.chart[1].append_array(_row(16))
	pattern.chart[1].append_array([YO, K])
	assert_true(is_equal_approx(pattern.finished_size_cm().x, 20.0 / 18.0 * 10.0), str(pattern.finished_size_cm()))


func test_stripes_change_yarn_colour_at_row_boundaries() -> void:
	var pattern: Pattern = _flat(2, _rows(2, 4))
	pattern.row_colours = [Color.RED, Color.RED, Color.BLUE, Color.BLUE] as Array[Color]
	assert_eq(pattern.yarn_for_row(1).colour, Color.RED)
	assert_eq(pattern.yarn_for_row(3).colour, Color.BLUE)
	assert_eq(pattern.yarn_for_row(3).weight, Yarn.Weight.WORSTED)


func test_a_new_pattern_is_one_colour() -> void:
	var pattern: Pattern = _flat(2, _rows(2, 3))
	assert_eq(pattern.row_colours.size(), 3)
	assert_eq(pattern.yarn_for_row(3).colour, pattern.yarn_for_row(1).colour)


func test_stitch_markers_move_with_decreases() -> void:
	# Markers before cast-on loops 0 and 3; round 1 is (k, k2tog) twice.
	var pattern: Pattern = Pattern.new(&"beanie", true, 6, [[K, K2TOG, NONE, K, K2TOG, NONE], _row(4)],
		Yarn.Weight.WORSTED)
	pattern.stitch_markers = PackedInt32Array([0, 3])
	assert_eq(pattern.stitch_markers_in_round(1), PackedInt32Array([0, 3]))
	assert_eq(pattern.stitch_markers_in_round(2), PackedInt32Array([0, 2]))


func test_a_session_from_a_pattern_follows_the_chart_right_to_left() -> void:
	# Chart columns run left to right; right-side rows are worked from the rightmost column.
	var pattern: Pattern = _flat(4, [[P, K, NONE, K2TOG], [K, NONE, P, K]])
	var session: KnittingSession = KnittingSession.from_pattern(pattern)
	for i: int in 4:
		session.apply(KnittingSession.CAST_ON)
	var expected: Array[StringName] = []
	while session.phase() == KnittingSession.Phase.KNITTING and session.expected_action() != KnittingSession.BIND_OFF:
		expected.append(session.expected_action())
		session.apply(session.expected_action())
	# Row 1 right to left: k2tog, k, p. Row 2 (wrong side) left to right, "no stitch"
	# skipped, each cell worked as its opposite: p, k, p.
	assert_eq(expected, [K2TOG, K, P, P, K, P])


func test_the_cell_being_worked_maps_to_its_chart_column_on_both_sides() -> void:
	var pattern: Pattern = _flat(4, [[P, K, NONE, K2TOG], [K, NONE, P, K]])
	var session: KnittingSession = KnittingSession.from_pattern(pattern)
	for i: int in 4:
		session.apply(KnittingSession.CAST_ON)
	var columns: Array[int] = []
	while session.phase() == KnittingSession.Phase.KNITTING and session.expected_action() != KnittingSession.BIND_OFF:
		columns.append(pattern.chart_column(session.current_round(), session.current_cell(), session.is_wrong_side()))
		session.apply(session.expected_action())
	# Row 1 right to left, skipping the "no stitch" column; row 2 left to right.
	assert_eq(columns, [3, 1, 0, 0, 2, 3])


func test_a_session_from_a_pattern_in_the_round_has_no_wrong_side() -> void:
	var pattern: Pattern = Pattern.new(&"beanie", true, 2, [[K, P], [K, P]], Yarn.Weight.WORSTED)
	var session: KnittingSession = KnittingSession.from_pattern(pattern)
	Knitted.knit_all(session, [KnittingSession.CAST_ON, KnittingSession.CAST_ON, P, K])
	assert_eq(session.expected_action(), P)
	assert_true(session.stitch_graph().is_in_the_round())


func _flat(cast_on_count: int, chart: Array[Array]) -> Pattern:
	return Pattern.new(&"dishcloth", false, cast_on_count, chart, Yarn.Weight.WORSTED)


func _rows(width: int, count: int) -> Array[Array]:
	var rows: Array[Array] = []
	for i: int in count:
		rows.append(_row(width))
	return rows


func _row(width: int) -> Array[StringName]:
	return Knitted.repeat([K], width)
