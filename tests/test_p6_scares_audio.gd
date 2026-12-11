extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var gs := root.get_node("GameState")
	var eb := root.get_node("EventBus")
	var audio := root.get_node("AudioSynth")

	# 1. Verify all 28 procedural Foley & Voice Blip clips exist
	t.assert_eq(audio.clips.size(), 28, "AudioSynth synthesized all 28 procedural clips")
	for cid: StringName in [
		&"switch_click", &"crt_btn_clunk", &"paper_rustle", &"lighter_flick",
		&"cup_gulp", &"door_latch_heavy", &"watch_beep", &"wet_footstep",
		&"wooden_moktak", &"blip_guard", &"blip_male", &"blip_female", &"blip_anomaly"
	]:
		t.assert_true(audio.clips.has(cid), "New V4 Foley/Voice clip present: %s" % str(cid))

	# 2. Verify World3D_Hallway Door Acoustic Occlusion (720 Hz <-> 20000 Hz)
	audio.set_hallway_occlusion(false)
	t.assert_true(absf(audio.get_hallway_lowpass_cutoff() - 720.0) <= 1.0, "SafeRoom occludes World3D_Hallway at 720 Hz")
	eb.hallway_entered.emit(true)
	t.assert_true(absf(audio.get_hallway_lowpass_cutoff() - 20000.0) <= 1.0, "Stepping into Hallway opens LowPass to 20000 Hz")
	eb.hallway_entered.emit(false)
	t.assert_true(absf(audio.get_hallway_lowpass_cutoff() - 720.0) <= 1.0, "Returning to SafeRoom restores 720 Hz occlusion")

	# 3. Boot ApartmentShift and test 6 Micro-Scares + 5 Rigged Choreographed Jumpscares
	gs.start_shift(&"standard", 2026)
	var scene := (load("res://scenes/apartment_shift.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var sv := scene.get_node("SubViewportContainer/SubViewport")
	var player := sv.get_node("Player") as PlayerController
	var desk := sv.get_node("SafeRoom/SecurityDesk") as Node3D
	var radar := sv.get_node("SafeRoom/CrtRig/RadarController") as RadarController
	var js := scene.get_node("Systems/JumpscareDirector") as JumpscareDirector
	var ed := scene.get_node("Systems/EventDirector") as EventDirector
	var social := scene.get_node("Systems/SocialDeduction") as SocialDeduction
	js.fast_choreo = true

	# Test Micro-Scares MS-01..MS-05 (MS-06 tested automatically via Sleeper)
	t.assert_true(ed.trigger_micro_scare(&"ms01_peephole_shadow"), "MS-01 Peephole Shadow triggered")
	t.assert_true(not ed.trigger_micro_scare(&"ms01_peephole_shadow"), "MS-01 fires at most once per shift")
	t.assert_true(ed.trigger_micro_scare(&"ms02_dead_phone_bell"), "MS-02 Dead Phone single bell triggered")
	t.assert_true(ed.dead_phone_armed, "MS-02 arms eerie dead-phone pickup")
	t.assert_true(ed.answer_dead_phone(), "Answering dead phone plays anomaly breath & moktak")
	t.assert_true(ed.trigger_micro_scare(&"ms03_crt_reflection"), "MS-03 Dark-room CRT reflection triggered")
	t.assert_true(ed.trigger_micro_scare(&"ms04_door_slam_behind"), "MS-04 Post-return door slam triggered")
	t.assert_true(ed.trigger_micro_scare(&"ms05_mirror_first_tease"), "MS-05 First-visit mirror tease triggered")

	# Jumpscare #1: THE GLITCH (Non-Fatal)
	player.set_mode(&"CRT_FOCUS")
	await js.trigger_jumpscare(&"glitch", false)
	t.assert_eq(js.last_anim_played, &"03_Drop_Lunge", "Glitch jumpscare played MON_02 03_Drop_Lunge")
	t.assert_true(js.last_key_light_energy >= 3.0, "Glitch jumpscare lit by dedicated GlitchKeyLight")
	t.assert_true(radar.glitch_timer >= 9.0, "Glitch jumpscare locked CRT into 10s static snow")
	t.assert_eq(player.mode, &"SEATED", "Glitch jumpscare recoiled player out of CRT_FOCUS to SEATED")

	# Jumpscare #2: THE SLEEPER (Non-Fatal 4-beat false calm + bloodstain + MS-06)
	var rules_before := social.active_rules.size()
	await js.trigger_jumpscare(&"sleeper", false)
	t.assert_eq(js.last_scare_beats, 4, "Sleeper jumpscare executed all 4 false-calm & snap beats")
	t.assert_eq(js.last_anim_played, &"01_Hover_Idle", "Sleeper jumpscare posed V4 rigged entity")
	t.assert_true(desk.get_node_or_null("SleeperBloodStain") != null, "Sleeper jumpscare left crimson bloodstain beside NotePaper")
	t.assert_eq(social.active_rules.size(), rules_before + 1, "Sleeper jumpscare added cursed red rule")
	t.assert_true(ed.triggered_micro_scares.has(&"ms06_cursed_note_rustle"), "Sleeper reality shift triggered MS-06 note rustle")

	# Jumpscare #3: THE DROWNED SWIPE (Non-Fatal — MUST keep player in hallway with knockback, 0% chair teleport!)
	player.set_mode(&"WALKING")
	player.global_position = Vector3(0.0, 0.0, -5.8)
	player.yaw = 0.0
	await js.trigger_jumpscare(&"drowned", false)
	t.assert_eq(js.last_anim_played, &"04_Jumpscare_Grab", "Drowned jumpscare played MON_01 04_Jumpscare_Grab")
	t.assert_true(js.last_knockback_applied >= 0.45, "Drowned jumpscare applied physical hallway knockback (%.2fm)" % js.last_knockback_applied)
	t.assert_true(player.global_position.z < -2.2, "Drowned jumpscare kept player in hallway (z=%.2f, NO chair teleport!)" % player.global_position.z)
	t.assert_eq(player.mode, &"WALKING", "Player remains in WALKING mode in hallway after Drowned swipe")

	# Jumpscare #4: THE MIMIC BREACH (Fatal — regret silence + floor pin y=0.26m)
	gs.start_shift(&"standard", 2026)
	await js.trigger_jumpscare(&"mimic", true)
	t.assert_eq(js.last_anim_played, &"04_Jumpscare_Unjaw", "Mimic jumpscare played MON_04 04_Jumpscare_Unjaw")
	t.assert_true(absf(js.last_floor_pin_y - 0.26) <= 0.05, "Mimic jumpscare pinned camera down to tile floor y=0.26m")
	t.assert_true(gs.shift_ended_flag, "Fatal Mimic breach ended shift")

	# Jumpscare #5: THE SHRINE KEEPER SIEGE (Fatal — blackout + 3-step PS1 stop-motion rush)
	gs.start_shift(&"standard", 2026)
	await js.trigger_jumpscare(&"shrine_keeper", true)
	t.assert_eq(js.last_scare_beats, 4, "Shrine Keeper executed blackout + 3-step stop-motion rush")
	t.assert_eq(js.last_anim_played, &"03_Jumpscare_Curse", "Shrine Keeper played MON_03 03_Jumpscare_Curse")
	t.assert_true(gs.shift_ended_flag, "Fatal Shrine Keeper siege ended shift")

	gs.shift_active = false
	scene.queue_free()
	await create_timer(0.15).timeout
	quit(t.finish("test_p6_scares_audio"))
