class_name GalleryScreen
extends Control
## The Gallery: every finished Product, newest first, with its name and
## template. The chosen one (at first the newest) is knitted again from its
## action log, relaxed and shown on its display stand on a slowly turning
## turntable: drag to orbit, scroll to zoom. An info panel shows its pattern,
## yarns and Deviations (which can be marked on the product). A screenshot of
## the product, panels hidden, is saved to the screenshot folder.

## The player asked to go back to the main menu.
signal menu_requested

const NOTHING_YET := "No products yet. Bind off a project and it will be shown here."
## The turntable's speed, in radians per second.
const TURN_SPEED := 0.35
const PANEL_COLOUR := Color(0.99, 0.96, 0.9, 0.92)
const TEXT_COLOUR := Color(0.22, 0.17, 0.14)
const PROBLEM_COLOUR := Color(0.7, 0.2, 0.15)
const PLATTER_COLOUR := Color(0.78, 0.74, 0.7)
const SIDE_WIDTH := 300.0
## Deviation beads are drawn this much bigger than in Creation Mode, to show at a distance.
const BEAD_SCALE := 2.5
## Deviations listed one by one; any more are counted.
const MAX_DEVIATIONS_LISTED := 12

var _saves: SaveFolder
var _screenshot_folder: String
var _job: ProductDisplayJob
var _product: Product
var _stand: DisplayStand
var _stage: Node3D
var _turntable: Node3D
var _renderer: FabricRenderer
var _turning: bool = true

var _panels: Array[Control] = []
var _list: VBoxContainer
var _info_panel: PanelContainer
var _info: VBoxContainer
var _note: Label
var _message: Label
var _screenshot_button: Button
var _turn_button: Button


## Sets where the products are and where screenshots go; call before adding the
## screen to the tree. The newest product is shown first.
func open(saves: SaveFolder, screenshot_folder: String) -> void:
	_saves = saves
	_screenshot_folder = screenshot_folder


## The text a product is listed with: its name, then its template unless the
## name already says it, e.g. "Bobble hat (beanie)" or "Freestyle scarf".
static func entry_text(entry: SaveFolder.Entry) -> String:
	if entry.template.is_empty() or entry.title.to_lower().contains(String(entry.template)):
		return entry.title
	return "%s (%s)" % [entry.title, entry.template]


## Waits until the chosen product is ready and shows it (or why it cannot be).
func finish_loading() -> void:
	if _job != null:
		_job.wait()
		_show_loaded()


## Saves `image` as a screenshot of the product and says where. Returns its path, or "".
func save_screenshot(image: Image) -> String:
	var title: String = _product.title() if _product != null else "gallery"
	var path: String = Screenshots.save(image, _screenshot_folder, title)
	if path.is_empty():
		_say("The screenshot could not be saved.", true)
	else:
		_say("Screenshot saved: %s" % ProjectSettings.globalize_path(path), false)
	return path


func _ready() -> void:
	assert(_saves != null, "open() the gallery first")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_panels()
	var entries: Array[SaveFolder.Entry] = _saves.products()
	entries.reverse()
	_fill_list(entries)
	if entries.is_empty():
		_show_note(NOTHING_YET)
		return
	_choose(entries[0].id)


func _exit_tree() -> void:
	if _job != null:
		_job.abandon(get_tree())
		_job = null


func _process(delta: float) -> void:
	if _job != null and _job.is_done():
		_show_loaded()
	if _turntable != null and _turning:
		_turntable.rotation.y = wrapf(_turntable.rotation.y + TURN_SPEED * delta, 0.0, TAU)


## Starts getting the product `id` ready to show.
func _choose(id: String) -> void:
	for button: Node in _list.get_children():
		(button as Button).set_pressed_no_signal(button.get_meta("product_id", "") == id)
	if _job != null:
		_job.abandon(get_tree())
	_clear_display()
	_job = ProductDisplayJob.new(_saves, id)
	_show_note("Knitting it again...")


func _show_loaded() -> void:
	var job: ProductDisplayJob = _job
	_job = null
	if not job.error.is_empty():
		_show_note(job.error)
		return
	_note.visible = false
	_product = job.product
	_stand = job.stand
	_build_display()
	_show_info()
	_screenshot_button.disabled = false
	_turn_button.disabled = false


