class_name VisitorSlipUi
extends PanelContainer

const ROOMS := {&"di_nam": "102", &"chi_lan": "404"}
const CHECK_KEYS: Array[StringName] = [&"VISITOR_SLIP_PEEP", &"VISITOR_SLIP_CRT", &"VISITOR_SLIP_PHONE"]
const CASE_KEYS: Array[String] = ["peephole_checked", "tv_checked", "phone_checked"]

var _door: DoorController = null
var _paper: RichTextLabel = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -348.0
	offset_top = 54.0
	offset_right = -20.0
	offset_bottom = 176.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.88, 0.82, 0.63, 0.94)
	style.border_color = Color(0.48, 0.33, 0.19)
	style.set_border_width_all(2)
	style.set_content_margin_all(12.0)
	add_theme_stylebox_override("panel", style)
	_paper = RichTextLabel.new()
	_paper.bbcode_enabled = false
	_paper.fit_content = true
	_paper.scroll_active = false
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.add_theme_color_override("default_color", Color(0.12, 0.095, 0.072))
	_paper.add_theme_font_size_override("normal_font_size", 14)
	var font := SketchUi.get_retro_font()
	if font != null:
		_paper.add_theme_font_override("normal_font", font)
	add_child(_paper)
	visible = false


func bind_door(door: DoorController) -> void:
	_door = door


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	var loc := get_node_or_null("/root/Loc")
	var gs := get_node_or_null("/root/GameState")
	var data: Dictionary = _door.active_case if _door != null else {}
	var npc := data.get("npc") as NpcProfile
	visible = loc != null and npc != null and gs != null and gs.shift_active and int(data.get("verification_stage", 0)) >= ShiftConfig.VerificationStage.CRT
	if not visible:
		return
	var room: String = str(ROOMS.get(npc.npc_id, loc.t(&"VISITOR_SLIP_ROOM_NONE")))
	var lines := PackedStringArray([
		loc.t(&"VISITOR_SLIP_TITLE"),
		str(loc.t(&"VISITOR_SLIP_CLAIM")) % npc.get_name_localized(loc.is_en()),
		str(loc.t(&"VISITOR_SLIP_ROOM")) % room,
	])
	var marks := PackedStringArray()
	for idx: int in range(CHECK_KEYS.size()):
		var mark: String = "[x]" if bool(data.get(CASE_KEYS[idx], false)) else "[ ]"
		marks.append("%s %s" % [mark, loc.t(CHECK_KEYS[idx])])
	lines.append("   ".join(marks))
	var content: String = "\n".join(lines)
	if _paper.text != content:
		_paper.text = content
