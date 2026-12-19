extends CanvasLayer

@onready var heart_zero: TextureRect = $HBoxContainer/HeartZero
@onready var heart_1: TextureRect = $HBoxContainer/Heart1
@onready var heart_2: TextureRect = $HBoxContainer/Heart2
@onready var heart_full: TextureRect = $HBoxContainer/HeartFull

func _ready() -> void:
	set_health(3)

func set_health(current: int, _max_health: int = 3) -> void:
	heart_zero.visible = (current == 0)
	heart_1.visible = (current == 1)
	heart_2.visible = (current == 2)
	heart_full.visible = (current >= 3)
