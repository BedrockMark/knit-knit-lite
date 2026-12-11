class_name CreationModeScreen
extends Control
## The Creation Mode screen: knits a Project one key press per stitch. The 3D
## work in progress fills the screen and relaxes incrementally after every
## stitch; the chart (current stitch outlined), the next-action hint, row and
## stitch counters and the Stitch Palette sit around it. Flat work turns at the
## end of each row. Backspace tinks. Binding off the last stitch makes a Product
## (or, bound off straight from the cast-on, an empty project that keeps nothing).
## A Freestyle project has no target chart and no next-action hint: the chart
## panel shows the stitches made so far, and any stitch is accepted.

## An action was made or tinked (emitted before `product_made` or `emptied` on the last bind-off).
signal project_changed
## The project's last stitch was bound off.
signal product_made(product: Product)
## The project's last stitch was bound off straight from the cast-on: it is
## empty and makes no Product.
signal emptied
## The player asked to go back to the main menu.
signal menu_requested
## The player asked to see the Product just made in the Gallery.
signal gallery_requested

const TURN_SECONDS := 0.4
const CAMERA_FOLLOW_RATE := 4.0
const PANEL_COLOUR := Color(0.99, 0.96, 0.9, 0.92)
const TEXT_COLOUR := Color(0.22, 0.17, 0.14)
const HINT_COLOUR := Color(0.1, 0.45, 0.85)
const PROBLEM_COLOUR := Color(0.7, 0.2, 0.15)
## Shown in place of the next-action hint while knitting Freestyle.
const FREESTYLE_HINT := "Freestyle: make any stitch"

var _project: Project
var _stitch_size: Vector2
## Yarn colour per round: the cast-on in row 1's yarn, then one per chart row.
var _round_colours: PackedColorArray
## Stitches on the needle after each chart row (the pattern does not change
## while knitting); empty in Freestyle.
var _row_stitch_counts: PackedInt32Array
var _relaxer: FabricRelaxer
var _renderer: FabricRenderer
## Turns the work about its vertical centre line.
var _pivot: Node3D
var _camera: OrbitCamera
var _camera_goal: Vector3
var _chart: ChartView
var _palette: StitchPalette
var _title: Label
var _counter: Label
var _hint: Label
var _save_problem: Label
var _completion: PanelContainer
var _completion_text: Label
var _gallery_button: Button
var _fps_label: Label
var _showing_wrong_side: bool = false
var _turn: Tween


## Sets the project to knit; call before adding the screen to the tree.
func open(project: Project) -> void:
	_project = project


func project() -> Project:
	return _project


## Tells the player the project could not be saved (`message`), or clears that once saved.
func show_save_problem(message: String) -> void:
	_save_problem.text = message
	_save_problem.visible = not message.is_empty()
	# A finished product that could not be saved is not in the Gallery to see.
	_gallery_button.visible = _project.is_finished() and not _project.is_empty() and message.is_empty()


func save_problem() -> String:
	return _save_problem.text


## The next-action hint as shown (in Freestyle, the note shown in its place).
func hint() -> String:
	return _hint.text


func _ready() -> void:
	assert(_project != null, "open() a project first")
	KnittingInput.ensure_actions()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stitch_size = _project.stitch_size()
	_round_colours = _project.round_colours()
	_row_stitch_counts = PackedInt32Array() if _project.is_freestyle() else _project.pattern.row_stitch_counts()
	_relaxer = FabricRelaxer.new(_stitch_size)
	_build_stage()
	_build_panels()
	_showing_wrong_side = _project.session.is_wrong_side()
	_pivot.rotation.y = PI if _showing_wrong_side else 0.0
	_show_progress()
	_camera.target = _camera_goal
	_camera.refresh()
	if _project.is_finished():
		_show_completion()


func _unhandled_input(event: InputEvent) -> void:
	if _project.is_finished():
		return
	if KnittingInput.is_tink(event):
		get_viewport().set_input_as_handled()
		if _project.session.tink() == KnittingSession.Result.ACCEPTED:
			_show_progress()
			project_changed.emit()
		return
	var action: StringName = KnittingInput.session_action_for(event)
	if action.is_empty():
		return
	get_viewport().set_input_as_handled()
	if _project.session.apply(action) != KnittingSession.Result.ACCEPTED:
		return
	_show_progress()
	project_changed.emit()
	if _project.is_finished():
		_show_completion()
		if _project.is_empty():
			emptied.emit()
		else:
			product_made.emit(_project.to_product())


