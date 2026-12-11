extends TestCase
## Persistence: Patterns, Projects and Products saved as versioned JSON in a
## folder and read back by a fresh SaveFolder, as after restarting the game.

const K := StitchTypes.KNIT
const P := StitchTypes.PURL

var _path: String = TempFolder.fresh("save_folder")


func test_a_saved_pattern_reopens_with_every_field_intact() -> void:
	var pattern: Pattern = ProductTemplates.create(ProductTemplates.BEANIE)
	pattern.name = "Winter hat"
	pattern.yarn_weight = Yarn.Weight.BULKY
	pattern.row_colours[3] = Color(0.1, 0.2, 0.3)
	var id: String = SaveFolder.new(_path).save_pattern(pattern)
	var loaded: LoadResult = SaveFolder.new(_path).load_pattern(id)
	assert_eq(loaded.error, "")
	_assert_same_pattern(loaded.value as Pattern, pattern)


func test_saved_patterns_are_listed_oldest_first_and_can_be_renamed() -> void:
	var folder: SaveFolder = SaveFolder.new(_path)
	var scarf: Pattern = ProductTemplates.create(ProductTemplates.SCARF)
	var scarf_id: String = folder.save_pattern(scarf)
	var hat: Pattern = ProductTemplates.create(ProductTemplates.BEANIE)
	hat.name = "Hat"
	var hat_id: String = folder.save_pattern(hat)
	assert_ne(scarf_id, hat_id)
	assert_eq(_titles(folder.patterns()), PackedStringArray(["Scarf", "Hat"]))
	assert_eq(folder.rename_pattern(scarf_id, "Long scarf"), "")
	var reopened: SaveFolder = SaveFolder.new(_path)
	var entries: Array[SaveFolder.Entry] = reopened.patterns()
	assert_eq(_titles(entries), PackedStringArray(["Long scarf", "Hat"]))
	assert_eq(entries[0].id, scarf_id)
	var renamed: Pattern = reopened.load_pattern(scarf_id).value as Pattern
	assert_eq(renamed.name, "Long scarf")
	assert_eq(renamed.chart, scarf.chart, "renaming keeps the chart")


func test_a_project_saved_mid_row_resumes_to_the_same_fabric_as_an_uninterrupted_one() -> void:
	var project: Project = Project.from_pattern(_ribbing(8, 4))
	var session: KnittingSession = project.session
	for i: int in 8 + 8 + 3:
		session.apply(session.expected_action())
	session.apply(StitchTypes.K2TOG)
	session.apply(P)
	session.tink()
	var id: String = SaveFolder.new(_path).save_project(project)
	var reopened: SaveFolder = SaveFolder.new(_path)
	assert_eq(_titles(reopened.projects()), PackedStringArray(["Scarf, row 2"]))
	var loaded: LoadResult = reopened.load_project(id)
	assert_eq(loaded.error, "")
	var resumed: Project = loaded.value as Project
	assert_eq(resumed.session.current_round(), 2)
	assert_eq(resumed.session.stitch_position(), 4, "three stitches and the k2tog")
	assert_eq(resumed.session.deviations().size(), 1, "the k2tog")
	Knitted.follow_chart(session)
	Knitted.follow_chart(resumed.session)
	assert_true(resumed.session.stitch_graph().equals(session.stitch_graph()), "same Stitch Graph")
	assert_eq(resumed.session.deviations().size(), session.deviations().size())


