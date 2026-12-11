class_name PatternEditor
extends RefCounted
## Edits a Pattern in Design Mode, keeping the chart in step with each edit, with
## undo and redo.
##
## Rows are worked from the right, so the stitch after chart column c is c - 1.
## Changing one stitch for another that works a different number of loops
## rebalances its row, if the row added up before: a decrease takes the next
## stitch (which becomes "no stitch"); an increase keeps the stitch it replaced
## after it, in the nearest "no stitch" cell or a new column. (A row that did
## not add up is left to the edit, which may be its fix.) Whenever a row ends up
## making more or fewer loops, the rows above follow column by column: a loop
## gone greys the stitch above it, a new loop gets a plain stitch above it, all
## the way up the chart. Columns with no stitch in any row are dropped.

const NONE := Pattern.NO_STITCH
## Edits kept for undo; older ones are forgotten.
const UNDO_LIMIT := 200
## The longest repeat (in cells) of knits and purls a row is continued with.
const REPEAT_LIMIT := 12

var _pattern: Pattern
## The pattern before each edit that can be undone, oldest first.
var _undo: Array[Pattern] = []
## The pattern after each edit undone, most recently undone last.
var _redo: Array[Pattern] = []
var _in_stroke: bool = false
var _stroke_remembered: bool = false
## The column of the cell set_cell() is editing, kept up to date as columns are
## inserted; -1 otherwise.
var _edited_column: int = -1


## Edits a copy of `pattern`, with every chart row as wide as the widest.
func _init(pattern: Pattern) -> void:
	_pattern = pattern.copy()
	var width: int = 0
	for cells: Array in _pattern.chart:
		width = maxi(width, cells.size())
	for cells: Array in _pattern.chart:
		while cells.size() < width:
			cells.append(NONE)


## The pattern as edited so far.
func pattern() -> Pattern:
	return _pattern


func can_undo() -> bool:
	return not _undo.is_empty()


func can_redo() -> bool:
	return not _redo.is_empty()


## Takes back the most recent edit not yet undone. Returns false if there is none.
## The pattern's name is not an edit: it stays as it is.
func undo() -> bool:
	if _undo.is_empty():
		return false
	_redo.append(_pattern)
	_pattern = _with_name(_undo.pop_back(), _pattern.name)
	return true


## Makes the most recently undone edit again. Returns false if there is none.
func redo() -> bool:
	if _redo.is_empty():
		return false
	_undo.append(_pattern)
	_pattern = _with_name(_redo.pop_back(), _pattern.name)
	return true


## Names the pattern; not an edit to undo.
func set_name(new_name: String) -> void:
	_pattern.name = new_name


## Edits from here to end_stroke() (e.g. cells painted in one drag) undo as one.
func begin_stroke() -> void:
	_in_stroke = true
	_stroke_remembered = false


func end_stroke() -> void:
	_in_stroke = false


## Sets chart cell `column` (0-based, left to right) of row `row` (1-based) to a
## stitch type id or Pattern.NO_STITCH.
func set_cell(row: int, column: int, cell: StringName) -> void:
	assert(cell == NONE or StitchTypes.has(cell), "unknown stitch type: %s" % cell)
	if row < 1 or row > _pattern.chart.size() or column < 0 or column >= _columns():
		return
	var cells: Array = _pattern.chart[row - 1]
	var old: StringName = cells[column]
	if old == cell:
		return
	_remember()
	var added_up: bool = _loops_worked(row) == _loops_available(row)
	cells[column] = cell
	_edited_column = column
	if added_up and old != NONE and cell != NONE:
		var extra: int = _consumed(cell) - _consumed(old)
		while extra > 0:
			var taken: int = _nearest(row, _edited_column, _is_plain, true)
			if taken < 0:
				break
			cells[taken] = NONE
			_carry_up(row + 1, taken, -1)
			extra -= 1
		while extra < 0:
			_carry_up(row + 1, _add_stitch(row, _edited_column), 1)
			extra += 1
	var made: int = _produced(cell) - _produced(old)
	for i: int in absi(made):
		_carry_up(row + 1, _edited_column, signi(made))
	_edited_column = -1
	_drop_empty_columns()


## Casts on `count` loops (at least one): every row gains or loses the
## difference at its end (the left of the chart), continuing its repeat of knits and purls.
## Stitch markers past the new cast-on are dropped.
func set_cast_on_count(count: int) -> void:
	if count < 1 or count == _pattern.cast_on_count:
		return
	_remember()
	var change: int = count - _pattern.cast_on_count
	_pattern.cast_on_count = count
	for i: int in absi(change):
		_carry_up(1, 0, signi(change))
	var markers: PackedInt32Array = PackedInt32Array()
	for marker: int in _pattern.stitch_markers:
		if marker < count:
			markers.append(marker)
	_pattern.stitch_markers = markers
	_drop_empty_columns()


## Makes the chart `count` rows (or rounds) tall, at least one. Rows are added
## at the top in the top row's yarn, one plain stitch per loop the row below
## makes, copying the knits and purls of the row two below in flat work (the same
## side) or the row below in the round; rows are taken away from the top.
func set_row_count(count: int) -> void:
	var rows: int = _pattern.chart.size()
	if count < 1 or count == rows:
		return
	_remember()
	_pattern.chart.resize(mini(count, rows))
	_pattern.row_colours.resize(mini(count, rows))
	for row: int in range(rows + 1, count + 1):
		var below: Array = _pattern.chart[row - 2]
		var source: Array = below if _pattern.in_the_round or row < 3 else _pattern.chart[row - 3]
		var cells: Array[StringName] = []
		for column: int in below.size():
			if below[column] == NONE:
				cells.append(NONE)
			else:
				cells.append(source[column] if _is_plain(source[column]) else StitchTypes.KNIT)
		_pattern.chart.append(cells)
		_pattern.row_colours.append(_pattern.row_colours.back())
	_drop_empty_columns()


