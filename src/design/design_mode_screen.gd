class_name DesignModeScreen
extends Control
## The Design Mode screen: edits a Pattern on its chart through a PatternEditor.
## The chart (live stitch counts, the first row that does not add up outlined)
## fills the screen; beside it the stitch to paint with, the cast-on and row
## counts, the yarn and stripes, the finished size and the read-only Written
## Instructions. Undo and redo (Ctrl+Z, Ctrl+Y). Preview knits the pattern and
## shows the fully relaxed product in 3D; Knit this starts a Creation Mode
## Project. Only a pattern whose rows add up can be previewed or knitted.

## The player asked to go back to the main menu (after deciding about unsaved changes).
signal menu_requested
## Save the pattern (as pattern_id(), or under a new id when it has none), then call show_saved().
signal save_requested
## Start a Creation Mode Project knitting `pattern`.
signal knit_requested(pattern: Pattern)

const BACKGROUND := StageLighting.BACKGROUND
const PANEL_COLOUR := Color(0.99, 0.96, 0.9, 0.95)
const TEXT_COLOUR := Color(0.22, 0.17, 0.14)
const PROBLEM_COLOUR := Color(0.7, 0.2, 0.15)
const QUIET_COLOUR := Color(0.45, 0.4, 0.36)
const SELECTED_COLOUR := Color(0.1, 0.45, 0.85)
const SIDE_WIDTH := 340.0
const MAX_CAST_ON := 200
const MAX_ROWS := 400
const YARN_COLOURS: Array[Color] = [
	Pattern.DEFAULT_COLOUR,
	Color(0.93, 0.87, 0.76),
	Color(0.95, 0.72, 0.35),
	Color(0.55, 0.7, 0.5),
	Color(0.4, 0.6, 0.75),
	Color(0.55, 0.45, 0.7),
	Color(0.45, 0.3, 0.25),
	Color(0.3, 0.3, 0.33),
]
const WEIGHTS: Array[Yarn.Weight] = [Yarn.Weight.FINGERING, Yarn.Weight.WORSTED, Yarn.Weight.BULKY]

var _editor: PatternEditor
var _pattern_id: String = ""
## The pattern as last saved (or opened), to tell whether there are unsaved changes.
var _saved_json: String = ""
## What painting a cell puts there: a stitch type id or Pattern.NO_STITCH.
var _brush: StringName = StitchTypes.KNIT
var _colour: Color = Pattern.DEFAULT_COLOUR
var _painting: bool = false
## What to do once unsaved changes are saved or let go.
var _after_unsaved_question: Callable

var _background: ColorRect
var _editing: Control
var _scroll: ScrollContainer
var _chart: ChartEditorView
var _name: LineEdit
var _status: Label
var _undo_button: Button
var _redo_button: Button
var _preview_button: Button
var _knit_button: Button
var _cast_on: SpinBox
var _rows: SpinBox
var _weight: OptionButton
var _size: Label
var _instructions: TextEdit
var _brush_buttons: Dictionary[StringName, Button] = {}
var _colour_buttons: Dictionary[Color, Button] = {}
var _swatches: GridContainer
var _unsaved: PanelContainer
var _unsaved_text: Label

## The preview being knitted, shown once done; null when none is.
var _preview_job: PreviewJob
var _previewing: bool = false
var _preview_stage: Node3D
var _preview_note: Label


## Sets the pattern to edit and the id it is saved under ("" if not saved yet);
## call before adding the screen to the tree.
func open(pattern: Pattern, pattern_id: String = "") -> void:
	_editor = PatternEditor.new(pattern)
	_pattern_id = pattern_id
	_saved_json = SaveFormat.pattern_to_json(_editor.pattern())
	_colour = pattern.row_colours[0] if not pattern.row_colours.is_empty() else Pattern.DEFAULT_COLOUR


## The pattern as edited so far.
func pattern() -> Pattern:
	return _editor.pattern()


func pattern_id() -> String:
	return _pattern_id


## Tells the screen the pattern was saved under `id`, or could not be ("").
func show_saved(id: String) -> void:
	if id.is_empty():
		_status.text = "The pattern could not be saved."
		_status.add_theme_color_override("font_color", PROBLEM_COLOUR)
		return
	_pattern_id = id
	_saved_json = SaveFormat.pattern_to_json(_editor.pattern())
	_show_status()


func has_unsaved_changes() -> bool:
	return SaveFormat.pattern_to_json(_editor.pattern()) != _saved_json


func _ready() -> void:
	assert(_editor != null, "open() a pattern first")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background = ColorRect.new()
	_background.color = BACKGROUND
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_background)
	_build_top_bar()
	_build_editing_area()
	_build_unsaved_question()
	_show_pattern()
	# Row 1 is at the bottom: start scrolled down to it.
	await get_tree().process_frame
	if is_inside_tree():
		_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


