extends SceneTree

func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var audio := root.get_node("AudioSynth")

	var exported: int = audio.export_all_wavs("res://qa_artifacts/audio")
	t.assert_true(exported >= 14, "Exported >= 14 WAV clips (got %d)" % exported)

	var layout := load("res://default_bus_layout.tres") as AudioBusLayout
	t.assert_true(layout != null, "default_bus_layout.tres loaded")

	quit(t.finish("test_p4_audio"))
