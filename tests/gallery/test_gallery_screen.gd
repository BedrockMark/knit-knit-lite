extends TestCase
## The Gallery screen over a save folder: it lists every saved Product with its
## name and template, shows the chosen one on its display stand with an info
## panel (pattern, yarns, Deviations), and saves screenshots.

const K := StitchTypes.KNIT
const BLUE := Color(0.2, 0.5, 0.9)

var _path: String = TempFolder.fresh("gallery")
var _screen: GalleryScreen


func test_products_are_listed_newest_first_with_name_and_template() -> void:
	var folder: SaveFolder = SaveFolder.new(_path)
	folder.save_product(_hat_with_a_deviation())
	folder.save_product(_freestyle_scarf())
	_open()
	assert_eq(_product_buttons(), PackedStringArray(["Freestyle scarf", "Bobble hat (beanie)"]))


func test_the_newest_product_is_shown_on_its_stand_with_its_pattern_yarns_and_deviations() -> void:
	var folder: SaveFolder = SaveFolder.new(_path)
	folder.save_product(_freestyle_scarf())
	folder.save_product(_hat_with_a_deviation())
	_open()
	_screen.finish_loading()
	assert_eq(_screen.find_children("*", "FabricRenderer", true, false).size(), 1, "the product is drawn")
	assert_true(_screen.find_child("MannequinHead", true, false) != null, "on a mannequin head")
	var info: PackedStringArray = _texts()
	for line: String in ["Bobble hat", "Pattern: Bobble hat (beanie, knitted in the round)", "Worsted",
			"Deviations: 1", "Round 2, stitch 5: yo instead of k"]:
		assert_true(info.has(line), "shows \"%s\" in %s" % [line, info])
	assert_eq(_yarn_swatches(), [Pattern.DEFAULT_COLOUR, BLUE] as Array[Color], "each yarn's colour")


func test_choosing_another_product_shows_it_instead() -> void:
	var folder: SaveFolder = SaveFolder.new(_path)
	folder.save_product(_freestyle_scarf())
	folder.save_product(_hat_with_a_deviation())
	_open()
	_screen.finish_loading()
	_click("Freestyle scarf")
	_screen.finish_loading()
	assert_true(_screen.find_child("DisplayRail", true, false) != null, "hung over a rail")
	assert_eq(_screen.find_children("*", "FabricRenderer", true, false).size(), 1, "only the scarf is drawn")
	assert_true(_texts().has("Deviations: none"))
	assert_true(_texts().has("Pattern: Freestyle scarf (scarf, knitted flat)"))


func test_a_product_that_cannot_be_opened_says_why() -> void:
	var id: String = SaveFolder.new(_path).save_product(_hat_with_a_deviation())
	var file: String = _path.path_join("products/%s.json" % id)
	TempFolder.write_file(file, FileAccess.get_file_as_string(file).replace("bind_off", "cable"))
	_open()
	_screen.finish_loading()
	assert_eq(_screen.find_children("*", "FabricRenderer", true, false).size(), 0, "nothing to show")
	assert_true(_texts().has("This product file is damaged: its action 35 (cable) cannot be made."), "%s" % _texts())


func test_an_empty_gallery_says_how_to_fill_it() -> void:
	_open()
	assert_true(_texts().has(GalleryScreen.NOTHING_YET))
	assert_eq(_screen.find_children("*", "FabricRenderer", true, false).size(), 0)


func test_a_screenshot_is_saved_to_the_screenshot_folder_and_confirmed() -> void:
	SaveFolder.new(_path).save_product(_hat_with_a_deviation())
	_open()
	_screen.finish_loading()
	var image: Image = Image.create(8, 8, false, Image.FORMAT_RGB8)
	var path: String = _screen.save_screenshot(image)
	assert_true(path.begins_with(_path.path_join("shots")) and FileAccess.file_exists(path), path)
	assert_true(_texts().has("Screenshot saved: %s" % ProjectSettings.globalize_path(path)), "confirmed")


func test_the_menu_button_asks_for_the_main_menu() -> void:
	_open()
	var asked: Array[bool] = []
	_screen.menu_requested.connect(func() -> void: asked.append(true))
	_click("Menu")
	assert_eq(asked.size(), 1)


## Lets a product still loading finish, so its worker thread does not outlive the test.
func tear_down() -> void:
	if _screen != null and is_instance_valid(_screen):
		_screen.finish_loading()
	super()


func _open() -> void:
	_screen = GalleryScreen.new()
	_screen.open(SaveFolder.new(_path), _path.path_join("shots"))
	add_to_tree(_screen)


## "Bobble hat": 8 stitches knitted in the round for 3 rounds, the last in blue,
## with a yarn over made in place of round 2's fifth stitch.
func _hat_with_a_deviation() -> Product:
	var chart: Array[Array] = [Knitted.repeat([K], 8), Knitted.repeat([K], 8), Knitted.repeat([K], 8)]
	var pattern: Pattern = Pattern.new(ProductTemplates.BEANIE, true, 8, chart, Yarn.Weight.WORSTED)
	pattern.name = "Bobble hat"
	pattern.row_colours[2] = BLUE
	var project: Project = Project.from_pattern(pattern)
	Knitted.follow_chart(project.session, 8 + 8 + 4, StitchTypes.YO)
	return project.to_product()


## A Freestyle scarf: 6 stitches, 4 rows of knit.
func _freestyle_scarf() -> Product:
	var setup: FreestyleSetup = FreestyleSetup.new(ProductTemplates.SCARF, 6, Yarn.new(BLUE, Yarn.Weight.BULKY))
	var project: Project = Project.from_freestyle(setup)
	for i: int in 6:
		project.session.apply(KnittingSession.CAST_ON)
	for i: int in 4 * 6:
		project.session.apply(K)
	for i: int in 6:
		project.session.apply(KnittingSession.BIND_OFF)
	return project.to_product()


func _product_buttons() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for node: Node in _screen.find_child("Products", true, false).find_children("*", "Button", true, false):
		texts.append((node as Button).text)
	return texts


func _yarn_swatches() -> Array[Color]:
	var colours: Array[Color] = []
	for node: Node in _screen.find_child("Yarns", true, false).find_children("*", "ColorRect", true, false):
		colours.append((node as ColorRect).color)
	return colours


func _texts() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for node: Node in _screen.find_children("*", "Label", true, false):
		texts.append((node as Label).text)
	return texts


func _click(text: String) -> void:
	for node: Node in _screen.find_children("*", "Button", true, false):
		if (node as Button).text == text:
			(node as Button).pressed.emit()
			return
	fail("no button reads \"%s\"" % text)
