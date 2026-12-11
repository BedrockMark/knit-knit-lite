extends TestCase
## The app's flow over a save folder: projects autosave as they are knitted, the
## main menu lists them after a restart and reopens them where they stopped, and
## binding off turns a project into a saved Product.

var _path: String = TempFolder.fresh("app")
var _app: App


func test_a_new_project_autosaves_every_action_and_tink_and_resumes_after_a_restart() -> void:
	_start_app()
	_click(MainMenu.TEMPLATE_BLURBS[ProductTemplates.SCARF])
	_press(KEY_C, 3)
	_press(KEY_BACKSPACE)
	_press(KEY_C)
	_press(KEY_BACKSPACE)
	_start_app()
	_click("Scarf, casting on")
	var session: KnittingSession = _screen().project().session
	assert_eq(session.action_log(), [KnittingSession.CAST_ON, KnittingSession.CAST_ON] as Array[StringName])


func test_the_menu_lists_every_project_in_progress_and_opens_the_chosen_one() -> void:
	var folder: SaveFolder = SaveFolder.new(_path)
	folder.save_project(_knitted(ProductTemplates.DISHCLOTH, 30 + 30 + 5))
	var scarf_id: String = folder.save_project(_knitted(ProductTemplates.SCARF, 30 + 30 + 30 + 2))
	_start_app()
	var texts: PackedStringArray = _button_texts()
	var dishcloth: int = texts.find("Dishcloth, row 2")
	assert_true(dishcloth >= 0 and texts.find("Scarf, row 3") == dishcloth + 1, "listed oldest first: %s" % texts)
	_click("Scarf, row 3")
	var session: KnittingSession = _screen().project().session
	assert_eq(session.current_round(), 3)
	assert_eq(session.stitch_position(), 2)
	_press(KEY_K)
	_click_menu()
	assert_true("Scarf, row 3" in _button_texts(), "still in progress")
	var saved: Project = SaveFolder.new(_path).load_project(scarf_id).value as Project
	assert_eq(saved.session.stitch_position(), 3, "saved")


func test_binding_off_the_last_stitch_saves_the_product_and_removes_the_project() -> void:
	var project: Project = Project.from_pattern(ProductTemplates.create(ProductTemplates.DISHCLOTH))
	Knitted.follow_chart(project.session)
	project.session.tink()
	SaveFolder.new(_path).save_project(project)
	_start_app()
	_click("Dishcloth, binding off")
	_press(KEY_B)
	var folder: SaveFolder = SaveFolder.new(_path)
	assert_eq(folder.projects().size(), 0, "the finished project is gone")
	assert_eq(folder.products().size(), 1)
	var product: Product = folder.load_product(folder.products()[0].id).value as Product
	var knitted: Array[StringName] = project.session.action_log()
	knitted.append(KnittingSession.BIND_OFF)
	assert_eq(product.action_log, knitted)
	_click_menu()
	assert_false("Dishcloth, binding off" in _button_texts())
	assert_true("Gallery: 1 product" in _button_texts())


func test_a_project_that_cannot_be_read_is_listed_with_the_reason_and_cannot_be_opened() -> void:
	var folder: SaveFolder = SaveFolder.new(_path)
	var id: String = folder.save_project(_knitted(ProductTemplates.SCARF, 3))
	TempFolder.write_file(_project_file(id), "{\"kind\": \"project\", \"version\": 99}")
	_start_app()
	var reason: String = folder.projects()[0].error
	assert_true(reason.begins_with("This project was saved by a newer version"), reason)
	var listed: Button = _button_containing(reason)
	assert_true(listed != null, "listed with the reason")
	assert_true(listed != null and listed.disabled, "cannot be opened")


func test_a_project_found_damaged_on_opening_leaves_the_menu_showing_why() -> void:
	var id: String = SaveFolder.new(_path).save_project(_knitted(ProductTemplates.SCARF, 3))
	var text: String = FileAccess.get_file_as_string(_project_file(id))
	TempFolder.write_file(_project_file(id), text.replace("cast_on cast_on", "cast_on knit"))
	_start_app()
	_click("Scarf, casting on")
	assert_eq(_app.find_children("*", "CreationModeScreen", true, false).size(), 0, "not opened")
	assert_true(_texts().has("This project file is damaged: its action 2 (knit) cannot be made."), "says why")


