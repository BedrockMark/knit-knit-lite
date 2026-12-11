extends TestCase
## Freestyle Projects: set up from a Product Template, a cast-on count and a
## yarn, knitted with no pattern, and once bound off a Product like any other,
## whose Pattern is the chart of the stitches made.

const CAST_ON := KnittingSession.CAST_ON
const BIND_OFF := KnittingSession.BIND_OFF
const K := StitchTypes.KNIT
const P := StitchTypes.PURL
const BLUE := Color(0.4, 0.6, 0.75)


func test_a_freestyle_project_takes_its_construction_method_from_the_template() -> void:
	var yarn: Yarn = Yarn.new(BLUE, Yarn.Weight.BULKY)
	var hat: Project = Project.from_freestyle(FreestyleSetup.new(ProductTemplates.BEANIE, 24, yarn))
	assert_true(hat.is_freestyle())
	assert_true(hat.in_the_round(), "beanies are knitted in the round")
	assert_eq(hat.cast_on_count(), 24)
	assert_eq(hat.stitch_size(), yarn.stitch_size())
	assert_eq(hat.title(), "Freestyle beanie")
	assert_eq(hat.progress_text(), "Freestyle beanie, casting on")
	var scarf: Project = Project.from_freestyle(FreestyleSetup.new(ProductTemplates.SCARF, 10, yarn))
	assert_false(scarf.in_the_round(), "scarves are knitted flat")
	for i: int in 10:
		scarf.session.apply(CAST_ON)
	assert_eq(scarf.progress_text(), "Freestyle scarf, row 1")


func test_a_bound_off_freestyle_project_is_a_product_patterned_on_what_was_knitted() -> void:
	var yarn: Yarn = Yarn.new(BLUE, Yarn.Weight.FINGERING)
	var project: Project = Project.from_freestyle(FreestyleSetup.new(ProductTemplates.DISHCLOTH, 4, yarn))
	var actions: Array[StringName] = [CAST_ON, CAST_ON, CAST_ON, CAST_ON,
		K, StitchTypes.YO, P, StitchTypes.SSK,
		K, P, StitchTypes.P2TOG,
		BIND_OFF, BIND_OFF, BIND_OFF]
	assert_eq(project.session.apply_all(actions), -1)
	var product: Product = project.to_product()
	assert_eq(product.title(), "Freestyle dishcloth")
	assert_eq(product.deviations.size(), 0)
	assert_eq(product.yarns.size(), 1)
	assert_eq(product.yarns[0].colour, BLUE)
	assert_eq(product.yarns[0].weight, Yarn.Weight.FINGERING)
	var pattern: Pattern = product.pattern
	assert_true(pattern.check().is_valid(), pattern.check().reason)
	assert_false(pattern.in_the_round)
	assert_eq(pattern.cast_on_count, 4)
	assert_eq(pattern.chart.size(), 2)
	# Knitting that pattern the same way makes the same fabric, and follows it exactly.
	var again: KnittingSession = KnittingSession.from_pattern(pattern)
	assert_eq(again.apply_all(product.action_log), -1)
	assert_eq(again.phase(), KnittingSession.Phase.FINISHED)
	assert_eq(again.deviations().size(), 0)
	assert_true(again.stitch_graph().equals(product.stitch_graph()), "same Stitch Graph")


func test_a_project_bound_off_straight_from_the_cast_on_is_empty() -> void:
	var setup: FreestyleSetup = FreestyleSetup.new(ProductTemplates.SCARF, 3, Yarn.new(BLUE, Yarn.Weight.WORSTED))
	var freestyle: Project = Project.from_freestyle(setup)
	freestyle.session.apply_all([CAST_ON, CAST_ON, CAST_ON, BIND_OFF, BIND_OFF] as Array[StringName])
	assert_false(freestyle.is_empty(), "still binding off")
	freestyle.session.apply(BIND_OFF)
	assert_true(freestyle.is_finished())
	assert_true(freestyle.is_empty(), "nothing knitted after the cast-on")
	var following: Project = Project.from_pattern(ProductTemplates.create(ProductTemplates.DISHCLOTH))
	for i: int in 30:
		following.session.apply(CAST_ON)
	for i: int in 30:
		following.session.apply(BIND_OFF)
	assert_true(following.is_empty(), "a project following a pattern too")


func test_a_project_with_one_row_knitted_is_not_empty() -> void:
	var setup: FreestyleSetup = FreestyleSetup.new(ProductTemplates.SCARF, 2, Yarn.new(BLUE, Yarn.Weight.WORSTED))
	var project: Project = Project.from_freestyle(setup)
	project.session.apply_all([CAST_ON, CAST_ON, K, K, BIND_OFF, BIND_OFF] as Array[StringName])
	assert_true(project.is_finished())
	assert_false(project.is_empty())
