class_name StitchPalette
extends VBoxContainer
## The Stitch Palette: every action a key can make, with its key, the one the
## chart expects next highlighted.

const KEY_WIDTH := 64.0
const EXPECTED_COLOUR := Color(0.1, 0.45, 0.85)
const TEXT_COLOUR := Color(0.22, 0.17, 0.14)

## Session action (and KnittingInput.TINK) -> its row.
var _rows: Dictionary[StringName, Label] = {}
## The highlighted action; starts as one no row has, so the first call applies.
var _highlighted: StringName = &"-"


func _ready() -> void:
	var title: Label = Label.new()
	title.text = "Stitch Palette"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", TEXT_COLOUR)
	add_child(title)
	for action: StringName in KnittingInput.session_actions():
		_add_row(action, KnittingInput.input_action_for(action), KnittingInput.action_name(action))
	_add_row(KnittingInput.TINK, KnittingInput.TINK, "tink")


## Highlights the row for `action` (&"" for none).
func highlight(action: StringName) -> void:
	if action == _highlighted:
		return
	_highlighted = action
	for key: StringName in _rows:
		var label: Label = _rows[key]
		var expected: bool = key == action
		label.add_theme_color_override("font_color", EXPECTED_COLOUR if expected else TEXT_COLOUR)
		(label.get_parent().get_child(0) as Label).add_theme_color_override("font_color",
			EXPECTED_COLOUR if expected else TEXT_COLOUR)


func _add_row(key: StringName, input_action: StringName, name_text: String) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var key_label: Label = Label.new()
	key_label.text = KnittingInput.key_label(input_action)
	key_label.custom_minimum_size.x = KEY_WIDTH
	key_label.add_theme_color_override("font_color", TEXT_COLOUR)
	var name_label: Label = Label.new()
	name_label.text = name_text
	name_label.add_theme_color_override("font_color", TEXT_COLOUR)
	row.add_child(key_label)
	row.add_child(name_label)
	add_child(row)
	_rows[key] = name_label