func test_a_freestyle_project_saved_mid_row_resumes_to_the_same_fabric_with_its_setup() -> void:
	var yarn: Yarn = Yarn.new(Color(0.55, 0.7, 0.5), Yarn.Weight.BULKY)
	var project: Project = Project.from_freestyle(FreestyleSetup.new(ProductTemplates.SCARF, 5, yarn))
	var session: KnittingSession = project.session
	var actions: Array[StringName] = [K, P, StitchTypes.K2TOG, StitchTypes.YO, K, P, StitchTypes.M1LP]
	for i: int in 5:
		actions.push_front(KnittingSession.CAST_ON)
	session.apply_all(actions)
	var id: String = SaveFolder.new(_path).save_project(project)
	var reopened: SaveFolder = SaveFolder.new(_path)
	assert_eq(_titles(reopened.projects()), PackedStringArray(["Freestyle scarf, row 2"]))
	var loaded: LoadResult = reopened.load_project(id)
	assert_eq(loaded.error, "")
	var resumed: Project = loaded.value as Project
	assert_true(resumed.is_freestyle(), "still Freestyle")
	assert_eq(resumed.freestyle.template, ProductTemplates.SCARF)
	assert_eq(resumed.freestyle.cast_on_count, 5)
	assert_eq(resumed.freestyle.yarn.colour, yarn.colour)
	assert_eq(resumed.freestyle.yarn.weight, Yarn.Weight.BULKY)
	assert_eq(resumed.session.stitch_position(), 2)
	var rest: Array[StringName] = [StitchTypes.SSP, P, K, KnittingSession.BIND_OFF, KnittingSession.BIND_OFF]
	assert_eq(session.apply_all(rest), -1)
	assert_eq(resumed.session.apply_all(rest), -1)
	assert_true(resumed.session.stitch_graph().equals(session.stitch_graph()), "same Stitch Graph")
	assert_eq(resumed.session.deviations().size(), 0)


func test_a_freestyle_product_reopens_with_the_pattern_it_was_knitted_as() -> void:
	var yarn: Yarn = Yarn.new(Color(0.4, 0.6, 0.75), Yarn.Weight.FINGERING)
	var project: Project = Project.from_freestyle(FreestyleSetup.new(ProductTemplates.BEANIE, 4, yarn))
	var actions: Array[StringName] = [K, StitchTypes.K2TOG, StitchTypes.M1R, P, K, K, K, K]
	for i: int in 4:
		actions.push_front(KnittingSession.CAST_ON)
	for i: int in 4:
		actions.append(KnittingSession.BIND_OFF)
	assert_eq(project.session.apply_all(actions), -1)
	var product: Product = project.to_product()
	var id: String = SaveFolder.new(_path).save_product(product)
	var folder: SaveFolder = SaveFolder.new(_path)
	assert_eq(_titles(folder.products()), PackedStringArray(["Freestyle beanie"]))
	var loaded: LoadResult = folder.load_product(id)
	assert_eq(loaded.error, "")
	var reopened: Product = loaded.value as Product
	_assert_same_pattern(reopened.pattern, product.pattern)
	assert_eq(reopened.deviations.size(), 0)
	assert_eq(reopened.yarns[0].colour, yarn.colour)
	assert_true(reopened.stitch_graph().equals(project.session.stitch_graph()), "the shape is knitted again")


func test_a_freestyle_project_replays_with_the_construction_method_it_was_saved_with() -> void:
	# As if the scarf template were knitted in the round when the project was started.
	var setup: FreestyleSetup = FreestyleSetup.new(ProductTemplates.SCARF, 3, Yarn.new(Pattern.DEFAULT_COLOUR, Yarn.Weight.WORSTED))
	setup.in_the_round = true
	var project: Project = Project.from_freestyle(setup)
	project.session.apply_all([KnittingSession.CAST_ON, KnittingSession.CAST_ON, KnittingSession.CAST_ON, K, K, K]
		as Array[StringName])
	var id: String = SaveFolder.new(_path).save_project(project)
	var resumed: Project = SaveFolder.new(_path).load_project(id).value as Project
	assert_true(resumed.in_the_round())
	assert_true(resumed.session.stitch_graph().equals(project.session.stitch_graph()), "same Stitch Graph")


func test_a_damaged_freestyle_setup_is_rejected() -> void:
	var setup: FreestyleSetup = FreestyleSetup.new(ProductTemplates.SCARF, 5, Yarn.new(Pattern.DEFAULT_COLOUR, Yarn.Weight.WORSTED))
	var id: String = SaveFolder.new(_path).save_project(Project.from_freestyle(setup))
	var text: String = FileAccess.get_file_as_string(_file("projects", id))
	var cases: Dictionary[String, String] = {
		text.replace("\"template\":\"scarf\"", "\"template\":\"sock\""): "This project file is damaged: its product template is unknown (sock).",
		text.replace("\"in_the_round\":false", "\"in_the_round\":\"no\""): "This project file is damaged: its in the round is missing or invalid.",
		text.replace("\"cast_on_count\":5", "\"cast_on_count\":0"): "This project file is damaged: its cast on count is missing or invalid.",
		text.replace("\"yarn_weight\":\"worsted\"", "\"yarn_weight\":\"lace\""): "This project file is damaged: its yarn weight is unknown (lace).",
		text.replace("\"colour\":[", "\"colour\":[\"red\","): "This project file is damaged: its yarn colour is not three numbers.",
		text.replace("\"freestyle\":{", "\"freestyle\":\"scarf\",\"old\":{"): "This project file is damaged: its freestyle is missing or invalid.",
	}
	for damaged: String in cases:
		TempFolder.write_file(_file("projects", id), damaged)
		var error: String = SaveFolder.new(_path).load_project(id).error
		assert_true(error.begins_with(cases[damaged]), "%s\n  for: %s" % [error, damaged.left(80)])


