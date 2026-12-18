extends Control

func _ready() -> void:
	$SubViewportContainer/SubViewport/Game.process_mode = Node.PROCESS_MODE_DISABLED

func _on_start_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/game.tscn")

func _on_exit_button_pressed() -> void:
	get_tree().quit()