func test_a_bound_off_project_left_behind_becomes_a_product_when_opened() -> void:
	# Left when its Product could not be saved at the time.
	var project: Project = Project.from_pattern(ProductTemplates.create(ProductTemplates.DISHCLOTH))
	Knitted.follow_chart(project.session)
	SaveFolder.new(_path).save_project(project)
	_start_app()
	_click("Dishcloth, bound off")
	assert_eq(_app.find_children("*", "CreationModeScreen", true, false).size(), 0, "nothing left to knit")
	assert_true(_texts().has("Your dishcloth is finished and now kept with your products."), "says so")
	assert_true("Gallery: 1 product" in _button_texts())
	assert_eq(SaveFolder.new(_path).projects().size(), 0)


func test_an_autosave_that_cannot_be_written_is_shown_until_one_succeeds() -> void:
	_start_app()
	_click(MainMenu.TEMPLATE_BLURBS[ProductTemplates.SCARF])
	var projects: String = _path.path_join("projects")
	TempFolder.remove(projects)
	TempFolder.write_file(projects, "a file where the folder should be")
	_press(KEY_C)
	assert_eq(_screen().save_problem(), App.UNSAVED_PROJECT)
	DirAccess.remove_absolute(projects)
	DirAccess.make_dir_absolute(projects)
	_press(KEY_C)
	assert_eq(_screen().save_problem(), "")


func test_the_menu_starts_a_freestyle_project_from_the_chosen_template_cast_on_count_and_yarn() -> void:
	_start_app()
	var form: FreestyleForm = _app.find_children("*", "FreestyleForm", true, false)[0]
	_select(form.find_child("Template", true, false), ProductTemplates.ids().find(ProductTemplates.BEANIE))
	assert_eq((form.find_child("CastOn", true, false) as SpinBox).value, 88.0, "the beanie's cast-on to start with")
	(form.find_child("CastOn", true, false) as SpinBox).value = 16
	_select(form.find_child("YarnWeight", true, false), YarnChoices.WEIGHTS.find(Yarn.Weight.BULKY))
	(form.find_child("Colour4", true, false) as Button).pressed.emit()
	_click(FreestyleForm.START_TEXT)
	var project: Project = _screen().project()
	assert_true(project.is_freestyle())
	assert_eq(project.freestyle.template, ProductTemplates.BEANIE)
	assert_eq(project.cast_on_count(), 16)
	assert_eq(project.freestyle.yarn.weight, Yarn.Weight.BULKY)
	assert_eq(project.freestyle.yarn.colour, YarnChoices.COLOURS[4])
	_press(KEY_C, 16)
	_press(KEY_K, 16)
	_press(KEY_P)
	assert_eq(_titles(SaveFolder.new(_path).projects()), PackedStringArray(["Freestyle beanie, round 2"]), "autosaved")


func test_a_freestyle_project_resumes_after_a_restart_and_binds_off_into_a_product() -> void:
	var setup: FreestyleSetup = FreestyleSetup.new(ProductTemplates.SCARF, 6, Yarn.new(YarnChoices.COLOURS[2], Yarn.Weight.WORSTED))
	SaveFolder.new(_path).save_project(Project.from_freestyle(setup))
	_start_app()
	_click("Freestyle scarf, casting on")
	_press(KEY_C, 6)
	_press(KEY_P, 6)
	_press(KEY_S)
	_start_app()
	_click("Freestyle scarf, row 2")
	var session: KnittingSession = _screen().project().session
	assert_eq(session.stitch_position(), 1, "the ssk")
	_press(KEY_K, 4)
	_press(KEY_B, 5)
	var folder: SaveFolder = SaveFolder.new(_path)
	assert_eq(folder.projects().size(), 0, "the finished project is gone")
	assert_eq(_titles(folder.products()), PackedStringArray(["Freestyle scarf"]))
	var product: Product = folder.load_product(folder.products()[0].id).value as Product
	assert_eq(product.pattern.chart.size(), 2)
	assert_true(product.deviations.is_empty())