func _exit_tree() -> void:
	_abandon_preview_job()


func _process(_delta: float) -> void:
	if _preview_job != null and _preview_job.is_done():
		var job: PreviewJob = _preview_job
		_preview_job = null
		_show_preview(job)


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or not key.is_command_or_control_pressed() or _previewing:
		return
	if key.keycode == KEY_Z and not key.shift_pressed:
		_undo()
	elif key.keycode == KEY_Y or (key.keycode == KEY_Z and key.shift_pressed):
		_redo()
	elif key.keycode == KEY_S:
		_save()
	else:
		return
	get_viewport().set_input_as_handled()


# --- Editing ------------------------------------------------------------------

## Paints one cell; everything but the chart catches up when the stroke ends
## (Written Instructions take too long to redo for every cell of a drag).
## Dragging passes over "no stitch" cells (e.g. the stitch a decrease just took);
## pressing on one paints it.
func _paint(row: int, column: int) -> void:
	if _painting and _brush != Pattern.NO_STITCH and _editor.pattern().chart[row - 1][column] == Pattern.NO_STITCH:
		return
	if not _painting:
		_painting = true
		_editor.begin_stroke()
	_editor.set_cell(row, column, _brush)
	_chart.show_pattern(_editor.pattern())


func _end_stroke() -> void:
	_painting = false
	_editor.end_stroke()
	_show_details()


func _undo() -> void:
	if _editor.undo():
		_show_pattern()


func _redo() -> void:
	if _editor.redo():
		_show_pattern()


## Runs an edit (a PatternEditor call) and shows its result.
func _edit(change: Callable) -> void:
	change.call()
	_show_pattern()


func _choose_brush(brush: StringName) -> void:
	_brush = brush
	for id: StringName in _brush_buttons:
		_brush_buttons[id].button_pressed = id == brush


func _choose_colour(colour: Color) -> void:
	_colour = colour
	for swatch: Color in _colour_buttons:
		_colour_buttons[swatch].button_pressed = swatch == colour


## Brings the chart and everything derived from the pattern up to date.
func _show_pattern() -> void:
	_chart.show_pattern(_editor.pattern())
	_show_details()


## Everything derived from the pattern but the chart.
func _show_details() -> void:
	var pattern: Pattern = _editor.pattern()
	_cast_on.set_value_no_signal(pattern.cast_on_count)
	_rows.set_value_no_signal(pattern.chart.size())
	_weight.select(WEIGHTS.find(pattern.yarn_weight))
	for colour: Color in pattern.row_colours:
		if not _colour_buttons.has(colour):
			_add_swatch(colour)
	var size: Vector2 = pattern.finished_size_cm()
	_size.text = ("Finished size: %.0f cm around, %.0f cm tall" if pattern.in_the_round
		else "Finished size: %.0f cm wide, %.0f cm long") % [size.x, size.y]
	_instructions.text = "\n".join(WrittenInstructions.for_pattern(pattern))
	_undo_button.disabled = not _editor.can_undo()
	_redo_button.disabled = not _editor.can_redo()
	var knittable: bool = pattern.check().is_valid()
	_preview_button.disabled = not knittable and not _previewing
	_knit_button.disabled = not knittable
	_show_status()


func _show_status() -> void:
	var check: PatternCheck = _editor.pattern().check()
	var colour: Color = QUIET_COLOUR
	if not check.is_valid():
		_status.text = "Cannot be knitted: %s." % check.reason
		colour = PROBLEM_COLOUR
	elif has_unsaved_changes():
		_status.text = "Unsaved changes"
	else:
		_status.text = "Saved" if not _pattern_id.is_empty() else ""
	_status.add_theme_color_override("font_color", colour)


# --- Saving and leaving -------------------------------------------------------

## Asks the App to save; returns whether the pattern is now saved.
func _save() -> bool:
	save_requested.emit()
	return not has_unsaved_changes()


## Runs `then` once the player has saved or let go of unsaved changes.
func _after_saving_or_not(then: Callable) -> void:
	if not has_unsaved_changes():
		then.call()
		return
	_after_unsaved_question = then
	_unsaved_text.text = "Save the changes to %s first?" % _editor.pattern().title()
	_unsaved.visible = true


func _answer_unsaved_question(save: bool) -> void:
	_unsaved.visible = false
	if save and not _save():
		return
	_after_unsaved_question.call()


func _knit_this() -> void:
	if _editor.pattern().check().is_valid():
		_after_saving_or_not(func() -> void: knit_requested.emit(_editor.pattern().copy()))


# --- Preview ------------------------------------------------------------------

