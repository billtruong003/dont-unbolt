extends SceneTree

func _initialize() -> void:
	await process_frame
	var out_dir := "res://qa_artifacts/raw_frames/props_vi_en"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var loc := root.get_node_or_null("Loc")
	var env_scene := load("res://scenes/apartment_shift.tscn") as PackedScene
	if env_scene == null or loc == null:
		push_error("Missing apartment_shift or Loc")
		quit(1)
		return

	var game := env_scene.instantiate()
	root.add_child(game)
	for _i in range(8):
		await process_frame

	var found := game.find_children("*", "EvidenceInspector3D", true, false)
	var insp: EvidenceInspector3D = (found[0] as EvidenceInspector3D) if not found.is_empty() else null
	if insp == null:
		insp = EvidenceInspector3D.new()
		game.add_child(insp)
	var gs := root.get_node_or_null("GameState")
	if gs != null:
		gs.collected_evidence.assign([&"EV_04", &"EV_05", &"EV_06", &"EV_09", &"EV_11", &"EV_12"])

	var items: Array[StringName] = [&"EV_04", &"EV_05", &"EV_06", &"EV_09", &"EV_11", &"EV_12"]
	var idx: int = 0
	for ev_id in items:
		loc.set_lang(&"vi")
		insp.open_evidence(ev_id)
		for _f in range(4):
			await process_frame
		await _snap(out_dir, "%02d_%s_VI.png" % [idx, String(ev_id)])

		loc.set_lang(&"en")
		insp.open_evidence(ev_id)
		for _f in range(4):
			await process_frame
		await _snap(out_dir, "%02d_%s_EN.png" % [idx + 1, String(ev_id)])
		idx += 2

	insp.close_inspector()
	loc.set_lang(&"vi")
	print("CAPTURE_PROPS_VI_EN_OK: %d frames" % idx)
	quit(0)


func _snap(dir_path: String, fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(dir_path + "/" + fname))
