class_name GdTestRunner
extends RefCounted

var passed: int = 0
var failed: int = 0


func assert_true(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("ASSERT_FAIL: " + msg)


func assert_eq(a: Variant, b: Variant, msg: String) -> void:
	if a == b:
		passed += 1
	else:
		failed += 1
		push_error("ASSERT_EQ_FAIL: %s (got %s, expected %s)" % [msg, str(a), str(b)])


func finish(suite_name: String) -> int:
	if failed == 0:
		print("PASS: %s (%d assertions)" % [suite_name, passed])
		return 0
	push_error("FAIL: %s (%d passed, %d failed)" % [suite_name, passed, failed])
	return 1
