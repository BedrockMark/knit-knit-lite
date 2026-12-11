class_name LoadResult
extends RefCounted
## What reading a saved file gave: the Pattern, Project or Product it holds, or
## why it cannot be opened (a message for the player).

## The loaded Pattern, Project or Product; null when `error` is set.
var value: RefCounted
## The title the file was saved with, for listing it without loading it.
var title: String
## The Product Template the file was saved with (e.g. &"scarf"), for listing it;
## &"" when `error` is set.
var template: StringName
## Empty when the file was read; otherwise why not, e.g. "This project was saved
## by a newer version of Knit Knit Lite (...)".
var error: String


func _init(p_value: RefCounted, p_title: String, p_error: String, p_template: StringName = &"") -> void:
	value = p_value
	title = p_title
	error = p_error
	template = p_template


func is_ok() -> bool:
	return error.is_empty()
