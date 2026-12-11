class_name App
extends Node
## The game's root: switches between the main menu, Design Mode (saving and
## reopening Patterns; "Knit this" starts a project) and Creation Mode (a
## project following a pattern, or a Freestyle one started from the menu). Projects
## in progress autosave to the save folder after every action and tink, and the
## menu lists them to resume; binding off saves the Product and removes the
## Project; the Gallery shows the products. Screens of projects opened this run
## are kept (not freed) so their relaxed work in progress survives going back to
## the menu.

## The save folder used when none is set and no `--save-dir=<path>` user argument is given.
const DEFAULT_SAVE_DIR := "user://saves"
## Where screenshots go when none is set and no `--screenshot-dir=<path>` user argument is given.
const DEFAULT_SCREENSHOT_DIR := "user://screenshots"
const UNSAVED_PROJECT := "Not saved! Your last stitches will be lost if you quit."
const UNSAVED_PRODUCT := "The finished product could not be saved; it is kept as a project to try again."

## Where Patterns, Projects and Products are saved; set before adding the App to
## the tree to use another folder.
var saves: SaveFolder
## Where Gallery screenshots are saved; set before adding the App to the tree to use another folder.
var screenshot_folder: String = ""

## Screens of projects opened this run, by project id.
var _screens: Dictionary[String, CreationModeScreen] = {}
var _current: Control
## Shown on the menu once, e.g. why a project could not be opened.
var _message: String = ""


func _ready() -> void:
	if saves == null:
		saves = SaveFolder.new(_user_argument("--save-dir=", DEFAULT_SAVE_DIR))
	if screenshot_folder.is_empty():
		screenshot_folder = _user_argument("--screenshot-dir=", DEFAULT_SCREENSHOT_DIR)
	_show_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for screen: CreationModeScreen in _screens.values():
			if is_instance_valid(screen) and not screen.is_inside_tree():
				screen.free()


func _show_menu() -> void:
	var menu: MainMenu = MainMenu.new()
	menu.projects_in_progress = saves.projects()
	menu.patterns = saves.patterns()
	menu.products_made = saves.products().size()
	menu.message = _message
	_message = ""
	menu.new_project_requested.connect(func(template: StringName) -> void:
		_start_project(ProductTemplates.create(template)))
	menu.freestyle_requested.connect(func(setup: FreestyleSetup) -> void: _start(Project.from_freestyle(setup)))
	menu.continue_requested.connect(_continue_project)
	menu.new_pattern_requested.connect(func(template: StringName) -> void:
		_design(ProductTemplates.create(template), ""))
	menu.pattern_requested.connect(_open_pattern)
	menu.gallery_requested.connect(_show_gallery)
	_show(menu)


func _open_pattern(id: String) -> void:
	var loaded: LoadResult = saves.load_pattern(id)
	if not loaded.is_ok():
		_message = loaded.error
		_show_menu()
		return
	_design(loaded.value as Pattern, id)


## Opens Design Mode on `pattern`, saved as `id` ("" when not saved yet).
func _design(pattern: Pattern, id: String) -> void:
	var screen: DesignModeScreen = DesignModeScreen.new()
	screen.open(pattern, id)
	screen.save_requested.connect(func() -> void:
		screen.show_saved(saves.save_pattern(screen.pattern(), screen.pattern_id())))
	screen.knit_requested.connect(_start_project)
	screen.menu_requested.connect(_show_menu)
	_show(screen)


## Starts a Creation Mode project knitting `pattern` (which should pass Pattern.check()).
func _start_project(pattern: Pattern) -> void:
	_start(Project.from_pattern(pattern))


## Saves a new project and opens it in Creation Mode.
func _start(project: Project) -> void:
	var id: String = saves.save_project(project)
	if id.is_empty():
		_message = "The new project could not be saved, so it was not started."
		_show_menu()
		return
	_open_project(id, project)


func _continue_project(id: String) -> void:
	if _screens.has(id):
		_show(_screens[id])
		return
	var loaded: LoadResult = saves.load_project(id)
	if not loaded.is_ok():
		_message = loaded.error
		_show_menu()
		return
	var project: Project = loaded.value as Project
	if project.is_empty():
		# Bound off straight from the cast-on, but not cleared at the time.
		saves.delete_project(id)
		_message = "Your %s is empty: it was bound off straight from the cast-on." % project.title().to_lower()
		_show_menu()
		return
	if project.is_finished():
		# Bound off, but its Product could not be saved at the time.
		_message = (("Your %s is finished and now kept with your products." % project.title().to_lower())
			if _save_product(id, project) else UNSAVED_PRODUCT)
		_show_menu()
		return
	_open_project(id, project)


func _open_project(id: String, project: Project) -> void:
	var screen: CreationModeScreen = CreationModeScreen.new()
	screen.open(project)
	screen.project_changed.connect(func() -> void:
		# A bound-off project is saved as its Product instead.
		if not project.is_finished():
			screen.show_save_problem(UNSAVED_PROJECT if saves.save_project(project, id).is_empty() else ""))
	screen.product_made.connect(func(_product: Product) -> void:
		if _save_product(id, project):
			_screens.erase(id)
		else:
			screen.show_save_problem(UNSAVED_PRODUCT))
	screen.emptied.connect(func() -> void:
		saves.delete_project(id)
		_screens.erase(id))
	screen.gallery_requested.connect(_show_gallery)
	screen.menu_requested.connect(_show_menu)
	_screens[id] = screen
	_show(screen)


## Saves the Product the project `id` became and removes the project. If the
## Product cannot be saved, the bound-off project is kept instead so nothing is
## lost, and opening it later tries again. Returns whether the Product was saved.
func _save_product(id: String, project: Project) -> bool:
	if saves.save_product(project.to_product()).is_empty():
		saves.save_project(project, id)
		return false
	saves.delete_project(id)
	return true


func _show_gallery() -> void:
	var gallery: GalleryScreen = GalleryScreen.new()
	gallery.open(saves, screenshot_folder)
	gallery.menu_requested.connect(_show_menu)
	_show(gallery)


## Replaces the current screen; screens of projects in progress are kept, not freed.
func _show(screen: Control) -> void:
	if _current != null:
		remove_child(_current)
		if not (_current is CreationModeScreen and _current in _screens.values()):
			_current.queue_free()
	_current = screen
	add_child(screen)


## The value of the user argument starting with `prefix` (e.g. "--save-dir="), or `default`.
static func _user_argument(prefix: String, default: String) -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.trim_prefix(prefix)
	return default
