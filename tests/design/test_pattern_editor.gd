extends TestCase
## The Pattern Editor behind Design Mode: chart edits keep the rows above in
## step, decreases and increases reshape the chart with "no stitch" cells,
## resizing continues each row's knits and purls, and every edit can be undone.
##
## Charts in these tests are written one string per row, bottom row first, cells
## left to right by abbreviation with "." for "no stitch". Rows are worked from
## the right, so the stitch after column c is column c - 1.

const K := StitchTypes.KNIT
const P := StitchTypes.PURL
const K2TOG := StitchTypes.K2TOG
const YO := StitchTypes.YO
const NONE := Pattern.NO_STITCH


func test_changing_a_stitch_for_one_that_works_as_many_loops_changes_only_that_cell() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "k k k k", "k k k k"])
	editor.set_cell(2, 1, P)
	assert_eq(_rows(editor), ["k k k k", "k p k k", "k k k k"])
	assert_true(editor.pattern().check().is_valid())


func test_a_decrease_takes_the_next_stitch_and_no_stitch_cells_run_up_the_chart_above_it() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "k k k k", "k k k k"])
	editor.set_cell(2, 2, K2TOG)
	assert_eq(_rows(editor), ["k k k k", "k . k2tog k", "k . k k"])
	assert_eq(editor.pattern().row_stitch_counts(), PackedInt32Array([4, 3, 3]))
	assert_true(editor.pattern().check().is_valid())


func test_an_increase_keeps_the_stitch_it_replaced_in_a_new_column_after_it() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "k k k k", "k k k k"])
	editor.set_cell(2, 2, YO)
	# Worked from the right: k1, yo, k3. The new column has no stitch below the increase's row.
	assert_eq(_rows(editor), ["k k . k k", "k k k yo k", "k k k k k"])
	assert_eq(editor.pattern().row_stitch_counts(), PackedInt32Array([4, 5, 5]))
	assert_true(editor.pattern().check().is_valid())


func test_an_increase_fills_the_nearest_no_stitch_cell_in_its_row_instead_of_adding_a_column() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "k . k2tog k", "k . k k"])
	editor.set_cell(2, 3, StitchTypes.M1R)
	assert_eq(_rows(editor), ["k k k k", "k k k2tog m1R", "k k k k"])
	assert_true(editor.pattern().check().is_valid())


func test_an_increase_replacing_a_decrease_keeps_both_its_loops_worked_after_it() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "k . k2tog k", "k . k k"])
	editor.set_cell(2, 2, YO)
	# Worked from the right: k1, yo, k3. The k2tog's two loops are worked one each,
	# in the gap it left and in a new column, both after the yarn over.
	assert_eq(_rows(editor), ["k k . k k", "k k k yo k", "k k k k k"])
	assert_true(editor.pattern().check().is_valid())


func test_a_yarn_over_in_the_gap_a_decrease_left_makes_an_eyelet_and_gives_the_rows_above_their_stitch_back() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "p p p p", "k k k k"])
	editor.set_cell(2, 2, StitchTypes.P2TOG)
	editor.set_cell(2, 1, YO)
	assert_eq(_rows(editor), ["k k k k", "p yo p2tog p", "k k k k"])
	assert_true(editor.pattern().check().is_valid())


func test_turning_a_decrease_back_into_a_plain_stitch_gives_back_the_stitch_it_took() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "k k k k", "k k k k"])
	editor.set_cell(2, 2, K2TOG)
	editor.set_cell(2, 2, K)
	assert_eq(_rows(editor), ["k k k k", "k k k k", "k k k k"])


func test_painting_no_stitch_greys_the_column_above_and_leaves_its_row_short_until_fixed() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "k k k k", "k k k k"])
	editor.set_cell(2, 1, NONE)
	assert_eq(_rows(editor), ["k k k k", "k . k k", "k . k k"])
	assert_eq(editor.pattern().check().row, 2, "row 2 leaves a loop unworked")
	# A decrease in a row that does not add up is taken as the fix: nothing else moves.
	editor.set_cell(2, 2, K2TOG)
	assert_eq(_rows(editor), ["k k k k", "k . k2tog k", "k . k k"])
	assert_true(editor.pattern().check().is_valid())


func test_a_column_left_with_no_stitch_in_any_row_is_dropped() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "k k k k"])
	editor.set_cell(1, 0, NONE)
	assert_eq(_rows(editor), ["k k k", "k k k"])
	assert_eq(editor.pattern().check().row, 1, "row 1 no longer works the whole cast-on")