func _process(delta: float) -> void:
	_camera.target = _camera.target.lerp(_camera_goal, 1.0 - exp(-CAMERA_FOLLOW_RATE * delta))
	_camera.refresh()
	if _fps_label != null:
		_fps_label.text = "%d fps" % Engine.get_frames_per_second()


## Brings the work, the chart and the counters up to date after an action or tink.
func _show_progress() -> void:
	var session: KnittingSession = _project.session
	var graph: StitchGraph = session.stitch_graph()
	_relaxer.relax_incrementally(graph)
	_renderer.show_fabric(graph, _relaxer, _stitch_size, _round_colours, _relaxer.first_changed_id())
	var marked: PackedInt32Array = PackedInt32Array()
	for deviation: Deviation in session.deviations():
		marked.append(deviation.stitch_id)
	_renderer.show_deviation_beads(marked, _relaxer, _stitch_size)
	if not _project.in_the_round() and session.is_wrong_side() != _showing_wrong_side:
		_turn_work(session.is_wrong_side())
	if graph.size() > 0:
		var newest: Vector3 = _relaxer.frame(graph.size() - 1).position
		_camera_goal = Vector3(_pivot.position.x, newest.y, _pivot.position.z)
	_chart.refresh()
	_palette.highlight(session.expected_action())
	_counter.text = _counter_text()
	_hint.text = _hint_text()


## Turns the work so the side being worked faces the knitter.
func _turn_work(wrong_side: bool) -> void:
	_showing_wrong_side = wrong_side
	if _turn != null:
		_turn.kill()
	_turn = create_tween()
	_turn.tween_property(_pivot, "rotation:y", PI if wrong_side else 0.0, TURN_SECONDS) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _counter_text() -> String:
	var session: KnittingSession = _project.session
	var made: int = session.stitch_position()
	match session.phase():
		KnittingSession.Phase.CASTING_ON:
			return "Cast on %d of %d" % [made, _project.cast_on_count()]
		KnittingSession.Phase.BINDING_OFF, KnittingSession.Phase.FINISHED:
			return "Bind off %d of %d" % [made, made + session.loops_left()]
	var row_word: String = "Round" if _project.in_the_round() else "Row"
	var round_index: int = session.current_round()
	var side: String = "" if _project.in_the_round() else (" (wrong side)" if session.is_wrong_side() else " (right side)")
	if _project.is_freestyle():
		# As many stitches as there are loops to work, unless shaping changes that.
		var expected: int = made + session.loops_left()
		return "%s %d%s · stitch %d of %d" % [row_word, round_index, side, mini(made + 1, expected), expected]
	var rows: int = _project.pattern.chart.size()
	if round_index > rows:
		return "%s %d (after the chart) · stitch %d" % [row_word, round_index, made + 1]
	# The chart's count, unless Deviations left more stitches on the needles.
	var stitches: int = maxi(_row_stitch_counts[round_index - 1], made + session.loops_left())
	return "%s %d of %d%s · stitch %d of %d" % [row_word, round_index, rows, side, mini(made + 1, stitches), stitches]


func _hint_text() -> String:
	if _project.is_finished():
		return "Bound off!"
	var session: KnittingSession = _project.session
	if _project.is_freestyle() and session.phase() == KnittingSession.Phase.KNITTING:
		if session.can_make(KnittingSession.BIND_OFF):
			return "%s, or bind off (press %s)" % [FREESTYLE_HINT, KnittingInput.key_label(KnittingInput.input_action_for(KnittingSession.BIND_OFF))]
		return FREESTYLE_HINT
	var expected: StringName = session.expected_action()
	if expected.is_empty():
		return "Off the chart: knit any stitch"
	var key: String = KnittingInput.key_label(KnittingInput.input_action_for(expected))
	return "Next: %s   (press %s)" % [KnittingInput.action_name(expected), key]


func _show_completion() -> void:
	var deviations: int = _project.session.deviations().size()
	var kept: String = "no Deviations" if deviations == 0 else ("%d Deviation%s kept in the fabric" % [deviations, "" if deviations == 1 else "s"])
	var stitches: int = _project.session.stitch_graph().size()
	if _project.is_empty():
		_completion_text.text = "Empty!\nYour %s was bound off straight from the cast-on, so there is nothing to keep." % _title.text.to_lower()
	elif _project.is_freestyle():
		_completion_text.text = "Finished!\nYour %s is bound off: %d stitches." % [_title.text.to_lower(), stitches]
	else:
		_completion_text.text = "Finished!\nYour %s is bound off: %d stitches, %s." % [
			_title.text.to_lower(), stitches, kept]
	_gallery_button.visible = not _project.is_empty()
	_completion.visible = true


