class_name NpcProfile
extends Resource

@export var npc_id: StringName = &""
@export var display_name: String = ""
@export var display_name_en: String = ""
@export var cam_channel: int = 1
@export var model_path: String = ""
@export var dialogue: String = ""
@export var dialogue_variants: PackedStringArray = []
@export var dialogue_variants_en: PackedStringArray = []
@export var real_evidence_text: String = ""
@export var fake_evidence_text: String = ""
@export var doppelganger_text: String = ""
@export var reward_id: StringName = &""


func get_name_localized(is_en: bool) -> String:
	if is_en and not display_name_en.is_empty():
		return display_name_en
	return display_name


func get_dialogues_localized(is_en: bool) -> PackedStringArray:
	if is_en and dialogue_variants_en.size() > 0:
		return dialogue_variants_en
	return dialogue_variants