func test_a_row_above_with_no_plain_stitch_to_lose_works_one_decrease_as_a_plain_stitch() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "k k k k", "k2tog k2tog . ."])
	editor.set_cell(2, 2, K2TOG)
	assert_eq(_rows(editor), ["k k k k", "k . k2tog k", "k2tog k . ."])
	assert_true(editor.pattern().check().is_valid())


func test_a_bigger_cast_on_adds_stitches_at_the_end_of_every_row_continuing_its_ribbing() -> void:
	var editor: PatternEditor = _editor(6, ["k k p p k k", "k k p p k k"])
	editor.set_cast_on_count(8)
	assert_eq(editor.pattern().cast_on_count, 8)
	assert_eq(_rows(editor), ["p p k k p p k k", "p p k k p p k k"])
	assert_true(editor.pattern().check().is_valid())


func test_a_smaller_cast_on_takes_stitches_from_the_end_of_every_row() -> void:
	var editor: PatternEditor = _editor(6, ["k k p p k k", "k k p p k k"])
	editor.set_cast_on_count(4)
	assert_eq(_rows(editor), ["p p k k", "p p k k"])
	assert_true(editor.pattern().check().is_valid())
	editor.undo()
	assert_eq(editor.pattern().cast_on_count, 6)


func test_stitch_markers_past_a_smaller_cast_on_are_dropped() -> void:
	var editor: PatternEditor = PatternEditor.new(ProductTemplates.create(ProductTemplates.BEANIE))
	editor.set_cast_on_count(70)
	assert_eq(editor.pattern().stitch_markers, PackedInt32Array([0, 11, 22, 33, 44, 55, 66]))


func test_more_flat_rows_repeat_the_two_rows_below_so_both_sides_keep_their_stitches() -> void:
	var editor: PatternEditor = _editor(3, ["k k k", "p p p"])
	editor.set_row_colour(2, Color.BLUE)
	editor.set_row_count(5)
	assert_eq(_rows(editor), ["k k k", "p p p", "k k k", "p p p", "k k k"])
	assert_eq(editor.pattern().row_colours.slice(2), [Color.BLUE, Color.BLUE, Color.BLUE] as Array[Color],
		"new rows in the top row's yarn")
	assert_true(editor.pattern().check().is_valid())


func test_more_rounds_knit_one_stitch_into_each_loop_the_top_round_made() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "k2tog k2tog . ."], true)
	editor.set_row_count(3)
	assert_eq(_rows(editor), ["k k k k", "k2tog k2tog . .", "k k . ."])
	assert_true(editor.pattern().check().is_valid())


func test_fewer_rows_drop_a_column_only_the_removed_rows_had_stitches_in() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "k k k k", "k k k k"])
	editor.set_cell(3, 2, YO)
	editor.set_row_count(2)
	assert_eq(_rows(editor), ["k k k k", "k k k k"])


func test_fewer_rows_drop_rows_from_the_top() -> void:
	var editor: PatternEditor = _editor(3, ["k k k", "p p p", "k k k"])
	editor.set_row_count(1)
	assert_eq(_rows(editor), ["k k k"])
	assert_eq(editor.pattern().row_colours.size(), 1)
	editor.undo()
	assert_eq(editor.pattern().chart.size(), 3)


func test_yarn_weight_and_colour_change_the_finished_size_and_stripes_and_can_be_undone() -> void:
	# 30 stitches by 40 rows: 25 cm square in bulky yarn (12 stitches, 16 rows per 10 cm).
	var editor: PatternEditor = PatternEditor.new(ProductTemplates.create(ProductTemplates.DISHCLOTH))
	editor.set_row_colour(3, Color.BLUE)
	editor.set_colour(Color.WHITE)
	assert_true(editor.pattern().row_colours.all(func(colour: Color) -> bool: return colour == Color.WHITE),
		"one yarn for the whole pattern")
	editor.set_yarn_weight(Yarn.Weight.BULKY)
	assert_true(editor.pattern().finished_size_cm().is_equal_approx(Vector2(25.0, 25.0)),
		str(editor.pattern().finished_size_cm()))
	editor.undo()
	assert_eq(editor.pattern().yarn_weight, Yarn.Weight.WORSTED)
	editor.undo()
	assert_eq(editor.pattern().row_colours[2], Color.BLUE, "the stripe is back")


func test_a_new_name_stays_when_chart_edits_are_undone() -> void:
	var editor: PatternEditor = _editor(2, ["k k"])
	editor.set_cell(1, 0, P)
	editor.set_name("Cosy cloth")
	editor.undo()
	assert_eq(editor.pattern().name, "Cosy cloth")
	assert_eq(_rows(editor), ["k k"])
	editor.redo()
	assert_eq(editor.pattern().name, "Cosy cloth")


