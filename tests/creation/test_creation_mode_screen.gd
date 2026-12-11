extends TestCase
## Seam 3: the Creation Mode screen driven by synthetic key events, asserting on
## the session it knits.

const ROW_WIDTH := 4
## One frame at 60 fps.
const FRAME_BUDGET_MS := 16.7

var _screen: CreationModeScreen


func test_each_cast_on_key_press_casts_on_one_loop_and_the_last_starts_the_knitting() -> void:
	var project: Project = _open(_garter_pattern(2))
	_press(KEY_C, ROW_WIDTH - 1)
	assert_eq(project.session.stitch_graph().size(), ROW_WIDTH - 1)
	assert_eq(project.session.phase(), KnittingSession.Phase.CASTING_ON)
	_press(KEY_C)
	assert_eq(project.session.phase(), KnittingSession.Phase.KNITTING)


func test_stitch_keys_make_their_stitch_types_on_both_sides_of_flat_work() -> void:
	var project: Project = _open(_garter_pattern(2))
	_press(KEY_C, ROW_WIDTH)
	_press(KEY_K, ROW_WIDTH)
	assert_true(project.session.is_wrong_side(), "the work turned after row 1")
	# Garter: the purl bump charted on the wrong side is a physical knit.
	assert_eq(project.session.expected_action(), StitchTypes.KNIT)
	_press(KEY_P)
	_press(KEY_T)
	var graph: StitchGraph = project.session.stitch_graph()
	assert_eq(graph.get_stitch(graph.size() - 2).type, StitchTypes.PURL)
	assert_eq(graph.get_stitch(graph.size() - 1).type, StitchTypes.K2TOG)
	assert_eq(project.session.deviations().size(), 2, "both differ from the chart")


func test_keys_the_needles_cannot_take_right_now_change_nothing() -> void:
	var project: Project = _open(_garter_pattern(2))
	_press(KEY_K)
	_press(KEY_B)
	_press(KEY_X)
	assert_eq(project.session.action_log().size(), 0, "no stitch before casting on")
	_press(KEY_C, ROW_WIDTH)
	_press(KEY_C)
	assert_eq(project.session.action_log().size(), ROW_WIDTH, "no cast-on once knitting")


func test_holding_a_key_down_makes_one_stitch() -> void:
	var project: Project = _open(_garter_pattern(2))
	_press(KEY_C, ROW_WIDTH)
	_send_key(KEY_K, true)
	_send_key(KEY_K, true, true)
	_send_key(KEY_K, true, true)
	_send_key(KEY_K, false)
	assert_eq(project.session.stitch_position(), 1)


func test_backspace_tinks_the_last_stitch_back_across_the_row_end() -> void:
	var project: Project = _open(_garter_pattern(2))
	_press(KEY_C, ROW_WIDTH)
	_press(KEY_K, ROW_WIDTH + 1)
	_press(KEY_BACKSPACE, 2)
	assert_eq(project.session.current_round(), 1)
	assert_eq(project.session.stitch_position(), ROW_WIDTH - 1)
	assert_false(project.session.is_wrong_side())
	_press(KEY_BACKSPACE, 100)
	assert_eq(project.session.stitch_graph().size(), 0, "tinked back to an empty needle")
	assert_eq(project.session.phase(), KnittingSession.Phase.CASTING_ON)


func test_binding_off_the_last_stitch_makes_a_product() -> void:
	var project: Project = _open(_garter_pattern(2))
	var screen: CreationModeScreen = _screen
	var products: Array[Product] = []
	screen.product_made.connect(func(product: Product) -> void: products.append(product))
	_press(KEY_C, ROW_WIDTH)
	_press(KEY_K, 2 * ROW_WIDTH)
	_press(KEY_B, ROW_WIDTH - 1)
	assert_true(products.is_empty(), "not finished with a stitch left")
	_press(KEY_B)
	assert_eq(project.session.phase(), KnittingSession.Phase.FINISHED)
	assert_eq(products.size(), 1)
	var product: Product = products[0]
	assert_eq(product.pattern, project.pattern)
	assert_eq(product.action_log, project.session.action_log())
	assert_true(product.deviations.is_empty())
	_press(KEY_BACKSPACE)
	assert_eq(project.session.phase(), KnittingSession.Phase.FINISHED, "a product cannot be tinked")


func test_every_accepted_action_and_tink_signals_a_project_change_and_nothing_else_does() -> void:
	_open(_garter_pattern(2))
	var changes: Array[int] = [0]
	_screen.project_changed.connect(func() -> void: changes[0] += 1)
	_press(KEY_K)
	_press(KEY_BACKSPACE)
	assert_eq(changes[0], 0, "nothing to knit or tink before casting on")
	_press(KEY_C, ROW_WIDTH)
	_press(KEY_C)
	assert_eq(changes[0], ROW_WIDTH, "one per loop cast on, none for the extra press")
	_press(KEY_K)
	_press(KEY_BACKSPACE)
	assert_eq(changes[0], ROW_WIDTH + 2)


