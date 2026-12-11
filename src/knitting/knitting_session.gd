class_name KnittingSession
extends RefCounted
## The knitting core: one piece of knitting worked action by action.
## Pure logic, no scene nodes. A session is fully determined by its setup
## (construction method, cast-on count and chart) plus its action log.
##
## "Round" in this interface means the row in flat work.
##
## The chart is followed by loops, not by stitch count: each chart cell starts
## at the loop of the left needle that its preceding cells consume up to. When a
## Deviation consumes more or fewer loops than its cell, the chart realigns at
## the next cell boundary, and loops no cell starts at (left over by a missed
## decrease, or extra loops in later rounds) are uncharted: nothing is expected
## of them and any stitch there is accepted without a Deviation.
##
## A Freestyle session has no chart at all: it accepts any stitch the needles
## can take, expects no stitch type and never records a Deviation.

enum Phase { CASTING_ON, KNITTING, BINDING_OFF, FINISHED }
enum Result { ACCEPTED, REJECTED }

## The action that casts on one loop.
const CAST_ON := &"cast_on"
## The action that binds off one loop.
const BIND_OFF := &"bind_off"
const NO_CELL := -1

var _in_the_round: bool
var _cast_on_count: int
var _chart_rounds: Array[Array]
var _freestyle: bool

var _phase: Phase
var _round: int
## Loop ids waiting to be worked, next one first.
var _left_needle: Array[int]
## Loop ids made in the current round, in working order (bound-off loops too).
var _right_needle: Array[int]
var _graph: StitchGraph
var _action_log: Array[StringName]
var _deviations: Array[Deviation]
## The current round's chart cells as physical actions, in working order.
var _row_cells: Array[StringName]
## For each cell, the number of left-needle loops worked before it starts.
var _row_cell_starts: PackedInt32Array
## Loops taken off the left needle so far this round.
var _loops_worked: int
## Cells before this index have been worked (or skipped).
var _cell_cursor: int
## Restore points for tink, one after each action that started a round, oldest first.
var _checkpoints: Array[Checkpoint]


## The whole session state right after an action, minus what only ever grows
## (stitch graph, action log, Deviations), which are kept as lengths.
class Checkpoint:
	extends RefCounted
	var log_size: int
	var graph_size: int
	var deviation_count: int
	var phase: Phase
	var round_index: int
	var left_needle: Array[int]
	var right_needle: Array[int]
	var loops_worked: int
	var cell_cursor: int


## A session knitted in the round. `chart_rounds` holds one array of stitch
## type ids per round, in working order.
static func in_the_round(cast_on_count: int, chart_rounds: Array[Array]) -> KnittingSession:
	return KnittingSession.new(true, cast_on_count, chart_rounds)


## A session knitted flat, turning at the end of each row. Row 1 is a right-side
## row. `chart_rows` holds one array of stitch type ids per row, right side up
## and in right-side working order; wrong-side rows are read in reverse and
## worked as each cell's wrong-side opposite.
static func flat(cast_on_count: int, chart_rows: Array[Array]) -> KnittingSession:
	return KnittingSession.new(false, cast_on_count, chart_rows)


## A session that knits `pattern` (which should pass Pattern.check()).
static func from_pattern(pattern: Pattern) -> KnittingSession:
	var rows: Array[Array] = []
	for row: int in range(1, pattern.chart.size() + 1):
		rows.append(pattern.right_side_working_order(row))
	return KnittingSession.new(pattern.in_the_round, pattern.cast_on_count, rows)


## A Freestyle session: knitted with no pattern, flat or in the round.
static func freestyle(p_in_the_round: bool, cast_on_count: int) -> KnittingSession:
	return KnittingSession.new(p_in_the_round, cast_on_count, [], true)


func _init(p_in_the_round: bool, cast_on_count: int, chart_rounds: Array[Array], p_freestyle: bool = false) -> void:
	assert(cast_on_count > 0, "cast-on count must be positive")
	_in_the_round = p_in_the_round
	_cast_on_count = cast_on_count
	_chart_rounds = chart_rounds
	_freestyle = p_freestyle
	_reset()


## Makes one physical action on the needles (CAST_ON, BIND_OFF or a stitch type id).
## Actions that are not physically possible right now are rejected and change nothing.
func apply(action: StringName) -> Result:
	if not can_make(action):
		return Result.REJECTED
	_make(action)
	return Result.ACCEPTED


## Applies `actions` in order, stopping at the first one rejected. Returns that
## action's index, or -1 when every action was accepted.
func apply_all(actions: Array[StringName]) -> int:
	for i: int in actions.size():
		if apply(actions[i]) != Result.ACCEPTED:
			return i
	return -1


