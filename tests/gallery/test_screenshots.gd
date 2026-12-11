extends TestCase
## Screenshots: saved as PNG files named after what they show, never over one another.

var _path: String = TempFolder.fresh("screenshots")


func test_screenshots_are_saved_as_png_files_named_after_the_product_without_overwriting() -> void:
	var image: Image = Image.create(4, 3, false, Image.FORMAT_RGB8)
	image.fill(Color.RED)
	var folder: String = _path.path_join("shots")
	var first: String = Screenshots.save(image, folder, "Freestyle scarf")
	var second: String = Screenshots.save(image, folder, "Freestyle scarf")
	assert_true(first.get_file().begins_with("freestyle-scarf_") and first.ends_with(".png"), first)
	assert_ne(first, second, "a second one beside the first")
	for path: String in [first, second]:
		var saved: Image = Image.load_from_file(path)
		assert_true(saved != null and saved.get_size() == Vector2i(4, 3), "%s holds the image" % path)


func test_a_screenshot_that_cannot_be_written_gives_no_path() -> void:
	var blocked: String = _path.path_join("blocked")
	TempFolder.write_file(blocked, "a file where the folder should be")
	assert_eq(Screenshots.save(Image.create(2, 2, false, Image.FORMAT_RGB8), blocked, "Scarf"), "")
