class_name YarnChoices
extends RefCounted
## The yarns a player can pick from (Design Mode, Freestyle): colours as
## swatches and the yarn weights, thinnest first.

const COLOURS: Array[Color] = [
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
const SELECTED_COLOUR := Color(0.1, 0.45, 0.85)
const SWATCH_SIZE := 32.0


## E.g. "Worsted".
static func weight_name(weight: Yarn.Weight) -> String:
	return String(Yarn.Weight.find_key(weight)).capitalize()


## A yarn weight picker listing WEIGHTS, with `selected` chosen.
static func weight_picker(selected: Yarn.Weight) -> OptionButton:
	var picker: OptionButton = OptionButton.new()
	for weight: Yarn.Weight in WEIGHTS:
		picker.add_item(weight_name(weight))
	picker.select(WEIGHTS.find(selected))
	return picker


## A toggle button showing `colour`, outlined while pressed.
static func swatch(colour: Color) -> Button:
	var button: Button = Button.new()
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(SWATCH_SIZE, SWATCH_SIZE)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = colour
		style.set_corner_radius_all(6)
		if state.contains("pressed"):
			style.set_border_width_all(3)
			style.border_color = SELECTED_COLOUR
		button.add_theme_stylebox_override(state, style)
	return button
