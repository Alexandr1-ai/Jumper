extends StaticBody2D

const MUSHROOM_OFFSET_X := 36.0

@onready var mushrooms: Area2D = get_node_or_null("Mushrooms")

func _ready() -> void:
	if mushrooms == null:
		push_warning("Узел Mushrooms не найден в platforms.tscn!")
		return

	mushrooms.visible = false
	mushrooms.monitoring = false
	mushrooms.body_entered.connect(_on_mushrooms_body_entered)

func setup(with_mushrooms: bool, mushroom_on_right: bool = false) -> void:
	if mushrooms == null:
		return
	mushrooms.position.x = MUSHROOM_OFFSET_X if mushroom_on_right else 0.0
	mushrooms.visible = with_mushrooms
	mushrooms.monitoring = with_mushrooms

func _on_mushrooms_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		print("Игрок наступил на гриб!")
		body._item_health(1)
