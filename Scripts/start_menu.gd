extends Control

const GAME_SCENE_PATH := "res://Scenes/game.tscn"

func _ready() -> void:
	var vp := get_node_or_null("SubViewportContainer/SubViewport")
	if vp == null:
		push_warning("SubViewport не найден!")
		return

	var scene: PackedScene = load(GAME_SCENE_PATH)
	if scene == null:
		push_warning("game.tscn не загрузилась!")
		return

	var game: Node = scene.instantiate()
	vp.add_child(game)

	game.process_mode = Node.PROCESS_MODE_DISABLED

func _on_start_button_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE_PATH)

func _on_exit_button_pressed() -> void:
	get_tree().quit()
	
