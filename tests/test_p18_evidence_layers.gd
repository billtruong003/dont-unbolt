extends SceneTree


func _initialize() -> void:
	await process_frame
	var t := GdTestRunner.new()
	var loc := root.get_node("Loc")
	var gs := root.get_node("GameState")
	var inspect := EvidenceInspector3D.new()
	var archive := EvidenceArchiveOverlay.new()
	root.add_child(inspect)
	root.add_child(archive)
	var saved_evidence: Array[StringName] = gs.collected_evidence.duplicate()
	var seen_ids: Array[StringName] = []
	for item: Dictionary in EvidenceCatalog.ITEMS:
		var id: StringName = item["id"]
		t.assert_true(not seen_ids.has(id), "%s is unique" % id)
		seen_ids.append(id)
		for lang: String in ["vi", "en"]:
			var fields := PackedStringArray()
			for kind: String in ["description", "inscription", "thought"]:
				var field: String = str(item.get(kind + "_" + lang, "")).strip_edges()
				t.assert_true(not field.is_empty(), "%s has %s in %s" % [id, kind, lang])
				t.assert_true(not fields.has(field), "%s %s is distinct from its other layers in %s" % [id, kind, lang])
				fields.append(field)
			var rendered := EvidenceCatalog.format_layers(item, lang == "en")
			t.assert_true(rendered.find(fields[0]) < rendered.find(fields[1]) and rendered.find(fields[1]) < rendered.find(fields[2]), "%s renders observation, inscription, then thought in %s" % [id, lang])
	t.assert_eq(seen_ids.size(), 12, "All twelve evidence items are covered")
	var order: Dictionary = EvidenceCatalog.get_item(&"EV_12")
	t.assert_true(str(order["inscription_vi"]).contains("LỆNH XẢ NGẬP") and str(order["inscription_en"]).contains("FLOOD ORDER"), "Original order uses the headings on the prop")
	gs.collected_evidence.assign([&"EV_12"])
	for lang: StringName in [&"vi", &"en"]:
		loc.set_lang(lang)
		inspect.open_evidence(&"EV_12")
		archive.open_archive()
		archive._select_item(&"EV_12")
		var expected := EvidenceCatalog.format_layers(order, lang == &"en")
		t.assert_eq(inspect._story_lbl.text, expected, "Inspector displays all layers in %s" % lang)
		t.assert_eq(archive._detail_body.text, expected, "Archive displays all layers in %s" % lang)
		inspect.close_inspector()
		archive.close_archive()
	gs.collected_evidence = saved_evidence
	loc.set_lang(&"vi")
	inspect.queue_free()
	archive.queue_free()
	await process_frame
	quit(t.finish("test_p18_evidence_layers"))
