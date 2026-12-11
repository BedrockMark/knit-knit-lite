class_name SaveFormat
extends RefCounted
## The versioned JSON form of Patterns, Projects and Products.
##
## Every document is a JSON object with a "kind" ("pattern", "project" or
## "product"), the "version" of that kind's format and a display "title". A
## Pattern's chart is one string per row, cells separated by spaces, "." for a
## "no stitch" cell. Reading never trusts the file: anything missing, malformed,
## of an unknown version or from a newer version gives a LoadResult with a
## message instead of a value.

const PATTERN := "pattern"
const PROJECT := "project"
const PRODUCT := "product"
## The format version of each kind this build writes and reads. A later format
## bumps its number and reads the older ones by converting them. Project format
## 2 added Freestyle projects; a format 1 project reads as it is.
const VERSIONS: Dictionary[String, int] = {PATTERN: 1, PROJECT: 2, PRODUCT: 1}
const NO_STITCH_CELL := "."


static func pattern_to_json(pattern: Pattern) -> String:
	return JSON.stringify(_pattern_document(pattern), "", false)


static func pattern_from_json(text: String) -> LoadResult:
	var reader: Reader = Reader.new(PATTERN)
	var document: Dictionary = reader.document(reader.parse(text))
	return reader.result(_read_pattern(reader, document), document)


## A Project is its Pattern (or, knitted Freestyle, its "freestyle" setup:
## template, construction method, cast-on count and yarn) plus its action log
## (one string, actions separated by spaces); its title is its progress, e.g.
## "Scarf, row 12".
static func project_to_json(project: Project) -> String:
	var document: Dictionary = _header(PROJECT, project.progress_text())
	if project.is_freestyle():
		var setup: FreestyleSetup = project.freestyle
		document["freestyle"] = {
			"template": String(setup.template),
			"in_the_round": setup.in_the_round,
			"cast_on_count": setup.cast_on_count,
			"colour": _colour_list(setup.yarn.colour),
			"yarn_weight": _weight_name(setup.yarn.weight),
		}
	else:
		document["pattern"] = _pattern_document(project.pattern)
	document["actions"] = " ".join(PackedStringArray(project.session.action_log()))
	return JSON.stringify(document, "", false)


## The Project, resumed by replaying its action log on its Pattern.
static func project_from_json(text: String) -> LoadResult:
	var reader: Reader = Reader.new(PROJECT)
	var document: Dictionary = reader.document(reader.parse(text))
	return reader.result(_read_project(reader, document), document)


## A Product is its Pattern, action log, yarns and Deviations; its title is the
## pattern's.
static func product_to_json(product: Product) -> String:
	var yarns: Array[Dictionary] = []
	for yarn: Yarn in product.yarns:
		yarns.append({"colour": _colour_list(yarn.colour), "yarn_weight": _weight_name(yarn.weight)})
	var deviations: Array[Dictionary] = []
	for deviation: Deviation in product.deviations:
		deviations.append({
			"stitch": deviation.stitch_id,
			"round": deviation.round_index,
			"position": deviation.position,
			"cell": deviation.cell,
			"expected": String(deviation.expected),
			"actual": String(deviation.actual),
		})
	var document: Dictionary = _header(PRODUCT, product.title())
	document["pattern"] = _pattern_document(product.pattern)
	document["actions"] = " ".join(PackedStringArray(product.action_log))
	document["yarns"] = yarns
	document["deviations"] = deviations
	return JSON.stringify(document, "", false)


## The Product, its shape knitted again by replaying its action log on its
## Pattern. Its yarns and Deviations are the ones saved with it.
static func product_from_json(text: String) -> LoadResult:
	var reader: Reader = Reader.new(PRODUCT)
	var document: Dictionary = reader.document(reader.parse(text))
	var yarns: Array[Yarn] = []
	for yarn: Variant in reader.list(document, "yarns"):
		var fields: Dictionary = yarn if yarn is Dictionary else {}
		var colour: Color = _read_colour(reader, fields.get("colour"), "a yarn colour")
		yarns.append(Yarn.new(colour, _read_weight(reader, fields)))
	var deviations: Array[Deviation] = []
	for deviation: Variant in reader.list(document, "deviations"):
		deviations.append(_read_deviation(reader, deviation if deviation is Dictionary else {}))
	if reader.is_ok() and _has_empty_chart(document):
		# A Freestyle Product's pattern, bound off straight from the cast-on.
		reader.empty()
	var knitted: Project = _read_project(reader, document)
	if knitted != null and not knitted.is_finished():
		reader.fail("it is not bound off")
	elif knitted != null and knitted.is_empty():
		reader.empty()
	if not reader.is_ok():
		return reader.result(null, document)
	var session: KnittingSession = knitted.session
	return reader.result(Product.new(knitted.pattern, session.action_log(), yarns, deviations, session.stitch_graph()),
		document)


