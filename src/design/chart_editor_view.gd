class_name ChartEditorView
extends Control
## The chart being designed, as a knitter reads it: row 1 at the bottom, cells in
## standard chart symbols on their row's yarn colour, "no stitch" cells grey.
## Beside each row: its yarn swatch, its number and the stitches it leaves on the
## needle. The first row that does not add up is outlined in red.
##
## Press or drag over cells to paint them; press a row's swatch to change its
## yarn. Sits in a ScrollContainer and draws only the rows and columns in view.

## A cell was pressed, or dragged onto while painting.
signal cell_painted(row: int, column: int)
## The mouse button that started painting was released.
signal stroke_finished
signal row_swatch_pressed(row: int)

const CELL := 20.0
const MARGIN := 10.0
const SWATCH_GAP := 8.0
const LABEL_WIDTH := 110.0
const LINE_COLOUR := ChartSymbols.LINE_COLOUR
const PROBLEM_COLOUR := Color(0.8, 0.15, 0.1)
const BACKDROP_COLOUR := Color(0.99, 0.96, 0.9)

var _pattern: Pattern
var _counts: PackedInt32Array = PackedInt32Array()
var _invalid_row: int = 0
var _columns: int = 0
var _painting: bool = false
var _last_painted: Vector2i = Vector2i(-1, -1)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var scroll: ScrollContainer = get_parent() as ScrollContainer
	if scroll != null:
		scroll.get_h_scroll_bar().value_changed.connect(func(_value: float) -> void: queue_redraw())
		scroll.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void: queue_redraw())
	resized.connect(queue_redraw)


## Shows `pattern` (again after every edit).
func show_pattern(pattern: Pattern) -> void:
	_pattern = pattern
	_counts = pattern.row_stitch_counts()
	_invalid_row = pattern.check().row
	_columns = pattern.chart[0].size() if not pattern.chart.is_empty() else 0
	custom_minimum_size = Vector2(_swatch_x() + CELL + LABEL_WIDTH, 2.0 * MARGIN + pattern.chart.size() * CELL)
	queue_redraw()


## The chart cell (column, row) under `point`, or (-1, -1).
func cell_at(point: Vector2) -> Vector2i:
	if _pattern == null or point.x < MARGIN or point.y < MARGIN or point.x >= _labels_x() - SWATCH_GAP:
		return Vector2i(-1, -1)
	var column: int = floori((point.x - MARGIN) / CELL)
	var row: int = _row_at(point.y)
	if row < 1 or row > _pattern.chart.size() or column >= _columns:
		return Vector2i(-1, -1)
	return Vector2i(column, row)


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			var cell: Vector2i = cell_at(button.position)
			if cell.x >= 0:
				_painting = true
				_last_painted = cell
				cell_painted.emit(cell.y, cell.x)
			elif _is_on_swatch(button.position):
				row_swatch_pressed.emit(_row_at(button.position.y))
		elif _painting:
			_painting = false
			stroke_finished.emit()
		accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _painting:
		var cell: Vector2i = cell_at(motion.position)
		if cell.x >= 0 and cell != _last_painted:
			_last_painted = cell
			cell_painted.emit(cell.y, cell.x)
		accept_event()


func _draw() -> void:
	if _pattern == null:
		return
	var view: Rect2 = _visible_rect()
	var rows: int = _pattern.chart.size()
	var font: Font = get_theme_default_font()
	var first_row: int = clampi(_row_at(view.end.y), 1, rows)
	var last_row: int = clampi(_row_at(view.position.y), 1, rows)
	var first_column: int = clampi(floori((view.position.x - MARGIN) / CELL), 0, maxi(_columns - 1, 0))
	var last_column: int = clampi(floori((view.end.x - MARGIN) / CELL), 0, maxi(_columns - 1, 0))
	for row: int in range(first_row, last_row + 1):
		var cells: Array = _pattern.chart[row - 1]
		var colour: Color = _pattern.row_colours[row - 1]
		var tint: Color = colour.lerp(Color.WHITE, 0.78)
		for column: int in range(first_column, last_column + 1):
			ChartSymbols.draw_cell(self, cells[column], _cell_rect(column, row), tint, font)
	if _invalid_row > 0:
		var outline: Rect2 = Rect2(MARGIN, _row_top(_invalid_row), _columns * CELL, CELL)
		draw_rect(outline.grow(1.0), PROBLEM_COLOUR, false, 3.0)
	# The swatches and row labels stay in view on the right, over the cells there.
	var labels_x: float = _labels_x()
	draw_rect(Rect2(labels_x - SWATCH_GAP, view.position.y, view.end.x - labels_x + SWATCH_GAP, view.size.y),
		BACKDROP_COLOUR)
	for row: int in range(first_row, last_row + 1):
		var y: float = _row_top(row)
		var swatch: Rect2 = Rect2(labels_x, y + 2.0, CELL, CELL - 4.0)
		draw_rect(swatch, _pattern.row_colours[row - 1])
		draw_rect(swatch, LINE_COLOUR, false, 1.0)
		var label_colour: Color = PROBLEM_COLOUR if row == _invalid_row else ChartSymbols.INK
		var label: String = "%d   %d sts" % [row, _counts[row - 1]]
		draw_string(font, Vector2(labels_x + CELL + 8.0, y + CELL * 0.75), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, label_colour)


## The part of the chart showing in the scroll container (all of it when not scrolled).
func _visible_rect() -> Rect2:
	var scroll: ScrollContainer = get_parent() as ScrollContainer
	if scroll == null:
		return Rect2(Vector2.ZERO, size)
	return Rect2(Vector2(scroll.scroll_horizontal, scroll.scroll_vertical), scroll.size)


func _cell_rect(column: int, row: int) -> Rect2:
	return Rect2(MARGIN + column * CELL, _row_top(row), CELL, CELL)


func _row_top(row: int) -> float:
	return MARGIN + (_pattern.chart.size() - row) * CELL


## The row at height `y`; 0 or past the top row when outside the chart.
func _row_at(y: float) -> int:
	if _pattern == null:
		return 0
	return _pattern.chart.size() - floori((y - MARGIN) / CELL)


## Where the swatches start when the chart is scrolled to its right edge.
func _swatch_x() -> float:
	return MARGIN + _columns * CELL + SWATCH_GAP


## Where the swatches are drawn: after the last column, or at the right of the
## view when the chart is wider than the view.
func _labels_x() -> float:
	return minf(_swatch_x(), _visible_rect().end.x - CELL - LABEL_WIDTH)


func _is_on_swatch(point: Vector2) -> bool:
	if _pattern == null or point.y < MARGIN:
		return false
	var row: int = _row_at(point.y)
	return row >= 1 and row <= _pattern.chart.size() and point.x >= _labels_x() and point.x < _labels_x() + CELL