## Tinks the most recent action, leaving the session as if it had never been
## made (Deviations included). Goes back to the start of the action's round and
## replays the round's earlier actions, so a tink costs at most one round.
func tink() -> Result:
	if _action_log.is_empty():
		return Result.REJECTED
	var target: int = _action_log.size() - 1
	# The first checkpoint is the empty needle (log size 0), so one always remains.
	while _checkpoints.back().log_size > target:
		_checkpoints.pop_back()
	var checkpoint: Checkpoint = _checkpoints.back()
	var replay: Array[StringName] = _action_log.slice(checkpoint.log_size, target)
	_restore(checkpoint)
	for action: StringName in replay:
		_make(action)
	return Result.ACCEPTED


func phase() -> Phase:
	return _phase


## 0 while casting on, then 1 for the first knitted round (or row).
func current_round() -> int:
	return _round


## Loops made so far in the current round (or cast on / bound off so far).
func stitch_position() -> int:
	return _right_needle.size()


## Loops still on the left needle, waiting to be worked this round.
func loops_left() -> int:
	return _left_needle.size()


## True while working a wrong-side row (even rows of flat work; never in the round).
func is_wrong_side() -> bool:
	return not _in_the_round and _round > 0 and _round % 2 == 0


## The physical action the chart calls for next: a cast-on, the chart cell
## translated to the side being worked, a bind-off once the chart is knitted,
## or &"" for an uncharted loop or a finished piece.
func expected_action() -> StringName:
	match _phase:
		Phase.CASTING_ON:
			return CAST_ON
		Phase.BINDING_OFF:
			return BIND_OFF
		Phase.FINISHED:
			return &""
	if _freestyle:
		return &""
	var cell: int = _current_cell()
	if cell != NO_CELL:
		return _row_cells[cell]
	if _round > _chart_rounds.size() and _right_needle.is_empty():
		return BIND_OFF
	return &""


## The chart cell the next stitch works, as an index into the current round's
## cells in working order ("no stitch" cells left out), or NO_CELL while casting
## on, binding off or off the chart.
func current_cell() -> int:
	return _current_cell() if _phase == Phase.KNITTING else NO_CELL


func stitch_graph() -> StitchGraph:
	return _graph


## Every accepted action, in order. Replaying it on a fresh session with the
## same setup reproduces this session.
func action_log() -> Array[StringName]:
	return _action_log.duplicate()


## Stitches that differ from the pattern, in the order they were made.
func deviations() -> Array[Deviation]:
	return _deviations.duplicate()


func _reset() -> void:
	_phase = Phase.CASTING_ON
	_round = 0
	_left_needle = []
	_right_needle = []
	_graph = StitchGraph.new(_in_the_round)
	_action_log = []
	_deviations = []
	_row_cells = []
	_row_cell_starts = PackedInt32Array()
	_loops_worked = 0
	_cell_cursor = 0
	_checkpoints = [_checkpoint()]


func _checkpoint() -> Checkpoint:
	var checkpoint: Checkpoint = Checkpoint.new()
	checkpoint.log_size = _action_log.size()
	checkpoint.graph_size = _graph.size()
	checkpoint.deviation_count = _deviations.size()
	checkpoint.phase = _phase
	checkpoint.round_index = _round
	checkpoint.left_needle = _left_needle.duplicate()
	checkpoint.right_needle = _right_needle.duplicate()
	checkpoint.loops_worked = _loops_worked
	checkpoint.cell_cursor = _cell_cursor
	return checkpoint


func _restore(checkpoint: Checkpoint) -> void:
	_action_log.resize(checkpoint.log_size)
	_graph.truncate(checkpoint.graph_size)
	_deviations.resize(checkpoint.deviation_count)
	_phase = checkpoint.phase
	_round = checkpoint.round_index
	_left_needle = checkpoint.left_needle.duplicate()
	_right_needle = checkpoint.right_needle.duplicate()
	_load_chart_row()
	_loops_worked = checkpoint.loops_worked
	_cell_cursor = checkpoint.cell_cursor


## Whether `action` can be made right now: apply() accepts exactly these.
func can_make(action: StringName) -> bool:
	if action == CAST_ON:
		return _phase == Phase.CASTING_ON
	if action == BIND_OFF:
		# Binding off starts at the beginning of a round and then continues to the
		# end. Freestyle work binds off only once a round is knitted, so every
		# Product has at least one row of stitches.
		if _freestyle and _round < 2:
			return false
		return (_phase == Phase.BINDING_OFF
			or (_phase == Phase.KNITTING and (_right_needle.is_empty() or _left_needle.is_empty())))
	if not StitchTypes.has(action) or _phase != Phase.KNITTING:
		return false
	var consumed: int = StitchTypes.get_type(action).loops_consumed
	return consumed == 0 or consumed <= _loops_available()


