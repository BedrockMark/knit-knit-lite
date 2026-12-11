class_name WorkedChart
extends RefCounted
## The stitches a Knitting Session has made, charted the way a knitter would
## chart them: right side up (row 1 at the bottom), each row's cells by chart
## column left to right, every stitch as its right-side chart cell (a purl made
## on a wrong-side row is a knit cell). The chart panel shows it in Freestyle,
## and a Freestyle Product's Pattern is the worked chart of its finished session.
##
## Rows line up on the right edge, where right-side rows start: a row narrower
## than the widest has "no stitch" cells on its left. The row being knitted
## shows the stitches made so far where they will sit once it is finished, if
## no more shaping is done. One cell per stitch: every stitch type makes one.
##
## Building one walks the rounds, not the stitches; `row()` walks one row.

const NONE := Pattern.NO_STITCH

var _session: KnittingSession
var _graph: StitchGraph
var _rows: int
var _width: int = 0


func _init(session: KnittingSession) -> void:
	_session = session
	_graph = session.stitch_graph()
	match session.phase():
		KnittingSession.Phase.CASTING_ON:
			_rows = 0
		KnittingSession.Phase.KNITTING:
			_rows = session.current_round()
		_:
			# The bind-off is worked as a round of its own.
			_rows = session.current_round() - 1
	for row_number: int in range(1, _rows + 1):
		_width = maxi(_width, _row_size(row_number))


## Rows (rounds) made or being knitted; the cast-on and bind-off are not rows.
func row_count() -> int:
	return _rows


## Columns: the widest row.
func width() -> int:
	return _width


## Row `row_number` (1-based) as `width()` cells, left to right: stitch type
## ids, with Pattern.NO_STITCH where the row has no stitch (yet).
func row(row_number: int) -> Array[StringName]:
	var made: Array[Stitch] = _made_in(row_number)
	var cells: Array[StringName] = []
	if _is_wrong_side(row_number):
		# Worked from the left edge.
		var size: int = _row_size(row_number)
		cells.assign(_repeat(_width - size))
		for stitch: Stitch in made:
			cells.append(StitchTypes.get_type(stitch.type).wrong_side_opposite)
		cells.append_array(_repeat(size - made.size()))
	else:
		cells.assign(_repeat(_width - made.size()))
		for i: int in range(made.size() - 1, -1, -1):
			cells.append(made[i].type)
	return cells


## The chart column the next stitch goes in (in the last row), or -1 when not knitting.
func next_column() -> int:
	if _session.phase() != KnittingSession.Phase.KNITTING:
		return -1
	var made: int = _session.stitch_position()
	if _is_wrong_side(_rows):
		return _width - _row_size(_rows) + made
	return _width - 1 - made if made < _width else -1


## Stitches in row `row_number`: all of them once it is finished, or for the row
## being knitted, those made so far plus the loops still to work.
func _row_size(row_number: int) -> int:
	if _session.phase() == KnittingSession.Phase.KNITTING and row_number == _session.current_round():
		return _session.stitch_position() + _session.loops_left()
	return _graph.round_size(row_number) if row_number < _graph.round_count() else 0


func _made_in(row_number: int) -> Array[Stitch]:
	if row_number < _graph.round_count():
		return _graph.stitches_in_round(row_number)
	var none: Array[Stitch] = []
	return none


func _is_wrong_side(row_number: int) -> bool:
	return not _graph.is_in_the_round() and row_number % 2 == 0


static func _repeat(count: int) -> Array[StringName]:
	var cells: Array[StringName] = []
	cells.resize(maxi(count, 0))
	cells.fill(NONE)
	return cells
