class_name Screenshots
extends RefCounted
## Saves screenshots as PNG files named after what they show and when they were
## taken (e.g. `freestyle-scarf_2026-12-11_15-30-12.png`), never over one another.


## Saves `image` in `folder` (made if missing). Returns the file's path, or "" if
## it could not be written.
static func save(image: Image, folder: String, title: String) -> String:
	DirAccess.make_dir_recursive_absolute(folder)
	if not DirAccess.dir_exists_absolute(folder):
		return ""
	var taken: String = Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")
	var name: String = "%s_%s" % [_file_name(title), taken]
	var path: String = folder.path_join(name + ".png")
	var copy: int = 2
	while FileAccess.file_exists(path):
		path = folder.path_join("%s_%d.png" % [name, copy])
		copy += 1
	return path if image.save_png(path) == OK else ""


## `title` in lower case with anything but letters and digits made a hyphen, e.g. "freestyle-scarf".
static func _file_name(title: String) -> String:
	var name: String = ""
	for character: String in title.to_lower():
		name += character if character.is_valid_identifier() or character.is_valid_int() else "-"
	name = name.replace("_", "-")
	while name.contains("--"):
		name = name.replace("--", "-")
	name = name.trim_prefix("-").trim_suffix("-")
	return name if not name.is_empty() else "product"
