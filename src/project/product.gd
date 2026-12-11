class_name Product
extends RefCounted
## A finished, bound-off piece: the Pattern it followed, every action that knitted
## it (its shape is recomputed by replaying them) and its Deviations.

var pattern: Pattern
var action_log: Array[StringName]
var deviations: Array[Deviation]


func _init(p_pattern: Pattern, p_action_log: Array[StringName], p_deviations: Array[Deviation]) -> void:
	pattern = p_pattern
	action_log = p_action_log
	deviations = p_deviations