func set_yarn_weight(weight: Yarn.Weight) -> void:
	if weight == _pattern.yarn_weight:
		return
	_remember()
	_pattern.yarn_weight = weight


## Knits every row in `colour`, replacing any stripes.
func set_colour(colour: Color) -> void:
	if _pattern.row_colours.all(func(row_colour: Color) -> bool: return row_colour == colour):
		return
	_remember()
	_pattern.row_colours.fill(colour)


## Knits row `row` (1-based) in `colour`, making a stripe.
func set_row_colour(row: int, colour: Color) -> void:
	if _pattern.row_colours[row - 1] == colour:
		return
	_remember()
	_pattern.row_colours[row - 1] = colour


## Keeps the pattern as it is now for undo, before an edit changes it.
func _remember() -> void:
	if _in_stroke:
		if _stroke_remembered:
			return
		_stroke_remembered = true
	_undo.append(_pattern.copy())
	if _undo.size() > UNDO_LIMIT:
		_undo.pop_front()
	_redo.clear()


static func _with_name(pattern: Pattern, new_name: String) -> Pattern:
	pattern.name = new_name
	return pattern


## Makes rows `from_row` and up follow a change of one loop (more when `change`
## is 1, fewer when -1) that the row below made at chart column `column`. A row
## with no plain stitch to lose works one decrease as a plain stitch instead,
## which leaves the rows above as they were.
func _carry_up(from_row: int, column: int, change: int) -> void:
	for row: int in range(from_row, _pattern.chart.size() + 1):
		if change > 0:
			column = _add_stitch(row, column)
			continue
		var stitch: int = _nearest(row, column, _is_plain)
		if stitch >= 0:
			_pattern.chart[row - 1][stitch] = NONE
			column = stitch
			continue
		var decrease: int = _nearest(row, column, func(cell: StringName) -> bool:
			return _consumed(cell) > _produced(cell))
		if decrease >= 0:
			_pattern.chart[row - 1][decrease] = _continuing_stitch(row, decrease)
		return


## Removes columns that are "no stitch" in every row (keeping at least one).
func _drop_empty_columns() -> void:
	var chart: Array[Array] = _pattern.chart
	for column: int in range(_columns() - 1, -1, -1):
		if _columns() > 1 and chart.all(func(cells: Array) -> bool: return cells[column] == NONE):
			for cells: Array in chart:
				cells.remove_at(column)


func _columns() -> int:
	return _pattern.chart[0].size() if not _pattern.chart.is_empty() else 0


## Puts a plain stitch in the "no stitch" cell of row `row` nearest `column`, or
## in a new column at `column` when the row has none. Returns its column.
func _add_stitch(row: int, column: int) -> int:
	var free: int = _nearest(row, column, func(cell: StringName) -> bool: return cell == NONE)
	if free < 0:
		free = column
		for cells: Array in _pattern.chart:
			cells.insert(free, NONE)
		if _edited_column >= free:
			_edited_column += 1
	_pattern.chart[row - 1][free] = _continuing_stitch(row, free)
	return free


## The plain stitch that continues row `row` at `column`: where the
## rest of the row repeats every few cells (ribbing), the cell one repeat away;
## otherwise the nearest plain stitch, or a knit.
func _continuing_stitch(row: int, column: int) -> StringName:
	var cells: Array = _pattern.chart[row - 1]
	for period: int in range(1, mini(REPEAT_LIMIT, cells.size() - 1) + 1):
		if not _repeats_every(cells, period, column):
			continue
		for source: int in [column + period, column - period]:
			if source >= 0 and source < cells.size() and _is_plain(cells[source]):
				return cells[source]
	var nearest: int = _nearest(row, column, _is_plain, true)
	return cells[nearest] if nearest >= 0 else StitchTypes.KNIT


## Whether `cells` repeat every `period` cells, not counting the cell at `skip`.
static func _repeats_every(cells: Array, period: int, skip: int) -> bool:
	for i: int in cells.size() - period:
		if i != skip and i + period != skip and cells[i] != cells[i + period]:
			return false
	return true


## The column of row `row` nearest `column` whose cell passes `test`, or -1.
## Ties go to the stitch after (to the left); `exclude_column` skips `column` itself.
func _nearest(row: int, column: int, test: Callable, exclude_column: bool = false) -> int:
	var cells: Array = _pattern.chart[row - 1]
	for distance: int in range(1 if exclude_column else 0, cells.size()):
		for candidate: int in [column - distance, column + distance]:
			if candidate >= 0 and candidate < cells.size() and test.call(cells[candidate]):
				return candidate
	return -1


## Loops row `row` (1-based) works from the needle.
func _loops_worked(row: int) -> int:
	var total: int = 0
	for cell: StringName in _pattern.chart[row - 1]:
		total += _consumed(cell)
	return total


## Loops on the needle for row `row`: the cast-on, or what the row below made.
func _loops_available(row: int) -> int:
	return _pattern.cast_on_count if row == 1 else _pattern.row_stitch_counts()[row - 2]


static func _consumed(cell: StringName) -> int:
	return 0 if cell == NONE else StitchTypes.get_type(cell).loops_consumed


static func _produced(cell: StringName) -> int:
	return 0 if cell == NONE else StitchTypes.get_type(cell).loops_produced


## A stitch that works one loop into one loop (knit, purl).
static func _is_plain(cell: StringName) -> bool:
	if cell == NONE:
		return false
	var type: StitchType = StitchTypes.get_type(cell)
	return type.loops_consumed == 1 and type.loops_produced == 1
