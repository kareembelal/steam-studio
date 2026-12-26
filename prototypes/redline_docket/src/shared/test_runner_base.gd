class_name TestRunnerBase
extends SceneTree
## Lightweight headless SceneTree test harness for Godot 4 CLI tests.

var passed_count: int = 0
var failed_count: int = 0
var failures: Array[String] = []


func assert_true(cond: bool, message: String) -> void:
	if cond:
		passed_count += 1
	else:
		failed_count += 1
		failures.append("FAIL: " + message)
		printerr("  [FAIL] " + message)


func assert_false(cond: bool, message: String) -> void:
	assert_true(not cond, message)


func assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual == expected:
		passed_count += 1
	else:
		failed_count += 1
		var detail: String = "%s (expected=%s, actual=%s)" % [message, str(expected), str(actual)]
		failures.append("FAIL: " + detail)
		printerr("  [FAIL] " + detail)


func assert_ne(actual: Variant, unexpected: Variant, message: String) -> void:
	if actual != unexpected:
		passed_count += 1
	else:
		failed_count += 1
		var detail: String = "%s (unexpectedly equal to %s)" % [message, str(unexpected)]
		failures.append("FAIL: " + detail)
		printerr("  [FAIL] " + detail)


func assert_lt(actual: float, upper: float, message: String) -> void:
	if actual < upper:
		passed_count += 1
	else:
		failed_count += 1
		var detail: String = "%s (expected < %s, actual=%s)" % [message, str(upper), str(actual)]
		failures.append("FAIL: " + detail)
		printerr("  [FAIL] " + detail)


func assert_ge(actual: float, lower: float, message: String) -> void:
	if actual >= lower:
		passed_count += 1
	else:
		failed_count += 1
		var detail: String = "%s (expected >= %s, actual=%s)" % [message, str(lower), str(actual)]
		failures.append("FAIL: " + detail)
		printerr("  [FAIL] " + detail)


func finish_suite(suite_name: String) -> void:
	print("[%s] Passed: %d | Failed: %d" % [suite_name, passed_count, failed_count])
	if failed_count > 0:
		quit(1)
	else:
		quit(0)
