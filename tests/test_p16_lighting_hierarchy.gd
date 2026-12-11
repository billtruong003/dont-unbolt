extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var original_flash: bool = gs.user_reduce_flashing
	gs.start_shift(&"standard", 16002)
	gs.play_cold_open = false
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var bus := root.get_node("EventBus")
	var overlay := scene.get_node("FxOverlay/PeepholeOverlay") as ColorRect
	bus.player_mode_changed.emit(&"PEEPHOLE")
	t.assert_true(overlay.visible, "Peephole mode shows the aperture overlay")
	bus.player_mode_changed.emit(&"WALKING")
	t.assert_true(not overlay.visible, "Walking restores the full field of view")
	var world := scene.get_node("SubViewportContainer/SubViewport")
	var booth := world.get_node("SafeRoom")
	var fill := booth.get_node("SafeRoomLight") as OmniLight3D
	var door := booth.get_node("DoorPoolLight") as OmniLight3D
	var screen := booth.get_node("CrtSpillLight") as OmniLight3D
	var lamp := booth.get_node("SecurityDesk/DeskLampLight") as SpotLight3D
	t.assert_true(fill.shadow_enabled and fill.omni_range < 5.0, "The booth fill casts shadows and stops before the far corridor")
	t.assert_true(door.omni_range < 1.5 and screen.omni_range < 1.5 and lamp.shadow_enabled, "Door, CRT and desk have compact focal lights")
	var hallway := world.get_node("Hallway/HallwayLighting") as HallwayLighting
	var tube := hallway.get_node("TubeLight1") as OmniLight3D
	gs.user_reduce_flashing = true
	hallway._set_lights_off(true)
	t.assert_true(tube.visible and tube.light_energy > 0.0, "Reduced flashing dims rather than blanking hallway lights")
	gs.user_reduce_flashing = false
	hallway._set_lights_off(true)
	t.assert_true(not tube.visible, "Standard mode preserves the world flicker cue")
	gs.user_reduce_flashing = original_flash
	gs.shift_active = false
	scene.queue_free()
	await process_frame
	bus.player_mode_changed.emit(&"WALKING")
	quit(t.finish("test_p16_lighting_hierarchy"))
