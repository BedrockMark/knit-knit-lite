class_name SaveFolder
extends RefCounted
## The player's saved Patterns, Projects in progress and finished Products: one
## versioned JSON file each (see SaveFormat), in `patterns/`, `projects/` and
## `products/` under one folder (user://saves in the game). An id is given on
## first save and names the file, e.g. `projects/0003.json`.
##
## A file is written in full beside its final name (`0003.json.partial`) and then
## moved over it, so a crash while writing leaves the previous save. Moving
## replaces the old file in two steps on some systems; a crash between them
## leaves only the finished `.partial`, which opening the folder moves into place.

const PATTERNS := "patterns"
const PROJECTS := "projects"
const PRODUCTS := "products"
const EXTENSION := ".json"
const PARTIAL_EXTENSION := ".json.partial"

var _root: String


## One saved file, as listed: its id and title, or why it cannot be opened.
class Entry:
	extends RefCounted
	var id: String
	## E.g. "Scarf" for a pattern, "Scarf, row 12" for a project; "" when `error` is set.
	var title: String
	## Its Product Template, e.g. &"scarf"; &"" when `error` is set.
	var template: StringName
	var error: String

	func _init(p_id: String, p_title: String, p_error: String, p_template: StringName) -> void:
		id = p_id
		title = p_title
		template = p_template
		error = p_error


func _init(root: String) -> void:
	_root = root
	for folder: String in [PATTERNS, PROJECTS, PRODUCTS]:
		DirAccess.make_dir_recursive_absolute(_root.path_join(folder))
		_recover_partial_writes(folder)


## Saves `pattern` under `id`, or under a new id when `id` is empty. Returns the
## id, or "" if the file could not be written.
func save_pattern(pattern: Pattern, id: String = "") -> String:
	return _write(PATTERNS, id, SaveFormat.pattern_to_json(pattern))


func load_pattern(id: String) -> LoadResult:
	return SaveFormat.pattern_from_json(_read(PATTERNS, id)) if _exists(PATTERNS, id) else _no_file(SaveFormat.PATTERN, id)


## Saved patterns, oldest first.
func patterns() -> Array[Entry]:
	return _entries(PATTERNS, SaveFormat.PATTERN)


## Renames the saved pattern `id`. Returns "" or why it could not be renamed.
func rename_pattern(id: String, new_name: String) -> String:
	var loaded: LoadResult = load_pattern(id)
	if not loaded.is_ok():
		return loaded.error
	var pattern: Pattern = loaded.value as Pattern
	pattern.name = new_name
	return "" if save_pattern(pattern, id) == id else "The pattern could not be saved."


## Saves `project` under `id`, or under a new id when `id` is empty. Returns the
## id, or "" if the file could not be written.
func save_project(project: Project, id: String = "") -> String:
	return _write(PROJECTS, id, SaveFormat.project_to_json(project))


## The project `id`, resumed exactly where it was saved.
func load_project(id: String) -> LoadResult:
	return SaveFormat.project_from_json(_read(PROJECTS, id)) if _exists(PROJECTS, id) else _no_file(SaveFormat.PROJECT, id)


## Projects in progress, oldest first, titled with their progress (e.g. "Scarf, row 12").
func projects() -> Array[Entry]:
	return _entries(PROJECTS, SaveFormat.PROJECT)


func delete_project(id: String) -> void:
	for path: String in [_path(PROJECTS, id), _partial_path(PROJECTS, id)]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## Saves a finished `product` under a new id. Returns the id, or "" if the file
## could not be written.
func save_product(product: Product) -> String:
	return _write(PRODUCTS, "", SaveFormat.product_to_json(product))


## The product `id`, its shape knitted again from its action log.
func load_product(id: String) -> LoadResult:
	return SaveFormat.product_from_json(_read(PRODUCTS, id)) if _exists(PRODUCTS, id) else _no_file(SaveFormat.PRODUCT, id)


## Finished products, oldest first.
func products() -> Array[Entry]:
	return _entries(PRODUCTS, SaveFormat.PRODUCT)


func _entries(folder: String, kind: String) -> Array[Entry]:
	var entries: Array[Entry] = []
	for id: String in _ids(folder):
		var listed: LoadResult = SaveFormat.title_from_json(_read(folder, id), kind)
		entries.append(Entry.new(id, listed.title, listed.error, listed.template))
	return entries


func _exists(folder: String, id: String) -> bool:
	return FileAccess.file_exists(_path(folder, id))


func _read(folder: String, id: String) -> String:
	return FileAccess.get_file_as_string(_path(folder, id))


func _no_file(kind: String, id: String) -> LoadResult:
	return LoadResult.new(null, "", "There is no saved %s %s." % [kind, id])


func _path(folder: String, id: String) -> String:
	return _root.path_join(folder).path_join(id + EXTENSION)


func _partial_path(folder: String, id: String) -> String:
	return _root.path_join(folder).path_join(id + PARTIAL_EXTENSION)


## A `.partial` file with no saved file beside it was finished and then lost the
## save it replaced (a crash mid-move): it becomes the save. One beside a saved
## file may be unfinished, so it is dropped.
func _recover_partial_writes(folder: String) -> void:
	for file: String in DirAccess.get_files_at(_root.path_join(folder)):
		if not file.ends_with(PARTIAL_EXTENSION):
			continue
		var id: String = file.trim_suffix(PARTIAL_EXTENSION)
		if _exists(folder, id):
			DirAccess.remove_absolute(_partial_path(folder, id))
		else:
			DirAccess.rename_absolute(_partial_path(folder, id), _path(folder, id))


## Ids saved in `folder`, oldest first.
func _ids(folder: String) -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	if not DirAccess.dir_exists_absolute(_root.path_join(folder)):
		return ids
	for file: String in DirAccess.get_files_at(_root.path_join(folder)):
		if file.ends_with(EXTENSION):
			ids.append(file.trim_suffix(EXTENSION))
	ids.sort()
	return ids


func _write(folder: String, id: String, text: String) -> String:
	if id.is_empty():
		id = _new_id(folder)
	var partial: String = _partial_path(folder, id)
	var file: FileAccess = FileAccess.open(partial, FileAccess.WRITE)
	if file == null:
		return ""
	var written: bool = file.store_string(text)
	file.close()
	if not written or DirAccess.rename_absolute(partial, _path(folder, id)) != OK:
		return ""
	return id


## One more than the highest numbered id in `folder`, zero-padded so ids sort in order.
func _new_id(folder: String) -> String:
	var highest: int = 0
	for id: String in _ids(folder):
		if id.is_valid_int():
			highest = maxi(highest, id.to_int())
	return "%04d" % (highest + 1)
