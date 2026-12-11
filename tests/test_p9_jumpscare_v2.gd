extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")

	gs.start_shift(&"standard", 904)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var js := scene.get_node("Systems/JumpscareDirector") as JumpscareDirector
	var ed := scene.get_node("Systems/EventDirector") as EventDirector
	var ev_mgr := scene.get_node("Systems/EvidenceManager") as EvidenceManager
	var note := scene.get_node("FxOverlay/NoteOverlay") as NoteOverlay
	js.fast_choreo = true

	# 1. Verify all 4 Diegetic Near-Miss Stalkings (non-fatal psychological hauntings)
	t.assert_true(ed.trigger_near_miss(&"nm01_peephole_eye"), "Near-Miss #1 Peephole Watching Eye fired")
	t.assert_true(ed.trigger_near_miss(&"nm02_tjunction_silhouette"), "Near-Miss #2 T-Junction Flashlight Silhouette fired")
	t.assert_true(ed.trigger_near_miss(&"nm03_mirror_phantom"), "Near-Miss #3 WaterCooler Mirror Phantom fired")
	var ev_id: StringName = (ev_mgr.spawned_items[0]["item"] as Dictionary)["id"] as StringName
	ev_mgr.collect_by_id(ev_id)
	note.close_doc()
	t.assert_true(ed.triggered_near_misses.has(&"nm04_post_evidence_whisper"),
		"Near-Miss #4 Post-Evidence Whisper auto-triggered upon filing evidence")
	t.assert_true(not gs.shift_ended_flag, "Near-Miss hauntings never kill the player")

	# 2. Verify Agency-Driven 3-Beat Gaze-Triggered Mimic Jumpscare -> Clean Eye-Contact -> 60-FPS Lunge -> Hard VHS Smash-Cut!
	player.set_mode(&"WALKING")
	player.global_position = Vector3(0.0, 0.0, -0.6)
	player.yaw = 0.0
	await js.trigger_jumpscare_variant(&"mimic", &"mimic_peephole_smash", true)
	t.assert_true(js.last_clean_eye_contact_sec >= 0.20, "Beat 2 held clean 0.26s Eye-Contact Recognition Freeze (0% blood blur)")
	t.assert_true(js.last_physical_lunge_frames >= 4, "Beat 3 executed smooth frame-by-frame physical lunge")
	t.assert_true(js.last_smash_cut_black, "Jumpscare terminated with Hard Black VHS Smash-Cut (zero frozen model)")
	t.assert_true(absf(js.last_floor_pin_y - 0.26) <= 0.06, "Fatal Mimic lunge preserved floor pin y=0.26m")

	# 3. Verify ShrineKeeper 3-Beat Physical Lunge + Smash-Cut
	gs.start_shift(&"standard", 904)
	await js.trigger_jumpscare_variant(&"shrine_keeper", &"keeper_3strobe_drop", true)
	t.assert_true(js.last_physical_lunge_frames >= 4 and js.last_smash_cut_black and js.last_scare_beats >= 4,
		"ShrineKeeper executed 3-Beat physical lunge + VHS smash-cut (4 beats)")

	gs.shift_active = false
	scene.queue_free()
	await create_timer(0.12).timeout
	quit(t.finish("test_p9_jumpscare_v2"))
