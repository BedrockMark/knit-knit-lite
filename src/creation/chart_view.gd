class_name ChartView
extends Control
## The chart beside the work, as a knitter reads it: row 1 at the bottom, cells
## in standard chart symbols, the current stitch outlined, worked stitches
## shaded, Deviations marked in red, and each row's number on the side it is
## worked from (right-side rows on the right). Large charts scroll to keep the
## current stitch in view.
##
## Two layers: the cells (redrawn only when the chart scrolls) and the marks on
## top (redrawn after every stitch), so knitting a stitch costs a few rectangles.

const CELL := 18.0
const NUMBER_MARGIN := 30.0
const NO_STITCH_COLOUR := Color(0.62, 0.6, 0.58)
const LINE_COLOUR := Color(0.45, 0.38, 0.33, 0.6)
const INK := Color(0.22, 0.17, 0.14)
const CURRENT_COLOUR := Color(0.1, 0.45, 0.85)
const DEVIATION_COLOUR := Color(0.85, 0.15, 0.1)
const WORKED_SHADE := Color(0.25, 0.18, 0.1, 0.22)

var _pattern: Pattern
var _session: KnittingSession
var _columns: int = 0
## Chart cells where Deviations were made: Vector2i(column, row).
var _deviation_cells: Array[Vector2i] = []
## The column the view is centred on, kept while off the chart.
var _focus_column: int = 0
var _cells: Control
var _marks: Control
## The scrolled window: Vector4i(bottom row, first column, rows shown, columns shown).
var _window: Vector4i = Vector4i(-1, -1, 0, 0)
var _left: float = 0.0


func _ready() -> void:
	_cells = Control.new()
	_marks = Control.new()
	for layer: Control in [_cells, _marks]:
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	_cells.draw.connect(_draw_cells)
	_marks.draw.connect(_draw_marks)
	resized.connect(refresh)


func show_project(project: Project) -> void:
	_pattern = project.pattern
	_session = project.session
	_columns = 0
	for row: Array in _pattern.chart:
		_columns = maxi(_columns, row.size())
	refresh()


## Re-reads the session; call after every action and tink.
func refresh() -> void:
	if _pattern == null or _cells == null or _pattern.chart.is_empty():
		return
	_deviation_cells.clear()
	for deviation: Deviation in _session.deviations():
		var column: int = _pattern.chart_column(deviation.round_index, deviation.cell,
			_is_wrong_side_row(deviation.round_index))
		if column >= 0:
			_deviation_cells.append(Vector2i(column, deviation.round_index))
	var current: int = _current_column()
	if current >= 0:
		_focus_column = current
	var window: Vector4i = _scrolled_window()
	if window != _window:
		_window = window
		_left = NUMBER_MARGIN + (size.x - 2.0 * NUMBER_MARGIN - window.w * CELL) * 0.5
		_cells.queue_redraw()
	_marks.queue_redraw()


func _scrolled_window() -> Vector4i:
	var rows: int = _pattern.chart.size()
	var visible_rows: int = maxi(int(size.y / CELL), 1)
	var visible_columns: int = maxi(int((size.x - 2.0 * NUMBER_MARGIN) / CELL), 1)
	var focus_row: int = clampi(_session.current_round(), 1, rows)
	var bottom_row: int = clampi(focus_row - visible_rows / 3, 1, maxi(rows - visible_rows + 1, 1))
	var first_column: int = 0
	if _columns > visible_columns:
		first_column = clampi(_focus_column - visible_columns / 2, 0, _columns - visible_columns)
	return Vector4i(bottom_row, first_column, mini(visible_rows, rows - bottom_row + 1),
		mini(_columns - first_column, visible_columns))


## The screen rect of a chart cell (which may be outside the window).
func _cell_rect(column: int, row: int) -> Rect2:
	return Rect2(_left + (column - _window.y) * CELL, size.y - (row - _window.x + 1) * CELL, CELL, CELL)


func _draw_cells() -> void:
	var font: Font = get_theme_default_font()
	for row: int in range(_window.x, _window.x + _window.z):
		var cells: Array = _pattern.chart[row - 1]
		var tint: Color = _pattern.row_colours[row - 1].lerp(Color.WHITE, 0.78)
		for column: int in range(_window.y, mini(_window.y + _window.w, cells.size())):
			var rect: Rect2 = _cell_rect(column, row)
			var cell: StringName = cells[column]
			_cells.draw_rect(rect, NO_STITCH_COLOUR if cell == Pattern.NO_STITCH else tint)
			if cell != Pattern.NO_STITCH:
				_draw_symbol(cell, rect, font)
			_cells.draw_rect(rect, LINE_COLOUR, false, 1.0)
		var y: float = _cell_rect(0, row).position.y
		var number_x: float = _left - NUMBER_MARGIN + 2.0 if _is_wrong_side_row(row) else _left + _window.w * CELL + 4.0
		_cells.draw_string(font, Vector2(number_x, y + CELL * 0.75), str(row), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)