func test_every_template_stays_knittable_with_a_bigger_or_smaller_cast_on_and_more_or_fewer_rows() -> void:
	for template: StringName in ProductTemplates.ids():
		for cast_on_change: int in [-8, 8]:
			for row_change: int in [-10, 10]:
				var editor: PatternEditor = PatternEditor.new(ProductTemplates.create(template))
				var started_at: int = Time.get_ticks_usec()
				editor.set_cast_on_count(editor.pattern().cast_on_count + cast_on_change)
				editor.set_row_count(editor.pattern().chart.size() + row_change)
				var elapsed_ms: float = (Time.get_ticks_usec() - started_at) / 1000.0
				var check: PatternCheck = editor.pattern().check()
				var what: String = "%s, cast-on %+d, rows %+d" % [template, cast_on_change, row_change]
				assert_true(check.is_valid(), "%s: %s" % [what, check.reason])
				assert_true(elapsed_ms < 100.0, "%s took %.0f ms" % [what, elapsed_ms])


func test_undo_puts_the_chart_back_as_it_was_before_each_edit_and_redo_makes_the_edits_again() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "k k k k", "k k k k"])
	assert_false(editor.can_undo())
	editor.set_cell(2, 2, K2TOG)
	editor.set_cell(1, 0, P)
	assert_true(editor.undo())
	assert_eq(_rows(editor), ["k k k k", "k . k2tog k", "k . k k"])
	assert_true(editor.undo())
	assert_eq(_rows(editor), ["k k k k", "k k k k", "k k k k"])
	assert_false(editor.undo(), "nothing left to undo")
	assert_true(editor.redo())
	assert_true(editor.redo())
	assert_eq(_rows(editor), ["p k k k", "k . k2tog k", "k . k k"])
	assert_false(editor.can_redo())


func test_a_new_edit_after_undoing_cannot_be_redone_past_and_an_edit_that_changes_nothing_is_not_kept() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "k k k k"])
	editor.set_cell(2, 0, P)
	editor.undo()
	editor.set_cell(2, 3, P)
	assert_false(editor.can_redo())
	editor.set_cell(2, 3, P)
	editor.undo()
	assert_eq(_rows(editor), ["k k k k", "k k k k"])
	assert_false(editor.can_undo())


func test_cells_painted_in_one_stroke_are_undone_together() -> void:
	var editor: PatternEditor = _editor(4, ["k k k k", "k k k k"])
	editor.set_cell(1, 0, P)
	editor.begin_stroke()
	for column: int in 4:
		editor.set_cell(2, column, P)
	editor.end_stroke()
	editor.undo()
	assert_eq(_rows(editor), ["p k k k", "k k k k"])
	editor.undo()
	assert_false(editor.can_undo())


func test_the_editor_leaves_the_pattern_it_was_given_unchanged() -> void:
	var pattern: Pattern = ProductTemplates.create(ProductTemplates.SCARF)
	var editor: PatternEditor = PatternEditor.new(pattern)
	editor.set_cell(1, 0, P)
	assert_eq(pattern.chart[0][0], K)
	assert_eq(editor.pattern().chart[0][0], P)


## The chart as one string per row, bottom row first.
func _rows(editor: PatternEditor) -> Array[String]:
	var rows: Array[String] = []
	for cells: Array in editor.pattern().chart:
		var names: PackedStringArray = PackedStringArray()
		for cell: StringName in cells:
			names.append("." if cell == NONE else StitchTypes.get_type(cell).abbreviation)
		rows.append(" ".join(names))
	return rows


## An editor on a pattern (flat, or a beanie when `in_the_round`) casting on `cast_on` with the chart `rows`.
func _editor(cast_on: int, rows: Array[String], in_the_round: bool = false) -> PatternEditor:
	var chart: Array[Array] = []
	for row: String in rows:
		var cells: Array[StringName] = []
		for name: String in row.split(" ", false):
			cells.append(NONE if name == "." else _id(name))
		chart.append(cells)
	var template: StringName = ProductTemplates.BEANIE if in_the_round else ProductTemplates.DISHCLOTH
	return PatternEditor.new(Pattern.new(template, in_the_round, cast_on, chart, Yarn.Weight.WORSTED))


static func _id(abbreviation: String) -> StringName:
	for id: StringName in StitchTypes.ids():
		if StitchTypes.get_type(id).abbreviation == abbreviation:
			return id
	assert(false, "no stitch type abbreviated %s" % abbreviation)
	return &""
