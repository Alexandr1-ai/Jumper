extends StaticBody2D

@onready var mushrooms: Area2D = get_node_or_null("Mushrooms")

func _ready() -> void:
	if mushrooms == null:
		push_warning("Узел Mushrooms не найден в platforms.tscn!")
		return

	mushrooms.visible = false
	mushrooms.monitoring = false
	mushrooms.body_entered.connect(_on_mushrooms_body_entered)

func setup(with_mushrooms: bool) -> void:
	if mushrooms == null:
		return
	mushrooms.visible = with_mushrooms
	mushrooms.monitoring = with_mushrooms

func _on_mushrooms_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		print("Игрок наступил на гриб!")
		body._item_health(1)
