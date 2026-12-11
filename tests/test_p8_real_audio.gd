extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var audio := root.get_node("AudioSynth")

	# 1. Backwards compatibility: clips stays 28 while real WAVs + 15 horror_bank WAVs load cleanly!
	t.assert_eq(audio.clips.size(), 28, "Core clips dictionary retains exact 28 keys")
	t.assert_eq(audio.horror_bank.size(), 15, "All 15 real multi-layer horror & ambient WAVs loaded")
	t.assert_true(audio.real_wav_loaded_count >= 26, "Loaded >= 26 real WAV files from assets/audio")

	# 2. Pitch randomization works deterministically across repeated calls
	var pitches: Array[float] = []
	for _i in range(6):
		pitches.append(audio.play_sfx_varied(&"wet_footstep", 0.0, 0.84, 1.16))
	var min_p := pitches[0]
	var max_p := pitches[0]
	for p in pitches:
		min_p = minf(min_p, p)
		max_p = maxf(max_p, p)
	t.assert_true(max_p - min_p > 0.04, "play_sfx_varied varies pitch across consecutive triggers")

	# 3. 3-Layer Jumpscare Combinator produces non-identical multi-layer mixes
	var seen_signatures: Dictionary = {}
	for _i in range(8):
		var mix: Dictionary = audio.play_layered_jumpscare(&"mimic")
		var sig := "%s|%s|%s|%.2f|%d" % [
			str(mix.get("sub", "")),
			str(mix.get("crunch", "")),
			str(mix.get("shriek", "")),
			float(mix.get("shriek_pitch", 1.0)),
			int(mix.get("shriek_delay_ms", 0)),
		]
		seen_signatures[sig] = true
	t.assert_true(seen_signatures.size() >= 6, "3-layer jumpscare mixer generates distinct acoustic combinations")

	# 4. Independent Jumpscare Bus volume slider
	audio.set_scare_volume(0.35)
	var low_db: float = audio.get_scare_bus_db()
	audio.set_scare_volume(0.90)
	var high_db: float = audio.get_scare_bus_db()
	t.assert_true(high_db > low_db + 5.0, "Independent Jumpscare audio bus volume scales cleanly")

	quit(t.finish("test_p8_real_audio"))