## Worked stitches shaded, Deviations outlined in red, the current stitch in blue.
func _draw_marks() -> void:
	var current_row: int = _session.current_round()
	var top_row: int = _window.x + _window.z - 1
	var visible: Rect2 = Rect2(_left, size.y - _window.z * CELL, _window.w * CELL, _window.z * CELL)
	# Rows already worked (all of them once binding off).
	var done_rows: int = clampi(current_row - _window.x, 0, _window.z)
	if _session.phase() == KnittingSession.Phase.BINDING_OFF or _session.phase() == KnittingSession.Phase.FINISHED:
		done_rows = _window.z
	if done_rows > 0:
		_marks.draw_rect(Rect2(_left, size.y - done_rows * CELL, _window.w * CELL, done_rows * CELL), WORKED_SHADE)
	var current_column: int = _current_column()
	if current_row >= _window.x and current_row <= top_row and done_rows < _window.z:
		var row_rect: Rect2 = Rect2(_left, _cell_rect(0, current_row).position.y, _window.w * CELL, CELL)
		if current_column >= 0:
			# Right-side rows are worked from the right edge, wrong-side rows from the left.
			var edge: float = _cell_rect(current_column, current_row).position.x
			if _session.is_wrong_side():
				row_rect = Rect2(row_rect.position, Vector2(edge - row_rect.position.x, CELL))
			else:
				row_rect = Rect2(Vector2(edge + CELL, row_rect.position.y), Vector2(row_rect.end.x - edge - CELL, CELL))
		elif _session.stitch_position() == 0:
			row_rect = Rect2()
		row_rect = row_rect.intersection(visible)
		if row_rect.has_area():
			_marks.draw_rect(row_rect, WORKED_SHADE)
	for cell: Vector2i in _deviation_cells:
		var rect: Rect2 = _cell_rect(cell.x, cell.y)
		if visible.encloses(rect):
			_marks.draw_rect(rect.grow(-2.0), DEVIATION_COLOUR, false, 2.0)
	if current_column >= 0:
		var rect: Rect2 = _cell_rect(current_column, current_row)
		if visible.encloses(rect):
			_marks.draw_rect(rect.grow(1.0), CURRENT_COLOUR, false, 3.0)


## Standard chart symbols (as seen from the right side); other stitch types
## show their abbreviation.
func _draw_symbol(cell: StringName, rect: Rect2, font: Font) -> void:
	var inset: Rect2 = rect.grow(-4.0)
	var dot: bool = false
	match cell:
		StitchTypes.KNIT:
			pass
		StitchTypes.PURL:
			dot = true
		StitchTypes.K2TOG, StitchTypes.P2TOG:
			_cells.draw_line(Vector2(inset.position.x, inset.end.y), Vector2(inset.end.x, inset.position.y), INK, 1.5)
			dot = cell == StitchTypes.P2TOG
		StitchTypes.SSK, StitchTypes.SSP:
			_cells.draw_line(inset.position, inset.end, INK, 1.5)
			dot = cell == StitchTypes.SSP
		StitchTypes.YO:
			_cells.draw_arc(rect.get_center(), CELL * 0.28, 0.0, TAU, 16, INK, 1.5)
		_:
			var text: String = StitchTypes.get_type(cell).abbreviation if StitchTypes.has(cell) else "?"
			_cells.draw_string(font, Vector2(rect.position.x, rect.position.y + CELL * 0.7), text,
				HORIZONTAL_ALIGNMENT_CENTER, CELL, 8, INK)
	if dot:
		_cells.draw_circle(rect.get_center() + (Vector2(0.0, 3.0) if cell != StitchTypes.PURL else Vector2.ZERO), 2.5, INK)


func _current_column() -> int:
	return _pattern.chart_column(_session.current_round(), _session.current_cell(), _session.is_wrong_side())


func _is_wrong_side_row(row: int) -> bool:
	return not _pattern.in_the_round and row % 2 == 0
