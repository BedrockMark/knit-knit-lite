extends Node
## Debug preview of the Design Mode screen: opens a template's pattern with some
## chart edits made, optionally presses Preview, and can save a screenshot.
## User args: `--template=<dishcloth|scarf|beanie>`,
## `--edits=<row>:<column>:<cell>,...` (cell: a stitch type id or "none"),
## `--cast-on=<count>`, `--rows=<count>`, `--preview` (waits for it to knit),
## `--screenshot=<path>` (saves after the screen settles, then quits).

const SETTLE_SECONDS := 1.0


func _ready() -> void:
	var editor: PatternEditor = PatternEditor.new(ProductTemplates.create(StringName(_arg("--template=", "dishcloth"))))
	if not _arg("--cast-on=", "").is_empty():
		editor.set_cast_on_count(int(_arg("--cast-on=", "")))
	if not _arg("--rows=", "").is_empty():
		editor.set_row_count(int(_arg("--rows=", "")))
	for edit: String in _arg("--edits=", "").split(",", false):
		var parts: PackedStringArray = edit.split(":")
		editor.set_cell(int(parts[0]), int(parts[1]), Pattern.NO_STITCH if parts[2] == "none" else StringName(parts[2]))
	var screen: DesignModeScreen = DesignModeScreen.new()
	screen.open(editor.pattern())
	add_child(screen)
	if OS.get_cmdline_user_args().has("--preview"):
		for node: Node in screen.find_children("*", "Button", true, false):
			if (node as Button).text == "Preview":
				(node as Button).pressed.emit()
		while screen.find_child("PreviewStage", true, false) == null:
			await get_tree().process_frame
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
