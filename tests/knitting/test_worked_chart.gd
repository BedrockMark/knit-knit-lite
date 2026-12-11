extends TestCase
## Seam 1, derived view: the chart of the stitches a session has made, as a
## knitter would chart them (right side up, row 1 at the bottom), which the
## chart panel shows in Freestyle instead of a target chart.

const CAST_ON := KnittingSession.CAST_ON
const BIND_OFF := KnittingSession.BIND_OFF
const K := StitchTypes.KNIT
const P := StitchTypes.PURL
const NONE := Pattern.NO_STITCH


func test_flat_rows_are_charted_right_side_up_in_chart_columns() -> void:
	var session: KnittingSession = _knitted(false, 3, [K, K, P, P, K, K] as Array[StringName])
	var chart: WorkedChart = WorkedChart.new(session)
	assert_eq(chart.row_count(), 3, "two rows made and the third begun")
	assert_eq(chart.width(), 3)
	# Row 1 is worked from the right edge; row 2 from the left, from the wrong side.
	assert_eq(chart.row(1), [P, K, K] as Array[StringName])
	assert_eq(chart.row(2), [K, P, P] as Array[StringName])
	assert_eq(chart.row(3), [NONE, NONE, NONE] as Array[StringName])
	assert_eq(chart.next_column(), 2, "row 3 starts at the right edge")


func test_shaped_rows_line_up_on_the_right_edge_and_the_row_in_progress_shows_what_is_made() -> void:
	var session: KnittingSession = _knitted(true, 4, [StitchTypes.K2TOG, K, K, StitchTypes.YO, K] as Array[StringName])
	var chart: WorkedChart = WorkedChart.new(session)
	assert_eq(chart.width(), 4, "round 2 will have four stitches")
	assert_eq(chart.row(1), [NONE, K, K, StitchTypes.K2TOG] as Array[StringName])
	assert_eq(chart.row(2), [NONE, NONE, K, StitchTypes.YO] as Array[StringName])
	assert_eq(chart.next_column(), 1)


func test_a_wrong_side_row_in_progress_starts_where_it_will_end_up() -> void:
	var session: KnittingSession = _knitted(false, 3, [K, K, K, StitchTypes.P2TOG] as Array[StringName])
	var chart: WorkedChart = WorkedChart.new(session)
	assert_eq(chart.row(2), [NONE, StitchTypes.K2TOG, NONE] as Array[StringName])
	assert_eq(chart.next_column(), 2)


func test_the_bind_off_and_cast_on_are_not_chart_rows() -> void:
	var casting: KnittingSession = _knitted(false, 3, [] as Array[StringName])
	casting.tink()
	assert_eq(WorkedChart.new(casting).row_count(), 0)
	assert_eq(WorkedChart.new(casting).next_column(), -1)
	var bound_off: KnittingSession = _knitted(false, 2, [K, K, P, P, BIND_OFF, BIND_OFF] as Array[StringName])
	var chart: WorkedChart = WorkedChart.new(bound_off)
	assert_eq(chart.row_count(), 2)
	assert_eq(chart.next_column(), -1)


## A Freestyle session that cast on `cast_on_count` loops and then made `actions`.
func _knitted(in_the_round: bool, cast_on_count: int, actions: Array[StringName]) -> KnittingSession:
	var session: KnittingSession = KnittingSession.freestyle(in_the_round, cast_on_count)
	for i: int in cast_on_count:
		session.apply(CAST_ON)
	assert_eq(session.apply_all(actions), -1, "every action accepted")
	return session