## Only the title and Product Template of a `kind` document, for listing it: a
## LoadResult with no value, or the reason it cannot be opened (a damaged body is
## only found on loading).
static func title_from_json(text: String, kind: String) -> LoadResult:
	var reader: Reader = Reader.new(kind)
	var document: Dictionary = reader.document(reader.parse(text))
	reader.text(document, "title")
	return reader.result(null, document)


## Whether the pattern in `document` has a chart with no rows.
static func _has_empty_chart(document: Dictionary) -> bool:
	var pattern: Variant = document.get("pattern")
	return pattern is Dictionary and (pattern as Dictionary).get("chart") is Array and (pattern["chart"] as Array).is_empty()


static func _header(kind: String, title: String) -> Dictionary:
	return {"kind": kind, "version": VERSIONS[kind], "title": title}


## The knittable pattern (or Freestyle setup) and action log in a project or
## product document, replayed into a Project; null (with the reason in `reader`)
## if any part is damaged or an action cannot be made.
static func _read_project(reader: Reader, document: Dictionary) -> Project:
	var pattern: Pattern = null
	var setup: FreestyleSetup = null
	if document.has("freestyle"):
		setup = _read_freestyle(reader, reader.dictionary(document, "freestyle"))
	else:
		pattern = _read_pattern(reader, reader.nested(document, "pattern", PATTERN))
		if pattern != null and not pattern.check().is_valid():
			reader.fail("its pattern cannot be knitted (%s)" % pattern.check().reason)
	var actions: Array[StringName] = []
	for action: String in reader.text(document, "actions").split(" ", false):
		actions.append(StringName(action))
	if not reader.is_ok():
		return null
	var project: Project = Project.from_freestyle(setup) if setup != null else Project.from_pattern(pattern)
	var rejected: int = project.session.apply_all(actions)
	if rejected != -1:
		reader.fail("its action %d (%s) cannot be made" % [rejected + 1, actions[rejected]])
		return null
	return project


## The Freestyle setup in `fields`, or null (with the reason in `reader`).
static func _read_freestyle(reader: Reader, fields: Dictionary) -> FreestyleSetup:
	var template: StringName = _read_template(reader, fields)
	var in_the_round: bool = reader.flag(fields, "in_the_round")
	var cast_on_count: int = reader.whole(fields, "cast_on_count", 1)
	var colour: Color = _read_colour(reader, fields.get("colour"), "its yarn colour")
	var weight: Yarn.Weight = _read_weight(reader, fields)
	if not reader.is_ok():
		return null
	var setup: FreestyleSetup = FreestyleSetup.new(template, cast_on_count, Yarn.new(colour, weight))
	setup.in_the_round = in_the_round
	return setup


## A ProductTemplates id.
static func _read_template(reader: Reader, fields: Dictionary) -> StringName:
	var template: String = reader.text(fields, "template")
	if reader.is_ok() and not StringName(template) in ProductTemplates.ids():
		reader.fail("its product template is unknown (%s)" % template)
	return StringName(template)


static func _read_deviation(reader: Reader, fields: Dictionary) -> Deviation:
	return Deviation.new(reader.whole(fields, "stitch", 0), reader.whole(fields, "round", 0),
		reader.whole(fields, "position", 0), reader.whole(fields, "cell", KnittingSession.NO_CELL),
		_read_action(reader, fields, "expected"), _read_action(reader, fields, "actual"))


## A cast-on, bind-off or stitch type id.
static func _read_action(reader: Reader, fields: Dictionary, key: String) -> StringName:
	var action: StringName = StringName(reader.text(fields, key))
	if reader.is_ok() and not (StitchTypes.has(action) or action in [KnittingSession.CAST_ON, KnittingSession.BIND_OFF]):
		reader.fail("a Deviation names an unknown action (%s)" % action)
	return action


