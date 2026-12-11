extends SceneTree

const AtmosphereScript = preload("res://scripts/hourly_atmosphere.gd")


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var warm: Color = AtmosphereScript.sample(0.0)["grade"]
	var cold: Color = AtmosphereScript.sample(3.0)["grade"]
	var crimson: Color = AtmosphereScript.sample(5.0)["grade"]
	t.assert_true(warm.r > warm.b and cold.b > cold.r and crimson.r > crimson.g, "Three hour markers have the intended color hierarchy")
	var density0: float = AtmosphereScript.sample(0.0)["fog_density"]
	var density3: float = AtmosphereScript.sample(3.0)["fog_density"]
	var density5: float = AtmosphereScript.sample(5.0)["fog_density"]
	t.assert_true(density0 < density3 and density3 < density5, "Fog thickens before dawn")
	var before: Color = AtmosphereScript.sample(2.995)["grade"]
	var after: Color = AtmosphereScript.sample(3.005)["grade"]
	t.assert_true(absf(before.b - after.b) < 0.002, "Color transitions remain continuous across hour markers")
	var gs := root.get_node("GameState")
	gs.start_shift(&"standard", 16003)
	gs.play_cold_open = false
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var viewport := scene.get_node("SubViewportContainer/SubViewport")
	var controller := viewport.get_node("HourlyAtmosphere") as AtmosphereScript
	var environment := (viewport.get_node("WorldEnvironment") as WorldEnvironment).environment
	controller.apply_hour(5.0)
	t.assert_true(is_equal_approx(environment.fog_density, density5), "The actual world environment takes on the hourly fog")
	t.assert_true(environment != load("res://environments/night_psx_env.tres"), "Atmosphere changes a per-shift copy of the environment")
	var post := (viewport.get_parent() as SubViewportContainer).material as ShaderMaterial
	var grade: Vector3 = post.get_shader_parameter(&"shift_color_grade")
	t.assert_true(grade.is_equal_approx(Vector3(crimson.r, crimson.g, crimson.b)), "The viewport material receives the same hourly grade")
	gs.shift_active = false
	scene.queue_free()
	await process_frame
	quit(t.finish("test_p16_hourly_atmosphere"))
