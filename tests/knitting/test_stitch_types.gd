extends TestCase


func test_knit_consumes_one_loop_and_produces_one() -> void:
	var knit: StitchType = StitchTypes.get_type(StitchTypes.KNIT)
	assert_eq(knit.abbreviation, "k")
	assert_eq(knit.loops_consumed, 1)
	assert_eq(knit.loops_produced, 1)


func test_knit_is_worked_as_purl_on_the_wrong_side() -> void:
	assert_eq(StitchTypes.get_type(StitchTypes.KNIT).wrong_side_opposite, &"purl")


func test_knit_default_shortcut_is_k() -> void:
	assert_eq(StitchTypes.get_type(StitchTypes.KNIT).default_shortcut, KEY_K)


func test_k2tog_consumes_two_loops_and_produces_one() -> void:
	var k2tog: StitchType = StitchTypes.get_type(StitchTypes.K2TOG)
	assert_eq(k2tog.abbreviation, "k2tog")
	assert_eq(k2tog.loops_consumed, 2)
	assert_eq(k2tog.loops_produced, 1)


func test_k2tog_is_worked_as_p2tog_on_the_wrong_side() -> void:
	assert_eq(StitchTypes.get_type(StitchTypes.K2TOG).wrong_side_opposite, &"p2tog")


func test_k2tog_default_shortcut_is_t() -> void:
	assert_eq(StitchTypes.get_type(StitchTypes.K2TOG).default_shortcut, KEY_T)


func test_registry_lists_defined_stitch_types() -> void:
	assert_eq(StitchTypes.ids(), [StitchTypes.KNIT, StitchTypes.K2TOG])


func test_unknown_id_is_not_a_stitch_type() -> void:
	assert_false(StitchTypes.has(&"cast_on"))
	assert_true(StitchTypes.has(StitchTypes.KNIT))
