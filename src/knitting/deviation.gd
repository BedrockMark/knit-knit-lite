class_name Deviation
extends RefCounted
## A stitch whose physical action differs from the one the pattern called for.

## The (first) stitch the deviating action made.
var stitch_id: int
var round_index: int
## Stitches already made in that round when the deviating action was made.
var position: int
## The chart cell it was made at (see KnittingSession.current_cell()), or
## KnittingSession.NO_CELL.
var cell: int
## The physical action the chart called for.
var expected: StringName
## The physical action actually made.
var actual: StringName


func _init(p_stitch_id: int, p_round_index: int, p_position: int, p_cell: int, p_expected: StringName,
		p_actual: StringName) -> void:
	stitch_id = p_stitch_id
	round_index = p_round_index
	position = p_position
	cell = p_cell
	expected = p_expected
	actual = p_actual
