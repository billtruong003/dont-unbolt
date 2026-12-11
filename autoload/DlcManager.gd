extends Node

## Scans `dlc/*.pck` beside the executable (or `res://dlc/` in editor) and mounts owned DLC packs.
## Each DLC .pck should contain `res://dlc/<pack_name>/dlc_manifest.json` with:
## { "id": "dlc_b1_1997", "title_vi": "...", "title_en": "...", "desc_vi": "...", "desc_en": "...",
##   "steam_dlc_app_id": 0, "entry_scene": "res://dlc/dlc_b1_1997/shift.tscn" }

signal dlcs_reloaded(count: int)

var loaded_dlcs: Array[Dictionary] = []


func _ready() -> void:
	scan_and_mount_dlcs()


func get_dlc_dir_path() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://dlc")
	return OS.get_executable_path().get_base_dir().path_join("dlc")


func scan_and_mount_dlcs(custom_dir: String = "") -> int:
	loaded_dlcs.clear()
	var dir_path := custom_dir if not custom_dir.is_empty() else get_dlc_dir_path()
	if not DirAccess.dir_exists_absolute(dir_path):
		dlcs_reloaded.emit(0)
		return 0
	var da := DirAccess.open(dir_path)
	if da == null:
		dlcs_reloaded.emit(0)
		return 0
	da.list_dir_begin()
	var fname := da.get_next()
	while not fname.is_empty():
		if not da.current_is_dir() and fname.to_lower().ends_with(".pck"):
			var full_pck := dir_path.path_join(fname)
			var stem := fname.get_basename()
			if ProjectSettings.load_resource_pack(full_pck, true):
				var manifest_path := "res://dlc/%s/dlc_manifest.json" % stem
				if FileAccess.file_exists(manifest_path):
					var txt := FileAccess.get_file_as_string(manifest_path)
					var parsed: Variant = JSON.parse_string(txt)
					if parsed is Dictionary:
						register_manifest(parsed as Dictionary)
		fname = da.get_next()
	da.list_dir_end()
	dlcs_reloaded.emit(loaded_dlcs.size())
	return loaded_dlcs.size()


func register_manifest(manifest: Dictionary) -> bool:
	var dlc_id := StringName(str(manifest.get("id", "")))
	var entry_scene := str(manifest.get("entry_scene", ""))
	if dlc_id.is_empty() or entry_scene.is_empty():
		return false
	var steam_dlc_id: int = int(manifest.get("steam_dlc_app_id", 0))
	var sb := get_node_or_null("/root/SteamBridge")
	if sb != null and sb.has_method("is_dlc_owned") and not bool(sb.is_dlc_owned(steam_dlc_id)):
		return false
	for existing in loaded_dlcs:
		if existing.get("id") == dlc_id:
			return false
	var rec := manifest.duplicate(true)
	rec["id"] = dlc_id
	loaded_dlcs.append(rec)
	return true


func launch_dlc(dlc_id: StringName) -> bool:
	for rec in loaded_dlcs:
		if rec.get("id") == dlc_id:
			var sc_path := str(rec.get("entry_scene", ""))
			if ResourceLoader.exists(sc_path):
				var gs := get_node_or_null("/root/GameState")
				if gs != null:
					gs.start_shift(dlc_id)
				get_tree().change_scene_to_file(sc_path)
				return true
	return false
