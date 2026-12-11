class_name MainMenu
extends Control
## The main menu: start a Creation Mode project from a Product Template's
## pattern, or go back to a project in progress.

signal new_project_requested(template: StringName)
signal continue_requested(project_id: String)

const BACKGROUND := Color(0.95, 0.92, 0.86)
const TEXT_COLOUR := Color(0.22, 0.17, 0.14)
const PROBLEM_COLOUR := Color(0.7, 0.2, 0.15)
const WRAP_WIDTH := 520.0
const TEMPLATE_BLURBS: Dictionary[StringName, String] = {
	ProductTemplates.DISHCLOTH: "Dishcloth: garter, knitted flat",
	ProductTemplates.SCARF: "Scarf: k2, p2 ribbing, knitted flat",
	ProductTemplates.BEANIE: "Beanie: ribbed brim and crown, knitted in the round",
}

## Saved projects in progress, titled with their progress (e.g. "Scarf, row 12");
## one that cannot be opened is listed, disabled, with the reason.
var projects_in_progress: Array[SaveFolder.Entry] = []
var products_made: int = 0
## Shown above everything else, e.g. why a project could not be opened.
var message: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background: ColorRect = ColorRect.new()
	background.color = BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	centre.add_child(column)
	column.add_child(_label("Knit Knit Lite", 40))
	if not message.is_empty():
		var note: Label = _label(message, 16)
		note.add_theme_color_override("font_color", PROBLEM_COLOUR)
		_wrap(note)
		column.add_child(note)
	column.add_child(_label("Start a new project", 20))
	for template: StringName in ProductTemplates.ids():
		var button: Button = Button.new()
		button.text = TEMPLATE_BLURBS.get(template, String(template).capitalize())
		button.pressed.connect(func() -> void: new_project_requested.emit(template))
		column.add_child(button)
	if not projects_in_progress.is_empty():
		column.add_child(_label("Continue knitting", 20))
		for entry: SaveFolder.Entry in projects_in_progress:
			var button: Button = Button.new()
			if entry.error.is_empty():
				button.text = entry.title
				button.pressed.connect(func() -> void: continue_requested.emit(entry.id))
			else:
				button.text = entry.error
				button.disabled = true
				_wrap(button)
			column.add_child(button)
	if products_made > 0:
		column.add_child(_label("Products finished: %d" % products_made, 16))


## Wraps long text (messages, reasons a project cannot be opened) to the menu's width.
func _wrap(control: Control) -> void:
	control.custom_minimum_size.x = WRAP_WIDTH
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