static func _pattern_document(pattern: Pattern) -> Dictionary:
	var rows: PackedStringArray = PackedStringArray()
	for cells: Array in pattern.chart:
		# Converted natively: autosave re-encodes a scarf's ~15,000 cells after every stitch.
		var row: PackedStringArray = PackedStringArray(cells)
		if cells.has(Pattern.NO_STITCH):
			for i: int in row.size():
				if row[i].is_empty():
					row[i] = NO_STITCH_CELL
		rows.append(" ".join(row))
	var colours: Array[Array] = []
	for colour: Color in pattern.row_colours:
		colours.append(_colour_list(colour))
	return {
		"kind": PATTERN,
		"version": VERSIONS[PATTERN],
		"title": pattern.title(),
		"name": pattern.name,
		"template": String(pattern.template),
		"in_the_round": pattern.in_the_round,
		"cast_on_count": pattern.cast_on_count,
		"yarn_weight": _weight_name(pattern.yarn_weight),
		"chart": rows,
		"row_colours": colours,
		"stitch_markers": Array(pattern.stitch_markers),
	}


## The Pattern in `document`, or null (with the reason in `reader`).
static func _read_pattern(reader: Reader, document: Dictionary) -> Pattern:
	var name: String = reader.text(document, "name")
	var template: StringName = _read_template(reader, document)
	var in_the_round: bool = reader.flag(document, "in_the_round")
	var cast_on_count: int = reader.whole(document, "cast_on_count", 1)
	var weight: Yarn.Weight = _read_weight(reader, document)
	var chart: Array[Array] = []
	for row: Variant in reader.list(document, "chart"):
		chart.append(_read_chart_row(reader, row))
	var colours: Array[Color] = []
	for colour: Variant in reader.list(document, "row_colours"):
		colours.append(_read_colour(reader, colour, "a row colour"))
	if reader.is_ok() and colours.size() != chart.size():
		reader.fail("it has %d row colours for %d chart rows" % [colours.size(), chart.size()])
	var markers: PackedInt32Array = PackedInt32Array()
	for marker: Variant in reader.list(document, "stitch_markers"):
		if not Reader.is_whole(marker) or marker < 0 or marker > cast_on_count:
			reader.fail("a stitch marker is not on the cast-on")
			break
		markers.append(int(marker))
	if not reader.is_ok():
		return null
	var pattern: Pattern = Pattern.new(template, in_the_round, cast_on_count, chart, weight)
	pattern.name = name
	pattern.row_colours = colours
	pattern.stitch_markers = markers
	return pattern


static func _read_chart_row(reader: Reader, row: Variant) -> Array[StringName]:
	var cells: Array[StringName] = []
	if not row is String:
		reader.fail("a chart row is not text")
		return cells
	for cell: String in (row as String).split(" ", false):
		if cell == NO_STITCH_CELL:
			cells.append(Pattern.NO_STITCH)
		elif StitchTypes.has(StringName(cell)):
			cells.append(StringName(cell))
		else:
			reader.fail("its chart uses an unknown stitch type (%s)" % cell)
			break
	return cells


## A yarn weight by its lower-case name, e.g. "worsted".
static func _weight_name(weight: Yarn.Weight) -> String:
	return String(Yarn.Weight.find_key(weight)).to_lower()


static func _read_weight(reader: Reader, document: Dictionary) -> Yarn.Weight:
	var weight_name: String = reader.text(document, "yarn_weight").to_upper()
	if reader.is_ok() and not Yarn.Weight.has(weight_name):
		reader.fail("its yarn weight is unknown (%s)" % weight_name.to_lower())
	return Yarn.Weight[weight_name] as Yarn.Weight if reader.is_ok() else Yarn.Weight.WORSTED


## A colour as [red, green, blue]: yarn is opaque.
static func _colour_list(colour: Color) -> Array[float]:
	return [colour.r, colour.g, colour.b]


## `colour` as [red, green, blue]; `what` names it in the message if it is not.
static func _read_colour(reader: Reader, colour: Variant, what: String) -> Color:
	if colour is Array and (colour as Array).size() == 3:
		var channels: Array = colour
		if channels.all(func(channel: Variant) -> bool: return channel is float or channel is int):
			return Color(channels[0], channels[1], channels[2])
	reader.fail("%s is not three numbers" % what)
	return Color.BLACK


