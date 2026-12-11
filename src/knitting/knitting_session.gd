class_name KnittingSession
extends RefCounted
## The knitting core: one piece of knitting worked action by action.
## Pure logic, no scene nodes. A session is fully determined by its setup
## (cast-on count and chart) plus its action log.

enum Phase { CASTING_ON, KNITTING }
enum Result { ACCEPTED, REJECTED }

## The action that casts on one loop.
const CAST_ON := &"cast_on"

var _cast_on_count: int
var _chart_rounds: Array[Array]
var _phase: Phase = Phase.CASTING_ON
var _round: int = 0
## Loop ids waiting to be worked, next one first.
var _left_needle: Array[int] = []
## Loop ids made in the current round, in working order.
var _right_needle: Array[int] = []
var _graph: StitchGraph = StitchGraph.new()
var _action_log: Array[StringName] = []


## A session knitted in the round. `chart_rounds` holds one array of stitch
## type ids per round, in working order.
static func in_the_round(cast_on_count: int, chart_rounds: Array[Array]) -> KnittingSession:
	return KnittingSession.new(cast_on_count, chart_rounds)


func _init(cast_on_count: int, chart_rounds: Array[Array]) -> void:
	assert(cast_on_count > 0, "cast-on count must be positive")
	_cast_on_count = cast_on_count
	_chart_rounds = chart_rounds


## Makes one physical action on the needles (CAST_ON or a stitch type id).
## Actions that are not physically possible right now are rejected and change nothing.
func apply(action: StringName) -> Result:
	if not _is_possible(action):
		return Result.REJECTED
	_action_log.append(action)
	if action == CAST_ON:
		_right_needle.append(_graph.append(CAST_ON, _round, PackedInt32Array()))
		if _right_needle.size() == _cast_on_count:
			_phase = Phase.KNITTING
			_start_next_round()
		return Result.ACCEPTED
	var type: StitchType = StitchTypes.get_type(action)
	var below: PackedInt32Array = PackedInt32Array()
	for i: int in type.loops_consumed:
		below.append(_left_needle.pop_front())
	for i: int in type.loops_produced:
		_right_needle.append(_graph.append(action, _round, below))
	if _left_needle.is_empty():
		_start_next_round()
	return Result.ACCEPTED


func phase() -> Phase:
	return _phase


## 0 while casting on, then 1 for the first knitted round.
func current_round() -> int:
	return _round


## Loops made so far in the current round (or cast on so far).
func stitch_position() -> int:
	return _right_needle.size()


## The physical action the chart calls for next, or &"" once the chart has
## nothing more to work.
func expected_action() -> StringName:
	if _phase == Phase.CASTING_ON:
		return CAST_ON
	var chart_index: int = _round - 1
	if chart_index >= _chart_rounds.size():
		return &""
	var chart_round: Array = _chart_rounds[chart_index]
	var position: int = _right_needle.size()
	return chart_round[position] if position < chart_round.size() else &""


func stitch_graph() -> StitchGraph:
	return _graph


## Every accepted action, in order. Replaying it on a fresh session with the
## same setup reproduces this session.
func action_log() -> Array[StringName]:
	return _action_log.duplicate()


func _is_possible(action: StringName) -> bool:
	if action == CAST_ON:
		return _phase == Phase.CASTING_ON
	if not StitchTypes.has(action) or _phase != Phase.KNITTING:
		return false
	return StitchTypes.get_type(action).loops_consumed <= _left_needle.size()


## Moves the finished round onto the left needle; after the cast-on this is
## the join that closes the loops into a circle.
func _start_next_round() -> void:
	_round += 1
	_left_needle = _right_needle
	_right_needle = []