func _clear_display() -> void:
	if _stage != null:
		_stage.free()
	_stage = null
	_turntable = null
	_renderer = null
	_product = null
	_stand = null
	for child: Node in _info.get_children():
		child.free()
	_info_panel.visible = false
	_screenshot_button.disabled = true
	_turn_button.disabled = true
	_message.visible = false


## Shows `text` in the top bar, in the problem colour if `problem`.
func _say(text: String, problem: bool) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", PROBLEM_COLOUR if problem else TEXT_COLOUR)
	_message.visible = true


func _show_note(text: String) -> void:
	_note.text = text
	_note.visible = true


# --- The display ---------------------------------------------------------------

func _build_display() -> void:
	_stage = Node3D.new()
	_stage.name = "Stage"
	add_child(_stage)
	move_child(_stage, 0)
	_turntable = Node3D.new()
	_turntable.name = "Turntable"
	_stage.add_child(_turntable)
	var bounds: AABB = _stand.bounds()
	var reach: float = _stand.reach()
	_turntable.add_child(_platter(reach * 1.1))
	_turntable.add_child(_stand.build())
	_renderer = FabricRenderer.new()
	_turntable.add_child(_renderer)
	var stitch_size: Vector2 = _product.stitch_size()
	_renderer.show_fabric(_product.stitch_graph(), _stand.frames, stitch_size, _product.pattern.round_colours())
	var camera: OrbitCamera = OrbitCamera.new()
	camera.target = bounds.get_center()
	camera.distance = maxf(bounds.size.y, reach * 2.0) * 1.15
	camera.min_distance = camera.distance * 0.15
	camera.max_distance = camera.distance * 4.0
	camera.near = 0.005
	camera.pitch_degrees = _stand.view_pitch_degrees()
	camera.yaw_degrees = 0.0
	_stage.add_child(camera)
	StageLighting.add_to(_stage)


## The turntable's top, `radius` wide, its upper face at the floor (y = 0).
static func _platter(radius: float) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = radius * 0.04
	mesh.radial_segments = 64
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = PLATTER_COLOUR
	material.roughness = 0.9
	mesh.material = material
	var platter: MeshInstance3D = MeshInstance3D.new()
	platter.name = "Platter"
	platter.mesh = mesh
	platter.position.y = -mesh.height * 0.5
	return platter


func _mark_deviations(marked: bool) -> void:
	var ids: PackedInt32Array = PackedInt32Array()
	if marked:
		for deviation: Deviation in _product.deviations:
			ids.append(deviation.stitch_id)
	_renderer.show_deviation_beads(ids, _stand.frames, _product.stitch_size(), BEAD_SCALE)


func _toggle_turning() -> void:
	_turning = not _turning
	_turn_button.text = "Stop turning" if _turning else "Turn"


## Saves the next frame with the panels hidden.
func _take_screenshot() -> void:
	var shown: Array[Control] = []
	for panel: Control in _panels:
		if panel.visible:
			shown.append(panel)
	for panel: Control in shown:
		panel.visible = false
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	for panel: Control in shown:
		panel.visible = true
	if image == null or image.is_empty():
		_say("The screenshot could not be taken.", true)
		return
	save_screenshot(image)


# --- The info panel ------------------------------------------------------------

