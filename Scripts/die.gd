extends Control

@onready var _restart_button: Button = $VBoxContainer/RestartGame
@onready var score_label: Label = get_node_or_null("ScoreLabel")
@onready var high_label: Label = get_node_or_null("RecordLabel")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

func open() -> void:
	if score_label:
		score_label.text = "Счёт: %d" % ScoreManager.current_score
	if high_label:
		high_label.text = "Рекорд: %d" % ScoreManager.high_score
	visible = true
	get_tree().paused = true
	if _restart_button:
		_restart_button.grab_focus()

func _on_restart_button_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_main_menu_button_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/start_menu.tscn")