func test_a_project_bound_off_straight_from_the_cast_on_is_empty_and_not_kept() -> void:
	var setup: FreestyleSetup = FreestyleSetup.new(ProductTemplates.SCARF, 3, Yarn.new(YarnChoices.COLOURS[2], Yarn.Weight.WORSTED))
	SaveFolder.new(_path).save_project(Project.from_freestyle(setup))
	_start_app()
	_click("Freestyle scarf, casting on")
	_press(KEY_C, 3)
	_press(KEY_B, 3)
	assert_true(_texts().has("Empty!\nYour freestyle scarf was bound off straight from the cast-on, so there is nothing to keep."), "says so")
	var folder: SaveFolder = SaveFolder.new(_path)
	assert_eq(folder.projects().size(), 0, "the project is gone")
	assert_eq(folder.products().size(), 0, "no product")
	_click("Back to the menu")
	assert_false("Freestyle scarf, bound off" in _button_texts())


func test_an_empty_project_left_behind_says_so_and_is_cleared_when_opened() -> void:
	var setup: FreestyleSetup = FreestyleSetup.new(ProductTemplates.SCARF, 2, Yarn.new(YarnChoices.COLOURS[2], Yarn.Weight.WORSTED))
	var project: Project = Project.from_freestyle(setup)
	project.session.apply_all([KnittingSession.CAST_ON, KnittingSession.CAST_ON, KnittingSession.BIND_OFF,
		KnittingSession.BIND_OFF] as Array[StringName])
	SaveFolder.new(_path).save_project(project)
	_start_app()
	_click("Freestyle scarf, bound off")
	assert_eq(_app.find_children("*", "CreationModeScreen", true, false).size(), 0, "nothing to knit")
	assert_true(_texts().has("Your freestyle scarf is empty: it was bound off straight from the cast-on."), "says so")
	var folder: SaveFolder = SaveFolder.new(_path)
	assert_eq(folder.projects().size(), 0, "cleared")
	assert_eq(folder.products().size(), 0, "no product")


func test_the_gallery_opens_from_the_menu_and_goes_back() -> void:
	var folder: SaveFolder = SaveFolder.new(_path)
	folder.save_product(_small_product("Mitts"))
	folder.save_product(_small_product("Bobble"))
	_start_app()
	_click("Gallery: 2 products")
	var gallery: GalleryScreen = _gallery()
	assert_true(gallery != null, "the Gallery is showing")
	if gallery == null:
		return
	gallery.finish_loading()
	assert_true(_texts().has("Bobble"), "the newest product is shown")
	_click("Menu")
	assert_eq(_app.find_children("*", "MainMenu", true, false).size(), 1, "back on the menu")


func test_the_gallery_is_on_the_menu_before_anything_is_finished() -> void:
	_start_app()
	_click("Gallery: nothing yet")
	assert_true(_gallery() != null, "the Gallery is showing")
	assert_true(_texts().has(GalleryScreen.NOTHING_YET))


func test_a_product_just_made_is_shown_in_the_gallery() -> void:
	SaveFolder.new(_path).save_product(_small_product("Mitts"))
	var setup: FreestyleSetup = FreestyleSetup.new(ProductTemplates.SCARF, 3, Yarn.new(YarnChoices.COLOURS[2], Yarn.Weight.WORSTED))
	SaveFolder.new(_path).save_project(Project.from_freestyle(setup))
	_start_app()
	_click("Freestyle scarf, casting on")
	_press(KEY_C, 3)
	_press(KEY_K, 3)
	_press(KEY_B, 3)
	_click("See it in the Gallery")
	var gallery: GalleryScreen = _gallery()
	assert_true(gallery != null, "the Gallery is showing")
	if gallery == null:
		return
	gallery.finish_loading()
	assert_true(_texts().has("Freestyle scarf"), "the new product")


