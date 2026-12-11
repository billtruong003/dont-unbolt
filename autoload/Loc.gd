extends Node

var lang: StringName = &"vi"


func _ready() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and ("user_lang" in gs):
		var saved: StringName = gs.user_lang
		if saved == &"en" or saved == &"vi":
			lang = saved


func is_en() -> bool:
	return lang == &"en"


func set_lang(new_lang: StringName) -> void:
	var norm_lang: StringName = &"en" if new_lang == &"en" else &"vi"
	if lang == norm_lang:
		return
	lang = norm_lang
	var gs := get_node_or_null("/root/GameState")
	if gs != null and ("user_lang" in gs):
		gs.user_lang = lang
		if gs.has_method("save_settings"):
			gs.save_settings()
	var eb := get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("locale_changed"):
		eb.locale_changed.emit(lang)


func toggle_lang() -> StringName:
	var nxt: StringName = &"en" if lang == &"vi" else &"vi"
	set_lang(nxt)
	return lang


func t(key: StringName) -> String:
	if LocData.STRINGS.has(key):
		var entry: Dictionary = LocData.STRINGS[key]
		return str(entry.get(lang, entry.get(&"vi", String(key))))
	if LocStoryData.STRINGS.has(key):
		var s_entry: Dictionary = LocStoryData.STRINGS[key]
		return str(s_entry.get(lang, s_entry.get(&"vi", String(key))))
	return String(key)


func tr_pair(vi_text: String, en_text: String) -> String:
	return en_text if lang == &"en" else vi_text