# --- Building the screen -----------------------------------------------------

func _build_stage() -> void:
	var stage: Node3D = Node3D.new()
	stage.name = "Stage"
	add_child(stage)
	_pivot = Node3D.new()
	_pivot.name = "Work"
	stage.add_child(_pivot)
	_renderer = FabricRenderer.new()
	_pivot.add_child(_renderer)
	var width: float = _project.cast_on_count() * _stitch_size.x
	# Roughly how wide the work looks: the row, or the diameter of the tube.
	var view_size: float = width / PI * 1.4 if _project.in_the_round() else width
	if not _project.in_the_round():
		# Turn about the centre of the cast-on row.
		var centre: float = (_project.cast_on_count() - 1) * _stitch_size.x * 0.5
		_pivot.position = Vector3(centre, 0.0, 0.0)
		_renderer.position = Vector3(-centre, 0.0, 0.0)
	_camera = OrbitCamera.new()
	_camera.pitch_degrees = 20.0
	_camera.yaw_degrees = 0.0
	_camera.distance = view_size * 0.9
	# The chart panel covers the left of the screen: show the work right of centre.
	_camera.side_shift = -0.2
	_camera.min_distance = view_size * 0.3
	_camera.max_distance = view_size * 8.0
	_camera.near = 0.005
	_camera_goal = _pivot.position
	stage.add_child(_camera)
	StageLighting.add_to(stage)


func _build_panels() -> void:
	var top: PanelContainer = _panel()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 8)
	add_child(top)
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 24)
	top.add_child(bar)
	var menu: Button = Button.new()
	menu.text = "Menu"
	menu.focus_mode = Control.FOCUS_NONE
	menu.pressed.connect(func() -> void: menu_requested.emit())
	bar.add_child(menu)
	_title = _label(_project.title(), 20)
	bar.add_child(_title)
	_counter = _label("", 16)
	bar.add_child(_counter)
	_save_problem = _label("", 16)
	_save_problem.add_theme_color_override("font_color", PROBLEM_COLOUR)
	_save_problem.visible = false
	bar.add_child(_save_problem)
	_hint = _label("", 20)
	_hint.add_theme_color_override("font_color", HINT_COLOUR)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(_hint)

	var chart_panel: PanelContainer = _panel()
	chart_panel.anchor_top = 0.0
	chart_panel.anchor_bottom = 1.0
	chart_panel.offset_left = 8.0
	chart_panel.offset_top = 64.0
	chart_panel.offset_right = 8.0 + 380.0
	chart_panel.offset_bottom = -8.0
	add_child(chart_panel)
	_chart = ChartView.new()
	_chart.clip_contents = true
	chart_panel.add_child(_chart)
	_chart.show_project(_project)

	var palette_panel: PanelContainer = _panel()
	palette_panel.anchor_left = 1.0
	palette_panel.anchor_right = 1.0
	palette_panel.offset_left = -8.0 - 190.0
	palette_panel.offset_right = -8.0
	palette_panel.offset_top = 64.0
	add_child(palette_panel)
	_palette = StitchPalette.new()
	palette_panel.add_child(_palette)

	_completion = _panel()
	_completion.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_completion.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_completion.grow_vertical = Control.GROW_DIRECTION_BOTH
	_completion.visible = false
	add_child(_completion)
	var completion_box: VBoxContainer = VBoxContainer.new()
	completion_box.add_theme_constant_override("separation", 16)
	_completion.add_child(completion_box)
	_completion_text = _label("", 20)
	_completion_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	completion_box.add_child(_completion_text)
	_gallery_button = Button.new()
	_gallery_button.text = "See it in the Gallery"
	_gallery_button.pressed.connect(func() -> void: gallery_requested.emit())
	completion_box.add_child(_gallery_button)
	var done: Button = Button.new()
	done.text = "Back to the menu"
	done.pressed.connect(func() -> void: menu_requested.emit())
	completion_box.add_child(done)

	if OS.is_debug_build():
		_fps_label = _label("", 12)
		_fps_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 8)
		_fps_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_fps_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
		add_child(_fps_label)


func _panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = PANEL_COLOUR
	style.set_corner_radius_all(10)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT_COLOUR)
	return label