func test_a_project_saved_in_the_first_format_still_opens() -> void:
	var project: Project = Project.from_pattern(_ribbing(8, 4))
	for i: int in 10:
		project.session.apply(project.session.expected_action())
	var id: String = SaveFolder.new(_path).save_project(project)
	_edit_file("projects", id, func(document: Dictionary) -> void: document["version"] = 1)
	var loaded: LoadResult = SaveFolder.new(_path).load_project(id)
	assert_eq(loaded.error, "")
	assert_eq((loaded.value as Project).session.action_log(), project.session.action_log())


func test_a_project_from_a_newer_version_is_listed_and_rejected_with_a_clear_message() -> void:
	var id: String = SaveFolder.new(_path).save_project(Project.from_pattern(_ribbing(8, 4)))
	_edit_file("projects", id, func(document: Dictionary) -> void: document["version"] = 3)
	var folder: SaveFolder = SaveFolder.new(_path)
	var message: String = ("This project was saved by a newer version of Knit Knit Lite (project format 3; "
		+ "this version reads up to 2). Update the game to open it.")
	assert_eq(folder.load_project(id).error, message)
	assert_eq(folder.load_project(id).value, null)
	var entries: Array[SaveFolder.Entry] = folder.projects()
	assert_eq(entries.size(), 1, "still listed")
	assert_eq(entries[0].error, message)


func test_a_newer_pattern_inside_a_project_is_rejected_too() -> void:
	var id: String = SaveFolder.new(_path).save_project(Project.from_pattern(_ribbing(8, 4)))
	_edit_file("projects", id, func(document: Dictionary) -> void: document["pattern"]["version"] = 7)
	assert_eq(SaveFolder.new(_path).load_project(id).error, ("This project was saved by a newer version of "
		+ "Knit Knit Lite (pattern format 7; this version reads up to 1). Update the game to open it."))


func test_unknown_versions_and_damaged_files_are_rejected_without_crashing() -> void:
	var project: Project = Project.from_pattern(_ribbing(8, 4))
	for i: int in 10:
		project.session.apply(project.session.expected_action())
	var id: String = SaveFolder.new(_path).save_project(project)
	var text: String = FileAccess.get_file_as_string(_file("projects", id))
	var cases: Dictionary[String, String] = {
		"": "This project file is damaged: it is not valid JSON",
		"{\"kind\": \"project\", \"version\": \"one\"}": "This project file has an unknown format version (\"one\").",
		"{\"kind\": \"project\", \"version\": 0}": "This project file has an unknown format version (0).",
		"{\"kind\": \"project\"}": "This project file has an unknown format version (null).",
		"[1, 2]": "This file is not a Knit Knit Lite project.",
		text.replace("\"kind\":\"project\"", "\"kind\":\"product\""): "This file is not a Knit Knit Lite project.",
		text.replace("\"actions\":\"", "\"actions\":\"bind_off "): "This project file is damaged: its action 1 (bind_off) cannot be made.",
		text.replace("cast_on cast_on", "cast_on frog"): "This project file is damaged: its action 2 (frog) cannot be made.",
		text.replace("\"cast_on_count\":8", "\"cast_on_count\":9"): "This project file is damaged: its pattern cannot be knitted (row 1 works 8 stitches, but the cast-on makes 9).",
		text.replace("\"cast_on_count\":8", "\"cast_on_count\":-8"): "This project file is damaged: its cast on count is missing or invalid.",
		text.replace("\"yarn_weight\":\"worsted\"", "\"yarn_weight\":\"lace\""): "This project file is damaged: its yarn weight is unknown (lace).",
		text.replace("\"template\":\"scarf\"", "\"template\":\"sock\""): "This project file is damaged: its product template is unknown (sock).",
		text.replace("knit knit purl purl", "knit knat purl purl"): "This project file is damaged: its chart uses an unknown stitch type (knat).",
		text.replace("\"row_colours\":[[", "\"row_colours\":[\"red\",["): "This project file is damaged: a row colour is not three numbers.",
		text.replace("\"pattern\":{", "\"pattern\":\"scarf\",\"old\":{"): "This project file is damaged: its pattern is missing or invalid.",
	}
	for damaged: String in cases:
		TempFolder.write_file(_file("projects", id), damaged)
		var error: String = SaveFolder.new(_path).load_project(id).error
		assert_true(error.begins_with(cases[damaged]), "%s\n  for: %s" % [error, damaged.left(80)])


