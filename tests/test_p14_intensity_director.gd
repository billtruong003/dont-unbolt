extends SceneTree

const IntensityScript = preload("res://scripts/intensity_director.gd")


func _initialize() -> void:
	var t := GdTestRunner.new()
	var director := IntensityScript.new()
	director.reset(14005)
	var fired: Array[StringName] = []
	var action := func() -> void: fired.append(&"breaker")
	t.assert_true(director.reserve(&"breaker", 6.5, 7.0, action), "First threat reserves a single slot")
	t.assert_true(not director.reserve(&"incense", 8.0, 5.0, action), "Second threat cannot overlap")
	director.step(4.99, false)
	t.assert_true(fired.is_empty(), "Warning lasts at least five seconds")
	director.step(2.0, true)
	t.assert_true(fired.is_empty(), "An external primary threat blocks the queued attack")
	director.step(1.51, false)
	t.assert_eq(fired, [&"breaker"], "After its warning, one threat activates")
	director.step(7.0, false)
	t.assert_true(director.current.is_empty(), "Slot releases once the threat window ends")
	var used: Array[StringName] = []
	for idx: int in range(IntensityScript.DECOYS.size()):
		used.append(director.next_decoy())
	t.assert_true(used.has(&"pipe_echo") and used.has(&"relay_click") and used.has(&"distant_steps"), "Non-damaging scares rotate without repetition")
	t.assert_eq(fired.size(), 1, "Drawing ambience does not activate the reserved action")
	quit(t.finish("test_p14_intensity_director"))
