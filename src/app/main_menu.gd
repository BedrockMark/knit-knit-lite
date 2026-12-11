class_name MainMenu
extends Control
## The main menu, in two columns. Knit: start a Creation Mode project from a
## Product Template's pattern, start a Freestyle project (no pattern), or go
## back to a project in progress. Design: start a new pattern from a Product
## Template in Design Mode, or reopen a saved one. Below them, the Gallery of
## finished products.

signal new_project_requested(template: StringName)
signal freestyle_requested(setup: FreestyleSetup)
signal continue_requested(project_id: String)
signal new_pattern_requested(template: StringName)
signal pattern_requested(pattern_id: String)
signal gallery_requested

const BACKGROUND := Color(0.95, 0.92, 0.86)
const TEXT_COLOUR := Color(0.22, 0.17, 0.14)
const PROBLEM_COLOUR := Color(0.7, 0.2, 0.15)
const COLUMN_WIDTH := 400.0
const TEMPLATE_BLURBS: Dictionary[StringName, String] = {
	ProductTemplates.DISHCLOTH: "Dishcloth: garter, knitted flat",
	ProductTemplates.SCARF: "Scarf: k2, p2 ribbing, knitted flat",
	ProductTemplates.BEANIE: "Beanie: ribbed brim and crown, knitted in the round",
}

## Saved projects in progress, titled with their progress (e.g. "Scarf, row 12");
## one that cannot be opened is listed, disabled, with the reason.
var projects_in_progress: Array[SaveFolder.Entry] = []
## Saved patterns, listed the same way.
var patterns: Array[SaveFolder.Entry] = []
var products_made: int = 0
## Shown above everything else, e.g. why a project could not be opened.
var message: String = ""


## The text of the button that starts a new pattern from `template` in Design Mode.
static func new_pattern_text(template: StringName) -> String:
	return "New %s pattern" % String(template)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background: ColorRect = ColorRect.new()
	background.color = BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var centre: CenterContainer = CenterContainer.new()
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(centre)
	var page: VBoxContainer = VBoxContainer.new()
	page.add_theme_constant_override("separation", 16)
	centre.add_child(page)
	page.add_child(_label("Knit Knit Lite", 40))
	if not message.is_empty():
		var note: Label = _label(message, 16)
		note.add_theme_color_override("font_color", PROBLEM_COLOUR)
		_wrap(note, 2.0 * COLUMN_WIDTH)
		page.add_child(note)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 40)
	page.add_child(columns)
	columns.add_child(_knit_column())
	columns.add_child(_design_column())
	var gallery: Button = _button(_gallery_text(), func() -> void: gallery_requested.emit())
	gallery.add_theme_font_size_override("font_size", 20)
	page.add_child(gallery)


## E.g. "Gallery: 3 products".
func _gallery_text() -> String:
	if products_made == 0:
		return "Gallery: nothing yet"
	return "Gallery: %d product%s" % [products_made, "" if products_made == 1 else "s"]


func _knit_column() -> VBoxContainer:
	var column: VBoxContainer = _column()
	column.add_child(_label("Start a new project", 20))
	for template: StringName in ProductTemplates.ids():
		column.add_child(_button(TEMPLATE_BLURBS.get(template, String(template).capitalize()),
			func() -> void: new_project_requested.emit(template)))
	column.add_child(_label("Knit freestyle", 20))
	var freestyle: FreestyleForm = FreestyleForm.new()
	freestyle.start_requested.connect(func(setup: FreestyleSetup) -> void: freestyle_requested.emit(setup))
	column.add_child(freestyle)
	if not projects_in_progress.is_empty():
		column.add_child(_label("Continue knitting", 20))
		for entry: SaveFolder.Entry in projects_in_progress:
			column.add_child(_entry_button(entry, func() -> void: continue_requested.emit(entry.id)))
	return column


func _design_column() -> VBoxContainer:
	var column: VBoxContainer = _column()
	column.add_child(_label("Design a pattern", 20))
	for template: StringName in ProductTemplates.ids():
		column.add_child(_button(new_pattern_text(template), func() -> void: new_pattern_requested.emit(template)))
	if not patterns.is_empty():
		column.add_child(_label("Your patterns", 20))
		for entry: SaveFolder.Entry in patterns:
			column.add_child(_entry_button(entry, func() -> void: pattern_requested.emit(entry.id)))
	return column


## A saved file's button: opens it, or shows (disabled) why it cannot be opened.
func _entry_button(entry: SaveFolder.Entry, open: Callable) -> Button:
	if entry.error.is_empty():
		return _button(entry.title, open)
	var button: Button = _button(entry.error, func() -> void: pass)
	button.disabled = true
	_wrap(button, COLUMN_WIDTH)
	return button


func _column() -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size.x = COLUMN_WIDTH
	return column


func _button(text: String, pressed: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.pressed.connect(pressed)
	return button


## Wraps long text (messages, reasons a file cannot be opened) to `width`.
func _wrap(control: Control, width: float) -> void:
	control.custom_minimum_size.x = width
	if control is Label:
		(control as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif control is Button:
		(control as Button).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT_COLOUR)
	return label
