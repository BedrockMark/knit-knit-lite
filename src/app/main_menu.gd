class_name MainMenu
extends Control
## The main menu: start a Creation Mode project from a Product Template's
## pattern, or go back to a project in progress.

signal new_project_requested(template: StringName)
signal continue_requested(index: int)

const BACKGROUND := Color(0.95, 0.92, 0.86)
const TEXT_COLOUR := Color(0.22, 0.17, 0.14)
const TEMPLATE_BLURBS: Dictionary[StringName, String] = {
	ProductTemplates.DISHCLOTH: "Dishcloth: garter, knitted flat",
	ProductTemplates.SCARF: "Scarf: k2, p2 ribbing, knitted flat",
	ProductTemplates.BEANIE: "Beanie: ribbed brim and crown, knitted in the round",
}

## One line per project in progress, e.g. "Scarf, row 12".
var projects_in_progress: PackedStringArray = PackedStringArray()
var products_made: int = 0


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
	column.add_child(_label("Start a new project", 20))
	for template: StringName in ProductTemplates.ids():
		var button: Button = Button.new()
		button.text = TEMPLATE_BLURBS.get(template, String(template).capitalize())
		button.pressed.connect(func() -> void: new_project_requested.emit(template))
		column.add_child(button)
	if not projects_in_progress.is_empty():
		column.add_child(_label("Continue knitting", 20))
		for i: int in projects_in_progress.size():
			var button: Button = Button.new()
			button.text = projects_in_progress[i]
			button.pressed.connect(func() -> void: continue_requested.emit(i))
			column.add_child(button)
	if products_made > 0:
		column.add_child(_label("Products finished: %d" % products_made, 16))


func _label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT_COLOUR)
	return label
