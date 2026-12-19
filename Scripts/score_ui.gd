extends CanvasLayer

@onready var score_label: Label = $ScoreLabel

func _ready() -> void:
	ScoreManager.score_changed.connect(_update)
	_update()

func _update() -> void:
	score_label.text = "Счёт: %d" % ScoreManager.current_score
