extends SceneTree
## Headless test runner. Discovers `test_*.gd` files under res://tests, runs every
## `test_*` method on a fresh instance, prints one PASS/FAIL line per test and a
## total, and exits non-zero if anything failed. Any engine or script error
## logged while a test runs fails that test.
##
## Run (see CLAUDE.md): first `--headless --path . --import` to refresh the class_name
## cache, then `--headless --path . --script res://tests/framework/run_tests.gd`.
## Append `-- <text>` to run only the test files whose path contains <text>.

const TESTS_ROOT := "res://tests"
const SKIP_DIRS: Array[String] = ["res://tests/framework"]


class ErrorCollector extends Logger:
	var _mutex: Mutex = Mutex.new()
	var _errors: PackedStringArray = PackedStringArray()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		var text: String = rationale if not rationale.is_empty() else code
		_mutex.lock()
		_errors.append("engine error: %s (%s:%d in %s)" % [text, file, line, function])
		_mutex.unlock()

	func take() -> PackedStringArray:
		_mutex.lock()
		var taken: PackedStringArray = _errors
		_errors = PackedStringArray()
		_mutex.unlock()
		return taken


var _collector: ErrorCollector = ErrorCollector.new()
var _passed: int = 0
var _failed: int = 0
var _started: bool = false


## Tests run on the first frame, once the root viewport is inside the tree, so a
## test can add nodes to `root` and push input events through it.
func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run_all()
	return false


func _run_all() -> void:
	OS.add_logger(_collector)
	var files: PackedStringArray = _find_test_files(TESTS_ROOT)
	files.sort()
	var only: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	for path: String in files:
		if only.is_empty() or only in path:
			_run_file(path)
	OS.remove_logger(_collector)
	print("\n%d passed, %d failed (%d tests)" % [_passed, _failed, _passed + _failed])
	quit(1 if _failed > 0 or _passed == 0 else 0)


func _find_test_files(dir_path: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if dir_path in SKIP_DIRS:
		return found
	for sub: String in DirAccess.get_directories_at(dir_path):
		found.append_array(_find_test_files(dir_path.path_join(sub)))
	for file: String in DirAccess.get_files_at(dir_path):
		if file.begins_with("test_") and file.ends_with(".gd"):
			found.append(dir_path.path_join(file))
	return found


func _run_file(path: String) -> void:
	_collector.take()
	var script: GDScript = load(path) as GDScript
	if script == null or not script.can_instantiate():
		_report(path, "<load>", PackedStringArray(["script failed to load"]) + _collector.take())
		return
	var names: PackedStringArray = PackedStringArray()
	for method: Dictionary in script.get_script_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with("test_") and not method_name in names:
			names.append(method_name)
	if names.is_empty():
		_report(path, "<discover>", PackedStringArray(["no test_* methods found"]))
		return
	for method_name: String in names:
		_collector.take()
		var instance: TestCase = script.new() as TestCase
		if instance == null:
			_report(path, method_name, PackedStringArray(["script does not extend TestCase"]))
			continue
		instance.call(method_name)
		instance.tear_down()
		_report(path, method_name, instance.get_failures() + _collector.take())


func _report(path: String, method_name: String, failures: PackedStringArray) -> void:
	var label: String = "%s::%s" % [path.trim_prefix("res://"), method_name]
	if failures.is_empty():
		_passed += 1
		print("PASS  %s" % label)
		return
	_failed += 1
	print("FAIL  %s" % label)
	for failure: String in failures:
		print("      %s" % failure)
