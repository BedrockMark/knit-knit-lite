class_name Stitch
extends RefCounted
## One stitch in a Stitch Graph. Cast-on loops are stitches too (type
## KnittingSession.CAST_ON, round 0, nothing below).

const NONE := -1

var id: int
## A StitchTypes id, or KnittingSession.CAST_ON.
var type: StringName
## Round (or row) the stitch was worked in; 0 is the cast-on.
var round_index: int
## The stitch made just before this one on the right needle, or NONE.
var needle_neighbour: int
## The 0-2 stitches this one was pulled through (0 for cast-on loops, 2 for decreases).
var below: PackedInt32Array


func _init(p_id: int, p_type: StringName, p_round_index: int, p_needle_neighbour: int,
		p_below: PackedInt32Array) -> void:
	id = p_id
	type = p_type
	round_index = p_round_index
	needle_neighbour = p_needle_neighbour
	below = p_below


func equals(other: Stitch) -> bool:
	return (id == other.id and type == other.type and round_index == other.round_index
		and needle_neighbour == other.needle_neighbour and below == other.below)