func test_knitting_and_tinking_late_in_a_full_size_scarf_stays_within_a_frame() -> void:
	# 60 stitches by 250 rows: 15,000 stitches knitted before the screen opens.
	var width: int = 60
	var pattern: Pattern = _garter_pattern(260, width)
	var project: Project = Project.from_pattern(pattern)
	while project.session.stitch_graph().size() < width * 251:
		project.session.apply(project.session.expected_action())
	var opened_at: int = Time.get_ticks_usec()
	_open_project(project)
	var open_ms: float = (Time.get_ticks_usec() - opened_at) / 1000.0
	var presses: int = 2 * width
	var started_at: int = Time.get_ticks_usec()
	_press(KEY_K, presses)
	var stitch_ms: float = (Time.get_ticks_usec() - started_at) / 1000.0 / presses
	started_at = Time.get_ticks_usec()
	_press(KEY_BACKSPACE, 5)
	var tink_ms: float = (Time.get_ticks_usec() - started_at) / 1000.0 / 5
	print("      scarf of %d stitches: open %.0f ms, %.2f ms per stitch, %.1f ms per tink" % [
		project.session.stitch_graph().size(), open_ms, stitch_ms, tink_ms])
	assert_eq(project.session.stitch_graph().size(), width * 253 - 5, "every press was knitted")
	assert_true(stitch_ms < FRAME_BUDGET_MS / 2.0, "%.2f ms per stitch" % stitch_ms)
	assert_true(tink_ms < FRAME_BUDGET_MS, "%.2f ms per tink" % tink_ms)


func test_freestyle_keys_make_any_stitch_with_no_deviations_and_no_next_action_hint() -> void:
	var project: Project = _open_project(_freestyle(ROW_WIDTH))
	_press(KEY_C, ROW_WIDTH)
	assert_true(_hint().begins_with(CreationModeScreen.FREESTYLE_HINT), _hint())
	_press(KEY_P)
	_press(KEY_K)
	_press(KEY_T)
	assert_true(project.session.is_wrong_side(), "p, k, k2tog took the four loops")
	_press(KEY_Y)
	_press(KEY_K)
	_press(KEY_S)
	var graph: StitchGraph = project.session.stitch_graph()
	var made: Array[StringName] = []
	for id: int in range(ROW_WIDTH, graph.size()):
		made.append(graph.get_stitch(id).type)
	assert_eq(made, [StitchTypes.PURL, StitchTypes.KNIT, StitchTypes.K2TOG, StitchTypes.YO, StitchTypes.KNIT,
		StitchTypes.SSK] as Array[StringName])
	assert_eq(project.session.deviations().size(), 0)
	assert_eq(project.session.current_round(), 3)
	assert_true(_hint().begins_with(CreationModeScreen.FREESTYLE_HINT), _hint())
	assert_false(_hint().contains("Next"), _hint())


func test_binding_off_a_freestyle_project_makes_a_product_patterned_on_what_was_knitted() -> void:
	var project: Project = _open_project(_freestyle(ROW_WIDTH))
	var products: Array[Product] = []
	_screen.product_made.connect(func(product: Product) -> void: products.append(product))
	_press(KEY_C, ROW_WIDTH)
	_press(KEY_B)
	assert_eq(project.session.phase(), KnittingSession.Phase.KNITTING, "a row first")
	_press(KEY_P, ROW_WIDTH)
	_press(KEY_B, ROW_WIDTH)
	assert_eq(products.size(), 1)
	assert_eq(products[0].title(), "Freestyle dishcloth")
	assert_eq(products[0].pattern.chart, [Knitted.repeat([StitchTypes.PURL], ROW_WIDTH)] as Array[Array])
	assert_true(products[0].deviations.is_empty())


func test_knitting_late_in_a_full_size_freestyle_scarf_stays_within_a_frame() -> void:
	var width: int = 60
	var project: Project = _freestyle(width)
	while project.session.stitch_graph().size() < width * 251:
		project.session.apply(KnittingSession.CAST_ON if project.session.phase() == KnittingSession.Phase.CASTING_ON
			else StitchTypes.KNIT)
	_open_project(project)
	var presses: int = 2 * width
	var started_at: int = Time.get_ticks_usec()
	_press(KEY_K, presses)
	var stitch_ms: float = (Time.get_ticks_usec() - started_at) / 1000.0 / presses
	print("      freestyle scarf of %d stitches: %.2f ms per stitch" % [project.session.stitch_graph().size(), stitch_ms])
	assert_eq(project.session.stitch_graph().size(), width * 253, "every press was knitted")
	assert_true(stitch_ms < FRAME_BUDGET_MS / 2.0, "%.2f ms per stitch" % stitch_ms)


func _freestyle(cast_on_count: int) -> Project:
	return Project.from_freestyle(FreestyleSetup.new(ProductTemplates.DISHCLOTH, cast_on_count,
		Yarn.new(Pattern.DEFAULT_COLOUR, Yarn.Weight.WORSTED)))


## The next-action hint (or the Freestyle note in its place).
func _hint() -> String:
	return _screen.hint()


## A garter swatch: every row knit (wrong-side rows charted as purl bumps).
func _garter_pattern(rows: int, width: int = ROW_WIDTH) -> Pattern:
	var chart: Array[Array] = []
	for row: int in rows:
		chart.append(Knitted.repeat([StitchTypes.PURL if row % 2 == 1 else StitchTypes.KNIT], width))
	return Pattern.new(ProductTemplates.DISHCLOTH, false, width, chart, Yarn.Weight.WORSTED)


func _open(pattern: Pattern) -> Project:
	return _open_project(Project.from_pattern(pattern))


func _open_project(project: Project) -> Project:
	_screen = CreationModeScreen.new()
	_screen.open(project)
	add_to_tree(_screen)
	return project


## Presses and releases `key` `times` times.
func _press(key: Key, times: int = 1) -> void:
	for i: int in times:
		_send_key(key, true)
		_send_key(key, false)


func _send_key(key: Key, pressed: bool, echo: bool = false) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	event.echo = echo
	(Engine.get_main_loop() as SceneTree).root.push_input(event)
