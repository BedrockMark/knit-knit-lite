extends TestCase
## Written Instructions generated from the chart.

const K := StitchTypes.KNIT
const P := StitchTypes.PURL
const K2TOG := StitchTypes.K2TOG
const SSK := StitchTypes.SSK
const YO := StitchTypes.YO
const NONE := Pattern.NO_STITCH


func test_garter_is_knit_every_row_grouped_into_one_line() -> void:
	# Garter: knit right-side rows; wrong-side rows are charted as purl bumps.
	var pattern: Pattern = _flat(4, [_n(K, 4), _n(P, 4), _n(K, 4), _n(P, 4)])
	assert_eq(WrittenInstructions.for_pattern(pattern),
		PackedStringArray(["Cast on 4 sts.", "Rows 1-4: k to end.", "Bind off."]))


func test_stockinette_alternates_knit_and_purl_rows() -> void:
	var pattern: Pattern = _flat(3, [_n(K, 3), _n(K, 3), _n(K, 3)])
	assert_eq(WrittenInstructions.for_pattern(pattern), PackedStringArray([
		"Cast on 3 sts.", "Row 1 (RS): k to end.", "Row 2 (WS): p to end.", "Row 3 (RS): k to end.",
		"Bind off."]))


func test_a_repeating_block_of_rows_is_written_once_then_repeated() -> void:
	var pattern: Pattern = _flat(3, [_n(K, 3), _n(K, 3), _n(K, 3), _n(K, 3), _n(K, 3), _n(K, 3), _n(K, 3)])
	assert_eq(WrittenInstructions.for_pattern(pattern), PackedStringArray([
		"Cast on 3 sts.", "Row 1 (RS): k to end.", "Row 2 (WS): p to end.", "Rows 3-6: rep rows 1-2.",
		"Row 7 (RS): k to end.", "Bind off."]))


func test_ribbing_in_the_round_is_a_repeat_to_end() -> void:
	var pattern: Pattern = Pattern.new(&"beanie", true, 8, [_rib(8), _rib(8)], Yarn.Weight.WORSTED)
	assert_eq(WrittenInstructions.for_pattern(pattern), PackedStringArray([
		"Cast on 8 sts. Join to work in the round, taking care not to twist.",
		"Rounds 1-2: *k2, p2; rep from * to end.", "Bind off."]))


func test_a_repeat_with_edge_stitches_says_to_last_st() -> void:
	# Worked right to left: k1, (yo, k2tog) three times, k1.
	var eyelets: Array[StringName] = [K]
	for i: int in 3:
		eyelets.append_array([K2TOG, YO])
	eyelets.append(K)
	var pattern: Pattern = _flat(8, [eyelets])
	assert_eq(WrittenInstructions.for_pattern(pattern)[1],
		"Row 1 (RS): k1, *yo, k2tog; rep from * to last st, k1.")


func test_a_row_without_a_repeat_lists_its_stitches() -> void:
	var pattern: Pattern = _flat(4, [[P, P, K, K], [K, K, K, P]])
	var lines: PackedStringArray = WrittenInstructions.for_pattern(pattern)
	assert_eq(lines[1], "Row 1 (RS): k2, p2.")
	assert_eq(lines[2], "Row 2 (WS): p3, k1.", "wrong side: left to right, each cell's opposite")


func test_shaping_rows_give_the_new_stitch_count() -> void:
	var crown: Array[StringName] = []
	for i: int in 2:
		crown.append_array([NONE, K2TOG, K, K])
	var pattern: Pattern = Pattern.new(&"beanie", true, 8, [_n(K, 8), crown, [NONE, K, K, K, NONE, K, K, K]],
		Yarn.Weight.WORSTED)
	assert_eq(WrittenInstructions.for_pattern(pattern), PackedStringArray([
		"Cast on 8 sts. Join to work in the round, taking care not to twist.",
		"Round 1: k to end.", "Round 2: *k2, k2tog; rep from * to end. (6 sts)", "Round 3: k to end.",
		"Bind off."]))


func test_single_decreases_and_increases_name_their_counts() -> void:
	var pattern: Pattern = _flat(6, [[K, SSK, K, K, K]])
	assert_eq(WrittenInstructions.for_pattern(pattern)[1], "Row 1 (RS): k3, ssk, k1. (5 sts)")


func test_stripes_announce_each_colour_change() -> void:
	var pattern: Pattern = _flat(2, [_n(K, 2), _n(P, 2), _n(K, 2), _n(P, 2)])
	pattern.row_colours = [Color.RED, Color.RED, Color.BLUE, Color.RED] as Array[Color]
	assert_eq(WrittenInstructions.for_pattern(pattern), PackedStringArray([
		"Cast on 2 sts with colour A.", "Rows 1-2: k to end.", "Change to colour B.", "Row 3 (RS): k to end.",
		"Change to colour A.", "Row 4 (WS): k to end.", "Bind off."]))


func _flat(cast_on_count: int, chart: Array[Array]) -> Pattern:
	return Pattern.new(&"dishcloth", false, cast_on_count, chart, Yarn.Weight.WORSTED)


func _n(cell: StringName, count: int) -> Array[StringName]:
	return Knitted.repeat([cell], count)


## k2, p2 ribbing in chart columns: worked right to left, a row reads k2, p2, ...
func _rib(width: int) -> Array[StringName]:
	return Knitted.repeat([P, P, K, K], width / 4)
