extends Control

@onready var _resume_button: Button = $VBoxContainer/ResumeButton

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("esc") and not event.is_action_pressed("ui_cancel"):
		return
	if visible:
		close()
	elif get_parent() != null and get_parent().can_process():
		open()
	else:
		return
	get_viewport().set_input_as_handled()

func open() -> void:
	visible = true
	get_tree().paused = true
	if _resume_button:
		_resume_button.grab_focus()

func close() -> void:
	visible = false
	get_tree().paused = false

func _on_resume_button_pressed() -> void:
	close()

func _on_restart_button_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_main_menu_button_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/start_menu.tscn")
