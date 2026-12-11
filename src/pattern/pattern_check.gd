class_name PatternCheck
extends RefCounted
## Whether a pattern can be knitted, and if not, the first row that cannot and why.

## 1-based row (or round) at fault; 0 when the pattern is valid or the fault is not in a row.
var row: int
## Empty when valid.
var reason: String


func _init(p_row: int = 0, p_reason: String = "") -> void:
	row = p_row
	reason = p_reason


func is_valid() -> bool:
	return reason.is_empty()
