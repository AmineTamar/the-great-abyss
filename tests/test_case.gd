extends Node
## Base for test suites run by tests/run_tests.gd. Each test_* method starts at the beginning of a
## physics tick (before nodes process it), so `await ticks(n)` means exactly n processed ticks.

var failures: PackedStringArray = []


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func check_near(actual: float, expected: float, tolerance: float, what: String) -> void:
	check(absf(actual - expected) <= tolerance, "%s: expected %.3f ±%.3f, got %.3f" % [what, expected, tolerance, actual])


func check_vec(actual: Vector2, expected: Vector2, tolerance: float, what: String) -> void:
	check(actual.distance_to(expected) <= tolerance, "%s: expected %s ±%.3f, got %s" % [what, expected, tolerance, actual])
