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
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)


func _process(_delta: float) -> void:
	if visible and DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and bool(gs.shift_ended_flag):
		return
	if event.is_action_pressed("ui_cancel"):
		if visible:
			_resume()
		else:
			visible = true
			get_tree().paused = true
			if DisplayServer.get_name() != "headless":
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			%BtnResume.grab_focus()
		get_viewport().set_input_as_handled()


func _resume() -> void:
	visible = false
	get_tree().paused = false
	var gs := get_node_or_null("/root/GameState")
	if DisplayServer.get_name() != "headless" and (gs == null or not bool(gs.shift_ended_flag)):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
