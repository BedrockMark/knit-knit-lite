extends Node
## Debug preview of the Creation Mode screen: opens a template's pattern,
## knits the first actions the chart expects, and optionally saves a screenshot.
## User args: `--template=<dishcloth|scarf|beanie>`, `--knit=<actions>`,
## `--deviate-at=<action index>` (makes a purl there instead), `--tink=<count>`,
## `--screenshot=<path>` (saves after the camera settles, then quits).

const SETTLE_SECONDS := 1.5


func _ready() -> void:
	var project: Project = Project.from_pattern(ProductTemplates.create(StringName(_arg("--template=", "dishcloth"))))
	var deviate_at: int = int(_arg("--deviate-at=", "-1"))
	for i: int in int(_arg("--knit=", "0")):
		var action: StringName = project.session.expected_action()
		if action.is_empty():
			action = StitchTypes.KNIT
		if i == deviate_at:
			action = StitchTypes.PURL if action != StitchTypes.PURL else StitchTypes.KNIT
		if project.session.apply(action) != KnittingSession.Result.ACCEPTED:
			break
	for i: int in int(_arg("--tink=", "0")):
		project.session.tink()
	var screen: CreationModeScreen = CreationModeScreen.new()
	screen.open(project)
	add_child(screen)
	var path: String = _arg("--screenshot=", "")
	if path.is_empty():
		return
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


func _arg(prefix: String, default: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return default
