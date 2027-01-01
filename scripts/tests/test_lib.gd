extends RefCounted
## Last Signal — shared test helpers for the additive suites (2026-12-22).
##
## Used by test_project_integrity.gd, test_core_systems.gd,
## test_interactables.gd, test_enemies_characters.gd and
## test_rooms_level.gd. Same result contract as test_runner.gd:
## exit 0 when everything passed, 1 otherwise.
##
## No bare assert(): it hangs a headless run (see test_runner.gd).

var passed := 0
var failed := 0
var failures: Array[String] = []
var sections := {}
var _current := "(none)"


func begin(section_name: String) -> void:
	_current = section_name
	if not sections.has(section_name):
		sections[section_name] = {"passed": 0, "failed": 0}
	print("")
	print("=== %s ===" % section_name)


func _tally(ok: bool, label: String, detail: String) -> bool:
	var sec: Dictionary = sections.get(_current, {"passed": 0, "failed": 0})
	if ok:
		passed += 1
		sec["passed"] = int(sec["passed"]) + 1
		print("  PASS %s" % label)
	else:
		failed += 1
		sec["failed"] = int(sec["failed"]) + 1
		var line := label if detail == "" else "%s [%s]" % [label, detail]
		failures.append("%s / %s" % [_current, line])
		printerr("  FAIL %s" % line)
	sections[_current] = sec
	return ok


func eq(actual, expected, label: String) -> bool:
	var ok: bool = actual == expected
	return _tally(ok, label, "expected %s, got %s" % [expected, actual])


func neq(actual, unexpected, label: String) -> bool:
	return _tally(actual != unexpected, label, "should differ from %s" % unexpected)


func truthy(value: bool, label: String) -> bool:
	return _tally(value, label, "expected true, got false")


func falsy(value: bool, label: String) -> bool:
	return _tally(not value, label, "expected false, got true")


func near(actual: float, expected: float, tol: float, label: String) -> bool:
	return _tally(absf(actual - expected) <= tol, label,
		"expected %f +/- %f, got %f" % [expected, tol, actual])


func gt(actual: float, floor_value: float, label: String) -> bool:
	return _tally(actual > floor_value, label, "expected > %s, got %s" % [floor_value, actual])


func gte(actual: float, floor_value: float, label: String) -> bool:
	return _tally(actual >= floor_value, label, "expected >= %s, got %s" % [floor_value, actual])


func lte(actual: float, ceiling: float, label: String) -> bool:
	return _tally(actual <= ceiling, label, "expected <= %s, got %s" % [ceiling, actual])


func has_key(dict: Dictionary, key, label: String) -> bool:
	return _tally(dict.has(key), label, "missing key %s" % key)


func size_eq(array: Array, expected: int, label: String) -> bool:
	return _tally(array.size() == expected, label,
		"expected %d entries, got %d" % [expected, array.size()])


func exists(value, label: String) -> bool:
	return _tally(value != null, label, "is null")


## Prints the per-section summary and returns the process exit code.
func report(suite_name: String) -> int:
	print("")
	print("=== %s — summary ===" % suite_name)
	var names := sections.keys()
	names.sort()
	for name in names:
		var sec: Dictionary = sections[name]
		print("  %-34s %d passed, %d failed" % [name, sec["passed"], sec["failed"]])
	print("  %-34s %d passed, %d failed" % ["TOTAL", passed, failed])
	if failed > 0:
		print("  failing checks:")
		for line in failures:
			print("    - %s" % line)
	return 1 if failed > 0 else 0
