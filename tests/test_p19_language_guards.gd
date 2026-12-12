extends SceneTree

const VI_DIACRITICS := r"[ÀÁÂÃÈÉÊÌÍÒÓÔÕÙÚÝàáâãèéêìíòóôõùúýĂăĐđĨĩŨũƠơƯưẠ-ỹ\x{0300}\x{0301}\x{0303}\x{0309}\x{0323}]"
const PLACEHOLDERS := r"%(?:%|[-+0# .0-9]*[dsf])|\{[a-z_]+\}"

var _test := GdTestRunner.new()
var _vietnamese := RegEx.create_from_string(VI_DIACRITICS)
var _fields := RegEx.create_from_string(PLACEHOLDERS)


func _pair(label: String, vi: String, en: String) -> void:
	_test.assert_true(not vi.strip_edges().is_empty() and not en.strip_edges().is_empty(), "%s has both languages" % label)
	_test.assert_true(_vietnamese.search(en) == null, "%s English has no Vietnamese characters" % label)
	_test.assert_eq(_format_signature(vi), _format_signature(en), "%s has matching placeholder order and types" % label)
	_check_percent_rendering(label + "/VI", vi)
	_check_percent_rendering(label + "/EN", en)


func _format_signature(text: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for field: RegExMatch in _fields.search_all(text):
		result.append(field.get_string())
	return result


func _check_percent_rendering(label: String, text: String) -> void:
	var args: Array = []
	var has_escape: bool = false
	for field: String in _format_signature(text):
		if not field.begins_with("%"):
			continue
		if field == "%%":
			has_escape = true
			continue
		match field.right(1):
			"s":
				args.append("label")
			"d":
				args.append(37)
			"f":
				args.append(3.7)
	if args.is_empty():
		_test.assert_true(not has_escape, "%s contains no percent escape in unformatted text" % label)
		return
	_test.assert_true(not _fields.sub(text, "", true).contains("%"), "%s has no invalid percent in its format string" % label)
	var rendered: String = text % args
	_test.assert_true(not rendered.contains("%%"), "%s format produces a single percent sign" % label)


func _initialize() -> void:
	await process_frame
	for catalog: Dictionary in [LocData.STRINGS, LocStoryData.STRINGS]:
		for key: StringName in catalog:
			var row: Dictionary = catalog[key]
			_pair(String(key), str(row.get(&"vi", "")), str(row.get(&"en", "")))
	for id: StringName in LocStoryData.POST_OPEN_VOICE:
		var entry: Array = LocStoryData.POST_OPEN_VOICE[id]
		_test.assert_eq(entry.size(), 3, "%s has a lore key and both dialogue variants" % id)
		if entry.size() == 3:
			_test.assert_true(LocStoryData.STRINGS.has(entry[0]), "%s unlocks an existing lore entry" % id)
			_pair("admission/%s" % id, str(entry[1]), str(entry[2]))
	for npc: NpcProfile in NpcCatalog.get_all_npcs():
		_pair(String(npc.npc_id), npc.display_name, npc.display_name_en)
		var vi: PackedStringArray = npc.dialogue_variants
		var en: PackedStringArray = npc.dialogue_variants_en
		_test.assert_true(not vi.is_empty() and vi.size() == en.size(), "%s has all English dialogue variants" % npc.npc_id)
		for index: int in range(mini(vi.size(), en.size())):
			_pair("%s/%d" % [npc.npc_id, index], vi[index], en[index])
		_test.assert_eq(npc.get_dialogues_localized(true), en, "%s selects English variants" % npc.npc_id)
	for evidence: Dictionary in EvidenceCatalog.ITEMS:
		for field: String in ["title", "description", "inscription", "thought", "hint"]:
			_pair("%s/%s" % [evidence["id"], field], str(evidence.get(field + "_vi", "")), str(evidence.get(field + "_en", "")))
		_test.assert_true(_vietnamese.search(EvidenceCatalog.format_layers(evidence, true)) == null, "%s renders in English" % evidence["id"])
	for spot: Dictionary in EvidenceCatalog.SPAWN_SPOTS:
		_pair("zone/%s" % spot["id"], str(spot.get("zone_vi", "")), str(spot.get("zone_en", "")))
	quit(_test.finish("test_p19_language_guards"))