## Reads one document, keeping the first reason it cannot be opened.
class Reader:
	extends RefCounted

	## What the file holds, for messages: "pattern", "project" or "product".
	var _kind: String
	var _error: String = ""

	func _init(kind: String) -> void:
		_kind = kind

	func is_ok() -> bool:
		return _error.is_empty()

	## Gives up on the file as damaged, because of `detail` (if nothing else failed first).
	func fail(detail: String) -> void:
		_reject("This %s file is damaged: %s." % [_kind, detail])

	## Gives up on the file as holding nothing: it was bound off with no knitting in it.
	func empty() -> void:
		_reject("This %s is empty: it was bound off straight from the cast-on." % _kind)

	## The JSON value in `text`, or null.
	func parse(text: String) -> Variant:
		var json: JSON = JSON.new()
		if json.parse(text) != OK:
			fail("it is not valid JSON (line %d: %s)" % [json.get_error_line(), json.get_error_message()])
			return null
		return json.data

	## `data` if it is a document of the kind being read, in a version this build reads, else {}.
	func document(data: Variant) -> Dictionary:
		if not is_ok():
			return {}
		if not _is_kind(data, _kind):
			_reject("This file is not a Knit Knit Lite %s." % _kind)
			return {}
		return _readable_version(data, _kind)

	## The `kind` document nested in `document` under `key`, if this build reads its version, else {}.
	func nested(document: Dictionary, key: String, kind: String) -> Dictionary:
		var data: Variant = _field(document, key)
		if not _is_kind(data, kind):
			_missing(key)
			return {}
		return _readable_version(data, kind)

	static func _is_kind(data: Variant, kind: String) -> bool:
		return data is Dictionary and (data as Dictionary).get("kind") is String and data["kind"] == kind

	func _readable_version(data: Dictionary, kind: String) -> Dictionary:
		var version: Variant = data.get("version")
		if not is_whole(version) or version < 1:
			var shown: String = str(int(version)) if is_whole(version) else JSON.stringify(version)
			_reject("This %s file has an unknown format version (%s)." % [_kind, shown])
			return {}
		if version > VERSIONS[kind]:
			_reject(("This %s was saved by a newer version of Knit Knit Lite (%s format %d; this version "
				+ "reads up to %d). Update the game to open it.") % [_kind, kind, version, VERSIONS[kind]])
			return {}
		return data

	## The finished LoadResult: `value` with `document`'s title and Product
	## Template, or the reason.
	func result(value: RefCounted, document: Dictionary) -> LoadResult:
		if not is_ok():
			return LoadResult.new(null, "", _error)
		var title: Variant = document.get("title")
		return LoadResult.new(value, title if title is String else "", "", _template(document))

	## The template of a pattern document, or of the pattern or Freestyle setup in
	## a project or product document; &"" if there is none.
	static func _template(document: Dictionary) -> StringName:
		for part: Variant in [document, document.get("pattern"), document.get("freestyle")]:
			if part is Dictionary and (part as Dictionary).get("template") is String:
				return StringName(part["template"])
		return &""

	func text(document: Dictionary, key: String) -> String:
		var value: Variant = _field(document, key)
		if value is String:
			return value
		_missing(key)
		return ""

	func flag(document: Dictionary, key: String) -> bool:
		var value: Variant = _field(document, key)
		if value is bool:
			return value
		_missing(key)
		return false

	## A whole number of at least `minimum`.
	func whole(document: Dictionary, key: String, minimum: int) -> int:
		var value: Variant = _field(document, key)
		if is_whole(value) and value >= minimum:
			return int(value)
		_missing(key)
		return minimum

	func dictionary(document: Dictionary, key: String) -> Dictionary:
		var value: Variant = _field(document, key)
		if value is Dictionary:
			return value
		_missing(key)
		return {}

	func list(document: Dictionary, key: String) -> Array:
		var value: Variant = _field(document, key)
		if value is Array:
			return value
		_missing(key)
		return []

	## JSON numbers are floats: true for a float holding a (reasonably sized) whole number.
	static func is_whole(value: Variant) -> bool:
		return (value is float or value is int) and value == floorf(value) and absf(value) < 1e9

	func _field(document: Dictionary, key: String) -> Variant:
		return document.get(key) if is_ok() else null

	func _missing(key: String) -> void:
		fail("its %s is missing or invalid" % key.replace("_", " "))

	func _reject(message: String) -> void:
		if _error.is_empty():
			_error = message
