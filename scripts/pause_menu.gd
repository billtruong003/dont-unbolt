class_name PauseMenu
extends Control


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	%BtnResume.pressed.connect(_resume)
	%BtnRestart.pressed.connect(func() -> void:
		get_tree().paused = false
		var gs := get_node_or_null("/root/GameState")
		if gs != null:
			gs.start_shift(gs.shift_mode)
		get_tree().reload_current_scene()
	)
	%BtnMenu.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if visible:
			_resume()
		else:
			visible = true
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()


func _resume() -> void:
	visible = false
	get_tree().paused = false