func test_a_saved_product_reopens_with_its_pattern_yarns_deviations_and_recomputed_shape() -> void:
	var pattern: Pattern = _ribbing(8, 4)
	var blue: Color = Color(0.2, 0.5, 0.9)
	pattern.row_colours[2] = blue
	pattern.row_colours[3] = blue
	var project: Project = Project.from_pattern(pattern)
	Knitted.follow_chart(project.session, 20, StitchTypes.YO)
	var product: Product = project.to_product()
	var id: String = SaveFolder.new(_path).save_product(product)
	var folder: SaveFolder = SaveFolder.new(_path)
	assert_eq(_titles(folder.products()), PackedStringArray(["Scarf"]))
	assert_eq(folder.products()[0].template, ProductTemplates.SCARF, "listed with its template")
	var loaded: LoadResult = folder.load_product(id)
	assert_eq(loaded.error, "")
	var reopened: Product = loaded.value as Product
	_assert_same_pattern(reopened.pattern, pattern)
	assert_eq(reopened.action_log, product.action_log)
	assert_eq(reopened.yarns.size(), 2, "the main colour and the blue stripe")
	for yarn: Yarn in reopened.yarns:
		assert_eq(yarn.weight, Yarn.Weight.WORSTED)
	assert_eq(reopened.yarns[0].colour, Pattern.DEFAULT_COLOUR)
	assert_eq(reopened.yarns[1].colour, blue)
	assert_eq(reopened.deviations.size(), 1, "the extra yarn over")
	assert_eq(_deviation_fields(reopened.deviations[0]), _deviation_fields(product.deviations[0]))
	assert_eq(reopened.deviations[0].actual, StitchTypes.YO)
	assert_true(reopened.stitch_graph().equals(project.session.stitch_graph()), "the shape is knitted again")


func test_a_product_whose_knitting_is_not_bound_off_is_rejected() -> void:
	var project: Project = Project.from_pattern(_ribbing(8, 4))
	Knitted.follow_chart(project.session)
	var id: String = SaveFolder.new(_path).save_product(project.to_product())
	_edit_file("products", id, func(document: Dictionary) -> void:
		document["actions"] = (document["actions"] as String).trim_suffix(" bind_off"))
	assert_eq(SaveFolder.new(_path).load_product(id).error, "This product file is damaged: it is not bound off.")


func test_a_product_bound_off_straight_from_the_cast_on_is_said_to_be_empty() -> void:
	var project: Project = Project.from_pattern(_ribbing(4, 2))
	Knitted.follow_chart(project.session)
	var id: String = SaveFolder.new(_path).save_product(project.to_product())
	_edit_file("products", id, func(document: Dictionary) -> void:
		document["actions"] = " ".join(["cast_on", "cast_on", "cast_on", "cast_on",
			"bind_off", "bind_off", "bind_off", "bind_off"]))
	assert_eq(SaveFolder.new(_path).load_product(id).error, "This product is empty: it was bound off straight from the cast-on.")
	# A Freestyle one has no chart rows at all.
	_edit_file("products", id, func(document: Dictionary) -> void:
		document["pattern"]["chart"] = []
		document["pattern"]["row_colours"] = [])
	assert_eq(SaveFolder.new(_path).load_product(id).error, "This product is empty: it was bound off straight from the cast-on.")


