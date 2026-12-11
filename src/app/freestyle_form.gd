class_name FreestyleForm
extends VBoxContainer
## The main menu's Freestyle entry: pick a Product Template (which fixes the
## construction method), a cast-on count and a yarn, then start knitting with
## no pattern. Picking a template sets the cast-on count to the template's.

signal start_requested(setup: FreestyleSetup)

const START_TEXT := "Start freestyle"
const MAX_CAST_ON := DesignModeScreen.MAX_CAST_ON
const TEXT_COLOUR := Color(0.22, 0.17, 0.14)

## Each Product Template's starting pattern, in ProductTemplates.ids() order.
var _templates: Array[Pattern] = []
var _template: OptionButton
var _cast_on: SpinBox
var _weight: OptionButton
var _colour: Color = YarnChoices.COLOURS[0]
var _swatches: Array[Button] = []


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	add_child(grid)

	grid.add_child(_label("Make a"))
	_template = OptionButton.new()
	_template.name = "Template"
	for template: StringName in ProductTemplates.ids():
		var pattern: Pattern = ProductTemplates.create(template)
		_templates.append(pattern)
		_template.add_item("%s (%s)" % [pattern.title(), "in the round" if pattern.in_the_round else "flat"])
	_template.item_selected.connect(func(index: int) -> void: _cast_on.value = _templates[index].cast_on_count)
	_template.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(_template)

	grid.add_child(_label("Cast on"))
	_cast_on = SpinBox.new()
	_cast_on.name = "CastOn"
	_cast_on.min_value = 1
	_cast_on.max_value = MAX_CAST_ON
	_cast_on.step = 1
	_cast_on.value = _templates[0].cast_on_count
	grid.add_child(_cast_on)

	grid.add_child(_label("Yarn"))
	_weight = YarnChoices.weight_picker(Yarn.Weight.WORSTED)
	_weight.name = "YarnWeight"
	grid.add_child(_weight)

	var swatches: HBoxContainer = HBoxContainer.new()
	add_child(swatches)
	for i: int in YarnChoices.COLOURS.size():
		var colour: Color = YarnChoices.COLOURS[i]
		var swatch: Button = YarnChoices.swatch(colour)
		swatch.name = "Colour%d" % i
		swatch.pressed.connect(func() -> void: _choose_colour(colour))
		swatches.add_child(swatch)
		_swatches.append(swatch)
	_choose_colour(_colour)

	var start: Button = Button.new()
	start.text = START_TEXT
	start.pressed.connect(func() -> void: start_requested.emit(_setup()))
	add_child(start)


## The Freestyle setup the controls show.
func _setup() -> FreestyleSetup:
	return FreestyleSetup.new(ProductTemplates.ids()[_template.selected], int(_cast_on.value),
		Yarn.new(_colour, YarnChoices.WEIGHTS[_weight.selected]))


func _choose_colour(colour: Color) -> void:
	_colour = colour
	for i: int in _swatches.size():
		_swatches[i].button_pressed = YarnChoices.COLOURS[i] == colour


func _label(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", TEXT_COLOUR)
	return label
