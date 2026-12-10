class_name NoteOverlay
extends Control

@onready var _rules_box: VBoxContainer = %RulesBox
@onready var _close_btn: Button = %CloseBtn


func _ready() -> void:
	visible = false
	_close_btn.pressed.connect(func() -> void: visible = false)


func set_rules(rules: Array[NightRule]) -> void:
	for c in _rules_box.get_children():
		c.queue_free()
	for idx in range(rules.size()):
		var r := rules[idx]
		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "%d. %s" % [idx + 1, r.text]
		if r.is_sleeper_curse:
			lbl.add_theme_color_override("font_color", Color(0.92, 0.14, 0.14))
		else:
			lbl.add_theme_color_override("font_color", Color(0.15, 0.12, 0.10))
		_rules_box.add_child(lbl)


func toggle_note() -> void:
	visible = not visible
