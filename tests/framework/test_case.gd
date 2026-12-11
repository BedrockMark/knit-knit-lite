class_name TestCase
extends RefCounted
## Base class for tests. The runner creates a fresh instance per `test_*` method
## and reports every failed assertion recorded during that method.

var _failures: PackedStringArray = PackedStringArray()
var _nodes: Array[Node] = []


func get_failures() -> PackedStringArray:
	return _failures


## Adds `node` to the scene tree's root for the duration of the test.
func add_to_tree(node: Node) -> Node:
	(Engine.get_main_loop() as SceneTree).root.add_child(node)
	_nodes.append(node)
	return node


## Called by the runner after each test: frees the nodes added with add_to_tree.
func tear_down() -> void:
	for node: Node in _nodes:
		if is_instance_valid(node):
			node.free()
	_nodes.clear()


func fail(message: String) -> void:
	_failures.append(message)


func assert_true(condition: bool, message: String = "") -> void:
	if not condition:
		fail(_with_context("expected true, got false", message))


func assert_false(condition: bool, message: String = "") -> void:
	if condition:
		fail(_with_context("expected false, got true", message))


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if not _comparable(actual, expected):
		fail(_with_context("type mismatch: got %s (%s), expected %s (%s)" % [
			var_to_str(actual), type_string(typeof(actual)),
			var_to_str(expected), type_string(typeof(expected))], message))
	elif actual != expected:
		fail(_with_context("got %s, expected %s" % [var_to_str(actual), var_to_str(expected)], message))


func assert_ne(actual: Variant, unexpected: Variant, message: String = "") -> void:
	if _comparable(actual, unexpected) and actual == unexpected:
		fail(_with_context("did not expect %s" % var_to_str(actual), message))


static func _comparable(a: Variant, b: Variant) -> bool:
	var ta: int = typeof(a)
	var tb: int = typeof(b)
	if ta == tb:
		return true
	var numbers: Array[int] = [TYPE_INT, TYPE_FLOAT]
	var strings: Array[int] = [TYPE_STRING, TYPE_STRING_NAME]
	return (ta in numbers and tb in numbers) or (ta in strings and tb in strings)


static func _with_context(detail: String, message: String) -> String:
	return detail if message.is_empty() else "%s: %s" % [message, detail]
