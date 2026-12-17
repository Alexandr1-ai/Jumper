extends Camera2D

@export var player: Node2D
@export var smooth: float = 5.0
@export var camera_offset_y: float = 0
@export var x_min: float = -180.0
@export var x_max: float = 180.0

var _highest_y: float = 0.0

func _ready() -> void:
	if player == null:
		player = get_node_or_null("../Player")
	if player == null:
		player = get_tree().get_first_node_in_group("player")

	if player == null:
		push_warning("Camera2D: player не найден!")
		return

	_highest_y = player.global_position.y + camera_offset_y
	global_position = Vector2(
		clampf(player.global_position.x, x_min, x_max),
		_highest_y
	)
	make_current()

func _physics_process(delta: float) -> void:
	if player == null:
		return

	var target_y := player.global_position.y + camera_offset_y
	if target_y < _highest_y:
		_highest_y = target_y

	var t := clampf(smooth * delta, 0.0, 1.0)
	var new_y := lerpf(global_position.y, _highest_y, t)
	var target_x := clampf(player.global_position.x, x_min, x_max)
	global_position = Vector2(target_x, new_y)