func _toggle_preview() -> void:
	if _previewing:
		_close_preview()
	elif _editor.pattern().check().is_valid():
		_preview_job = PreviewJob.new(_editor.pattern())
		_set_previewing(true)
		_preview_note.text = "Knitting your %s..." % _editor.pattern().title().to_lower()


## Shows `job`'s knitted and relaxed product on a 3D stage behind the panels.
func _show_preview(job: PreviewJob) -> void:
	var pattern: Pattern = job.pattern
	var relaxer: FabricRelaxer = job.relaxer
	_preview_stage = Node3D.new()
	_preview_stage.name = "PreviewStage"
	add_child(_preview_stage)
	var renderer: FabricRenderer = FabricRenderer.new()
	_preview_stage.add_child(renderer)
	var stitch_size: Vector2 = pattern.yarn_for_row(1).stitch_size()
	renderer.show_fabric(job.graph, relaxer, stitch_size, pattern.round_colours())
	var bounds: AABB = AABB(relaxer.frame(0).position, Vector3.ZERO)
	for id: int in relaxer.size():
		bounds = bounds.expand(relaxer.frame(id).position)
	var camera: OrbitCamera = OrbitCamera.new()
	camera.target = bounds.get_center()
	camera.distance = bounds.get_longest_axis_size() * 1.6
	camera.min_distance = camera.distance * 0.2
	camera.max_distance = camera.distance * 5.0
	camera.near = 0.005
	camera.pitch_degrees = 20.0
	camera.yaw_degrees = 30.0 if pattern.in_the_round else 0.0
	_preview_stage.add_child(camera)
	StageLighting.add_to(_preview_stage)
	var size: Vector2 = pattern.finished_size_cm()
	_preview_note.text = "Preview: %s, %.0f × %.0f cm. Drag to turn it, scroll to zoom." % [
		pattern.title(), size.x, size.y]


func _close_preview() -> void:
	_abandon_preview_job()
	if _preview_stage != null:
		_preview_stage.queue_free()
		_preview_stage = null
	_set_previewing(false)


## A preview still knitting finishes in the background and is not shown.
func _abandon_preview_job() -> void:
	if _preview_job != null:
		_preview_job.abandon(get_tree())
		_preview_job = null


func _set_previewing(previewing: bool) -> void:
	_previewing = previewing
	_editing.visible = not previewing
	_background.visible = not previewing
	_preview_note.visible = previewing
	_preview_button.text = "Back to the chart" if previewing else "Preview"
	_preview_button.disabled = false
	_undo_button.disabled = previewing or not _editor.can_undo()
	_redo_button.disabled = previewing or not _editor.can_redo()
	if not previewing:
		_show_details()


# --- Building the screen ------------------------------------------------------

func _build_top_bar() -> void:
	var top: PanelContainer = _panel()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 8)
	add_child(top)
	var column: VBoxContainer = VBoxContainer.new()
	top.add_child(column)
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	column.add_child(bar)
	bar.add_child(_button("Menu", func() -> void: _after_saving_or_not(func() -> void: menu_requested.emit())))
	bar.add_child(_label("Design Mode", 20))
	_name = LineEdit.new()
	_name.text = _editor.pattern().name
	_name.placeholder_text = _editor.pattern().title()
	_name.custom_minimum_size.x = 200.0
	_name.text_changed.connect(func(text: String) -> void:
		_editor.set_name(text)
		_show_status())
	bar.add_child(_name)
	bar.add_child(_button("Save", func() -> void: _save()))
	_undo_button = _button("Undo", _undo)
	bar.add_child(_undo_button)
	_redo_button = _button("Redo", _redo)
	bar.add_child(_redo_button)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	_preview_button = _button("Preview", _toggle_preview)
	bar.add_child(_preview_button)
	_knit_button = _button("Knit this", _knit_this)
	bar.add_child(_knit_button)
	_status = _label("", 14)
	column.add_child(_status)
	_preview_note = _label("", 16)
	_preview_note.visible = false
	column.add_child(_preview_note)