func test_a_product_that_could_not_be_saved_is_not_offered_in_the_gallery() -> void:
	var setup: FreestyleSetup = FreestyleSetup.new(ProductTemplates.SCARF, 3, Yarn.new(YarnChoices.COLOURS[2], Yarn.Weight.WORSTED))
	SaveFolder.new(_path).save_project(Project.from_freestyle(setup))
	_start_app()
	_click("Freestyle scarf, casting on")
	var products: String = _path.path_join("products")
	TempFolder.remove(products)
	TempFolder.write_file(products, "a file where the folder should be")
	_press(KEY_C, 3)
	_press(KEY_K, 3)
	_press(KEY_B, 3)
	assert_eq(_screen().save_problem(), App.UNSAVED_PRODUCT)
	var gallery_button: Button = _button_containing("See it in the Gallery", true)
	assert_true(gallery_button != null and not gallery_button.visible, "not offered")
	DirAccess.remove_absolute(products)


func _gallery() -> GalleryScreen:
	var found: Array[Node] = _app.find_children("*", "GalleryScreen", true, false)
	return found[0] as GalleryScreen if found.size() == 1 else null


## A finished 4-stitch, 2-row dishcloth from a pattern named `name`.
func _small_product(name: String) -> Product:
	var chart: Array[Array] = [Knitted.repeat([StitchTypes.KNIT], 4), Knitted.repeat([StitchTypes.PURL], 4)]
	var pattern: Pattern = Pattern.new(ProductTemplates.DISHCLOTH, false, 4, chart, Yarn.Weight.WORSTED)
	pattern.name = name
	var project: Project = Project.from_pattern(pattern)
	Knitted.follow_chart(project.session)
	return project.to_product()


func _project_file(id: String) -> String:
	return _path.path_join("projects/%s.json" % id)


## (Re)starts the app on the test's save folder, as after quitting the game.
func _start_app() -> void:
	if _app != null:
		_app.free()
	_app = App.new()
	_app.saves = SaveFolder.new(_path)
	add_to_tree(_app)


## A new project from `template`'s pattern with its first `actions` charted actions made.
func _knitted(template: StringName, actions: int) -> Project:
	var project: Project = Project.from_pattern(ProductTemplates.create(template))
	for i: int in actions:
		project.session.apply(project.session.expected_action())
	return project


func _screen() -> CreationModeScreen:
	var screens: Array[Node] = _app.find_children("*", "CreationModeScreen", true, false)
	assert_eq(screens.size(), 1, "one Creation Mode screen showing")
	return screens[0] as CreationModeScreen if not screens.is_empty() else null


func _click(text: String) -> void:
	var button: Button = _button_containing(text, true)
	assert_true(button != null, "a button reads \"%s\"" % text)
	if button != null:
		button.pressed.emit()


func _click_menu() -> void:
	_click("Menu")


func _button_containing(text: String, exact: bool = false) -> Button:
	for node: Node in _app.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if button.text == text or (not exact and text in button.text):
			return button
	return null


func _button_texts() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for node: Node in _app.find_children("*", "Button", true, false):
		texts.append((node as Button).text)
	return texts


func _texts() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for node: Node in _app.find_children("*", "Label", true, false):
		texts.append((node as Label).text)
	return texts


## Picks item `index` of an OptionButton, as a player would.
func _select(option: OptionButton, index: int) -> void:
	option.select(index)
	option.item_selected.emit(index)


func _titles(entries: Array[SaveFolder.Entry]) -> PackedStringArray:
	var titles: PackedStringArray = PackedStringArray()
	for entry: SaveFolder.Entry in entries:
		titles.append(entry.title)
	return titles


func _press(key: Key, times: int = 1) -> void:
	for i: int in times:
		for pressed: bool in [true, false]:
			var event: InputEventKey = InputEventKey.new()
			event.keycode = key
			event.physical_keycode = key
			event.pressed = pressed
			(Engine.get_main_loop() as SceneTree).root.push_input(event)