func test_a_project_whose_pattern_has_no_rows_is_damaged_not_empty() -> void:
	var id: String = SaveFolder.new(_path).save_project(Project.from_pattern(_ribbing(4, 2)))
	_edit_file("projects", id, func(document: Dictionary) -> void:
		document["pattern"]["chart"] = []
		document["pattern"]["row_colours"] = [])
	assert_eq(SaveFolder.new(_path).load_project(id).error,
		"This project file is damaged: its pattern cannot be knitted (the chart has no rows).")


func test_a_product_naming_an_unknown_action_in_a_deviation_is_rejected() -> void:
	var project: Project = Project.from_pattern(_ribbing(8, 4))
	Knitted.follow_chart(project.session, 20, StitchTypes.YO)
	var id: String = SaveFolder.new(_path).save_product(project.to_product())
	_edit_file("products", id, func(document: Dictionary) -> void: document["deviations"][0]["actual"] = "cable")
	assert_eq(SaveFolder.new(_path).load_product(id).error,
		"This product file is damaged: a Deviation names an unknown action (cable).")


func test_a_save_whose_move_into_place_was_cut_short_is_recovered_on_opening_the_folder() -> void:
	var project: Project = Project.from_pattern(_ribbing(8, 4))
	var id: String = SaveFolder.new(_path).save_project(project)
	project.session.apply(KnittingSession.CAST_ON)
	SaveFolder.new(_path).save_project(project, id)
	# A crash after the old save was removed but before the new one was moved in.
	DirAccess.rename_absolute(_file("projects", id), _file("projects", id) + ".partial")
	var reopened: SaveFolder = SaveFolder.new(_path)
	assert_eq(_titles(reopened.projects()), PackedStringArray(["Scarf, casting on"]))
	var resumed: Project = reopened.load_project(id).value as Project
	assert_eq(resumed.session.stitch_position(), 1, "the newer save")
	assert_ne(reopened.save_project(project), id, "its id is still taken")


func test_an_unfinished_write_beside_a_save_is_dropped() -> void:
	var project: Project = Project.from_pattern(_ribbing(8, 4))
	var id: String = SaveFolder.new(_path).save_project(project)
	TempFolder.write_file(_file("projects", id) + ".partial", "{\"kind\": \"proj")
	var reopened: SaveFolder = SaveFolder.new(_path)
	assert_eq(reopened.load_project(id).error, "")
	assert_false(FileAccess.file_exists(_file("projects", id) + ".partial"))


func test_loading_a_project_that_was_never_saved_says_so() -> void:
	assert_eq(SaveFolder.new(_path).load_project("0042").error, "There is no saved project 0042.")


func _file(folder: String, id: String) -> String:
	return _path.path_join(folder).path_join(id + ".json")


## Rewrites a saved file's JSON with `edit`, as a different version of the game might have written it.
func _edit_file(folder: String, id: String, edit: Callable) -> void:
	var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_file(folder, id)))
	edit.call(document)
	TempFolder.write_file(_file(folder, id), JSON.stringify(document))


func _deviation_fields(deviation: Deviation) -> Array:
	return [deviation.stitch_id, deviation.round_index, deviation.position, deviation.cell, deviation.expected,
		deviation.actual]


func _titles(entries: Array[SaveFolder.Entry]) -> PackedStringArray:
	var titles: PackedStringArray = PackedStringArray()
	for entry: SaveFolder.Entry in entries:
		titles.append(entry.title)
	return titles


## A flat k2, p2 rib scarf (every row reads k2, p2 from the right side).
func _ribbing(width: int, rows: int) -> Pattern:
	var chart: Array[Array] = []
	for row: int in rows:
		chart.append(Knitted.repeat([K, K, P, P], width / 4))
	return Pattern.new(ProductTemplates.SCARF, false, width, chart, Yarn.Weight.WORSTED)


func _assert_same_pattern(actual: Pattern, expected: Pattern) -> void:
	assert_true(actual != null, "a pattern was loaded")
	if actual == null:
		return
	assert_eq(actual.name, expected.name)
	assert_eq(actual.template, expected.template)
	assert_eq(actual.in_the_round, expected.in_the_round)
	assert_eq(actual.cast_on_count, expected.cast_on_count)
	assert_eq(actual.yarn_weight, expected.yarn_weight)
	assert_eq(actual.chart, expected.chart)
	assert_eq(actual.row_colours, expected.row_colours)
	assert_eq(actual.stitch_markers, expected.stitch_markers)
