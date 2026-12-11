class_name StitchType
extends RefCounted
## One stitch type: how it is written, which key makes it, how it changes the
## stitch count and what it is worked as on the wrong side. Defined only in
## StitchTypes.

var id: StringName
var abbreviation: String
## The physical action that makes this chart stitch on a wrong-side row.
var wrong_side_opposite: StringName
var default_shortcut: Key
## Loops taken off the left needle.
var loops_consumed: int
## Loops put on the right needle.
var loops_produced: int


func _init(p_id: StringName, p_abbreviation: String, p_wrong_side_opposite: StringName,
		p_default_shortcut: Key, p_loops_consumed: int, p_loops_produced: int) -> void:
	id = p_id
	abbreviation = p_abbreviation
	wrong_side_opposite = p_wrong_side_opposite
	default_shortcut = p_default_shortcut
	loops_consumed = p_loops_consumed
	loops_produced = p_loops_produced