## Loops the next stitch can take: those left this round, or the whole next
## round when this one is worked to the end.
func _loops_available() -> int:
	return _left_needle.size() if not _left_needle.is_empty() else _right_needle.size()


## Applies a possible action and logs it; an action that starts a round leaves
## a checkpoint for tink.
func _make(action: StringName) -> void:
	var round_before: int = _round
	_work_needles(action)
	if _round != round_before:
		_checkpoints.append(_checkpoint())


## Moves loops between the needles and records the stitches `action` makes.
func _work_needles(action: StringName) -> void:
	_action_log.append(action)
	if action == CAST_ON:
		_right_needle.append(_graph.append(CAST_ON, _round, PackedInt32Array(), false))
		if _right_needle.size() == _cast_on_count:
			_phase = Phase.KNITTING
			_start_next_round()
		return
	var consumed: int = 1 if action == BIND_OFF else StitchTypes.get_type(action).loops_consumed
	if _left_needle.is_empty() and (consumed > 0 or action == BIND_OFF):
		# The round was held open for trailing chart cells (increases); this
		# action skips them and starts the next round.
		_record_deviation_if_unexpected(action)
		_start_next_round()
	_check_against_chart(action)
	if action == BIND_OFF:
		_phase = Phase.BINDING_OFF
		var loop: int = _left_needle.pop_front()
		_right_needle.append(_graph.append(BIND_OFF, _round, PackedInt32Array([loop]), is_wrong_side()))
		if _left_needle.is_empty():
			_phase = Phase.FINISHED
		return
	var type: StitchType = StitchTypes.get_type(action)
	var below: PackedInt32Array = PackedInt32Array()
	for i: int in type.loops_consumed:
		below.append(_left_needle.pop_front())
	_loops_worked += type.loops_consumed
	for i: int in type.loops_produced:
		_right_needle.append(_graph.append(action, _round, below, is_wrong_side()))
	if _left_needle.is_empty() and _current_cell() == NO_CELL:
		_start_next_round()


## Records a Deviation if `action` differs from the charted action here, and
## moves past the chart cell it was made at.
func _check_against_chart(action: StringName) -> void:
	if _phase == Phase.BINDING_OFF:
		return
	_record_deviation_if_unexpected(action)
	var cell: int = _current_cell()
	if cell == NO_CELL:
		return
	var cell_consumes: int = StitchTypes.get_type(_row_cells[cell]).loops_consumed
	var action_consumes: int = 1 if action == BIND_OFF else StitchTypes.get_type(action).loops_consumed
	# An extra increase uses no loop, so the cell it was made at is still due.
	if action_consumes > 0 or cell_consumes == 0:
		_cell_cursor = cell + 1


func _record_deviation_if_unexpected(action: StringName) -> void:
	var expected: StringName = expected_action()
	if not expected.is_empty() and action != expected:
		_deviations.append(Deviation.new(_graph.size(), _round, _right_needle.size(), current_cell(),
			expected, action))


## The chart cell that starts at the next loop, or NO_CELL. Cells left behind
## by a stitch that consumed more loops than charted are skipped, and a cell
## needing more loops than are left (the round is short after a Deviation) is
## not workable, so it is not current.
func _current_cell() -> int:
	var cell: int = _cell_cursor
	while cell < _row_cells.size() and _row_cell_starts[cell] < _loops_worked:
		cell += 1
	if cell >= _row_cells.size() or _row_cell_starts[cell] != _loops_worked:
		return NO_CELL
	if StitchTypes.get_type(_row_cells[cell]).loops_consumed > _left_needle.size():
		return NO_CELL
	return cell


## Moves the finished round onto the left needle. In the round the first loop
## made is worked first (after the cast-on this is the join that closes the
## circle); flat work turns, so the last loop made is worked first.
func _start_next_round() -> void:
	_round += 1
	_left_needle = _right_needle
	if not _in_the_round:
		_left_needle.reverse()
	_right_needle = []
	_load_chart_row()


func _load_chart_row() -> void:
	_row_cells = []
	_row_cell_starts = PackedInt32Array()
	_loops_worked = 0
	_cell_cursor = 0
	var chart_index: int = _round - 1
	if chart_index < 0 or chart_index >= _chart_rounds.size():
		return
	var cells: Array = _chart_rounds[chart_index].duplicate()
	if is_wrong_side():
		cells.reverse()
	var start: int = 0
	for cell: StringName in cells:
		var action: StringName = StitchTypes.get_type(cell).wrong_side_opposite if is_wrong_side() else cell
		_row_cells.append(action)
		_row_cell_starts.append(start)
		start += StitchTypes.get_type(action).loops_consumed