func _show_info() -> void:
	var pattern: Pattern = _product.pattern
	var row_word: String = "Round" if pattern.in_the_round else "Row"
	_info.add_child(_label(_product.title(), 22))
	_info.add_child(_wrapped(_label("Pattern: %s (%s, knitted %s)" % [pattern.title(), pattern.template,
		"in the round" if pattern.in_the_round else "flat"], 15)))
	var finished: Vector2 = pattern.finished_size_cm()
	_info.add_child(_label(("About %.0f cm around, %.0f cm tall" if pattern.in_the_round else "About %.0f × %.0f cm")
		% [finished.x, finished.y], 15))
	_info.add_child(_label("%d stitches" % _product.stitch_graph().size(), 15))
	_info.add_child(_label("Yarns", 17))
	var yarns: VBoxContainer = VBoxContainer.new()
	yarns.name = "Yarns"
	for yarn: Yarn in _product.yarns:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var swatch: ColorRect = ColorRect.new()
		swatch.color = yarn.colour
		swatch.custom_minimum_size = Vector2(22.0, 22.0)
		row.add_child(swatch)
		row.add_child(_label(YarnChoices.weight_name(yarn.weight), 15))
		yarns.add_child(row)
	_info.add_child(yarns)
	var deviations: Array[Deviation] = _product.deviations
	_info.add_child(_label("Deviations: %s" % ("none" if deviations.is_empty() else str(deviations.size())), 17))
	for i: int in mini(deviations.size(), MAX_DEVIATIONS_LISTED):
		var deviation: Deviation = deviations[i]
		_info.add_child(_label("%s %d, stitch %d: %s instead of %s" % [row_word, deviation.round_index,
			deviation.position + 1, KnittingInput.action_name(deviation.actual),
			KnittingInput.action_name(deviation.expected)], 15))
	if deviations.size() > MAX_DEVIATIONS_LISTED:
		_info.add_child(_label("...and %d more" % (deviations.size() - MAX_DEVIATIONS_LISTED), 15))
	if not deviations.is_empty():
		var mark: CheckBox = CheckBox.new()
		mark.text = "Mark them on the product"
		for state: String in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
			mark.add_theme_color_override(state, TEXT_COLOUR)
		mark.toggled.connect(_mark_deviations)
		_info.add_child(mark)
	_info_panel.visible = true


# --- Building the screen ---------------------------------------------------------

func _build_panels() -> void:
	var top: PanelContainer = _panel()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 8)
	add_child(top)
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 16)
	top.add_child(bar)
	bar.add_child(_button("Menu", func() -> void: menu_requested.emit()))
	bar.add_child(_label("Gallery", 20))
	_message = _label("", 14)
	_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_message.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_message.visible = false
	bar.add_child(_message)
	_turn_button = _button("Stop turning", _toggle_turning)
	_turn_button.disabled = true
	bar.add_child(_turn_button)
	_screenshot_button = _button("Screenshot", _take_screenshot)
	_screenshot_button.disabled = true
	bar.add_child(_screenshot_button)

	var list_panel: PanelContainer = _side_panel(true)
	var list_box: VBoxContainer = VBoxContainer.new()
	list_box.add_theme_constant_override("separation", 8)
	list_box.add_child(_label("Your products", 18))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list = VBoxContainer.new()
	_list.name = "Products"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	list_box.add_child(scroll)
	list_panel.add_child(list_box)

	_info_panel = _side_panel(false)
	var info_scroll: ScrollContainer = ScrollContainer.new()
	info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_info = VBoxContainer.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", 8)
	info_scroll.add_child(_info)
	_info_panel.add_child(info_scroll)
	_info_panel.visible = false

	_note = _wrapped(_label("", 18))
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_note.grow_vertical = Control.GROW_DIRECTION_BOTH
	_note.custom_minimum_size.x = 420.0
	_note.visible = false
	add_child(_note)
	_panels = [top, list_panel, _info_panel, _note]


## One button per product, or (disabled) why it cannot be opened.
func _fill_list(entries: Array[SaveFolder.Entry]) -> void:
	var group: ButtonGroup = ButtonGroup.new()
	for entry: SaveFolder.Entry in entries:
		var button: Button
		if entry.error.is_empty():
			button = _button(GalleryScreen.entry_text(entry), _choose.bind(entry.id))
		else:
			button = _button(entry.error, func() -> void: pass)
			button.disabled = true
		button.set_meta("product_id", entry.id)
		button.toggle_mode = true
		button.button_group = group
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.x = SIDE_WIDTH - 40.0
		_list.add_child(button)


## A panel down the left or right edge, below the top bar.
func _side_panel(left: bool) -> PanelContainer:
	var panel: PanelContainer = _panel()
	panel.anchor_left = 0.0 if left else 1.0
	panel.anchor_right = panel.anchor_left
	panel.anchor_bottom = 1.0
	panel.offset_left = 8.0 if left else -8.0 - SIDE_WIDTH
	panel.offset_right = panel.offset_left + SIDE_WIDTH
	panel.offset_top = 64.0
	panel.offset_bottom = -8.0
	add_child(panel)
	return panel


func _panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = PANEL_COLOUR
	style.set_corner_radius_all(10)
	style.set_content_margin_all(12)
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


func _wrapped(label: Label) -> Label:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
