extends Node
## Debug preview of the Gallery screen: knits a template's pattern into a
## Product, saves it in a scratch save folder (emptied first) and shows it in
## the Gallery. User args: `--template=<dishcloth|scarf|beanie>`,
## `--save-dir=<path>` (default res://.temp/gallery_preview), `--deviate-at=<action
## index>` (makes a yarn over there), `--still` (stops the turntable),
## `--press-screenshot` (presses the Gallery's own Screenshot button once settled),
## `--mark-deviations` (ticks "Mark them on the product"),
## `--screenshot=<path>` (saves once the product is shown and settled, then quits).

const SETTLE_SECONDS := 2.5


func _ready() -> void:
	var template: StringName = StringName(_arg("--template=", "beanie"))
	var folder: String = _arg("--save-dir=", "res://.temp/gallery_preview")
	var saves: SaveFolder = SaveFolder.new(folder)
	var products: String = folder.path_join(SaveFolder.PRODUCTS)
	for file: String in DirAccess.get_files_at(products):
		DirAccess.remove_absolute(products.path_join(file))
	var project: Project = Project.from_pattern(ProductTemplates.create(template))
	var deviate_at: int = int(_arg("--deviate-at=", "-1"))
	var index: int = 0
	while not project.is_finished():
		var action: StringName = project.session.expected_action()
		if action.is_empty():
			action = StitchTypes.KNIT
		if index == deviate_at:
			action = StitchTypes.YO
		project.session.apply(action)
		index += 1
	saves.save_product(project.to_product())
	var screen: GalleryScreen = GalleryScreen.new()
	screen.open(saves, folder.path_join("screenshots"))
	add_child(screen)
	screen.finish_loading()
	if OS.get_cmdline_user_args().has("--still"):
		_press(screen, "Stop turning")
	if OS.get_cmdline_user_args().has("--mark-deviations"):
		for box: Node in screen.find_children("*", "CheckBox", true, false):
			(box as CheckBox).button_pressed = true
	var path: String = _arg("--screenshot=", "")
	if path.is_empty():
		return
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	if OS.get_cmdline_user_args().has("--press-screenshot"):
		_press(screen, "Screenshot")
		for i: int in 3:
			await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


func _press(screen: GalleryScreen, text: String) -> void:
	for button: Node in screen.find_children("*", "Button", true, false):
		if (button as Button).text == text:
			(button as Button).pressed.emit()


func _arg(prefix: String, default: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return default
