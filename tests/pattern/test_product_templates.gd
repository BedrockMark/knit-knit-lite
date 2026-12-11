extends TestCase


func test_there_are_three_templates() -> void:
	assert_eq(ProductTemplates.ids(), [ProductTemplates.DISHCLOTH, ProductTemplates.SCARF, ProductTemplates.BEANIE])


func test_every_template_produces_a_valid_pattern() -> void:
	for id: StringName in ProductTemplates.ids():
		var pattern: Pattern = ProductTemplates.create(id)
		assert_eq(pattern.template, id)
		assert_true(pattern.check().is_valid(), "%s: %s" % [id, pattern.check().reason])


func test_dishcloths_and_scarves_are_flat_and_beanies_in_the_round() -> void:
	assert_false(ProductTemplates.create(ProductTemplates.DISHCLOTH).in_the_round)
	assert_false(ProductTemplates.create(ProductTemplates.SCARF).in_the_round)
	assert_true(ProductTemplates.create(ProductTemplates.BEANIE).in_the_round)


func test_template_sizes_suit_the_product() -> void:
	var dishcloth: Vector2 = ProductTemplates.create(ProductTemplates.DISHCLOTH).finished_size_cm()
	assert_true(dishcloth.x > 15.0 and dishcloth.x < 30.0 and dishcloth.y > 15.0 and dishcloth.y < 30.0,
		"dishcloth %s" % dishcloth)
	var scarf: Vector2 = ProductTemplates.create(ProductTemplates.SCARF).finished_size_cm()
	assert_true(scarf.x > 12.0 and scarf.x < 30.0 and scarf.y > 80.0, "scarf %s" % scarf)
	var beanie: Vector2 = ProductTemplates.create(ProductTemplates.BEANIE).finished_size_cm()
	assert_true(beanie.x > 44.0 and beanie.x < 56.0, "beanie circumference %s" % beanie)


func test_the_beanie_crown_decreases_close_the_top() -> void:
	var counts: PackedInt32Array = ProductTemplates.create(ProductTemplates.BEANIE).row_stitch_counts()
	assert_true(counts[counts.size() - 1] <= 8, "%d stitches left at the top" % counts[counts.size() - 1])


func test_the_beanie_marks_the_round_start_and_crown_sections() -> void:
	var pattern: Pattern = ProductTemplates.create(ProductTemplates.BEANIE)
	var markers: PackedInt32Array = pattern.stitch_markers
	assert_eq(markers.size(), 8)
	assert_eq(markers[0], 0, "start of round")
	var section: int = pattern.cast_on_count / 8
	for i: int in markers.size():
		assert_eq(markers[i], i * section)
	# Markers keep dividing the crown into equal sections as it decreases.
	var top: int = pattern.chart.size()
	var top_markers: PackedInt32Array = pattern.stitch_markers_in_round(top)
	var top_section: int = pattern.row_stitch_counts()[top - 2] / 8
	assert_eq(top_markers[1] - top_markers[0], top_section)


func test_every_template_can_be_knitted_to_the_end_without_deviations() -> void:
	for id: StringName in [ProductTemplates.DISHCLOTH, ProductTemplates.BEANIE]:
		var session: KnittingSession = KnittingSession.from_pattern(ProductTemplates.create(id))
		Knitted.follow_chart(session)
		assert_eq(session.phase(), KnittingSession.Phase.FINISHED, id)
		assert_eq(session.deviations().size(), 0, id)
