extends SceneTree
## Lightweight headless test runner. Runs every test_* method of each res://tests/*_test.gd suite
## in an isolated Godot process. A test fails on a failed check or on any engine error or warning.
##   godot --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd [-- <file filter>]
## Exit code = number of failed tests.

class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		count += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	var args := OS.get_cmdline_user_args()
	var filter := args[0] if args.size() > 0 else ""
	var base_rate := Engine.physics_ticks_per_second
	var total := 0
	var failed := 0
	for file in DirAccess.get_files_at("res://tests"):
		if not file.ends_with("_test.gd") or not (filter.is_empty() or file.contains(filter)):
			continue
		print(file)
		var suite: Node = load("res://tests/" + file).new()
		root.add_child(suite)
		for method in suite.get_method_list():
			var test_name: String = method.name
			if not test_name.begins_with("test_"):
				continue
			total += 1
			suite.failures.clear()
			var errors_before := errors.count
			await physics_frame
			await suite.before_each()
			await suite.call(test_name)
			await suite.after_each()
			Engine.physics_ticks_per_second = base_rate
			if errors.count > errors_before:
				suite.failures.append("%d engine error(s)/warning(s) logged" % (errors.count - errors_before))
			if suite.failures.is_empty():
				print("  PASS  ", test_name)
			else:
				failed += 1
				print("  FAIL  ", test_name)
				for f: String in suite.failures:
					print("        - ", f)
		suite.free()
	print("%d/%d tests passed" % [total - failed, total])
	OS.remove_logger(errors)
	quit(failed)
