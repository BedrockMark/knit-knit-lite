class_name App
extends Node
## The game's root: switches between the main menu and Creation Mode, and keeps
## projects in progress (their screens, so the work in progress stays relaxed)
## and finished Products in memory until saving exists (ticket 07).

var _screens_in_progress: Array[CreationModeScreen] = []
var _products: Array[Product] = []
var _current: Control


func _ready() -> void:
	_show_menu()


func _show_menu() -> void:
	var menu: MainMenu = MainMenu.new()
	for screen: CreationModeScreen in _screens_in_progress:
		menu.projects_in_progress.append(screen.project().progress_text())
	menu.products_made = _products.size()
	menu.new_project_requested.connect(_start_project)
	menu.continue_requested.connect(func(index: int) -> void: _show(_screens_in_progress[index]))
	_show(menu)


func _start_project(template: StringName) -> void:
	var screen: CreationModeScreen = CreationModeScreen.new()
	screen.open(Project.from_pattern(ProductTemplates.create(template)))
	screen.product_made.connect(func(product: Product) -> void:
		_products.append(product)
		_screens_in_progress.erase(screen))
	screen.menu_requested.connect(_show_menu)
	_screens_in_progress.append(screen)
	_show(screen)


## Replaces the current screen; screens of projects in progress are kept, not freed.
func _show(screen: Control) -> void:
	if _current != null:
		remove_child(_current)
		if not (_current is CreationModeScreen and _current in _screens_in_progress):
			_current.queue_free()
	_current = screen
	add_child(screen)