func _build_editing_area() -> void:
	_editing = HBoxContainer.new()
	_editing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_editing.offset_top = 96.0
	_editing.offset_left = 8.0
	_editing.offset_right = -8.0
	_editing.offset_bottom = -8.0
	_editing.add_theme_constant_override("separation", 8)
	add_child(_editing)

	var chart_panel: PanelContainer = _panel()
	chart_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_editing.add_child(chart_panel)
	_scroll = ScrollContainer.new()
	chart_panel.add_child(_scroll)
	_chart = ChartEditorView.new()
	_scroll.add_child(_chart)
	_chart.cell_painted.connect(_paint)
	_chart.stroke_finished.connect(_end_stroke)
	_chart.row_swatch_pressed.connect(func(row: int) -> void:
		_edit(func() -> void: _editor.set_row_colour(row, _colour)))

	var side_panel: PanelContainer = _panel()
	side_panel.custom_minimum_size.x = SIDE_WIDTH
	_editing.add_child(side_panel)
	var side_scroll: ScrollContainer = ScrollContainer.new()
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_panel.add_child(side_scroll)
	var side: VBoxContainer = VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	side_scroll.add_child(side)
	_build_brushes(side)
	_build_size_controls(side)
	_build_yarn_controls(side)
	side.add_child(_label("Written Instructions", 16))
	_instructions = TextEdit.new()
	_instructions.editable = false
	_instructions.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_instructions.add_theme_color_override("font_readonly_color", TEXT_COLOUR)
	var paper: StyleBoxFlat = StyleBoxFlat.new()
	paper.bg_color = Color(1.0, 0.99, 0.96)
	paper.set_corner_radius_all(6)
	paper.set_content_margin_all(8)
	_instructions.add_theme_stylebox_override("read_only", paper)
	_instructions.custom_minimum_size.y = 220.0
	side.add_child(_instructions)


func _build_brushes(side: VBoxContainer) -> void:
	side.add_child(_label("Paint the chart with", 16))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	side.add_child(grid)
	var brushes: Array[StringName] = StitchTypes.ids()
	brushes.append(Pattern.NO_STITCH)
	for brush: StringName in brushes:
		var button: Button = _button(
			"no stitch" if brush == Pattern.NO_STITCH else StitchTypes.get_type(brush).abbreviation,
			func() -> void: _choose_brush(brush))
		button.toggle_mode = true
		button.custom_minimum_size.x = 72.0
		grid.add_child(button)
		_brush_buttons[brush] = button
	_choose_brush(_brush)


func _build_size_controls(side: VBoxContainer) -> void:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	side.add_child(grid)
	grid.add_child(_label("Cast on", 14))
	_cast_on = _spin_box(MAX_CAST_ON, func(value: int) -> void: _editor.set_cast_on_count(value))
	grid.add_child(_cast_on)
	grid.add_child(_label("Rounds" if _editor.pattern().in_the_round else "Rows", 14))
	_rows = _spin_box(MAX_ROWS, func(value: int) -> void: _editor.set_row_count(value))
	grid.add_child(_rows)
	_size = _label("", 14)
	side.add_child(_size)


func _build_yarn_controls(side: VBoxContainer) -> void:
	side.add_child(_label("Yarn", 16))
	_weight = OptionButton.new()
	for weight: Yarn.Weight in WEIGHTS:
		_weight.add_item(String(Yarn.Weight.find_key(weight)).capitalize())
	_weight.item_selected.connect(func(index: int) -> void:
		_edit(func() -> void: _editor.set_yarn_weight(WEIGHTS[index])))
	side.add_child(_weight)
	_swatches = GridContainer.new()
	_swatches.columns = 8
	side.add_child(_swatches)
	for colour: Color in YARN_COLOURS:
		_add_swatch(colour)
	_choose_colour(_colour)
	side.add_child(_button("Knit the whole pattern in this colour", func() -> void:
		_edit(func() -> void: _editor.set_colour(_colour))))
	var hint: Label = _label("For a stripe, click the swatch beside a row on the chart.", 13)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", QUIET_COLOUR)
	side.add_child(hint)


func _add_swatch(colour: Color) -> void:
	var button: Button = Button.new()
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(32.0, 32.0)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = colour
		style.set_corner_radius_all(6)
		if state.contains("pressed"):
			style.set_border_width_all(3)
			style.border_color = SELECTED_COLOUR
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(func() -> void: _choose_colour(colour))
	_swatches.add_child(button)
	_colour_buttons[colour] = button
	button.button_pressed = colour == _colour


func _build_unsaved_question() -> void:
	_unsaved = _panel()
	_unsaved.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_unsaved.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_unsaved.grow_vertical = Control.GROW_DIRECTION_BOTH
	_unsaved.visible = false
	add_child(_unsaved)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_unsaved.add_child(box)
	_unsaved_text = _label("", 18)
	box.add_child(_unsaved_text)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	box.add_child(buttons)
	buttons.add_child(_button("Save", func() -> void: _answer_unsaved_question(true)))
	buttons.add_child(_button("Don't save", func() -> void: _answer_unsaved_question(false)))
	buttons.add_child(_button("Keep editing", func() -> void: _unsaved.visible = false))


func _spin_box(maximum: int, change: Callable) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = 1
	spin.max_value = maximum
	spin.step = 1
	spin.value_changed.connect(func(value: float) -> void: _edit(func() -> void: change.call(int(value))))
	return spin


func _panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = PANEL_COLOUR
	style.set_corner_radius_all(10)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _button(text: String, pressed: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(pressed)
	return button


func _label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT_COLOUR)
	return label
