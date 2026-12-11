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
	assert_eq(StitchTypes.ids(), [StitchTypes.KNIT, StitchTypes.PURL, StitchTypes.K2TOG, StitchTypes.P2TOG,
		StitchTypes.SSK, StitchTypes.SSP, StitchTypes.YO, StitchTypes.M1L, StitchTypes.M1R,
		StitchTypes.M1LP, StitchTypes.M1RP])


func test_unknown_id_is_not_a_stitch_type() -> void:
	assert_false(StitchTypes.has(&"cast_on"))
	assert_true(StitchTypes.has(StitchTypes.KNIT))


func test_purl_consumes_one_loop_and_is_worked_as_knit_on_the_wrong_side() -> void:
	var purl: StitchType = StitchTypes.get_type(StitchTypes.PURL)
	assert_eq(purl.abbreviation, "p")
	assert_eq(purl.loops_consumed, 1)
	assert_eq(purl.loops_produced, 1)
	assert_eq(purl.wrong_side_opposite, StitchTypes.KNIT)
	assert_eq(purl.default_shortcut, KEY_P)


func test_p2tog_is_the_wrong_side_k2tog() -> void:
	var p2tog: StitchType = StitchTypes.get_type(StitchTypes.P2TOG)
	assert_eq(p2tog.loops_consumed, 2)
	assert_eq(p2tog.loops_produced, 1)
	assert_eq(p2tog.wrong_side_opposite, StitchTypes.K2TOG)


func test_every_wrong_side_opposite_is_a_stitch_type_that_maps_back() -> void:
	for id: StringName in StitchTypes.ids():
		var opposite: StringName = StitchTypes.get_type(id).wrong_side_opposite
		assert_true(StitchTypes.has(opposite), "%s's opposite %s is defined" % [id, opposite])
		if StitchTypes.has(opposite):
			assert_eq(StitchTypes.get_type(opposite).wrong_side_opposite, id, "%s round trip" % id)


func test_default_shortcuts_are_unique() -> void:
	var seen: Dictionary[Key, StringName] = {}
	for id: StringName in StitchTypes.ids():
		var key: Key = StitchTypes.get_type(id).default_shortcut
		assert_false(seen.has(key), "%s shares a shortcut with %s" % [id, seen.get(key, &"")])
		seen[key] = id


func test_ssk_is_a_left_leaning_decrease_worked_as_ssp_on_the_wrong_side() -> void:
	var ssk: StitchType = StitchTypes.get_type(StitchTypes.SSK)
	assert_eq(ssk.abbreviation, "ssk")
	assert_eq([ssk.loops_consumed, ssk.loops_produced], [2, 1])
	assert_eq(ssk.wrong_side_opposite, StitchTypes.SSP)
	assert_eq(ssk.default_shortcut, KEY_S)


func test_increases_make_a_loop_without_consuming_one() -> void:
	for id: StringName in [StitchTypes.YO, StitchTypes.M1L, StitchTypes.M1R, StitchTypes.M1LP, StitchTypes.M1RP]:
		var type: StitchType = StitchTypes.get_type(id)
		assert_eq([type.loops_consumed, type.loops_produced], [0, 1], id)


func test_a_yarn_over_is_a_yarn_over_on_either_side() -> void:
	assert_eq(StitchTypes.get_type(StitchTypes.YO).wrong_side_opposite, StitchTypes.YO)
	assert_eq(StitchTypes.get_type(StitchTypes.YO).default_shortcut, KEY_Y)


func test_make_ones_have_purlwise_wrong_side_twins() -> void:
	assert_eq(StitchTypes.get_type(StitchTypes.M1L).wrong_side_opposite, StitchTypes.M1LP)
	assert_eq(StitchTypes.get_type(StitchTypes.M1R).wrong_side_opposite, StitchTypes.M1RP)
	assert_eq(StitchTypes.get_type(StitchTypes.M1L).default_shortcut, KEY_L)
	assert_eq(StitchTypes.get_type(StitchTypes.M1R).default_shortcut, KEY_R)
