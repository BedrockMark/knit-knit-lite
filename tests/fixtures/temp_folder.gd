class_name TempFolder
extends RefCounted
## Empty folders for tests that save files, under the project's git-ignored .temp/.

const ROOT := "res://.temp/test_saves"


## An empty folder `name` under ROOT (emptied if it already exists).
static func fresh(name: String) -> String:
	var path: String = ROOT.path_join(name)
	remove(path)
	DirAccess.make_dir_recursive_absolute(path)
	return path


## Writes `text` to the file at `path`, replacing it.
static func write_file(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## Removes the folder at `path` and everything in it.
static func remove(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub: String in DirAccess.get_directories_at(path):
		remove(path.path_join(sub))
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
