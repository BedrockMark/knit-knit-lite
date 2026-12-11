class_name KnittingSession
extends RefCounted
## The knitting core: one piece of knitting worked action by action.
## Pure logic, no scene nodes. A session is fully determined by its setup
## (construction method, cast-on count and chart) plus its action log.
##
## "Round" in this interface means the row in flat work.

enum Phase { CASTING_ON, KNITTING, BINDING_OFF, FINISHED }
enum Result { ACCEPTED, REJECTED }

## The action that casts on one loop.
const CAST_ON := &"cast_on"
## The action that binds off one loop.
const BIND_OFF := &"bind_off"

var _in_the_round: bool
var _cast_on_count: int
var _chart_rounds: Array[Array]
var _phase: Phase = Phase.CASTING_ON
var _round: int = 0
## Loop ids waiting to be worked, next one first.
var _left_needle: Array[int] = []
## Loop ids made in the current round, in working order (bound-off loops too).
var _right_needle: Array[int] = []
var _graph: StitchGraph
var _action_log: Array[StringName] = []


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


func _init(p_in_the_round: bool, cast_on_count: int, chart_rounds: Array[Array]) -> void:
	assert(cast_on_count > 0, "cast-on count must be positive")
	_in_the_round = p_in_the_round
	_cast_on_count = cast_on_count
	_chart_rounds = chart_rounds
	_graph = StitchGraph.new(p_in_the_round)


## Makes one physical action on the needles (CAST_ON, BIND_OFF or a stitch type id).
## Actions that are not physically possible right now are rejected and change nothing.
func apply(action: StringName) -> Result:
	if not _is_possible(action):
		return Result.REJECTED
	_action_log.append(action)
	if action == CAST_ON:
		_right_needle.append(_graph.append(CAST_ON, _round, PackedInt32Array(), false))
		if _right_needle.size() == _cast_on_count:
			_phase = Phase.KNITTING
			_start_next_round()
		return Result.ACCEPTED
	if action == BIND_OFF:
		_phase = Phase.BINDING_OFF
		var loop: int = _left_needle.pop_front()
		_right_needle.append(_graph.append(BIND_OFF, _round, PackedInt32Array([loop]), is_wrong_side()))
		if _left_needle.is_empty():
			_phase = Phase.FINISHED
		return Result.ACCEPTED
	var type: StitchType = StitchTypes.get_type(action)
	var below: PackedInt32Array = PackedInt32Array()
	for i: int in type.loops_consumed:
		below.append(_left_needle.pop_front())
	for i: int in type.loops_produced:
		_right_needle.append(_graph.append(action, _round, below, is_wrong_side()))
	if _left_needle.is_empty():
		_start_next_round()
	return Result.ACCEPTED


func phase() -> Phase:
	return _phase


## 0 while casting on, then 1 for the first knitted round (or row).
func current_round() -> int:
	return _round


## Loops made so far in the current round (or cast on / bound off so far).
func stitch_position() -> int:
	return _right_needle.size()


## True while working a wrong-side row (even rows of flat work; never in the round).
func is_wrong_side() -> bool:
	return not _in_the_round and _round > 0 and _round % 2 == 0


## The physical action the chart calls for next: a cast-on, the chart cell
## translated to the side being worked, a bind-off once the chart is knitted,
## or &"" when the piece is finished.
func expected_action() -> StringName:
	match _phase:
		Phase.CASTING_ON:
			return CAST_ON
		Phase.BINDING_OFF:
			return BIND_OFF
		Phase.FINISHED:
			return &""
	var chart_index: int = _round - 1
	if chart_index >= _chart_rounds.size():
		return BIND_OFF if _right_needle.is_empty() else &""
	var chart_round: Array = _chart_rounds[chart_index]
	var position: int = _right_needle.size()
	if position >= chart_round.size():
		return &""
	if not is_wrong_side():
		return chart_round[position]
	var cell: StringName = chart_round[chart_round.size() - 1 - position]
	return StitchTypes.get_type(cell).wrong_side_opposite


func stitch_graph() -> StitchGraph:
	return _graph


## Every accepted action, in order. Replaying it on a fresh session with the
## same setup reproduces this session.
func action_log() -> Array[StringName]:
	return _action_log.duplicate()


func _is_possible(action: StringName) -> bool:
	if action == CAST_ON:
		return _phase == Phase.CASTING_ON
	if action == BIND_OFF:
		# Binding off starts at the beginning of a round and then continues to the end.
		return (_phase == Phase.BINDING_OFF
			or (_phase == Phase.KNITTING and _right_needle.is_empty()))
	if not StitchTypes.has(action) or _phase != Phase.KNITTING:
		return false
	return StitchTypes.get_type(action).loops_consumed <= _left_needle.size()


## Moves the finished round onto the left needle. In the round the first loop
## made is worked first (after the cast-on this is the join that closes the
## circle); flat work turns, so the last loop made is worked first.
func _start_next_round() -> void:
	_round += 1
	_left_needle = _right_needle
	if not _in_the_round:
		_left_needle.reverse()
	_right_needle = []
