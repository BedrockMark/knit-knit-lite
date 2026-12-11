class_name Product
extends RefCounted
## A finished, bound-off piece: the Pattern it followed, every action that knitted
## it, the yarns it was knitted in and its Deviations. Its shape is the Stitch
## Graph those actions make (recomputed by replaying them when loaded).

var pattern: Pattern
var action_log: Array[StringName]
## Each distinct yarn, in the order the rows use them.
var yarns: Array[Yarn]
var deviations: Array[Deviation]
var _graph: StitchGraph


func _init(p_pattern: Pattern, p_action_log: Array[StringName], p_yarns: Array[Yarn],
		p_deviations: Array[Deviation], graph: StitchGraph) -> void:
	pattern = p_pattern
	action_log = p_action_log
	yarns = p_yarns
	deviations = p_deviations
	_graph = graph


## The pattern's name, or its Product Template's (e.g. "Scarf").
func title() -> String:
	return pattern.title()


func stitch_graph() -> StitchGraph:
	return _graph


## Rest width (x) and height (y) of one stitch, in metres, from the (first row's) yarn.
func stitch_size() -> Vector2:
	return pattern.yarn_for_row(1).stitch_size()
